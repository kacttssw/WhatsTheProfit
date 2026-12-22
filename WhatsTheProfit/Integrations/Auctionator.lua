local addon, W = ...
local market = {revision=0, updates=0}
W.Market = market
local cache, api, subscribed = {}, nil, nil

function market.invalidate()
    cache = {}
    market.revision = market.revision + 1
end

-- Register once per API instance. No database reads from the event callback.
function market.connect()
    local root = type(Auctionator) == "table" and Auctionator
    local v1 = root and type(root.API) == "table" and root.API.v1
    if type(v1) ~= "table" or type(v1.GetAuctionPriceByItemID) ~= "function" then
        if api then market.invalidate() end
        api = nil
        market.state = root and "incompatible" or "unavailable"
        return false
    end
    if api ~= v1 then api = v1 market.invalidate() end
    if subscribed ~= api and type(api.RegisterForDBUpdate) == "function" then
        local ok, registered = pcall(api.RegisterForDBUpdate, addon, function()
            if api ~= v1 then return end
            market.updates = market.updates + 1
            market.invalidate()
            if market.onUpdate then market.onUpdate() end
        end)
        if ok and registered ~= false then subscribed = api end
    end
    market.state = subscribed == api and "connected" or "manual"
    return true
end

local function call(fn, key)
    if type(fn) ~= "function" then return nil, "unsupported" end
    local ok, value = pcall(fn, addon, key)
    if not ok then return nil, "error" end
    if value == nil then return nil, "missing" end
    return value
end

-- A link and its base ID may have different quotes. Never mix their ages.
function market.quote(id, link)
    if not api then return nil, market.state or "unavailable" end
    if not W.Fees.integer(id, 1) then return nil, "invalid" end
    if link and (type(link) ~= "string" or tonumber(link:match("item:(%d+)")) ~= id) then
        return nil, "invalidLink"
    end
    local key = link or id
    local entry = cache[key]
    if entry and time() - entry.readAt < 300 then return entry end
    local suffix = link and "ByItemLink" or "ByItemID"
    local price, reason = call(api["GetAuctionPrice" .. suffix], key)
    if reason then return nil, reason end
    if not W.Fees.integer(price, 1) then return nil, "invalid" end
    local age = call(api["GetAuctionAge" .. suffix], key)
    local exact = call(api["IsAuctionDataExact" .. suffix], key)
    if not W.Fees.integer(age, 0) then age = nil end
    if type(exact) ~= "boolean" then exact = nil end
    entry = {unitPrice=price, ageDays=age, exact=exact, source="Auctionator", readAt=time()}
    cache[key] = entry
    return entry
end

-- Memoize failures for one analysis only. Retry on the next user request.
function market.snapshot(ids)
    local quotes, issues = {}, {}
    for id in pairs(ids) do
        local q, reason = market.quote(id)
        if q and q.exact ~= false then quotes[id] = q
        else issues[id] = reason or "inexact" end
    end
    return quotes, issues
end
