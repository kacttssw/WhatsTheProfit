local E = ...
local checkCount, groups = 0, 0
local function eq(actual, expected)
    checkCount = checkCount + 1
    if actual ~= expected then
        error("expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
    end
end
local function test(name, fn)
    local ok, err = pcall(fn)
    if not ok then error(name .. ": " .. err) end
    groups = groups + 1
end
local function prices(values)
    local quotes = {}
    for id, p in pairs(values) do quotes[id] = {unitPrice=p, ageDays=0} end
    return quotes
end
local function elixir()
    return {
        output={itemID=9187, minQuantity=1},
        reagents={{itemID=8838,quantity=1,owned=true},{itemID=3821,quantity=1},
            {itemID=8925,quantity=1,vendorPrice=1}}
    }, prices({[8838]=3500,[3821]=4000,[8925]=500,[9187]=12000})
end

test("AH Only elixir", function()
    local recipe, q = elixir()
    local r = E.evaluate(recipe, q)
    eq(r.status, "estimated")
    eq(r.reagents[3].total, 500)
    eq(r.materialCost, 8000)
    eq(r.grossRevenue, 12000)
    eq(r.auctionFee, 600)
    eq(r.netRevenue, 11400)
    eq(r.netProfit, 3400)
    eq(r.roi, 42.5)
    eq(math.floor(r.margin*100+0.5), 2833)
    eq(r.breakEven, 8422)
    eq(E.evaluate(recipe,q,{rounding="floor"}).breakEven,8421)
    eq(E.evaluate(recipe,q,{priceStep=100}).breakEven,8500)
    eq(E.evaluate(recipe,q,{feeBps=0}).netProfit,4000)
end)

test("observed transmute estimates and unresolved reusable tool", function()
    local function verify(output, first, second, q, cost, fee, profit, minimum, roi)
        local recipe = {output={itemID=output,minQuantity=1},
            reagents={{itemID=first,quantity=1},{itemID=second,quantity=1}},
            tools={{itemID=9149}}}
        local r = E.evaluate(recipe,q)
        eq(r.materialCost,cost)
        eq(r.auctionFee,fee)
        eq(r.netProfit,profit)
        eq(r.breakEven,minimum)
        eq(math.floor(r.roi*100+0.5),roi)
        eq(E.withinBudget(r,500000),false)
        recipe.tools[1].owned=true
        r=E.evaluate(recipe,q)
        eq(E.withinBudget(r,500000),true)
        eq(E.withinBudget(r,10000),false)
        eq(r.projectProfit,profit)
    end
    verify(12360,12359,12363,prices({[12359]=2644,[12363]=99000,[12360]=180000}),
        101644,9000,69356,106994,6823)
    verify(251290,251291,248819,prices({[251291]=4067,[248819]=179296,[251290]=239999}),
        183363,12000,44636,193014,2434)
end)

test("observed elixir quotes and conservative fee", function()
    local recipe = elixir()
    local q = prices({[8838]=1018,[3821]=435,[8925]=643,[9187]=2044})
    local r = E.evaluate(recipe,q,{priceStep=100})
    eq(r.materialCost,2096)
    eq(r.auctionFee,103)
    eq(r.netProfit,-155)
    eq(r.offStep,true)
    eq(E.evaluate(recipe,q,{rounding="nearest"}).netProfit,-154)
    eq(E.evaluate(recipe,q).breakEven,2207)
end)

test("Fire Oil and hypothetical variable output", function()
    local recipe = {output={itemID=6371,minQuantity=2,maxQuantity=2},
        reagents={{itemID=6359,quantity=2},{itemID=3371,quantity=1}}}
    local q = prices({[6359]=30,[3371]=10,[6371]=50})
    local r = E.evaluate(recipe,q,{crafts=3})
    eq(r.outputQuantity,6)
    eq(r.reagents[1].quantity,6)
    eq(r.reagents[1].total,180)
    eq(r.materialCost,210)
    eq(r.grossRevenue,300)
    eq(r.netProfit,75)
    eq(r.profitPerCraft,25)
    eq(r.profitPerUnit,12.5)
    eq(r.variableYield,false)
    recipe.output.maxQuantity=4
    r = E.evaluate(recipe,q)
    eq(r.variableYield,true)
    eq(r.outputQuantity,2)
    eq(recipe.reagents[1].quantity,2)
end)

test("tool purchase once and single craft budget", function()
    local recipe={output={itemID=15409,minQuantity=1},reagents={{itemID=8150,quantity=1}},
        tools={{itemID=15846,owned=false}}}
    local q=prices({[15846]=150000,[8150]=5000,[15409]=50000})
    local r=E.evaluate(recipe,q,{crafts=4,budget=155000})
    eq(r.netProfit,170000)
    eq(r.toolInvestment,150000)
    eq(r.requiredCapital,170000)
    eq(r.projectProfit,20000)
    eq(r.affordable,false)
    eq(r.singleCraftCapital,155000)
    eq(E.withinBudget(r,155000),true)
    eq(E.withinBudget(r,154999),false)
    eq(E.withinBudget(r,0),false)
    eq(E.withinBudget(r,""),true)
    eq(E.withinBudget(r,nil),true)
    eq(E.withinBudget(r,-1),false)
    eq(E.evaluate(recipe,q).projectProfit,-107500)
    q[15846]=nil
    eq(E.withinBudget(E.evaluate(recipe,q),500000),false)
    eq(E.evaluate(recipe,q).projectProfit,nil)
    recipe.tools[1].owned=nil
    eq(E.evaluate(recipe,q).unknownOwnership,true)
    eq(E.withinBudget(E.evaluate(recipe,q),500000),false)
    recipe.tools[1].owned=true
    r=E.evaluate(recipe,q,{budget=5000})
    eq(r.requiredCapital,5000)
    eq(r.projectProfit,42500)
    eq(r.affordable,true)
    eq(r.roi,850)
    q=prices({[15846]=39999,[8150]=377,[15409]=163998})
    eq(E.evaluate(recipe,q).projectProfit,155421)
    recipe.tools[1].owned=false
    eq(E.evaluate(recipe,q).projectProfit,115422)
end)

test("unresolved requirements preserve profit but prevent a budget match", function()
    local recipe,q=elixir()
    recipe.requirementsUnknown=true
    local r=E.evaluate(recipe,q,{crafts=3,budget=999999})
    eq(r.netProfit,10200)
    eq(r.unknownOwnership,true)
    eq(r.requiredCapital,nil)
    eq(r.singleCraftCapital,nil)
    eq(r.projectProfit,nil)
    eq(r.affordable,false)
    eq(E.withinBudget(r,999999),false)
    eq(E.withinBudget(r,nil),true)
end)

test("missing price is never zero", function()
    local recipe,q=elixir()
    q[8925]=nil
    local r=E.evaluate(recipe,q,{budget=500000})
    eq(r.status,"incomplete")
    eq(r.missing[1],8925)
    eq(r.materialCost,nil)
    eq(r.netProfit,nil)
    eq(r.breakEven,nil)
    eq(r.affordable,false)
    eq(E.withinBudget(r,500000),false)
    q[8925]={unitPrice=500}
    q[9187]=nil
    r=E.evaluate(recipe,q,{budget=8000})
    eq(r.netProfit,nil)
    eq(r.status,"incomplete")
    eq(r.affordable,true)
    eq(r.breakEven,8422)
    eq(r.unknownAge[8925],true)
    eq(r.tradabilityUnknown,true)
    q[8838].ageDays=4
    eq(E.evaluate(recipe,q,{maxAgeDays=3}).stale[8838],true)
    eq(E.evaluate(recipe,q,{maxAgeDays=4}).stale[8838],nil)
end)

test("bound product and empty input list", function()
    local recipe,q=elixir()
    recipe.output.tradable=false
    eq(E.evaluate(recipe,q).status,"notTradable")
    recipe.output.tradable=true
    recipe.reagents={}
    local r=E.evaluate(recipe,q,{budget=0})
    eq(r.roi,nil)
    eq(r.affordable,true)
    eq(r.breakEven,1)
end)

test("bad inputs and numerical limits", function()
    local recipe,q=elixir()
    for _,opt in ipairs({{crafts=0},{crafts=1.1},{crafts=math.huge},{budget=-1},
        {feeBps=10000},{feeBps=-1},{rounding="other"},{priceStep=0},{maxAgeDays=-1},
        {crafts=900000000000},{feeBps=0/0},{budget=false}}) do
        eq(E.evaluate(recipe,q,opt).status,"invalid")
    end
    for _,p in ipairs({0,-1,3.5,math.huge,0/0,"100"}) do
        q[8838].unitPrice=p
        eq(E.evaluate(recipe,q).status,"invalid")
    end
    recipe,q=elixir()
    recipe.reagents[2]=nil
    eq(E.evaluate(recipe,q).status,"invalid")
    recipe.reagents={{itemID=1,quantity=1}}
    q[1]={unitPrice=900000000000}
    eq(E.evaluate(recipe,q,{feeBps=0}).breakEven,900000000000)
    eq(E.evaluate(recipe,q).reason,"overflow")
    recipe.output.minQuantity=0
    eq(E.evaluate(recipe,q).status,"invalid")
end)

test("batch fee is rounded once", function()
    local recipe,q=elixir()
    q[9187].unitPrice=21
    eq(E.evaluate(recipe,q,{crafts=2}).auctionFee,3)
    eq(E.evaluate(recipe,q).auctionFee,2)
end)

test("minimal break-even vs independent rounding", function()
    local recipe={output={itemID=2},reagents={{itemID=1,quantity=1}}}
    local q=prices({[1]=1,[2]=100})
    for _,mode in ipairs({"floor","nearest","ceil"}) do
        for _,bps in ipairs({0,500,1500,9999}) do
            for _,step in ipairs({1,7,100}) do
                for _,units in ipairs({1,2,5}) do
                    recipe.output.minQuantity=units
                    for _,cost in ipairs({1,19,20,21,499,8000}) do
                        q[1].unitPrice=cost
                        local r=E.evaluate(recipe,q,{feeBps=bps,rounding=mode,priceStep=step})
                        local function net(price)
                            local gross=price*units
                            local fee=gross*bps/10000
                            if mode=="nearest" then fee=math.floor(fee+0.5) else fee=math[mode](fee) end
                            return gross-fee
                        end
                        eq(r.breakEven%step,0)
                        eq(net(r.breakEven)>=cost,true)
                        eq(net(r.breakEven-step)<cost,true)
                    end
                end
            end
        end
    end
end)
print(string.format("PASS: %d economy groups, %d assertions",groups,checkCount))
