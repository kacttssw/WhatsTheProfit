local _, W = ...

-- Keep gross * basis points + rounding adjustment below 2^53 in Lua 5.1.
local fees = { limit = 900000000000 }
W.Fees = fees
local offsets = { floor = 0, nearest = 5000, ceil = 9999 }

function fees.integer(n, minimum, maximum)
    return type(n) == "number" and n >= minimum and n <= (maximum or fees.limit)
        and n == math.floor(n)
end

local function default(value, fallback)
    if value == nil then return fallback end
    return value
end

-- Simulation settings only. The Forever fee schedule still needs live receipts.
function fees.policy(options)
    local rate = default(options.feeBps, 500)
    local step = default(options.priceStep, 1)
    local rounding = default(options.rounding, "ceil")
    if not fees.integer(rate, 0, 9999) or not fees.integer(step, 1)
        or not offsets[rounding] then return nil end
    return {feeBps=rate, priceStep=step, rounding=rounding}
end

function fees.charge(gross, policy)
    return math.floor((gross * policy.feeBps + offsets[policy.rounding]) / 10000)
end

-- Search legal unit prices using exactly the same fee as the estimate.
function fees.breakEven(cost, units, policy)
    local step = policy.priceStep
    local low, high = 1, math.floor(math.floor(fees.limit / units) / step)
    local function covers(ticks)
        local gross = ticks * step * units
        return gross - fees.charge(gross, policy) >= cost
    end
    if high < low or not covers(high) then return nil end
    while low < high do
        local mid = math.floor((low + high) / 2)
        if covers(mid) then high = mid else low = mid + 1 end
    end
    return low * step
end
