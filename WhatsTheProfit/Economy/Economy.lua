local _, W = ...
local fees = W.Fees
local integer, limit = fees.integer, fees.limit
local economy = {}
W.Economy = economy

local function invalid(reason)
    return {status="invalid", reason=reason}
end

-- Reject sparse input so ipairs cannot silently drop a required cost.
local function array(rows)
    if type(rows) ~= "table" then return false end
    local count = 0
    for index, row in pairs(rows) do
        if not integer(index, 1) or type(row) ~= "table" then return false end
        count = count + 1
    end
    return count == #rows
end

local function quote(result, quotes, id, maxAge)
    local q = quotes[id]
    if q == nil or (type(q) == "table" and q.unitPrice == nil) then
        result.missing[#result.missing+1] = id
        return nil
    end
    if type(q) ~= "table" or not integer(q.unitPrice, 1)
        or (q.ageDays ~= nil and not integer(q.ageDays, 0)) then
        return nil, "invalidQuote"
    end
    if q.ageDays == nil then
        result.unknownAge[id] = true
    elseif maxAge and q.ageDays > maxAge then
        result.stale[id] = true
    end
    return q.unitPrice
end

-- The same operation can model a learned recipe or a validated item use.
function economy.evaluate(recipe, quotes, options)
    if options == nil then options = {} end
    if type(recipe) ~= "table" or type(quotes) ~= "table" or type(options) ~= "table" then
        return invalid("invalidInput")
    end
    local policy = fees.policy(options)
    if not policy then return invalid("invalidPolicy") end
    local crafts = options.crafts
    if crafts == nil then crafts = 1 end
    local budget, age = options.budget, options.maxAgeDays
    if budget == "" then budget = nil end
    if not integer(crafts, 1) or (budget ~= nil and not integer(budget, 0))
        or (age ~= nil and not integer(age, 0)) then return invalid("invalidOptions") end

    local out, tools = recipe.output, recipe.tools
    if tools == nil then tools = {} end
    if type(out) ~= "table" or not integer(out.itemID, 1) or not integer(out.minQuantity, 1)
        or (out.maxQuantity ~= nil and not integer(out.maxQuantity, out.minQuantity))
        or not array(recipe.reagents) or not array(tools) then return invalid("invalidRecipe") end
    if out.tradable ~= nil and type(out.tradable) ~= "boolean" then return invalid("invalidRecipe") end
    if out.tradable == false then return {status="notTradable"} end
    local units = crafts * out.minQuantity
    if units > limit then return invalid("overflow") end
    local result = {
        status="estimated", policy=policy, crafts=crafts, outputQuantity=units,
        tradabilityUnknown=out.tradable == nil,
        variableYield=out.maxQuantity ~= nil and out.maxQuantity > out.minQuantity,
        reagents={}, tools={}, missing={}, stale={}, unknownAge={}
    }
    local materials, investment = 0, 0
    if recipe.requirementsUnknown then
        investment = nil
        result.unknownOwnership = true
    end
    local seen = {}
    for i, row in ipairs(recipe.reagents) do
        local id = row.itemID
        if not integer(id, 1) or not integer(row.quantity, 1) then return invalid("invalidReagent") end
        local quantity = row.quantity * crafts
        if quantity > limit then return invalid("overflow") end
        local price, err = quote(result, quotes, id, age)
        if err then return invalid(err) end
        local subtotal = price and quantity * price
        result.reagents[i] = {itemID=id, quantity=quantity, unitPrice=price, total=subtotal}
        if materials and subtotal then
            materials = materials + subtotal
            if materials > limit then return invalid("overflow") end
        else
            materials = nil
        end
    end
    for i, tool in ipairs(tools) do
        local id = tool.itemID
        if not integer(id, 1) or seen[id] or (tool.owned ~= nil and type(tool.owned) ~= "boolean") then
            return invalid("invalidTool")
        end
        seen[id] = true
        local cost, err
        if tool.owned == true then
            cost = 0
        elseif tool.owned == false then
            cost, err = quote(result, quotes, id, age)
            if err then return invalid(err) end
        else
            result.unknownOwnership = true
        end
        result.tools[i] = {itemID=id, owned=tool.owned, cost=cost}
        if investment and cost then
            investment = investment + cost
            if investment > limit then return invalid("overflow") end
        else
            investment = nil
        end
    end
    result.materialCost, result.toolInvestment = materials, investment
    if materials and investment then
        result.requiredCapital = materials + investment
        if result.requiredCapital > limit then return invalid("overflow") end
        result.singleCraftCapital = materials / crafts + investment
    end
    if budget then result.affordable = result.requiredCapital ~= nil and result.requiredCapital <= budget end
    if materials then
        result.breakEven = fees.breakEven(materials, units, policy)
        if not result.breakEven then return invalid("overflow") end
    end
    local price, err = quote(result, quotes, out.itemID, age)
    if err then return invalid(err) end
    if not price or not result.requiredCapital then result.status = "incomplete" end
    if not price then return result end
    result.saleUnitPrice = price
    result.offStep = price % policy.priceStep ~= 0
    local gross = price * units
    if gross > limit then return invalid("overflow") end
    result.grossRevenue = gross
    result.auctionFee = fees.charge(gross, policy)
    result.netRevenue = gross - result.auctionFee
    if not materials then return result end
    local profit = result.netRevenue - materials
    result.netProfit = profit
    result.profitPerCraft = profit / crafts
    result.profitPerUnit = profit / units
    result.margin = profit / gross * 100
    if materials > 0 then result.roi = profit / materials * 100 end
    if investment then result.projectProfit = profit - investment end
    return result
end

-- Reuse the estimate when a player changes the filter or a detail batch.
function economy.withinBudget(result, budget)
    if budget == nil or budget == "" then return true end
    return integer(budget, 0) and type(result) == "table" and result.singleCraftCapital ~= nil
        and result.singleCraftCapital <= budget
end
