-- Synthetic CPU comparison only. Excludes client APIs, frames and live scans.
local W = {}
for _, file in ipairs({"Fees", "Economy"}) do
    assert(loadfile("WhatsTheProfit/Economy/" .. file .. ".lua"))("WhatsTheProfit", W)
end
local recipe = {output={itemID=9187,minQuantity=1}, reagents={
    {itemID=8838,quantity=1}, {itemID=3821,quantity=1}, {itemID=8925,quantity=1}
}}
local quotes = {}
for id, price in pairs({[8838]=1018,[3821]=435,[8925]=643,[9187]=2044}) do
    quotes[id] = {unitPrice=price, ageDays=0}
end
local function run(n)
    local results = {}
    local start = os.clock()
    for i=1,n do results[i]=W.Economy.evaluate(recipe,quotes) end
    local after = os.clock()
    local count = 0
    for i=1,n do
        if W.Economy.withinBudget(results[i],500000) then count=count+1 end
    end
    assert(count == n)
    return after-start, os.clock()-after
end
for _, n in ipairs({58,791}) do
    run(n)
    local eval, filter = 0, 0
    for i=1,50 do
        local a,b=run(n)
        eval,filter=eval+a,filter+b
    end
    print(string.format("%d estimates: %.3f ms, budget filter: %.3f ms (50-run means)",
        n,eval*20,filter*20))
end
