local _,W=...
local U,A=W.UI,W.Analysis
local panel,fields,slots
local function quantity(n)
    U.crafts=math.min(9999,math.max(1,math.floor(n)))
    U.drawDetails()
end
local function change(sign)
    return function() quantity(U.crafts+sign*(IsShiftKeyDown() and 10 or 1)) end
end
local function pair(key,y,title)
    local b=U.place(CreateFrame("Frame",nil,panel),panel,16,y,288,18)
    U.label(b,0,0,143,18,title,"GameFontHighlightSmall")
    fields[key]=U.label(b,141,0,147,18,"","GameFontHighlight","RIGHT")
    return b
end
local function material(i)
    local b=U.place(CreateFrame("Button",nil,panel.materials),panel.materials,0,(i-1)*20,272,20)
    b.icon=U.icon(b,0,1,18)
    b.name=U.label(b,21,0,111,20,"","GameFontHighlightSmall")
    b.qty=U.label(b,131,0,41,20,"","GameFontHighlightSmall","RIGHT")
    b.cost=U.label(b,172,0,100,20,"","GameFontHighlightSmall","RIGHT")
    U.itemTip(b,function()
        if b.row then return b.row.itemID,A.items[b.row.itemID] end
    end)
    b:HookScript("OnEnter",function()
        if b.row then
            local q=A.quotes[b.row.itemID]
            GameTooltip:AddLine("Unit price  "..U.money(b.row.unitPrice),1,.82,.35)
            GameTooltip:AddLine(q and ("Age in days: "..(q.ageDays or "?")) or "No usable auction price",1,1,1)
            GameTooltip:Show()
        end
    end)
    return b
end
local function renderMaterials()
    local r=panel.result
    local limit=math.max(0,#r.reagents-#slots)
    U.materialOffset=math.min(limit,math.max(0,U.materialOffset))
    U.syncSlider(panel.scroll,limit,U.materialOffset)
    for i,b in ipairs(slots) do
        local row=r.reagents[i+U.materialOffset]
        b.row=row
        b:SetShown(row~=nil)
        if row then
            local item=A.items[row.itemID]
            U.setIcon(b.icon,item)
            b.name:SetText(U.itemName(item,item.name or ("Item "..row.itemID)))
            b.qty:SetText("x"..row.quantity)
            b.cost:SetText(U.money(row.total))
        end
    end
end

function U.anchorDetails()
    if not panel or not panel:IsShown() then return end
    local root=U.main
    local x=root:GetLeft() or 0
    local width=UIParent:GetWidth()/root:GetScale()
    panel:ClearAllPoints()
    if x+920<=width then panel:SetPoint("TOPLEFT",root,"TOPRIGHT",0,0)
    elseif x>=320 then panel:SetPoint("TOPRIGHT",root,"TOPLEFT",0,0)
    else
        -- Move the compact window only as far as needed to keep the pair visible.
        local left=x<(width-600)/2 and width-920 or 320
        local top=root:GetTop()
        root:ClearAllPoints()
        root:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left,top)
        if left==320 then panel:SetPoint("TOPRIGHT",root,"TOPLEFT")
        else panel:SetPoint("TOPLEFT",root,"TOPRIGHT") end
    end
end

-- This reference price stays outside the analysis snapshot and batch math.
local function showRecipePrice(recipe)
    local bar=panel.recipePrice
    bar:Hide()
    local id=W.Catalog.teachingItem(recipe)
    if not id or InCombatLockdown() then return end
    local quote=W.Market.quote(id)
    if not quote or quote.exact==false or A.item(id).bound then return end
    bar.itemID=id
    local days=quote.ageDays
    local age=not days and "Age unknown" or (days==0 and "Today" or days.."d old")
    if not days or days>W.options.maxAgeDays then age=U.warn..age.."|r" end
    bar.label:SetText("Recipe price  ·  "..age)
    bar.amount:SetText(U.money(quote.unitPrice))
    bar:Show()
end

