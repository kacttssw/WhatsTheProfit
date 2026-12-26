local _, W = ...
local S = {}
W.Settings = S

function S.defaults()
    return {feeBps=500, maxAgeDays=2, rememberFilters=true, rememberPosition=true, warnings=true,
        showMinimap=true, minimapAngle=math.rad(205)}
end

function S.resetFilters()
    W.filters={search="", status="Learned", positive=true, incomplete=false, sort="profit", descending=true}
    S.persist()
end

function S.persist()
    local f=W.filters
    -- Do not persist pasted links, searches or transient UI state.
    local saved
    if W.options.rememberFilters then
        saved={positive=f.positive, incomplete=f.incomplete, profession=f.profession,
            status=f.status, budget=f.budget, sort=f.sort, descending=f.descending}
    end
    WhatsTheProfitCharacterSettings.filters=saved
end

function S.load()
    local db=type(WhatsTheProfitSettings)=="table" and WhatsTheProfitSettings or {}
    WhatsTheProfitSettings=db
    local defaults=S.defaults()
    for k,v in pairs(defaults) do
        if type(db[k])~=type(v) then db[k]=v end
    end
    if not W.Fees.integer(db.feeBps,0,9999) then db.feeBps=500 end
    if not W.Fees.integer(db.maxAgeDays,0,365) then db.maxAgeDays=2 end
    W.options=db
    if not (db.minimapAngle>=-math.pi and db.minimapAngle<=2*math.pi) then
        db.minimapAngle=defaults.minimapAngle
    end
    local saved=WhatsTheProfitCharacterSettings.filters
    S.resetFilters()
    if db.rememberFilters and type(saved)=="table" then
        local f=W.filters
        f.positive=saved.positive~=false
        f.incomplete=saved.incomplete==true
        if saved.status=="Unlearned" or saved.status=="All" then f.status=saved.status end
        if W.Catalog.books[saved.profession] then f.profession=saved.profession end
        if W.Fees.integer(saved.budget,0) then f.budget=saved.budget end
        if ({name=true,cost=true,profit=true,roi=true})[saved.sort] then
            f.sort=saved.sort
            f.descending=saved.descending~=false
        end
        S.persist()
    end
end
