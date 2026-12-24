-- Test UI logic with a small widget model. This does not measure WoW layout.
local queue,widgets,game={},{},setmetatable({},{__index=_G})
local methods={}
local function widget(kind,name,parent)
    local obj=setmetatable({kind=kind,children={},scripts={},text="",parent=parent,shown=true},
        {__index=methods})
    widgets[#widgets+1]=obj
    if name then game[name]=obj end
    if parent and kind~="Texture" and kind~="FontString" then
        parent.children[#parent.children+1]=obj
    end
    return obj
end
for name in ("SetPoint SetFrameStrata EnableMouse SetClampedToScreen SetJustifyH SetWordWrap SetColorTexture "..
    "SetAutoFocus SetMaxLetters SetHitRectInsets SetTexCoord SetTexture ClearAllPoints SetOrientation "..
    "SetMinMaxValues SetValueStep SetThumbTexture SetAllPoints SetNumeric RegisterForDrag SetMovable "..
    "StartMoving StopMovingOrSizing EnableMouseWheel SetOwner AddLine SetItemByID SetHyperlink"):gmatch("%S+") do
    methods[name]=function() end
end
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:SetToplevel(enabled) self.toplevel=enabled end
function methods:Raise()
    assert(self.shown)
    self.raises=(self.raises or 0)+1
end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:SetHeight(n) self.height=n end
function methods:SetScale(n) self.scale=n end
function methods:GetScale() return self.scale or 1 end
function methods:GetLeft() return 500 end
function methods:GetTop() return 550 end
function methods:CreateTexture() return widget("Texture",nil,self) end
function methods:CreateFontString() return widget("FontString",nil,self) end
function methods:GetChildren() return unpack(self.children) end
function methods:GetThumbTexture() return self:CreateTexture() end
function methods:SetScript(name,fn) self.scripts[name]=fn end
function methods:HookScript(name,fn)
    local prev=self.scripts[name]
    self.scripts[name]=function(s,...) if prev then prev(s,...) end fn(s,...) end
end
function methods:fire(name,...)
    if self.scripts[name] then self.scripts[name](self,...) end
end
function methods:RegisterEvent(name) self[name]=true end
function methods:IsShown() return self.shown end
function methods:IsMouseOver() return false end
function methods:Hide() if self.shown then self.shown=false self:fire("OnHide") end end
function methods:Show() if not self.shown then self.shown=true self:fire("OnShow") end end
function methods:SetShown(s) if s then self:Show() else self:Hide() end end
function methods:SetText(t) self.text=t end
function methods:AddLine(t) self.lastLine=t end
function methods:SetAtlas(t) self.atlas=t end
function methods:SetRotation(n) self.rotation=n end
function methods:GetText() return self.text end
function methods:HasFocus() return self.focus end
function methods:ClearFocus() self.focus=false self:fire("OnEditFocusLost") end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:SetValue(v) self:fire("OnValueChanged",v) end
local function drain()
    local steps=0
    while #queue>0 do
        steps=steps+1
        assert(steps<200)
        table.remove(queue,1)()
    end
end
local function click(parent,text)
    for _,b in ipairs(parent.children) do
        if b:GetText()==text then b:fire("OnClick") drain() return end
    end
    error("Missing button "..text)
end
local combat,callback,owned=false,nil,true
game._G,game.SlashCmdList,game.UISpecialFrames=game,{},{}
game.CreateFrame=widget
game.UIParent=widget("Frame")
game.GameTooltip=widget("Frame")
game.UIParent:SetSize(1024,768)
game.GetBuildInfo=function() return "1.60.1","71542" end
game.GetLocale=function() return "enUS" end
game.InCombatLockdown=function() return combat end
game.IsShiftKeyDown=function() return false end
game.GetCursorInfo=function() return "item",9187 end
game.ClearCursor=function() end
game.C_Timer={After=function(_,fn) queue[#queue+1]=fn end}
game.time=function() return 1000 end
game.C_Item={
    GetItemCount=function() return owned and 1 or 0 end,
    GetItemInfo=function(id)
        local name=({[9187]="Elixir of Greater Agility",[9149]="Philosopher's Stone"})[id]
        return name or "Sample "..id,"item:"..id,1,0,0,"","",1,"",123,0,0,0,id==103 and 1 or 0
    end
}
local prices={[9187]=2044,[8838]=1017,[3821]=435,[8925]=643}
game.Auctionator={API={v1={
    RegisterForDBUpdate=function(_,fn) callback=fn end,
    GetAuctionPriceByItemID=function(_,id) if id~=102 then return prices[id] or 5000+id end end,
    GetAuctionAgeByItemID=function() return 0 end
}}}
local scanListener,registrations=nil,0
game.GetRealmID=function() return 7 end
game.GetCurrentRegion=function() return 1 end
game.UnitFactionGroup=function() return "Alliance" end
game.date=function(format,stamp)
    assert(format=="%Y-%m-%d %H:%M")
    return os.date("!"..format,stamp)
end
game.Auctionator.SavedState={TimeOfLastReplicateScan=990,TimeOfLastBrowseScan=999}
game.Auctionator.FullScan={Events={ScanComplete="replicate_scan_complete"}}
game.Auctionator.IncrementalScan={Events={ScanComplete="full_incremental_scan_complete"}}
game.Auctionator.EventBus={Register=function(_,listener,events)
    assert(#events==2 and events[1]=="replicate_scan_complete" and events[2]=="full_incremental_scan_complete")
    registrations=registrations+1
    scanListener=listener
end}
local W={}
for line in io.lines("WhatsTheProfit/WhatsTheProfit.toc") do
    if line:match("%.lua$") then
        setfenv(assert(loadfile("WhatsTheProfit/"..line:gsub("\\","/"))),game)("WhatsTheProfit",W)
    end
end
local function event(name,...)
    for _,f in ipairs(widgets) do if f[name] then f:fire("OnEvent",name,...) end end
    drain()
end
local function cmd(q) game.SlashCmdList.WHATSTHEPROFIT(q) drain() end
event("PLAYER_LOGIN")
local u=W.UI
cmd("")
assert(u.visible() and u.empty.text:find("Discover"))
assert(u.status.text=="Learned v")
assert(u.main.toplevel and u.main.raises==1)
assert(u.scan.text:find("Last full scan: unknown") and u.scan.text:find("before each profit analysis"))
local refresh
for _,button in ipairs(u.main.children) do
    if button.text=="Refresh" then refresh=button end
end
refresh:fire("OnEnter")
assert(game.GameTooltip.lastLine:find("Full Scan") and game.GameTooltip.lastLine:find("only reloads stored prices"))
scanListener:ReceiveEvent("replicate_scan_failed")
callback()
drain()
assert(not W.Market.lastFullScan())
-- The public update can precede the completion listener on the same bus.
callback()
scanListener:ReceiveEvent("replicate_scan_complete")
drain()
assert(u.scan.text:find("1970-01-01 00:16",1,true))
game.time=function() return 1200 end
click(u.main,"Refresh")
callback()
drain()
assert(W.Market.lastFullScan()==1000 and registrations==1)
game.UnitFactionGroup=function() return "Horde" end
assert(not W.Market.lastFullScan())
game.UnitFactionGroup=function() return "Alliance" end
game.GetRealmID=function() return 8 end
assert(not W.Market.lastFullScan())
game.GetRealmID=function() return 7 end
assert(W.Market.lastFullScan()==1000)
assert(select(2,u.exclusions())=="No excluded recipes.")
assert(u.prof.text=="All professions v")
u.prof:fire("OnClick")
assert(u.prof.text=="All professions ^")
u.prof:fire("OnClick")
assert(u.prof.text=="All professions v")
local book={id=171,name="Alchemy",skill=300,maxSkill=300,learned={},recipes={},count=21,usable=21,total=197,skipped={}}
local function recipe(id,out,name,inputs,req)
    book.learned[id]=true
    book.recipes[id]={recipeID=id,name=name,output={itemID=out,minQuantity=1},reagents=inputs,requirements=req or {}}
end
for i=1,20 do recipe(i,i+100,"Sample "..i,{{itemID=8838,quantity=1}}) end
book.recipes[20].requirements={{name="Philosopher's Stone",type=1}}
recipe(11467,9187,"Agility",{{itemID=8838,quantity=1},{itemID=3821,quantity=1},{itemID=8925,quantity=1}})
W.Catalog.commit(book)
click(u.main,"Refresh")
assert(#u.list==18 and u.list[1].id==20 and W.Analysis.stats.bound==1)
u.summaryArea:fire("OnEnter")
assert(game.GameTooltip.text=="Excluded recipes (1)")
assert(game.GameTooltip.lastLine:find("Sample 3") and game.GameTooltip.lastLine:find("Binds when picked up"))
assert(#u.lines==12)
u.listArea:fire("OnMouseWheel",-1)
assert(u.offset==3 and u.lines[1].row.id==17)
click(u.main,"Profit v")
assert(u.list[1].id==1 and u.offset==0)
u.budget:SetText("0.1")
u.budget:ClearFocus()
assert(#u.list==0)
u.budget:SetText("1")
u.budget:ClearFocus()
assert(#u.list==18)
owned=false
event("BAG_UPDATE_DELAYED")
assert(#u.list==17)
click(u.main,"Reset")
u.positive:SetChecked(false)
u.positive:fire("OnClick")
u.incomplete:SetChecked(true)
u.incomplete:fire("OnClick")
assert(#u.list==20 and u.list[20].id==2)
cmd("item:9187")
assert(#u.list==1 and u.list[1].profit==-154)
local cell=u.lines[1].children[2]
cell:fire("OnEnter")
cell:fire("OnClick")
assert(u.details:IsShown() and u.details.result.netProfit==-154)
click(u.details,"+")
assert(u.crafts==2 and u.details.result.outputQuantity==2)
prices[9187]=12000
callback()
drain()
assert(u.selected==11467 and u.crafts==2 and u.details.result.netProfit==18610)
u.details.count:SetText("10")
u.details.count:fire("OnEnterPressed")
assert(u.details.result.outputQuantity==10)
u.details:Hide()
assert(not u.selected)
cmd("greater agility")
assert(#u.list==1)
cmd("11467")
assert(#u.list==1)
u.search:fire("OnReceiveDrag")
assert(W.filters.search=="9187")
cmd("settings")
game.WhatsTheProfitOptions.fee:SetText("0")
click(game.WhatsTheProfitOptions,"Save")
assert(u.list[1].profit==9905)
game.C_Texture={GetAtlasInfo=function() return {} end}
prices[6359],prices[3371],prices[6371]=24,10,68
local updated={learned={},recipes={}}
for key,value in pairs(book) do if not updated[key] then updated[key]=value end end
for id,r in pairs(book.recipes) do updated.recipes[id]=r updated.learned[id]=true end
book=updated
recipe(7837,6371,"Fire Oil",{{itemID=6359,quantity=2},{itemID=3371,quantity=1}})
book.recipes[7837].output.minQuantity=2
book.learned[777],book.learned[778]=true,true
book.skipped={[777]="alternatives",[778]="alternatives"}
book.skippedNames={[777]="Choice",[778]="Another choice"}
book.count,book.usable=24,22
W.Catalog.commit(book)
click(u.main,"Refresh")
assert(u.prof.wtpArrow.rotation==0)
u.prof:fire("OnClick")
assert(u.menu:IsShown() and u.prof.wtpArrow.rotation==math.pi)
click(u.menu,"Alchemy  (24)")
assert(not u.menu:IsShown() and u.prof.text=="Alchemy" and u.prof.wtpArrow.rotation==0)
u.prof:fire("OnClick")
click(u.menu,"All professions")
assert(u.prof.wtpArrow.rotation==0 and u.prof.text=="All professions")
u.summaryArea:fire("OnEnter")
assert(game.GameTooltip.text=="Excluded recipes (3)")
assert(game.GameTooltip.lastLine==u.gold.."Alternative reagents (2)|r\n  Another choice\n  Choice\n\n"..
    u.gold.."Binds when picked up (1)|r\n  Sample 3")
u.budget:SetText("360,1224")
u.budget:ClearFocus()
u.budget:fire("OnEnter")
assert(game.GameTooltip.text:find("3601224c") and W.filters.budget==3601224)
u.budget:SetText("1")
u.budget:ClearFocus()
cmd("7837")
cell:fire("OnClick")
local function crafts(n)
    u.details.count:SetText(tostring(n))
    u.details.count:fire("OnEnterPressed")
    return u.details.result
end
assert(u.details.heading.text:find("1 craft"))
local oil=crafts(10)
assert(oil.outputQuantity==20 and oil.materialCost==580 and oil.netProfit==780)
assert(oil.profitPerUnit==39 and oil.profitPerCraft==78 and u.list[1].profit==78)
assert(u.details.heading.text:find("batch profit") and not u.details.note.text:find("exceeds"))
cmd("settings")
game.WhatsTheProfitOptions.fee:SetText("5")
click(game.WhatsTheProfitOptions,"Save")
oil=crafts(10)
assert(oil.auctionFee==68 and oil.netProfit==712)
assert(u.average(oil.profitPerUnit,true):find("+35.6c",1,true))
assert(u.average(oil.profitPerCraft,true):find("+71.2c",1,true))
assert(u.average(nil,true)==u.dash and u.average(-0.5,true):find("-0.5c",1,true))
oil=crafts(200)
assert(oil.outputQuantity==400 and oil.materialCost==11600 and oil.netProfit==14240)
assert(u.details.note.text:find("Batch exceeds budget") and u.list[1].cost==58)

-- Existing learned-only saves need a new scan, not a catalog reset.
local function status(value)
    u.status:fire("OnClick")
    assert(u.menu:IsShown() and u.status.wtpArrow.rotation==math.pi)
    click(u.menu,value)
    assert(not u.menu:IsShown() and u.status.text==value and W.filters.status==value)
end
click(u.main,"Reset")
status("Unlearned")
assert(#u.list==0 and u.empty.text:find("Open each profession"))
assert(not u.details:IsShown() and game.WhatsTheProfitCharacterSettings.filters.status=="Unlearned")
W.Settings.load()
assert(W.filters.status=="Unlearned")
click(u.main,"Reset")
assert(W.filters.status=="Learned" and #u.list>0)

-- Exercise the real reader and analysis with a second profession.
local learned=false
local auction=game.Auctionator.API.v1
local priceByID=auction.GetAuctionPriceByItemID
local reads,age,exact=0,4,true
auction.GetAuctionPriceByItemID=function(caller,id)
    if id==7288 then reads=reads+1 return prices[id] end
    return priceByID(caller,id)
end
auction.GetAuctionAgeByItemID=function(_,id) if id==7288 then return age end return 0 end
auction.IsAuctionDataExactByItemID=function(_,id) if id==7288 then return exact end return true end
assert(not W.Catalog.teachingItem({recipeID=9064,professionID=165,output={itemID=7281}}))
assert(not W.Catalog.teachingItem({recipeID=9064,professionID=171,output={itemID=7280}}))
game.C_TradeSkillUI={
    GetBaseProfessionInfo=function() return {professionID=165,professionName="Leatherworking",skillLevel=250} end,
    GetAllRecipeIDs=function() return {501,9064,503,504,505,506} end,
    GetRecipeInfo=function(id) return {name="Pattern "..id,learned=id==501 or (id==9064 and learned)} end,
    GetRecipeSchematic=function(id)
        if id==503 then return nil end
        local output=({[501]=601,[9064]=7280,[504]=102,[505]=103,[506]=606})[id]
        return {outputItemID=output,quantityMin=2,quantityMax=2,
            reagentSlotSchematics={{quantityRequired=2,reagents={{itemID=6359}}}}}
    end,
    GetRecipeRequirements=function() return {} end
}
prices[7280],prices[606],prices[7288]=100,10,500000
event("TRADE_SKILL_SHOW")
assert(W.Analysis.byID[501] and not W.Analysis.byID[9064] and not W.Analysis.quotes[7280])
status("Unlearned")
u.prof:fire("OnClick")
click(u.menu,"Leatherworking  (5)")
assert(#u.list==1 and u.list[1].id==9064 and u.list[1].profit==142 and reads==0)
assert(u.summary.text:find("5 unlearned") and u.summary.text:find("1 incomplete") and u.summary.text:find("2 excluded"))
assert(u.source.text:find("Recipe cost excluded") and u.lines[1].name.text:find("[U]",1,true))
assert(select(2,u.exclusions()):find("Recipe data unavailable"))
cell:fire("OnEnter")
assert(game.GameTooltip.lastLine:find("Recipe acquisition cost excluded"))
cell:fire("OnClick")
assert(u.details.prof.text:find("Unlearned") and crafts(10).netProfit==1420)
local bar=u.details.recipePrice
assert(bar:IsShown() and bar.itemID==7288 and reads==1 and not W.Analysis.quotes[7288])
assert(bar.label.text:find("4d old") and bar.amount.text==u.money(500000))
bar:fire("OnEnter")
assert(game.GameTooltip.text:find("7288") and game.GameTooltip.lastLine:find("Excluded"))
local roi=u.details.result.roi
local function checkPrice(price,days,isExact,visible)
    prices[7288],age,exact=price,days,isExact
    callback()
    drain()
    assert(bar:IsShown()==visible and #u.list==1 and u.list[1].profit==142)
    assert(u.details.result.netProfit==1420 and u.details.result.roi==roi)
    assert(u.details.result.requiredCapital==480 and not u.list[1].incomplete)
end
checkPrice(nil,0,true,false)
checkPrice(0,0,true,false)
checkPrice(700000,1,false,false)
checkPrice(700000,nil,true,true)
assert(bar.amount.text==u.money(700000) and bar.label.text:find("Age unknown"))
checkPrice(300000,0,true,true)
assert(bar.label.text:find("Today") and bar.amount.text==u.money(300000))
u.budget:SetText("0.0047")
u.budget:ClearFocus()
assert(#u.list==0 and not u.details:IsShown())
u.budget:SetText("0.0048")
u.budget:ClearFocus()
assert(#u.list==1)
u.positive:SetChecked(false)
u.positive:fire("OnClick")
u.incomplete:SetChecked(true)
u.incomplete:fire("OnClick")
assert(#u.list==3 and u.list[2].profit==-29 and u.list[3].incomplete and not u.list[3].profit)
status("All")
assert(#u.list==4 and W.Analysis.byID[501] and W.Analysis.byID[9064] and not W.Analysis.byID[7837])
cmd("7280")
assert(#u.list==1 and u.list[1].recipe.unlearned)
learned=true
event("TRADE_SKILL_LIST_UPDATE")
assert(#u.list==1 and not u.list[1].recipe.unlearned and not u.lines[1].name.text:find("[U]",1,true))
status("Unlearned")
assert(#u.list==0)
status("Learned")
assert(#u.list==1 and u.list[1].id==9064)
cell:fire("OnClick")
assert(bar:IsShown() and bar.amount.text==u.money(300000))
cmd("501")
cell:fire("OnClick")
assert(u.details:IsShown() and not bar:IsShown())
print("PASS: teaching item identity, optional Auctionator prices and unchanged craft economics")
event("TRADE_SKILL_CLOSE")
click(u.main,"Reset")
-- Change back before the first price batch has finished.
u.status:fire("OnClick")
u.menu.buttons[2]:fire("OnClick")
assert(W.Analysis.busy and #u.list==0)
status("Learned")
assert(W.Analysis.stats.status=="Learned" and not W.Analysis.byID[506])
combat=true
event("PLAYER_REGEN_DISABLED")
status("Unlearned")
assert(#u.list==0 and not W.Analysis.busy)
combat=false
event("PLAYER_REGEN_ENABLED")
assert(W.Analysis.stats.status=="Unlearned" and W.Analysis.byID[506])
click(u.main,"Reset")
print("PASS: recipe discovery, status filters, missing data, batch estimates and learning transitions")
cmd("help")
assert(game.WhatsTheProfitInfo:IsShown())
cmd("credits")
cmd("reset")
cmd("")
assert(not u.visible())
local raises=u.main.raises
scanListener:ReceiveEvent("full_incremental_scan_complete")
callback()
drain()
assert(not u.visible() and W.Market.lastFullScan()==1200 and registrations==1)
W.Settings.load()
assert(W.Market.lastFullScan()==1200)
combat=true
game.WhatsTheProfit_Toggle()
assert(not u.visible() and u.main.raises==raises)
combat=false
game.Auctionator=nil
game.WhatsTheProfit_Toggle()
drain()
assert(u.source.text:find("unavailable"))
assert(u.scan.text:find("unavailable"))
print("PASS: full scan timestamps, partial updates, realm and faction separation, footer and Refresh tip")
assert(u.main.raises==raises+1)
print("PASS: window, filters, tool ownership, simulation, refresh, settings and combat")
