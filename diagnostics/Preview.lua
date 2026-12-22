-- Test-only bridge. Never include chat diagnostics in a player release.
local _, W = ...
local catalog, reader, market = W.Catalog, W.Professions, W.Market
local function money(c)
    if c == nil then return "?" end
    local n = math.abs(c)
    return string.format("%s%dg%02ds%02dc",c<0 and "-" or "",math.floor(n/10000),math.floor(n/100)%100,n%100)
end

local function describe(book)
    W.log(book.name,book.skill,"IDs",book.total,"learned",book.count,"normalized",book.usable,
        "skipped",book.count-book.usable)
    local reasons = {}
    for _, reason in pairs(book.skipped) do reasons[reason]=(reasons[reason] or 0)+1 end
    for reason, n in pairs(reasons) do W.log(reason,n) end
end
local announced = {}
reader.onFinish = function(book, message, manual)
    if book then
        local current = catalog.books[book.id]
        if manual or announced[book.id] ~= current then describe(current) end
        announced[book.id] = current
    elseif manual or message:find("unchanged") then W.log(message) end
end

local function warnings(recipe, r)
    local flags = {}
    if next(r.unknownAge) then flags[#flags+1]="age?" end
    if next(r.stale) then flags[#flags+1]="old" end
    if r.variableYield then flags[#flags+1]="min yield" end
    if recipe.requirementsUnknown or #recipe.requirements>0 then flags[#flags+1]="requirements" end
    return table.concat(flags,", ")
end

local function details(recipe, quotes, issues)
    W.log(recipe.name,"#",recipe.recipeID,"output",recipe.output.itemID,"min",recipe.output.minQuantity)
    local function item(id,qty)
        local q=quotes[id]
        W.log(id,"x",qty,q and money(q.unitPrice) or issues[id] or "missing",
            "days",q and q.ageDays or "?")
    end
    for _, row in ipairs(recipe.reagents) do item(row.itemID,row.quantity) end
    W.log("Sale quote")
    item(recipe.output.itemID,recipe.output.minQuantity)
    for _, req in ipairs(recipe.requirements) do W.log("Requires",req.name) end
    local r=W.Economy.evaluate(recipe,quotes,{maxAgeDays=2})
    W.log(r.status,"cost",money(r.materialCost),"fee",money(r.auctionFee),"break-even",money(r.breakEven))
    if r.status=="estimated" then
        W.log("Operating profit",money(r.netProfit),"ROI",string.format("%.2f%%",r.roi),warnings(recipe,r))
    end
end

local function rank(quotes,issues,gold)
    local rows, missing, invalid, over, uncertain, positive = {},0,0,0,0,0
    for _, recipe in pairs(catalog.byID) do
        local r=W.Economy.evaluate(recipe,quotes,{maxAgeDays=2})
        if r.status=="incomplete" then missing=missing+1
        elseif r.status~="estimated" then invalid=invalid+1
        elseif gold and (recipe.requirementsUnknown or #recipe.requirements>0) then uncertain=uncertain+1
        elseif gold and not W.Economy.withinBudget(r,gold*10000) then over=over+1
        else
            if r.netProfit>0 then positive=positive+1 end
            rows[#rows+1]={recipe=recipe,result=r}
        end
    end
    table.sort(rows,function(a,b)
        if a.result.netProfit==b.result.netProfit then return a.recipe.recipeID<b.recipe.recipeID end
        return a.result.netProfit>b.result.netProfit
    end)
    W.log("Priced",#rows,"positive",positive,"missing quotes",missing,"invalid",invalid,
        "over budget",over,"requirements unchecked",uncertain)
    if next(issues) then
        local counts={}
        for _,reason in pairs(issues) do counts[reason]=(counts[reason] or 0)+1 end
        for reason,n in pairs(counts) do W.log("Item quotes",reason,n) end
    end
    for i=1,math.min(#rows,5) do
        local recipe,r=rows[i].recipe,rows[i].result
        W.log(i,recipe.name,"#",recipe.recipeID,"cost",money(r.materialCost),"profit",money(r.netProfit),
            string.format("ROI %.1f%%",r.roi),warnings(recipe,r))
    end
end

local run=0
local function analyze(id,gold)
    if reader.busy then return W.log("Catalog scan in progress. Retry after the summary.") end
    if not market.connect() then return W.log("Auctionator",market.state,"- enable a compatible version.") end
    if not next(catalog.byID) then return W.log("Open a profession and wait for its summary.") end
    local recipe=id and catalog.byID[id]
    if id and not recipe then return W.log("No normalized learned recipe for",id) end
    if market.state=="manual" then market.invalidate() end
    run=run+1
    local token,revision,books=run,market.revision,catalog.byID
    local ids, wanted={},{}
    local function add(item)
        if not wanted[item] then ids[#ids+1]=item wanted[item]=true end
    end
    if recipe then
        add(recipe.output.itemID)
        for _, row in ipairs(recipe.reagents) do add(row.itemID) end
    else
        for item in pairs(catalog.byItem) do add(item) end
    end
    local quotes,issues,index={},{},1
    local function step()
        if token~=run or InCombatLockdown() then return end
        if revision~=market.revision or books~=catalog.byID then
            return W.log("Catalog or prices changed. Retry.")
        end
        local batch={}
        for i=index,math.min(index+19,#ids) do batch[ids[i]]=true end
        local valid,errors=market.snapshot(batch)
        for k,v in pairs(valid) do quotes[k]=v end
        for k,v in pairs(errors) do issues[k]=v end
        index=index+20
        if index<=#ids then return C_Timer.After(0,function()
            if not pcall(step) then W.log("Analysis failed. Retry after loading.") end
        end) end
        W.log("AH Only estimate, 5% fee rounded up. Tools, tradability, variants and supply unverified.")
        if recipe then details(recipe,quotes,issues) else rank(quotes,issues,gold) end
    end
    step()
end

function W.preview(cmd,id)
    if cmd=="scan" then reader.request(true)
    elseif cmd=="catalog" then
        market.connect()
        W.log("Auctionator",market.state,"updates",market.updates,"scanning",reader.busy)
        for _,book in pairs(catalog.books) do describe(book) end
        if reader.lastMessage then W.log(reader.lastMessage) end
    elseif cmd=="refresh" then market.invalidate() W.log("Local quotes cleared. No AH scan requested.")
    elseif cmd=="top" then analyze(nil,id)
    elseif cmd=="detail" then
        if id then analyze(id) else W.log("Use /wtp detail recipeID") end
    else return false end
    return true
end