local function create()
    panel=CreateFrame("Frame",nil,U.main,"BasicFrameTemplateWithInset")
    panel:SetSize(320,500)
    panel:EnableMouse(true)
    U.details=panel
    fields,slots={},{}
    U.label(panel,12,1,265,20,"Recipe details","GameFontNormal","CENTER")
    panel:SetScript("OnHide",function()
        U.selected=nil
        if U.main:IsShown() then U.drawRows() end
    end)
    panel.output=U.place(CreateFrame("Button",nil,panel),panel,16,25,288,34)
    panel.icon=U.icon(panel.output,0,1,32)
    panel.title=U.label(panel.output,40,0,248,18,"","GameFontNormal")
    panel.prof=U.label(panel.output,40,18,248,16,"","GameFontHighlightSmall")
    U.itemTip(panel.output,function() return panel.row.recipe.output.itemID,panel.row.product end)
    local bar=U.place(CreateFrame("Frame",nil,panel),panel,16,59,288,18)
    panel.recipePrice=bar
    bar.label=U.label(bar,0,0,161,18,"","GameFontNormalSmall")
    bar.amount=U.label(bar,162,0,126,18,"","GameFontHighlightSmall","RIGHT")
    U.tip(bar,function()
        local name=A.item(bar.itemID).name or "Recipe item"
        return name.."  #"..bar.itemID,"Auctionator price for the item that teaches this recipe.\nFor reference only. Excluded from all calculations and filters."
    end)
    U.label(panel,16,78,52,23,"Crafts")
    U.button(panel,71,78,24,23,"-",change(-1))
    panel.count=U.edit(panel,103,78,44,4)
    panel.count:SetNumeric(true)
    panel.count:SetScript("OnEnterPressed",function(self)
        local n=tonumber(self:GetText()) or U.crafts
        self:ClearFocus()
        quantity(n)
    end)
    panel.count:SetScript("OnEditFocusLost",function(self) self:SetText(tostring(U.crafts)) end)
    U.button(panel,150,78,24,23,"+",change(1))
    panel.units=U.label(panel,175,78,129,23,"","GameFontNormal","RIGHT")
    U.line(panel,16,108,288)
    U.label(panel,16,111,170,18,"Materials","GameFontNormal")
    U.label(panel,173,111,131,18,"Total cost","GameFontNormalSmall","RIGHT")
    panel.materials=U.place(CreateFrame("Frame",nil,panel),panel,16,132,288,60)
    for i=1,3 do slots[i]=material(i) end
    panel.materials:EnableMouseWheel(true)
    panel.materials:SetScript("OnMouseWheel",function(_,delta)
        U.materialOffset=U.materialOffset-delta
        renderMaterials()
    end)
    panel.scroll=U.slider(panel.materials,275,0,60,function(n) U.materialOffset=n renderMaterials() end)
    pair("materialCost",193,"Material cost")
    U.tip(pair("unitCost",211,"Cost per unit"),"Average material cost","Material cost divided by total output. Decimal values are in copper.")
    panel.requires=U.label(panel,16,229,288,18,"","GameFontHighlightSmall")
    local requirements=U.place(CreateFrame("Frame",nil,panel),panel,16,229,288,18)
    U.tip(requirements,function() return U.explain(panel.row,nil,panel.result) end)
    U.line(panel,16,248,288)
    pair("saleUnitPrice",250,"Unit sale price")
    pair("grossRevenue",268,"Gross revenue")
    U.tip(pair("auctionFee",286,"Estimated AH fee"),"Estimated AH fee",
        "Rounded up once on the whole batch. Separate sales may round differently. Deposits are excluded.")
    pair("netRevenue",304,"Net revenue")
    U.fill(panel,12,324,296,42,.16,.13,.06,.85)
    panel.heading=U.label(panel,16,325,288,16,"","GameFontNormalSmall","CENTER")
    panel.profit=U.label(panel,16,341,288,24,"","GameFontNormalLarge","CENTER")
    local average="Batch profit after fees divided by the number of %s. Decimal values are in copper."
    U.tip(pair("profitPerCraft",367,"Profit per craft"),"Average profit",average:format("crafts"))
    U.tip(pair("profitPerUnit",385,"Profit per unit"),"Average profit",average:format("units produced"))
    local ratios=U.place(CreateFrame("Frame",nil,panel),panel,16,404,288,18)
    U.label(ratios,0,0,33,18,"ROI","GameFontHighlightSmall")
    fields.roi=U.label(ratios,33,0,95,18,"","GameFontHighlight","RIGHT")
    U.label(ratios,144,0,74,18,"Profit margin","GameFontHighlightSmall")
    fields.margin=U.label(ratios,218,0,70,18,"","GameFontHighlight","RIGHT")
    U.tip(ratios,"ROI and profit margin","ROI divides operating profit by material cost. Margin divides it by gross revenue. Both exclude tool purchases.")
    U.tip(pair("breakEven",425,"Break-even per unit"),"Break-even","Minimum unit sale price covering materials after fees. Excludes lost deposits and tool purchases.")
    panel.note=U.label(panel,16,446,288,40,"","GameFontHighlightSmall")
    panel.note:SetWordWrap(true)
    U.tip(U.place(CreateFrame("Frame",nil,panel),panel,16,446,288,40),function()
        return U.explain(panel.row,nil,panel.result)
    end)
