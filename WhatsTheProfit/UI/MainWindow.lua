local _,W=...
local U,A=W.UI,W.Analysis
local refreshToken,searchToken=0,0
local function budgetText(c)
    if not c then return "" end
    return string.format("%.4f",c/10000):gsub("0+$",""):gsub("%.$","")
end
local function position()
    local main=U.main
    main:ClearAllPoints()
    main:SetScale(math.min(1,UIParent:GetWidth()/920,UIParent:GetHeight()/500))
    if W.options.rememberPosition and type(W.options.x)=="number" and type(W.options.y)=="number" then
        main:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",W.options.x,W.options.y)
    else main:SetPoint("CENTER",UIParent,"CENTER") end
    U.anchorDetails()
end
U.reposition=position
function U.savePosition()
    if U.visible() and W.options.rememberPosition then W.options.x,W.options.y=U.main:GetLeft(),U.main:GetTop() end
end
function U.resetPosition()
    W.options.x,W.options.y=nil,nil
    if U.main then position() end
end
local function updateMenuTitles()
    local book=W.Catalog.books[W.filters.profession]
    local function title(button,text)
        local open=U.menu:IsShown() and U.menu.owner==button
        U.arrowTitle(button,text,true,open,open and " ^" or " v")
    end
    title(U.prof,book and book.name or "All professions")
    title(U.status,W.filters.status)
end
local function updateControls()
    local f=W.filters
    updateMenuTitles()
    U.positive:SetChecked(f.positive)
    U.incomplete:SetChecked(f.incomplete)
    if not U.search:HasFocus() then U.search:SetText(f.search) end
    if not U.budget:HasFocus() then U.budget:SetText((budgetText(f.budget))) end
    U.hint:SetShown(U.search:GetText()=="" and not U.search:HasFocus())
