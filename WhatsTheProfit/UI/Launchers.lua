local _,W=...
local U=W.UI

local function position(button)
    local angle=W.options.minimapAngle
    button:ClearAllPoints()
    button:SetPoint("CENTER",Minimap,"CENTER",
        math.cos(angle)*(Minimap:GetWidth()/2+5),
        math.sin(angle)*(Minimap:GetHeight()/2+5))
end

local function stopDrag(button)
    button:SetScript("OnUpdate",nil)
end

local function drag(button)
    if InCombatLockdown() then return stopDrag(button) end
    local cx,cy=Minimap:GetCenter()
    if not cx then return end
    local x,y=GetCursorPosition()
    local scale=Minimap:GetEffectiveScale()
    W.options.minimapAngle=math.atan2(y/scale-cy,x/scale-cx)
    position(button)
end

local function configure(button,minimap)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button:SetScript("OnClick",function(_,key)
        GameTooltip:Hide()
        if InCombatLockdown() then return end
        if key=="RightButton" then U.settings()
        elseif U.visible() then U.main:Hide()
        else U.open() end
    end)
    button:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText("WhatsTheProfit",1,.82,.35)
        GameTooltip:AddLine(U.scanStatus(),1,1,1)
        GameTooltip:AddLine("Run a Full Scan before each profit analysis.")
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Left-click to toggle.",1,1,1)
        GameTooltip:AddLine("Right-click for settings.",1,1,1)
        if minimap then GameTooltip:AddLine("Drag to reposition.",1,1,1) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
end

local function create()
    local button=CreateFrame("Button","WhatsTheProfitMinimapButton",Minimap)
    button:SetSize(31,31)
    button:SetFrameStrata("MEDIUM")
    configure(button,true)
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture(136477)
    local icon=button:CreateTexture(nil,"ARTWORK")
    icon:SetSize(18,18)
    icon:SetPoint("CENTER")
    icon:SetTexture(U.logo)
    local border=button:CreateTexture(nil,"OVERLAY")
    border:SetSize(53,53)
    border:SetPoint("TOPLEFT")
    border:SetTexture(136430)
    button:SetScript("OnDragStart",function(self)
        if InCombatLockdown() then return end
        GameTooltip:Hide()
        self:SetScript("OnUpdate",drag)
    end)
    button:SetScript("OnDragStop",stopDrag)
    button:SetScript("OnHide",stopDrag)
    return button
end

-- The auction UI loads on demand. Keep the shortcut outside its tab strip.
local function attachAuctionButton()
    if InCombatLockdown() then return end
    local host=AuctionHouseFrame
    if not host or not host:IsShown() then host=AuctionFrame end
    if not host or not host:IsShown() then return end
    local button=U.auctionButton
    if not button then
        button=CreateFrame("Button","WhatsTheProfitAuctionButton",host,"UIPanelButtonTemplate")
        button:SetSize(160,24)
        button:SetText("|T"..U.logo..":16:16|t WhatsTheProfit")
        configure(button,false)
        U.auctionButton=button
    elseif button:GetParent()~=host then
        button:SetParent(host)
    end
    button:ClearAllPoints()
    local scale=UIParent:GetEffectiveScale()/host:GetEffectiveScale()
    local top,right=host:GetTop(),host:GetRight()
    if top and top+28<=UIParent:GetHeight()*scale then
        button:SetPoint("BOTTOMRIGHT",host,"TOPRIGHT",-36,3)
    elseif right and right+164<=UIParent:GetWidth()*scale then
        button:SetPoint("TOPLEFT",host,"TOPRIGHT",3,0)
    else
        button:SetPoint("TOPRIGHT",host,"BOTTOMRIGHT",0,-36)
    end
    button:Show()
end

function U.updateAuctionButton()
    C_Timer.After(0,attachAuctionButton)
end

function U.updateMinimap()
    if not Minimap or InCombatLockdown() then return end
    if not U.minimap then U.minimap=create() end
    position(U.minimap)
    U.minimap:SetShown(W.options.showMinimap)
end
