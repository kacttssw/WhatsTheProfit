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
function methods:Show() self.shown=true end
function methods:SetShown(s) if s then self:Show() else self:Hide() end end
function methods:SetText(t) self.text=t end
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
cmd("help")
assert(game.WhatsTheProfitInfo:IsShown())
cmd("credits")
cmd("reset")
cmd("")
assert(not u.visible())
combat=true
game.WhatsTheProfit_Toggle()
assert(not u.visible())
combat=false
game.Auctionator=nil
game.WhatsTheProfit_Toggle()
drain()
assert(u.source.text:find("unavailable"))
print("PASS: window, filters, tool ownership, simulation, refresh, settings and combat")
