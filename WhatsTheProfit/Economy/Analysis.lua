local _, W = ...
local A={rows={},byID={},quotes={},excluded={},revision=0}
W.Analysis=A
local function item(id)
    local fn=C_Item and C_Item.GetItemInfo or GetItemInfo
    if not fn then return {} end
    local ok,name,link,quality,_,_,_,_,_,_,icon,_,_,_,bind=pcall(fn,id)
    if not ok or not name then return {} end
    return {name=name,link=link,quality=quality,icon=icon,bound=bind==1 or bind==4,bind=bind}
end
A.item=item

local function toolID(req,stone)
    if W.Fees.integer(req.itemID,1) then return req.itemID end
    if req.name=="Philosopher's Stone" or req.name==stone.name then return 9149 end
    local lookup=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if lookup and req.name~="?" then
        local ok,id=pcall(lookup,req.name)
        if ok and W.Fees.integer(id,1) then return id end
    end
end

-- Ownership belongs to this analysis pass, never to the saved schematic.
local function requirements(recipe,stone,resolve)
    if #recipe.requirements==0 then return recipe,"" end
    local types=Enum and Enum.RecipeRequirementType or {}
    local names,seen={},{}
    local live={}
    for key,value in pairs(recipe) do live[key]=value end
    live.tools={}
    for _,req in ipairs(recipe.requirements) do
        local name=req.name
        if req.type==(types.Totem or 1) then
            local id=toolID(req,stone)
            local tool=id and resolve(id)
            if tool and not req.itemID and tool.name~=name and name~="Philosopher's Stone" then tool=nil end
            if not tool then
                live.requirementsUnknown=true
                name=name.." (unverified)"
            elseif not seen[id] then
                seen[id]=true
                live.tools[#live.tools+1]=tool
                name=(tool.name or name)..(tool.owned and " (owned)" or
                    (tool.owned==false and " (buy once)" or " (unverified)"))
            else
                name=nil
            end
        elseif req.type~=(types.SpellFocus or 0) and not (types.Area and req.type==types.Area) then
            live.requirementsUnknown=true
        end
        names[#names+1]=name
    end
    return live,table.concat(names,", ")
end

function A.calculate(recipe,quotes,crafts)
    return W.Economy.evaluate(recipe,quotes,{crafts=crafts,feeBps=W.options.feeBps,
        maxAgeDays=W.options.maxAgeDays})
end

-- An analysis pass owns an immutable set of prices and recipe references.
-- Replacing a snapshot is atomic so a partially loaded list is never ranked.
function A.cancel()
    A.revision=A.revision+1
    A.busy=false
end

function A.refresh(done)
    A.cancel()
    local token=A.revision
    local catalog,market=W.Catalog,W.Market
    local connected=market.connect()
    if market.state=="manual" then market.invalidate() end
    local generation,source=market.revision,catalog.byID
    local ids, recipes,quotes,items,issues={},{},{},{},{}
    local rows,byID,excluded={},{},{}
    local function exclude(id,name,reason)
        excluded[#excluded+1]={id=id,name=name or ("Recipe #"..id),reason=reason}
    end
    local waiting=false
    local stats={status=W.filters.status,profession=W.filters.profession,learned=0,unlearned=0,
        missing=0,skipped=0,bound=0,positive=0,quotes=0}
    local wanted,seen={},{}
    local function addItem(id)
        if not wanted[id] then wanted[id]=true ids[#ids+1]=id end
    end
    local function collect(group)
        for id,reason in pairs(group.skipped) do
            exclude(id,group.skippedNames and group.skippedNames[id],reason)
            stats.skipped=stats.skipped+1
        end
        for id,recipe in pairs(group.recipes) do
            if not seen[id] then
                seen[id]=true
                recipes[#recipes+1]=recipe
                addItem(recipe.output.itemID)
                for _,input in ipairs(recipe.reagents) do addItem(input.itemID) end
            end
        end
    end
    for id,book in pairs(catalog.books) do
        if not stats.profession or id==stats.profession then
            if stats.status~="Unlearned" then
                stats.learned=stats.learned+book.count
                collect(book)
            end
            if stats.status~="Learned" then
                if book.unlearned then
                    stats.unlearned=stats.unlearned+book.unlearned.count
                    collect(book.unlearned)
                else
                    stats.needsScan=true
                end
            end
        end
    end
    local stone=item(9149)
    local tools={}
    local function resolve(id)
        if tools[id] then return tools[id] end
        local meta=items[id] or item(id)
        items[id]=meta
        if not meta.name then waiting=true end
        local tool={itemID=id,name=meta.name}
        tools[id]=tool
        local count=C_Item and C_Item.GetItemCount or GetItemCount
        local ok,n=pcall(count,id,true)
        if ok and W.Fees.integer(n,0) then
            if n>0 then
                tool.owned=true
            elseif meta.bind==0 or meta.bind==2 or meta.bind==3 then
                tool.owned=false
                if connected and not quotes[id] and not issues[id] then
                    local valid,missing=market.snapshot({[id]=true})
                    quotes[id],issues[id]=valid[id],missing[id]
                end
            end
        end
        return tool
    end
    local i,j=1,1
    A.busy=true
    local function step()
        if token~=A.revision then return end
        if InCombatLockdown() then A.cancel() return end
        if source~=catalog.byID or generation~=market.revision then
            A.cancel()
            return done("retry")
        end
        if i<=#ids then
            local batch={}
            for k=i,math.min(i+19,#ids) do
                local id=ids[k]
                items[id]=item(id)
                if not items[id].name then waiting=true end
                batch[id]=true
            end
            if connected then
                local valid,missing=market.snapshot(batch)
                for id,q in pairs(valid) do quotes[id]=q stats.quotes=stats.quotes+1 end
                for id,msg in pairs(missing) do issues[id]=msg end
            end
            i=i+20
            return C_Timer.After(0,step)
        end
        for k=j,math.min(j+19,#recipes) do
            local recipe,required=requirements(recipes[k],stone,resolve)
            local product=items[recipe.output.itemID]
            local r=A.calculate(recipe,quotes,1)
            if product.bound or r.status=="notTradable" then
                stats.bound=stats.bound+1
                exclude(recipe.recipeID,recipe.name,product.bind==1 and "pickup" or
                    product.bind==4 and "quest" or "notTradable")
            elseif r.status=="invalid" then
                stats.skipped=stats.skipped+1
                exclude(recipe.recipeID,recipe.name,r.reason)
            else
                local row={id=recipe.recipeID,recipe=recipe,product=product,result=r,
                    name=recipe.name, key=recipe.name:lower(),cost=r.materialCost,
                    profit=r.netProfit,roi=r.roi,uncertain=r.unknownOwnership,required=required,
                    incomplete=r.netProfit==nil}
                if row.incomplete then stats.missing=stats.missing+1
                elseif row.profit>0 then stats.positive=stats.positive+1 end
                rows[#rows+1]=row
                byID[row.id]=row
            end
        end
        j=j+20
        if j<=#recipes then return C_Timer.After(0,step) end
        table.sort(excluded,function(a,b)
            if a.name==b.name then return a.id<b.id end
            return a.name<b.name
        end)
        A.excluded=excluded
        A.rows,A.byID,A.quotes,A.items,A.issues,A.stats=rows,byID,quotes,items,issues,stats
        A.busy=false
        done()
        if waiting then
            -- Catch successful cache loads that arrived before the first snapshot.
            C_Timer.After(.6,function()
                if token~=A.revision then return end
                for id,meta in pairs(items) do
                    if not meta.name and item(id).name then W.UI.schedule() return end
                end
            end)
        end
    end
    step()
end

function A.filter(f)
    local query=f.search:lower():match("^%s*(.-)%s*$")
    local id=tonumber(query:match("item:(%d+)") or query)
    local list={}
    for _,row in ipairs(A.rows) do
        local matches=query=="" or row.id==id or row.recipe.output.itemID==id
            or row.key:find(query,1,true) or (row.product.name or ""):lower():find(query,1,true)
        if matches
            and (not f.budget or (not row.uncertain and W.Economy.withinBudget(row.result,f.budget)))
            and ((row.incomplete and f.incomplete) or
                (not row.incomplete and (not f.positive or row.profit>0))) then
            list[#list+1]=row
        end
    end
    local sort=f.sort=="name" and "key" or f.sort
    table.sort(list,function(a,b)
        if a.incomplete~=b.incomplete then return b.incomplete end
        local x,y=a[sort],b[sort]
        if x~=y then
            if x==nil or y==nil then return y==nil end
            if f.descending then return x>y end
            return x<y
        end
        if a.roi~=b.roi then return (a.roi or -math.huge)>(b.roi or -math.huge) end
        if a.key~=b.key then return a.key<b.key end
        return a.id<b.id
    end)
    return list
end
