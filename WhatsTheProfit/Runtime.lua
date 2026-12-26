local _, W = ...
local frame = CreateFrame("Frame")
local reader, market = W.Professions, W.Market
local open = false
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, arg, success)
    if event == "PLAYER_LOGIN" then
        if type(WhatsTheProfitCharacterSettings) ~= "table" then WhatsTheProfitCharacterSettings = {} end
        local _, build = GetBuildInfo()
        W.Catalog.load(WhatsTheProfitCharacterSettings, build, GetLocale())
        W.Settings.load()
        market.connect()
        W.UI.updateMinimap()
        if not W.preview then market.onUpdate=W.UI.schedule end
        reader.onRetire=function()
            if W.filters.profession and not W.Catalog.books[W.filters.profession] then
                W.filters.profession=nil
                W.Settings.persist()
            end
            W.Analysis.cancel()
            W.Analysis.stats=nil
            if W.UI.main then
                W.UI.menu:Hide()
                W.UI.apply(true)
            end
        end
        reader.checkOwnership()
        reader.onProgress=function(name,n,total)
            if W.UI.visible() then W.UI.summary:SetText("Reading "..name.." recipes... "..n.." / "..total) end
        end
        reader.onFinish=reader.onFinish or function(book,message)
            if W.UI.visible() then
                if book then W.UI.schedule()
                elseif message then W.UI.summary:SetText(message) end
            end
        end
        for _, name in ipairs({"TRADE_SKILL_SHOW","TRADE_SKILL_LIST_UPDATE",
            "TRADE_SKILL_DATA_SOURCE_CHANGED","TRADE_SKILL_CLOSE","SKILL_LINES_CHANGED",
            "PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","AUCTION_HOUSE_SHOW"}) do
            frame:RegisterEvent(name)
        end
        for _,name in ipairs({"GET_ITEM_INFO_RECEIVED","BAG_UPDATE_DELAYED","PLAYERBANKSLOTS_CHANGED",
            "BANKFRAME_OPENED","BANKFRAME_CLOSED","UI_SCALE_CHANGED"}) do
            pcall(frame.RegisterEvent,frame,name)
        end
    elseif event=="GET_ITEM_INFO_RECEIVED" then
        local items=W.Analysis.items
        if success~=false and items and items[arg] and not items[arg].name then W.UI.schedule() end
    elseif event=="BAG_UPDATE_DELAYED" or event=="PLAYERBANKSLOTS_CHANGED"
        or event=="BANKFRAME_OPENED" or event=="BANKFRAME_CLOSED" then
        W.UI.schedule()
    elseif event=="AUCTION_HOUSE_SHOW" then
        W.UI.updateAuctionButton()
    elseif event=="UI_SCALE_CHANGED" then
        W.UI.updateAuctionButton()
        W.UI.updateMinimap()
        if W.UI.visible() then W.UI.reposition() end
    elseif event == "TRADE_SKILL_CLOSE" then
        open = false
        reader.cancel()
        W.UI.schedule()
    elseif event == "PLAYER_REGEN_DISABLED" then
        reader.cancel()
        W.Analysis.cancel()
    else
        if event == "TRADE_SKILL_SHOW" then open = true end
        if event=="SKILL_LINES_CHANGED" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
            reader.checkOwnership()
        end
        if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then W.UI.updateMinimap() end
        if event=="PLAYER_REGEN_ENABLED" then
            W.UI.updateAuctionButton()
            W.UI.schedule()
        end
        if open and not InCombatLockdown() then reader.request(false) end
    end
end)
