local addon, W = ...

-- Each line is a standalone observation. Never save raw event payloads or links.
local function read(fn, ...)
    if type(fn) ~= "function" then return nil, "unavailable" end
    local ok, value = pcall(fn, ...)
    if not ok then return nil, "error" end
    if value == nil then return nil, "nil" end
    return value, "ok"
end

local function scalar(fn, ...)
    local value, state = read(fn, ...)
    if state ~= "ok" then return state end
    if type(value) == "table" then return "table" end
    return tostring(value)
end

local function api()
    return Auctionator and Auctionator.API and Auctionator.API.v1 or {}
end

function W.subscribe()
    if W.Market then
        W.Market.connect()
        W.subscribed = W.Market.state == "connected"
        W.Market.onUpdate = function() W.count("AuctionatorUpdate") end
        return
    end
    if W.subscribed then return end
    local register = api().RegisterForDBUpdate
    if type(register) == "function" then
        W.subscribed = pcall(register, addon, function() W.count("AuctionatorUpdate") end)
    end
end

function W.status()
    W.subscribe()
    local version, build, _, interface = GetBuildInfo()
    local meta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    W.log("client", version, build, "interface", interface, GetLocale())
    W.log("Auctionator", scalar(meta, "Auctionator", "Version"),
        "priceAPI", type(api().GetAuctionPriceByItemID), "callback", W.subscribed or false)
    W.log("recipeIDs", type((C_TradeSkillUI or {}).GetAllRecipeIDs),
        "legacyCount", type(GetNumTradeSkills), "replicate", type((C_AuctionHouse or {}).ReplicateItems),
        "legacyAH", type(GetAuctionItemInfo))
    for _, event in ipairs(W.events) do
        W.log(event, W.counts[event] or 0)
    end
end

local function quote(id)
    local a = api()
    local link
    local info = C_Item and C_Item.GetItemInfo or GetItemInfo
    if type(info) == "function" then
        local ok, _, itemLink = pcall(info, id)
        if ok then link = itemLink end
    end
    W.log("item", id, "copper", scalar(a.GetAuctionPriceByItemID, addon, id),
        "days", scalar(a.GetAuctionAgeByItemID, addon, id),
        "linkCopper", link and scalar(a.GetAuctionPriceByItemLink, addon, link) or "uncached",
        "linkExact", link and scalar(a.IsAuctionDataExactByItemLink, addon, link) or "unknown")
end

function W.prices(id)
    if id then return quote(id) end
    for _, item in ipairs({8838, 3821, 8925, 9187, 8150, 15409, 15846}) do quote(item) end
end

