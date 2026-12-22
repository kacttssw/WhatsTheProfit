-- Run from the repository root with Lua 5.1.
local output, onEvent, callback, combat = {}, nil, nil, false
local console = print
function print(line) output[#output+1] = line end
function time() return 123 end
function GetTime() return 321 end
function GetBuildInfo() return "mock", "71542", "", 16001 end
function GetLocale() return "enUS" end
function InCombatLockdown() return combat end
function CreateFrame()
    return {
        RegisterEvent = function(_, event)
            if event == "AUCTION_ITEM_LIST_UPDATE" then error("unknown event") end
        end,
        SetScript = function(_, _, fn) onEvent = fn end
    }
end
SlashCmdList = {}
local W = {}
local function loadAddon()
    local folder = "diagnostics/WhatsTheProfit/"
    for line in io.lines(folder .. "WhatsTheProfit.toc") do
        local file = line:match("^([%w]+%.lua)")
        if file then setfenv(assert(loadfile(folder .. file)), _G)("WhatsTheProfit", W) end
    end
    onEvent(nil, "PLAYER_LOGIN")
end
loadAddon()
assert(SLASH_WHATSTHEPROFIT1 == "/wtp")
local function check(input, expected)
    output = {}
    SlashCmdList.WHATSTHEPROFIT(input)
    local lines = table.concat(output, "\n")
    assert(not lines:find("Probe failed") and lines:find(expected, 1, true), input .. "\n" .. lines)
end
check("status", "AUCTION_ITEM_LIST_UPDATE unsupported")
check("prices", "copper unavailable")
check("recipe", "No recipe IDs")
check("salt", "itemCooldown unavailable")
check("depth", "No readable rows")
check("prices -2", "positive numeric ID")
combat = true
check("recipe", "Retry out of combat")
combat = false
local a = {
    RegisterForDBUpdate = function(_, fn) assert(not callback) callback = fn end,
    GetAuctionPriceByItemID = function(caller, id)
        assert(caller == "WhatsTheProfit")
        if id == 8838 then return 3500 end
        if id == 9187 then error("not ready") end
    end,
    GetAuctionAgeByItemID = function() return 0 end,
    GetAuctionPriceByItemLink = function() return 3500 end,
    IsAuctionDataExactByItemLink = function() return false end
}
Auctionator = {API={v1=a}}
C_Item = {GetItemInfo=function() return "mock", "mocklink" end, GetItemCount=function() return 1 end}
check("status", "callback true")
callback()
check("status", "AuctionatorUpdate 1")
check("prices 8838", "copper 3500 days 0 linkCopper 3500 linkExact false")
check("prices 8925", "copper nil")
check("prices 9187", "copper error")
C_TradeSkillUI = {
    GetAllRecipeIDs = function() return {11467,2,3} end,
    GetRecipeInfo = function(id) if id ~= 3 then return {learned=id==11467} end end,
    GetRecipeSchematic = function() return {outputItemID=9187,quantityMin=1,quantityMax=1,
        reagentSlotSchematics={{quantityRequired=1,required=true,reagents={{itemID=8838}}}}} end
}
check("recipe", "sample 3 sampleLearned 1 sampleUnknown 1 elixirListed true")
check("recipe", "baseInfo unavailable")
C_TradeSkillUI.GetBaseProfessionInfo = function()
    return {professionID=171,professionName="Alchemy",skillLevel=300,maxSkillLevel=300,skillModifier=0}
end
check("recipe", "profession 171 Alchemy skill 300/300 modifier 0 baseInfo ok")
check("recipe", "elixirLearned true")
C_TradeSkillUI.GetBaseProfessionInfo = function() return nil end
check("recipe", "profession ? ? skill ?/? modifier ? baseInfo nil")
check("recipe 11467", "qty 1 itemIDs 8838")
check("recipe 2", "learned false")
C_Container = {GetItemCooldown=function() return 100,255600,1 end}
check("salt", "durationSeconds 255600")
check("cooldowns", "Open your profession")
C_TradeSkillUI.GetBaseProfessionInfo = function() return {professionID=171} end
C_TradeSkillUI.GetRecipeCooldown = function() return nil, 40 end
C_Spell = {GetSpellCooldown=function() return {startTime=12,duration=900,isEnabled=true} end}
check("cooldowns", "recipeCD nil/40/nil spellCD 12/900/true")
check("cooldowns", "checked 3 of 3 learned 1 unknown 1")
local ids = {}
for i=1,594 do ids[i]=i end
local a = C_TradeSkillUI
a.GetAllRecipeIDs = function() return ids end
a.GetBaseProfessionInfo = function() return {professionID=165} end
a.GetRecipeInfo = function(id) return {learned=id<=32} end
a.GetRecipeSchematic = function(id)
    if id ~= 400 then return {outputItemID=id==594 and 15409 or 123} end
end
a.GetRecipeCooldown = function() return nil,false,0 end
C_Spell.GetSpellCooldown = function() return {startTime=0,duration=0,isEnabled=true} end
local batches = 0
C_Timer = {After=function(_, fn) batches=batches+1 fn() end}
check("cooldowns", "checked 594 of 594 learned 32 unknown 0 timerCandidates 0 recipeTimerErrors 0")
assert(batches==29)
check("cooldowns", "output15409 1 unresolvedOutputs 1")
check("cooldowns", "Refined Deeprock Salt recipe 594 learned false")
a.GetRecipeCooldown = function(id) if id==31 then return 480 end end
check("cooldowns", "timerCandidates 1")
C_Timer.After = function(_, fn) onEvent(nil,"TRADE_SKILL_CLOSE") fn() end
check("cooldowns", "Scan interrupted")
C_Item.GetItemCount = function(_, bank) return bank and 1 or 0 end
check("salt", "shakerBagCount 0 includingBank 1")
C_Container.GetContainerNumSlots = function() return 1 end
C_Container.GetContainerItemID = function(b) if b==1 then return 15846 end end
C_Container.GetContainerItemCooldown = function() return 14,500,1 end
check("salt", "shakerSlotCD 14/500/1")
C_AuctionHouse = {
    GetNumCommoditySearchResults=function() return 9 end,
    GetCommoditySearchResultInfo=function() return {quantity=2,unitPrice=3500} end,
    HasFullCommoditySearchResults=function() return false end,
    GetNumItemSearchResults=function(key) assert(key.itemID==15846) return 1 end,
    GetItemSearchResultInfo=function() return {quantity=1,buyoutAmount=150000,owner="PRIVATE"} end
}
onEvent(nil, "COMMODITY_SEARCH_RESULTS_UPDATED", 8838)
check("depth", "row 5 qty 2 unitCopper 3500")
assert(#output == 6)
onEvent(nil, "ITEM_SEARCH_RESULTS_UPDATED", {itemID=15846})
check("depth 15846", "buyoutCopper 150000")
assert(not table.concat(WhatsTheProfitDiagnostics):find("PRIVATE"))
for i=1,310 do W.log("test") end
assert(#WhatsTheProfitDiagnostics==300)
console("PASS: offline Forever diagnostic scenarios")
