-- Replay a character changing professions, refreshing prices and reloading.
local frames, queue, output, callbacks = {}, {}, {}, {}
local profession, combat, linked, partial, unavailable = 171, false, false, false, false
local function event(name, arg)
    for _,f in ipairs(frames) do if f[name] then f.handler(f,name,arg) end end
end
local function drain()
    local n=0
    while #queue>0 do
        n=n+1
        assert(n<500,"Unbounded timer loop")
        table.remove(queue,1)()
    end
end
local game = setmetatable({
    print=function(line) output[#output+1]=line end,
    GetBuildInfo=function() return "1.60.1","71542" end,
    GetLocale=function() return "enUS" end,
    GetTime=function() return 123 end, time=function() return 999 end,
    InCombatLockdown=function() return combat end,
    C_Timer={After=function(_,fn) queue[#queue+1]=fn end},
    CreateFrame=function()
        local f={RegisterEvent=function(self,k) self[k]=true end,
            SetScript=function(self,_,fn) self.handler=fn end}
        frames[#frames+1]=f
        return f
    end
},{__index=_G})
game._G=game
local function launch()
    local W={}
    frames,queue,game.SlashCmdList={},{},{}
    game.SLASH_WHATSTHEPROFIT1=nil
    local function load(path)
        setfenv(assert(loadfile(path)),game)("WhatsTheProfit",W)
    end
    for line in io.lines("WhatsTheProfit/WhatsTheProfit.toc") do
        if line:match("%.lua$") and line~="Commands.lua" then load("WhatsTheProfit/" .. line:gsub("\\","/")) end
    end
    load("diagnostics/WhatsTheProfit/Probe.lua")
    load("diagnostics/WhatsTheProfit/Core.lua")
    load("diagnostics/Preview.lua")
    event("PLAYER_LOGIN")
    return W
end
local function check(cmd,expect)
    output={}
    game.SlashCmdList.WHATSTHEPROFIT(cmd)
    drain()
    local report=table.concat(output,"\n")
    assert(report:find(expect,1,true),cmd.." expected "..expect.."\n"..report)
    return report
end
local W=launch()
check("top","unavailable")
game.Auctionator={API={v1={}}}
check("top","incompatible")
local calls,prices={}, {[8838]=1018,[3821]=435,[8925]=643,[9187]=2044}
local a=game.Auctionator.API.v1
a.GetAuctionPriceByItemID=function(caller,id)
    assert(caller=="WhatsTheProfit")
    calls[id]=(calls[id] or 0)+1
    if id==999 then error("bad quote") end
    return prices[id]
end
a.GetAuctionAgeByItemID=function(_,id) return id==8838 and 4 or 0 end
check("catalog","manual")
a.RegisterForDBUpdate=function(_,fn) callbacks[#callbacks+1]=fn end
check("catalog","connected")
check("catalog","connected")
assert(#callbacks==1)
assert(select(2,W.Market.lastFullScan())=="unavailable")
game.Auctionator.FullScan={Events={ScanComplete="get_all_scan_complete"}}
game.Auctionator.EventBus={Register=function() error("Unsupported event bus") end}
check("catalog","connected")
assert(select(2,W.Market.lastFullScan())=="unavailable")
game.Auctionator.EventBus=nil
a.GetAuctionPriceByItemLink=function() return 3000 end
a.IsAuctionDataExactByItemLink=function() return false end
local q=W.Market.quote(9187,"item:9187:1")
assert(q.unitPrice==3000 and q.exact==false and q.ageDays==nil)
assert(select(2,W.Market.quote(9187,"item:50"))=="invalidLink")
assert(select(2,W.Market.quote(999))=="error")
prices[998]=0
assert(select(2,W.Market.quote(998))=="invalid")
local function slot(id)
    return {required=true,quantityRequired=1,reagents={{itemID=id}}}
end
local function schema(id)
    if unavailable then return nil end
    if id==11467 then
        return {outputItemID=9187,quantityMin=1,quantityMax=1,
            reagentSlotSchematics={slot(8838),slot(3821),slot(8925),{required=false}}}
    end
    return {outputItemID=100000+id,quantityMin=2,quantityMax=2,reagentSlotSchematics={slot(8838)}}
end
local ambiguous=schema(1)
ambiguous.reagentSlotSchematics[1].reagents[2]={itemID=2}
assert(select(2,W.Catalog.normalize(1,"x",ambiguous,{}))=="alternatives")
local lists={[171]={},[165]={}}
for i=1,197 do lists[171][i]=i==1 and 11467 or i end
for i=1,594 do lists[165][i]=2000+i end
game.C_TradeSkillUI={
    GetBaseProfessionInfo=function() return {professionID=profession,skillLevel=250,
        professionName=profession==171 and "Alchemy" or "Leatherworking"} end,
    IsTradeSkillLinked=function() return linked end,
    GetAllRecipeIDs=function() return partial and {2} or lists[profession] end,
    GetRecipeInfo=function(id) return {learned=id==11467 or id<=20 or (id>2000 and id<=2038),
        name=id==11467 and "Elixir of Greater Agility" or "Other"} end,
    GetRecipeSchematic=schema, GetRecipeRequirements=function() return {} end
}
event("TRADE_SKILL_SHOW")
event("TRADE_SKILL_LIST_UPDATE")
drain()
check("catalog","IDs 197 learned 20 normalized 20")
local original=W.Catalog.books[171]
assert(original.unlearned.count==177 and original.unlearned.recipes[21].unlearned)
assert(not original.recipes[21] and not original.unlearned.recipes[11467])
local index=W.Catalog.byID
output={}
game.time=function() return 1001 end
for i=1,3 do
    event("TRADE_SKILL_LIST_UPDATE")
    drain()
end
assert(#output==0 and W.Catalog.byID==index and original.scannedAt==1001)
check("scan","IDs 197 learned 20 normalized 20")
assert(W.Catalog.books[171]==original)
partial=true
check("scan","Catalog unchanged")
partial=false
unavailable=true
check("scan","Incomplete data")
unavailable=false
linked=true
check("scan","Open your own")
linked=false
assert(W.Catalog.books[171]==original)
local api=game.C_TradeSkillUI
local allIDs=api.GetAllRecipeIDs
api.GetAllRecipeIDs=function() return {unpack(lists[171],1,20)} end
check("scan","partial profession list")
assert(W.Catalog.books[171]==original and original.unlearned.count==177)
api.GetAllRecipeIDs=allIDs
api.IsTradeSkillReady=function() return false end
check("scan","Open your own")
api.IsTradeSkillReady=nil
api.IsDataSourceChanging=function() return true end
check("scan","Open your own")
api.IsDataSourceChanging=nil
api.GetRecipeRequirements=function() return {{name="Test tool",type=1}} end
output={}
event("TRADE_SKILL_LIST_UPDATE")
drain()
assert(#output==1 and W.Catalog.byID~=index and #W.Catalog.byID[11467].requirements==1)
check("top 50","over budget 0 requirements unchecked 1")
api.GetRecipeRequirements=function() return {} end
event("TRADE_SKILL_LIST_UPDATE")
drain()
W.Market.invalidate()
calls={}
profession=165
event("TRADE_SKILL_DATA_SOURCE_CHANGED")
table.remove(queue,1)()
event("TRADE_SKILL_CLOSE")
drain()
assert(not W.Catalog.books[165])
combat=true
check("scan","out of combat")
combat=false
event("TRADE_SKILL_SHOW")
drain()
check("catalog","IDs 594 learned 38 normalized 38")
assert(W.Catalog.byItem[8838][11467] and W.Catalog.byItem[8838][2038])
local report=check("top","Priced 1 positive 0 missing quotes 57")
assert(report:find("old") and report:find("Elixir of Greater Agility"))
check("detail 11467","profit -0g01s55c")
assert(calls[8838]==1)
prices[9187]=12000
callbacks[1]()
check("top 50","Priced 1 positive 1")
check("top 0","over budget 1")
assert(calls[8838]==2)
game.SlashCmdList.WHATSTHEPROFIT("top")
callbacks[1]()
drain()
assert(output[#output]:find("prices changed"))
prices[8925]=nil
check("detail 11467","incomplete")
prices[8925]=643
check("detail 11467","profit 0g93s04c")
local saved=game.WhatsTheProfitCharacterSettings
game.WhatsTheProfitCharacterSettings=nil
W=launch()
check("top","Open a profession")
game.WhatsTheProfitCharacterSettings=saved
W=launch()
assert(W.Catalog.byID[11467] and W.Catalog.byID[2038])
assert(W.Catalog.books[165].unlearned.count==556)
assert(W.Catalog.books[165].unlearned.recipes[2039].professionID==165)
assert(not W.Catalog.byID[2039])
check("catalog","IDs 594 learned 38")
check("recipe 11467","output 9187")
local function analyze(status,expected)
    W.filters.status=status
    local done=false
    W.Analysis.refresh(function(state) assert(not state) done=true end)
    drain()
    assert(done and #W.Analysis.rows==expected)
end
analyze("All",791)
assert(W.Analysis.stats.learned==58 and W.Analysis.stats.unlearned==733)
analyze("Unlearned",733)
assert(not W.Analysis.byID[11467] and W.Analysis.byID[2039].recipe.unlearned)
analyze("Learned",58)
assert(not W.Analysis.byID[2039] and W.Analysis.byID[11467])
local listener
game.GetRealmName=function() return "Test" end
game.UnitFactionGroup=function() return "Horde" end
game.Auctionator.EventBus={Register=function(_,target,names)
    assert(#names==1 and names[1]=="get_all_scan_complete")
    listener=target
end}
W.Market.connect()
listener:ReceiveEvent("get_all_scan_complete")
W=launch()
assert(W.Market.lastFullScan()==1001)
game.time=function() return 900 end
assert(select(2,W.Market.lastFullScan())=="unknown")
print("PASS: market, catalog, chat preview, event races and character persistence")
