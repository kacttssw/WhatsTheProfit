local _, W = ...
local catalog = {}
W.Catalog = catalog
local integer = W.Fees.integer
local savedBooks

-- The spell, output and item that teaches the spell have separate IDs.
function catalog.teachingItem(recipe)
    local entry = W.recipeItems and W.recipeItems[recipe.recipeID]
    if entry and entry[1] == recipe.professionID and entry[2] == recipe.output.itemID then
        return entry[3]
    end
end

local function array(t)
    if type(t) ~= "table" then return false end
    local n = 0
    for k, v in pairs(t) do
        if not integer(k, 1) or type(v) ~= "table" then return false end
        n = n + 1
    end
    return n == #t
end

function catalog.normalize(id, name, schema, requirements)
    if type(schema) ~= "table" then return nil, "pending" end
    if not integer(schema.outputItemID, 1) then return nil, "noOutput" end
    local low, high = schema.quantityMin, schema.quantityMax
    if not integer(low, 1) or not integer(high, low) then return nil, "yield" end
    local slots = schema.reagentSlotSchematics
    if not array(slots) then return nil, "pending" end
    local reagents = {}
    for _, slot in ipairs(slots) do
        if slot.required ~= false then
            if not array(slot.reagents) or #slot.reagents == 0 then return nil, "pending" end
            if #slot.reagents ~= 1 then return nil, "alternatives" end
            local material = slot.reagents[1].itemID
            if not integer(material, 1) or not integer(slot.quantityRequired, 1) then
                return nil, "pending"
            end
            reagents[#reagents+1] = {itemID=material, quantity=slot.quantityRequired}
        end
    end
    if #reagents == 0 then return nil, "noInputs" end
    local r = {recipeID=id, name=name or tostring(id), reagents=reagents,
        output={itemID=schema.outputItemID,minQuantity=low,maxQuantity=high},
        requirements={}, requirementsUnknown=not array(requirements)}
    if not r.requirementsUnknown then
        for _, req in ipairs(requirements) do
            r.requirements[#r.requirements+1] = {
                name=type(req.name)=="string" and req.name~="" and req.name or "?",
                type=req.type, itemID=integer(req.itemID,1) and req.itemID or nil
            }
        end
    end
    return r
end

local function rebuild()
    local byID, byItem = {}, {}
    for professionID, book in pairs(catalog.books) do
        for id, recipe in pairs(book.recipes) do
            recipe.professionID = professionID
            byID[id] = recipe
            local function index(itemID)
                byItem[itemID] = byItem[itemID] or {}
                byItem[itemID][id] = true
            end
            index(recipe.output.itemID)
            for _, input in ipairs(recipe.reagents) do index(input.itemID) end
        end
    end
    catalog.byID, catalog.byItem = byID, byItem
end

function catalog.load(settings, build, locale)
    local db = settings.catalog
    if type(db) ~= "table" or db.schema ~= 1 or db.build ~= build or db.locale ~= locale
        or type(db.books) ~= "table" then
        db = {schema=1, build=build, locale=locale, books={}}
        settings.catalog = db
    end
    savedBooks = db.books
    catalog.books = {}
    for id, book in pairs(savedBooks) do
        if not book.inactive then catalog.books[id] = book end
    end
    rebuild()
end

-- Preserve the last scan on disk, but never present an abandoned profession
-- as active. A fresh complete scan may replace it even at a lower rank.
function catalog.retire(missing)
    local changed = false
    for id, old in pairs(missing) do
        if catalog.books[id] == old then
            old.inactive = true
            catalog.books[id] = nil
            changed = true
        end
    end
    if changed then rebuild() end
    return changed
end

-- Compare plain catalog data, including changes that leave counts unchanged.
local function same(a,b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for k,v in pairs(a) do
        if not same(v,b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

-- Only replace a profession after a complete pass. A filtered list or
-- transient false learned flag must not erase known recipes.
function catalog.commit(book)
    local old = catalog.books[book.id]
    if old then
        if old.unlearned and book.total < old.total then
            return false, "partial profession list"
        end
        for id in pairs(old.learned) do
            if not book.learned[id] then return false, "previously learned recipes missing" end
        end
        for id in pairs(old.recipes) do
            if not book.recipes[id] then return false, "previous recipe data unavailable" end
        end
        for _,recipe in pairs(book.recipes) do recipe.professionID = book.id end
        local timestamp = book.scannedAt
        book.scannedAt = old.scannedAt
        local unchanged = same(old,book)
        book.scannedAt = timestamp
        if unchanged then
            old.scannedAt = timestamp
            return true
        end
    end
    savedBooks[book.id] = book
    catalog.books[book.id] = book
    rebuild()
    return true
end
