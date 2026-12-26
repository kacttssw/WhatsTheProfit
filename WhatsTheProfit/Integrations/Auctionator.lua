local addon, W = ...
local market = {revision=0, updates=0}
W.Market = market
local cache, api, subscribed = {}, nil, nil
local scanBus

local function marketKey()
    local realm = GetRealmID and GetRealmID() or GetRealmName and GetRealmName()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    if realm and realm ~= "" and faction and faction ~= "" then
        return table.concat({GetCurrentRegion and GetCurrentRegion() or "?", realm, faction}, "/")
    end
end

function market.lastFullScan()
    if not api or not scanBus then return nil, "unavailable" end
    local key = marketKey()
    if not key then return nil, "unavailable" end
    local scans = W.options.fullScans
    local stamp = type(scans) == "table" and scans[key]
    if W.Fees.integer(stamp, 1, time()) then return stamp end
    return nil, "unknown"
end

-- Auctionator 360's public DB callback also fires for individual searches.
-- Its saved scan times mark attempts. Only these optional internal events
-- identify successful Full Scan completions (replicate and summary modes).
local function watchFullScans(root)
    local bus = root.EventBus
    if bus == scanBus then return end
    scanBus = nil
    if type(bus) ~= "table" or type(bus.Register) ~= "function" then return end
    local names, accepted = {}, {}
    for _, name in ipairs({"FullScan", "IncrementalScan"}) do
        local module = root[name]
        local events = type(module) == "table" and module.Events
        local complete = type(events) == "table" and events.ScanComplete
        if type(complete) == "string" and not accepted[complete] then
            names[#names+1] = complete
            accepted[complete] = true
        end
    end
    if #names == 0 then return end
    local listener = {}
    function listener:ReceiveEvent(event)
        if Auctionator ~= root or not api or scanBus ~= bus or not accepted[event] then return end
        local key = marketKey()
        if not key then return end
        if type(W.options.fullScans) ~= "table" then W.options.fullScans = {} end
        W.options.fullScans[key] = time()
        -- Completion can arrive independently of a DB update. The UI
        -- coalesces both notifications before reading any prices.
        market.invalidate()
        if market.onUpdate then market.onUpdate() end
    end
    local ok, registered = pcall(bus.Register, bus, listener, names)
    if ok and registered ~= false then scanBus = bus end
end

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
    watchFullScans(root)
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
