local _, W = ...
local reader = {busy=false}
W.Professions = reader
local serial = 0

local function query(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, result = pcall(fn, ...)
    if ok then return result end
end

local function context(api)
    if not api or InCombatLockdown() then return nil end
    for _, key in ipairs({"IsTradeSkillLinked","IsTradeSkillGuild","IsNPCCrafting"}) do
        if type(api[key]) == "function" then
            local ok, foreign = pcall(api[key])
            if not ok or foreign then return nil end
        end
    end
    local line = query(api.GetBaseProfessionInfo)
    if type(line) == "table" and W.Fees.integer(line.professionID,1)
        and W.Fees.integer(line.skillLevel,1) then return line end
end

function reader.cancel()
    serial = serial + 1
    reader.busy = false
end

function reader.request(manual)
    reader.cancel()
    local token = serial
    reader.busy = true
    local function finish(book, message)
        reader.busy = false
        reader.lastMessage = message
        if reader.onFinish then reader.onFinish(book, message, manual) end
    end
    local function later(delay, fn)
        C_Timer.After(delay, function()
            if serial ~= token then return end
            local ok = pcall(fn)
            if not ok then finish(nil,"Scan failed. Reopen your profession.") end
        end)
    end
    local api = C_TradeSkillUI
    local expected
    local function start(attempt)
        local line = context(api)
        local ids = line and query(api.GetAllRecipeIDs)
        if not line or type(ids) ~= "table" or #ids == 0 then
            if attempt < 3 and not InCombatLockdown() then
                return later(0.4, function() start(attempt+1) end)
            end
            return finish(nil,"Open your own profession out of combat and retry.")
        end
        expected = expected or line.professionID
        if expected ~= line.professionID then return finish(nil,"Profession changed.") end
        local book = {id=expected, name=line.professionName or tostring(expected),
            skill=line.skillLevel, maxSkill=line.maxSkillLevel, total=#ids,
            learned={}, count=0, recipes={}, usable=0, skipped={}, skippedNames={},
            unlearned={count=0, recipes={}, skipped={}, skippedNames={}}}
        local seen, index, pending = {}, 1, false
        local function step()
            local current = context(api)
            if not current or current.professionID ~= expected then return finish(nil,"Scan interrupted.") end
            local last = math.min(index+19,#ids)
            if reader.onProgress then reader.onProgress(book.name,last,#ids) end
            for i=index,last do
                local id = ids[i]
                if not W.Fees.integer(id,1) or seen[id] then return finish(nil,"Invalid recipe list.") end
                seen[id] = true
                local info = query(api.GetRecipeInfo,id)
                if type(info) ~= "table" or type(info.learned) ~= "boolean" then
                    pending = true
                else
                    local group = info.learned and book or book.unlearned
                    if info.learned then book.learned[id] = true end
                    group.count = group.count + 1
                    local schema = query(api.GetRecipeSchematic,id,false)
                    local requirements = query(api.GetRecipeRequirements,id)
                    local r, reason = W.Catalog.normalize(id,info.name,schema,requirements)
                    if r then
                        group.recipes[id] = r
                        if info.learned then
                            book.usable = book.usable + 1
                        else
                            r.unlearned = true
                            r.professionID = expected
                        end
                    else
                        group.skipped[id] = reason
                        group.skippedNames[id] = info.name
                        -- An unavailable unlearned schematic must not block the learned book.
                        if info.learned and reason == "pending" then pending = true end
                    end
                end
            end
            index = last + 1
            if index <= #ids then return later(0,step) end
            if pending then
                if attempt < 3 then return later(0.4,function() start(attempt+1) end) end
                return finish(nil,"Incomplete data. Catalog unchanged. Clear filters and retry.")
            end
            book.scannedAt = time()
            local ok, reason = W.Catalog.commit(book)
            if not ok then return finish(nil,"Catalog unchanged: " .. reason .. ". Clear filters and retry.") end
            finish(book)
        end
        step()
    end
    later(manual and 0 or 0.25, function() start(1) end)
end