end
function U.apply(reset)
    W.Settings.persist()
    updateControls()
    local s=A.stats
    if not s or s.status~=W.filters.status or s.profession~=W.filters.profession then
        -- Never display a previous scope under the new menu selection.
        U.list,U.offset,U.selected={},0,nil
        U.drawRows()
        U.drawDetails()
        U.reset:Hide()
        U.empty:SetText("")
        U.source:SetText("")
        if InCombatLockdown() then U.summary:SetText("Waiting for combat to end...")
        else U.refresh() end
        return
    end
    local previous=U.list and U.list[U.offset+1]
    U.list=A.filter(W.filters)
    local selected=false
    if reset then U.offset=0 end
    for i,row in ipairs(U.list) do
        if row.id==U.selected then selected=true end
        if not reset and previous and row.id==previous.id then U.offset=i-1 end
    end
    if not selected then U.selected=nil end
    U.drawRows()
    U.drawDetails()
    local counts=s.status=="Learned" and s.learned.." learned" or
        (s.status=="Unlearned" and s.unlearned.." unlearned" or s.learned.." learned / "..s.unlearned.." unlearned")
    U.summary:SetText(string.format("%d shown  •  %s  •  %d incomplete  •  %d excluded (?)",
        #U.list,counts,s.missing,#A.excluded))
    local market=W.Market.state
    local note=s.needsScan and "Open professions to update" or (s.status~="Learned" and "Recipe cost excluded" or "")
    U.source:SetText(string.format("Auctionator: %s   •   AH Only   •   %s%% AH fee   %s",market or "?",tostring(W.options.feeBps/100),note))
    local msg
    if market=="unavailable" or market=="incompatible" then
        msg="Auctionator "..market.."\n\nEnable a compatible Auctionator build and reload."
    elseif not next(W.Catalog.books) then msg="Discover your recipes\n\nOpen each profession and wait for the catalog to update."
    elseif s.needsScan then msg="Open each profession again to discover unlearned recipes."
    elseif #A.rows==0 and #A.excluded>0 then msg="No usable recipes.\n\nHover over the summary below for exclusion reasons."
    elseif s.quotes==0 and #A.rows>0 then msg="No auction prices recorded.\n\nUpdate Auctionator and refresh estimates."
    elseif #U.list==0 then msg="No matching recipes.\n\nTry different filters or a higher budget." end
    U.empty:SetText(#U.list==0 and (msg or "") or "")
    U.reset:SetShown(#U.list==0 and next(W.Catalog.books)~=nil)
end
function U.visible() return U.main and U.main:IsShown() end
local function scanStatus()
    local stamp,reason=W.Market.lastFullScan()
    local value=stamp and date("%Y-%m-%d %H:%M",stamp) or reason
    return "Last full scan: "..value,reason
end
local function scanTip()
    local status,reason=scanStatus()
    local detail
    if reason=="unavailable" then
        detail="Full scan tracking is unavailable. Check Auctionator."
    elseif reason=="unknown" then
        detail="WTP has not recorded a completed scan for this realm and faction yet."
    else
        detail="Last completion recorded by WTP for this realm and faction, in local time."
    end
    return "Auctionator  ·  "..status,detail.."\n\n"..U.gold..
        "Before each profit analysis, run a Full Scan in Auctionator at the Auction House.|r\n"..
        "Wait for it to finish. Refresh only reloads stored prices. Individual quotes may still be old or missing."
end
function U.refresh()
    if not U.visible() or InCombatLockdown() then return end
    refreshToken=refreshToken+1
    local token=refreshToken
    U.summary:SetText("Updating auction prices...")
    A.refresh(function(state)
        if token~=refreshToken or not U.visible() then return end
        if state=="retry" then return U.schedule() end
        local function draw()
            if token~=refreshToken or not U.visible() then return end
            if U.listArea:IsMouseOver() and IsMouseButtonDown and IsMouseButtonDown("LeftButton") then
                return C_Timer.After(.15,draw)
            end
            U.apply(false)
        end
        draw()
    end)
    local status,reason=scanStatus()
    U.scan:SetText((reason and U.warn or "|cffffffff")..status.."|r   •   "..U.gold.."Scan before each profit analysis.|r")
end
function U.schedule()
    if not U.visible() then return end
    refreshToken=refreshToken+1
    local token=refreshToken
    C_Timer.After(.25,function() if token==refreshToken then U.refresh() end end)
end
local function showMenu(owner,options,selectOption)
    local menu=U.menu
    if menu:IsShown() then
        menu:Hide()
        if menu.owner==owner then return end
    end
    menu.owner,menu.selectOption=owner,selectOption
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT",owner,"BOTTOMLEFT",0,-1)
    menu:SetHeight(10+#options*24)
    for i,option in ipairs(options) do
        if not menu.buttons[i] then
            menu.buttons[i]=U.button(menu,5,5+(i-1)*24,190,24,"",function(self)
                menu.selectOption(self.value)
                menu:Hide()
                U.apply(true)
            end)
        end
        local b=menu.buttons[i]
        b.value=option.id
        b:SetText(option.name)
        b:Show()
    end
    for i=#options+1,#menu.buttons do menu.buttons[i]:Hide() end
    menu:Show()
end
local function professionMenu()
    local books={}
    for _,book in pairs(W.Catalog.books) do
        local count=W.filters.status=="Unlearned" and 0 or book.count
        if W.filters.status~="Learned" then
            count=book.unlearned and count+book.unlearned.count or "?"
        end
        books[#books+1]={id=book.id,name=book.name.."  ("..count..")"}
    end
    table.sort(books,function(a,b) return a.name<b.name end)
    table.insert(books,1,{name="All professions"})
    showMenu(U.prof,books,function(id) W.filters.profession=id end)
end
local function statusMenu()
    local options={}
    for _,status in ipairs({"Learned","Unlearned","All"}) do
        options[#options+1]={id=status,name=status}
    end
    showMenu(U.status,options,function(status) W.filters.status=status end)
end
local function create()
    local main=U.window("WhatsTheProfitWindow",600,500,"WhatsTheProfit")
    U.main=main
    U.list={}
    -- Let the client raise the whole window when a child control is clicked.
    main:SetToplevel(true)
    main:SetMovable(true)
    main:RegisterForDrag("LeftButton")
    main:SetScript("OnDragStart",main.StartMoving)
    main:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        U.anchorDetails()
        U.savePosition()
    end)
    U.icon(main,13,2,18):SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
    U.search=U.edit(main,24,32,184,255)
    U.hint=U.label(main,26,32,180,24,U.gray.."Search recipes...|r")
    U.search:SetScript("OnEditFocusGained",function() U.hint:Hide() end)
    U.search:SetScript("OnEditFocusLost",function(self) U.hint:SetShown(self:GetText()=="") end)
    U.search:SetScript("OnTextChanged",function(self,user)
        if not user then return end
        W.filters.search=self:GetText()
        searchToken=searchToken+1
        local token=searchToken
        C_Timer.After(.12,function() if token==searchToken and U.visible() then U.apply(true) end end)
    end)
    local function drop()
        local kind,id=GetCursorInfo()
        if kind=="item" and id then
            ClearCursor()
            U.search:ClearFocus()
            W.filters.search=tostring(id)
            U.apply(true)
        end
    end
    U.search:SetScript("OnReceiveDrag",drop)
    U.search:HookScript("OnMouseDown",drop)
    main:SetScript("OnReceiveDrag",drop)
    U.prof=U.button(main,216,32,152,24,"All professions",professionMenu)
    U.status=U.button(main,373,32,112,24,"Learned",statusMenu)
    U.tip(U.status,"Recipe status","[U] marks unlearned recipes. Profit and budget exclude the cost of learning a recipe.")
    U.menu=U.place(CreateFrame("Frame",nil,main),main,216,57,200,40)
    U.menu.buttons={}
    U.menu:SetFrameStrata("FULLSCREEN_DIALOG")
    U.menu:EnableMouse(true)
    U.menu:Hide()
    U.menu:SetScript("OnShow",updateMenuTitles)
    U.menu:SetScript("OnHide",updateMenuTitles)
    local bg=U.menu:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.03,.025,.02,.99)
    local refresh=U.button(main,501,442,80,23,"Refresh",function()
        W.Market.invalidate()
        U.refresh()
    end)
    U.tip(refresh,scanTip)
    U.button(main,490,32,65,24,"Settings",function() U.settings() end)
    U.button(main,557,32,25,24,"?",function() U.info(false) end)
    U.label(main,18,63,48,24,"Budget","GameFontNormalSmall")
    U.budget=U.edit(main,74,63,90,13)
    U.label(main,166,63,12,24,"g","GameFontNormal")
    U.tip(U.budget,function(self)
        local amount=U.amount(self:GetText():gsub(",","."))
        local value=amount and U.money(amount) or (amount==false and "Invalid amount" or "No limit")
        return "Investment budget  ·  "..value,"Enter gold for one craft, up to four decimal places. Leave blank for no limit. A limit excludes unverified tool requirements."
    end)
    U.budget:HookScript("OnEditFocusLost",function(self)
        local amount=U.amount(self:GetText():gsub(",","."))
        if amount~=false then W.filters.budget=amount
        else print("WTP: Enter gold with up to four decimal places.") end
        U.apply(true)
    end)
    U.budget:SetScript("OnEscapePressed",function(self)
        self:SetText((budgetText(W.filters.budget)))
        self:ClearFocus()
    end)
    local wallet=U.button(main,181,63,28,23,"",function()
        if GetMoney then
            local balance=GetMoney()
            if U.budget:HasFocus() then
                U.budget:SetText((budgetText(balance)))
                U.budget:ClearFocus()
            else
                W.filters.budget=balance
                U.apply(true)
            end
        end
    end)
    U.icon(wallet,6,4,15):SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
    U.tip(wallet,"Use available gold","Copy this character's current balance into the budget.")
    U.positive=U.check(main,218,63,103,"Profitable only",function(v) W.filters.positive=v U.apply(true) end)
    U.incomplete=U.check(main,354,63,114,"Show incomplete",function(v) W.filters.incomplete=v U.apply(true) end)
    local function resetFilters()
        U.search:ClearFocus()
        U.budget:ClearFocus()
        U.menu:Hide()
        W.Settings.resetFilters()
        U.apply(true)
    end
    U.button(main,510,63,72,23,"Reset",resetFilters)
    U.createList(main)
    U.empty=U.label(main,60,202,480,105,"","GameFontNormal","CENTER")
    U.empty:SetWordWrap(true)
    U.reset=U.button(main,235,312,130,24,"Reset filters",resetFilters)
    U.reset:Hide()
    U.line(main,18,439,564)
    U.scan=U.label(main,20,441,475,16,"","GameFontHighlightSmall")
    U.tip(U.place(CreateFrame("Frame",nil,main),main,20,441,475,16),scanTip)
    U.summary=U.label(main,20,457,475,16,"","GameFontHighlightSmall")
    U.summaryArea=U.place(CreateFrame("Frame",nil,main),main,20,457,475,16)
    U.tip(U.summaryArea,U.exclusions)
    U.source=U.label(main,20,473,475,16,"","GameFontNormalSmall")
    U.button(main,501,466,80,23,"Credits",function() U.info(true) end)
    main:SetScript("OnHide",function()
        U.menu:Hide()
        if U.details then U.details:Hide() end
        U.selected=nil
        A.cancel()
        refreshToken=refreshToken+1
    end)
    position()
end
function U.open(query)
    if InCombatLockdown() or not W.options then return end
    if not U.main then create() end
    if query then
        U.search:ClearFocus()
        W.filters.search=query
        U.offset=0
    end
    U.main:Show()
    U.main:Raise()
    updateControls()
    U.refresh()
end