end

function U.drawDetails()
    local row=U.selected and A.byID[U.selected]
    if not row then if panel then panel:Hide() end return end
    if not panel then create() end
    panel.row=row
    local book=W.Catalog.books[row.recipe.professionID]
    local r=A.calculate(row.recipe,A.quotes,U.crafts)
    local overflow=r.status=="invalid"
    if overflow then U.crafts=1 r=row.result end
    panel.result=r
    U.setIcon(panel.icon,row.product)
    panel.title:SetText(U.itemName(row.product,row.product.name or row.name))
    local profession=row.recipe.unlearned and U.gold.."Unlearned|r · "..book.name or
        book.name.." "..book.skill.."/"..(book.maxSkill or "?")
    panel.prof:SetText(profession.."   ·   #"..row.id)
    showRecipePrice(row.recipe)
    if not panel.count:HasFocus() then panel.count:SetText(tostring(U.crafts)) end
    panel.units:SetText("Output  "..r.outputQuantity)
    renderMaterials()
    for key,label in pairs(fields) do
        if key=="roi" or key=="margin" then label:SetText(U.percent(r[key]))
        elseif key=="unitCost" then label:SetText(U.average(r.materialCost and r.materialCost/r.outputQuantity))
        elseif key=="profitPerCraft" or key=="profitPerUnit" then label:SetText(U.average(r[key],true))
        else label:SetText(U.money(r[key])) end
    end
    panel.heading:SetText(U.crafts==1 and "Estimated profit · 1 craft" or
        ("Estimated batch profit · "..U.crafts.." crafts"))
    panel.profit:SetText(U.money(r.netProfit,true))
    if r.toolInvestment and r.toolInvestment>0 then
        panel.requires:SetText("Tools (once) "..U.money(r.toolInvestment).."   Capital "..U.money(r.requiredCapital))
    elseif #r.tools>0 and not r.toolInvestment then
        panel.requires:SetText(U.warn.."Tool cost unknown. Check requirements.|r")
    else
        panel.requires:SetText(row.required~="" and ("Requires: "..row.required) or
            (row.uncertain and "Requirements unknown" or ("Output per craft: "..row.recipe.output.minQuantity)))
    end
    local notice=U.notice(row,r)
    local oldest=0
    local function age(id)
        local quote=A.quotes[id]
        if quote and quote.ageDays then oldest=math.max(oldest,quote.ageDays) end
    end
    age(row.recipe.output.itemID)
    for _,v in ipairs(r.reagents) do age(v.itemID) end
    for _,tool in ipairs(r.tools) do if tool.owned==false then age(tool.itemID) end end
    local ageText=next(r.unknownAge) and "Some price ages unknown" or
        (oldest==0 and "Prices observed today" or ("Oldest price: "..oldest.."d"))
    local line=notice~="" and U.warn..notice.."|r" or ageText
    if overflow then line=U.warn.."Batch too large. Reset to one craft.|r" end
    if U.crafts>1 then line=line.."\nConstant prices assumed." end
    if W.filters.budget and r.requiredCapital and r.requiredCapital>W.filters.budget then
        line=U.warn.."Batch exceeds budget.|r\n"..line
    end
    panel.note:SetText(line)
    panel:Show()
    U.anchorDetails()
end