local function inspect(id)
    local a = C_TradeSkillUI or {}
    local info, state = read(a.GetRecipeInfo, id)
    local schema, result = read(a.GetRecipeSchematic, id, false)
    W.log("recipe", id, "info", state, "learned", type(info) == "table" and tostring(info.learned) or "?",
        "schematic", result, "cooldown", scalar(a.GetRecipeCooldown, id))
    if type(schema) == "table" then
        W.log("output", schema.outputItemID or "?", "min", schema.quantityMin or "?", "max", schema.quantityMax or "?")
        for i, slot in ipairs(schema.reagentSlotSchematics or {}) do
            local choices = {}
            for _, r in ipairs(slot.reagents or {}) do choices[#choices+1] = tostring(r.itemID or "?") end
            W.log("slot", i, "required", tostring(slot.required), "qty", slot.quantityRequired or "?",
                "itemIDs", table.concat(choices, ","))
        end
    end
    local requirements, reqState = read(a.GetRecipeRequirements, id)
    W.log("requirements", type(requirements) == "table" and #requirements or reqState)
    for _, req in ipairs(type(requirements) == "table" and requirements or {}) do
        W.log("requirement", req.type or "?", req.name or "?")
    end
end

function W.recipe(id)
    if id then return inspect(id) end
    local a = C_TradeSkillUI or {}
    local ids, state = read(a.GetAllRecipeIDs)
    local line, lineState = read(a.GetBaseProfessionInfo)
    if type(line) ~= "table" then line = {} end
    W.log("profession", line.professionID or "?", line.professionName or "?",
        "skill", tostring(line.skillLevel or "?") .. "/" .. tostring(line.maxSkillLevel or "?"),
        "modifier", line.skillModifier or "?", "baseInfo", lineState)
    if type(ids) ~= "table" or #ids == 0 then
        return W.log("No recipe IDs", state, "- open your profession and retry.")
    end
    -- A bounded sample avoids scanning the entire profession on every update.
    local learned, unknown, first, elixir = 0, 0, nil, false
    local limit = math.min(#ids, 40)
    for i = 1, limit do
        local info = read(a.GetRecipeInfo, ids[i])
        if type(info) ~= "table" or info.learned == nil then
            unknown = unknown + 1
        elseif info.learned then
            learned = learned + 1
            first = first or ids[i]
        end
    end
    for _, recipeID in ipairs(ids) do if recipeID == 11467 then elixir = true break end end
    W.log("totalIDs", #ids, "sample", limit, "sampleLearned", learned, "sampleUnknown", unknown, "elixirListed", elixir)
    if elixir then
        local info = read(a.GetRecipeInfo, 11467)
        W.log("elixirLearned", type(info) == "table" and tostring(info.learned) or "unknown")
    end
    if first then inspect(first) end
end

local function timer(fn, ...)
    if type(fn) ~= "function" then return "unavailable" end
    local ok, first, second, third = pcall(fn, ...)
    if not ok then return "error" end
    if type(first) == "table" then
        first, second, third = first.startTime, first.duration, first.isEnabled
    end
    return tostring(first) .. "/" .. tostring(second) .. "/" .. tostring(third), first, second
end

local scanToken = 0
function W.cooldowns()
    scanToken = scanToken + 1
    local token = scanToken
    local a = C_TradeSkillUI or {}
    local ids = read(a.GetAllRecipeIDs)
    local line = read(a.GetBaseProfessionInfo)
    if type(ids) ~= "table" or #ids == 0 or type(line) ~= "table" or not line.professionID then
        return W.log("Open your profession and retry.")
    end
    local profession = line.professionID
    local closed = W.counts.TRADE_SKILL_CLOSE
    local learned, unknown, hits, matches, unresolved, failures = 0, 0, 0, 0, 0, 0
    local spell = C_Spell and C_Spell.GetSpellCooldown or GetSpellCooldown
    W.log("profession", profession, "sessionSeconds", GetTime(),
        "recipeAPI", type(a.GetRecipeCooldown), "spellAPI", type(spell))

    local function visit(id)
        local r = read(a.GetRecipeInfo, id)
        if profession == 165 then
            local schema = read(a.GetRecipeSchematic, id, false)
            local product = type(schema) == "table" and schema.outputItemID
            if not product or product == 0 then
                unresolved = unresolved + 1
            elseif product == 15409 then
                matches = matches + 1
                W.log("Refined Deeprock Salt recipe", id, "learned", type(r) == "table" and tostring(r.learned) or "?")
            end
        end
        if type(r) ~= "table" or r.learned == nil then
            unknown = unknown + 1
        elseif r.learned then
            learned = learned + 1
            local cd, remaining = timer(a.GetRecipeCooldown, id)
            local sc, _, duration = timer(spell, id)
            if cd == "error" or cd == "unavailable" then failures = failures + 1 end
            if (type(remaining) == "number" and remaining > 0) or
                (type(duration) == "number" and duration > 2) then
                hits = hits + 1
                if hits <= 15 then W.log("recipe", id, r.name or "?", "recipeCD", cd, "spellCD", sc) end
            end
        end
    end

    local nextIndex = 1
    local function step()
        if token ~= scanToken then return end
        local current = read(a.GetBaseProfessionInfo)
        if InCombatLockdown() or closed ~= W.counts.TRADE_SKILL_CLOSE or
            type(current) ~= "table" or current.professionID ~= profession then
            return W.log("Scan interrupted. Reopen the profession and retry out of combat.")
        end
        local last = math.min(nextIndex + 19, #ids)
        for i = nextIndex, last do visit(ids[i]) end
        nextIndex = last + 1
        if last < #ids then
            return C_Timer.After(0, function()
                if not pcall(step) then W.log("Scan failed. Retry after loading.") end
            end)
        end
        W.log("checked", last, "of", #ids, "learned", learned, "unknown", unknown,
            "timerCandidates", hits, "recipeTimerErrors", failures)
        if profession == 165 then W.log("output15409", matches, "unresolvedOutputs", unresolved) end
    end
    step()
end

function W.salt()
    local id = 15846
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    W.log("shakerBagCount", scalar(count, id), "includingBank", scalar(count, id, true))
    local bag = C_Container or {}
    local slots = bag.GetContainerNumSlots or GetContainerNumSlots
    local item = bag.GetContainerItemID or GetContainerItemID
    local found, checked = 0, 0
    for b = 0, NUM_BAG_SLOTS or 4 do
        local n = read(slots, b)
        if type(n) == "number" and type(item) == "function" then
            checked = checked + 1
            for s = 1, n do
                if read(item, b, s) == id then
                    found = found + 1
                    W.log("shakerSlotCD", (timer(bag.GetContainerItemCooldown or GetContainerItemCooldown, b, s)))
                end
            end
        end
    end
    W.log("bagsChecked", checked, "shakerSlots", found)
    local fn = C_Container and C_Container.GetItemCooldown or GetItemCooldown
    if type(fn) ~= "function" then return W.log("itemCooldown unavailable") end
    local ok, start, duration, enabled = pcall(fn, id)
    if not ok then return W.log("itemCooldown error") end
    W.log("shakerStart", tostring(start), "durationSeconds", tostring(duration),
        "enabled", tostring(enabled), "sessionSeconds", GetTime())
    W.log("Zero does not establish readiness or the full cooldown.")
end

function W.depth(id)
    local a = C_AuctionHouse or {}
    local key = W.lastKey
    local isItem = key and key.itemID == id and W.lastKind == "item"
    local arg = isItem and key or id
    local count, row, full = a.GetNumCommoditySearchResults, a.GetCommoditySearchResultInfo, a.HasFullCommoditySearchResults
    if isItem then
        count, row, full = a.GetNumItemSearchResults, a.GetItemSearchResultInfo, a.HasFullItemSearchResults
    end
    local n, state = read(count, arg)
    W.log("AH", id, isItem and "item" or "commodity", "rows", n or state,
        "full", scalar(full, arg), "lastEventID", W.lastID or "?")
    if type(n) ~= "number" or n < 1 then
        return W.log("No readable rows. Search the item manually and open its offers.")
    end
    for i = 1, math.min(5, n) do
        local r, result = read(row, arg, i)
        if type(r) == "table" then
            W.log("row", i, "qty", r.quantity or "?", "unitCopper", r.unitPrice or "?",
                "buyoutCopper", r.buyoutAmount or "?")
        else W.log("row", i, result) end
    end
end
