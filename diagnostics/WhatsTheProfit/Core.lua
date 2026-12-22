local addon, W = ...
local frame = CreateFrame("Frame")
local report
W.events = {
    "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_LIST_UPDATE",
    "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_CLOSE", "SKILL_LINES_CHANGED",
    "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED",
    "AUCTION_ITEM_LIST_UPDATE", "REPLICATE_ITEM_LIST_UPDATE", "AuctionatorUpdate"
}
W.counts = {}

function W.count(event)
    W.counts[event] = (W.counts[event] or 0) + 1
end

function W.log(...)
    local fields = {}
    for i = 1, select("#", ...) do fields[i] = tostring(select(i, ...)) end
    local message = table.concat(fields, " ")
    print("|cffffcc00WTP|r " .. message)
    if report then
        if #report >= 300 then table.remove(report, 1) end
        report[#report+1] = tostring(time()) .. " " .. message
    end
end

local function command(input)
    local cmd, arg = input:lower():match("^%s*(%a*)%s*(.-)%s*$")
    if cmd == "" or cmd == "help" then
        print("WTP /wtp status | prices [itemID] | recipe [recipeID] | cooldowns | salt | depth [itemID]")
        if W.preview then print("WTP /wtp scan | catalog | top [gold] | detail recipeID | refresh") end
        return
    end
    local id = tonumber(arg)
    if cmd=="top" and W.preview then
        if arg~="" and (not arg:match("^%d+$") or not id or id>90000000) then
            return W.log("Use a whole gold budget from 0 to 90000000.")
        end
    elseif arg ~= "" and (not arg:match("^%d+$") or not id or id < 1 or id > 2147483647) then
        return W.log("Use a positive numeric ID.")
    end
    if InCombatLockdown() then return W.log("Retry out of combat.") end
    if W.preview and W.preview(cmd, id) then return end
    if cmd == "status" then W.status()
    elseif cmd == "prices" then W.prices(id)
    elseif cmd == "recipe" then W.recipe(id)
    elseif cmd == "cooldowns" then W.cooldowns()
    elseif cmd == "salt" then W.salt()
    elseif cmd == "depth" then W.depth(id or 8838)
    else print("WTP Unknown command. See /wtp help.") end
end

local alias = "/wtp"
for key in pairs(SlashCmdList) do
    local index = 1
    while type(_G["SLASH_" .. key .. index]) == "string" do
        if _G["SLASH_" .. key .. index]:lower() == alias then alias = "/whatstheprofit" end
        index = index + 1
    end
end
SLASH_WHATSTHEPROFIT1 = alias
SlashCmdList.WHATSTHEPROFIT = function(input)
    local ok = pcall(command, input or "")
    if not ok then W.log("Probe failed. Retry after the game finishes loading.") end
end

local function initialize()
    if type(WhatsTheProfitDiagnostics) ~= "table" then WhatsTheProfitDiagnostics = {} end
    report = WhatsTheProfitDiagnostics
    for _, name in ipairs(W.events) do
        if name ~= "AuctionatorUpdate" then
            local ok, registered = pcall(frame.RegisterEvent, frame, name)
            if not ok or registered == false then W.counts[name] = "unsupported" end
        end
    end
    W.subscribe()
    W.log("Diagnostics loaded.", alias, "help")
end

frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, arg)
    if event == "PLAYER_LOGIN" then return initialize() end
    W.count(event)
    if event == "ITEM_SEARCH_RESULTS_UPDATED" and type(arg) == "table" then
        W.lastKey, W.lastID, W.lastKind = arg, arg.itemID, "item"
    elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
        W.lastKey, W.lastID, W.lastKind = nil, arg, "commodity"
    end
end)
