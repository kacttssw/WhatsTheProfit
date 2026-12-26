local _,W=...
local U=W.UI
local reasons={
    pickup="Binds when picked up",quest="Quest item",notTradable="Cannot be traded",
    noOutput="No output item",yield="Unknown yield",alternatives="Alternative reagents",
    noInputs="No required materials",pending="Recipe data unavailable",
    invalidInput="Invalid input",invalidRecipe="Invalid recipe",invalidReagent="Invalid reagent",
    invalidQuote="Invalid price",invalidTool="Invalid tool",overflow="Amount too large",
    invalidPolicy="Invalid fee policy",invalidOptions="Invalid settings"
}
function U.exclusions()
    local entries=W.Analysis.excluded
    local stats=W.Analysis.stats
    if not stats or stats.status~=W.filters.status or stats.profession~=W.filters.profession then return end
    local groups,headings={},{}
    for _,entry in ipairs(entries) do
        local reason=reasons[entry.reason] or "Unsupported recipe"
        if not groups[reason] then
            groups[reason]={}
            headings[#headings+1]=reason
        end
        local names=groups[reason]
        names[#names+1]=entry.name
    end
    table.sort(headings)
    local sections={}
    for _,reason in ipairs(headings) do
        local names=groups[reason]
        -- A profession may have hundreds of unavailable schematics.
        local shown=math.min(8,#names)
        local more=shown<#names and ("\n  +"..(#names-shown).." more") or ""
        sections[#sections+1]=U.gold..reason.." ("..#names..")|r\n  "..table.concat(names,"\n  ",1,shown)..more
    end
    if #entries==0 then sections[1]="No excluded recipes." end
    return "Excluded recipes ("..#entries..")",table.concat(sections,"\n\n")
end
function U.tip(frame,title,body)
    frame:EnableMouse(true)
    frame:SetScript("OnEnter",function(self)
        local heading,lines=title,body
        if type(title)=="function" then heading,lines=title(self) end
        if not heading then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(heading,1,.82,.35)
        if lines then GameTooltip:AddLine(lines,1,1,1,true) end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
function U.itemTip(frame,resolve,click)
    frame:SetScript("OnEnter",function(self)
        local id,info=resolve()
        if not id then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        local ok=false
        if info and info.link then ok=pcall(GameTooltip.SetHyperlink,GameTooltip,info.link)
        elseif GameTooltip.SetItemByID then ok=pcall(GameTooltip.SetItemByID,GameTooltip,id) end
        if not ok then GameTooltip:SetText("Item "..id) end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave",function() GameTooltip:Hide() end)
    frame:SetScript("OnClick",function()
        local _,item=resolve()
        if item and item.link and IsShiftKeyDown() and ChatEdit_InsertLink then
            if ChatEdit_InsertLink(item.link) then return end
        end
        if click then click() end
    end)
end
function U.notice(row,r)
    local flags={}
    if #r.missing>0 then flags[#flags+1]="Missing price" end
    if row.uncertain then flags[#flags+1]="Check requirements" end
    if r.toolInvestment and r.toolInvestment>0 then flags[#flags+1]="Tool purchase" end
    if W.options.warnings then
        if next(r.stale) then flags[#flags+1]="Old prices" end
        if next(r.unknownAge) then flags[#flags+1]="Age unknown" end
        if r.variableYield then flags[#flags+1]="Minimum yield" end
    end
    return table.concat(flags," · ")
end
function U.explain(row,column,result)
    if not row then return end
    local r=result or row.result
    local learning=row.recipe.unlearned and "\nUnlearned. Recipe acquisition cost excluded." or ""
    if column=="cost" then
        local lines={}
        for _,v in ipairs(r.reagents) do
            lines[#lines+1]=(W.Analysis.items[v.itemID].name or v.itemID).." x"..v.quantity.."   "..U.money(v.total)
        end
        return "Material cost",table.concat(lines,"\n").."\nAll inputs valued at auction prices."..learning
    elseif column=="profit" then
        return "Estimated operating profit","Gross  "..U.money(r.grossRevenue).."\nFee  "..U.money(r.auctionFee)..
            "\nMaterials  "..U.money(r.materialCost).."\nProfit  "..U.money(r.netProfit,true).."\nAssumes a successful sale."..learning
    elseif column=="roi" then
        return "Return on investment","Operating profit divided by material cost.\nExcludes tool purchases.\n"..U.percent(r.roi)..learning
    end
    local lines={W.Catalog.books[row.recipe.professionID].name.." · Recipe "..row.id..learning,
        "Sale per unit  "..U.money(r.saleUnitPrice),"Output x"..r.outputQuantity}
    if row.required~="" then lines[#lines+1]="Requires "..row.required end
    for _,tool in ipairs(r.tools) do
        if tool.owned==false then
            lines[#lines+1]="Buy once  "..(W.Analysis.items[tool.itemID].name or tool.itemID).."  "..U.money(tool.cost)
        end
    end
    if #r.tools>0 or row.uncertain then
        lines[#lines+1]="Required capital ("..r.crafts..(r.crafts==1 and " craft" or " crafts")..")  "..U.money(r.requiredCapital)
        lines[#lines+1]="Tool purchases are excluded from operating profit."
    end
    for _,id in ipairs(r.missing or {}) do
        lines[#lines+1]=U.warn.."Missing quote: "..(W.Analysis.items[id].name or id).."|r"
    end
    for id in pairs(r.stale) do
        lines[#lines+1]=U.warn..(W.Analysis.items[id].name or id).." · "..W.Analysis.quotes[id].ageDays.." days old|r"
    end
    local sale=W.Analysis.quotes[row.recipe.output.itemID]
    if sale then lines[#lines+1]="Sale quote age in days: "..(sale.ageDays or "?") end
    lines[#lines+1]=U.notice(row,r)
    lines[#lines+1]="Supply, variants and readiness unverified."
    return row.name,table.concat(lines,"\n")
end
