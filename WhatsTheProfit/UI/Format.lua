local _, W = ...
local U={offset=0,crafts=1,materialOffset=0}
W.UI=U
U.logo="Interface\\AddOns\\WhatsTheProfit\\Logo.tga"
U.gold="|cffffd36b"
U.gray="|cffaaaaaa"
U.warn="|cffffcc33"
U.dash=U.gray.."—|r"
function U.color(n)
    if not n then return U.gray end
    if n==0 then return "|cffffffff" end
    return n>0 and "|cff62ed87" or "|cffff7373"
end

function U.money(n,signed)
    if not n then return U.dash end
    local amount=math.floor(math.abs(n)+0.5)
    local fn=C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
    local value=fn and fn(amount) or (amount.."c")
    if value=="" then value=amount.."c" end
    local prefix=n<0 and "-" or (signed and n>0 and "+" or "")
    return (signed and U.color(n) or "|cffffffff")..prefix..value.."|r"
end

function U.percent(n,short)
    return n and U.color(n)..string.format(short and "%.1f%%" or "%.2f%%",n).."|r" or U.dash
end

-- A batch fee can leave fractional copper in per-craft and per-unit averages.
function U.average(n,signed)
    if not n or n==math.floor(n) then return U.money(n,signed) end
    local value=string.format("%.2f",math.abs(n)):gsub("0+$",""):gsub("%.$","")
    if value=="0" then value="<0.01" end
    return (signed and U.color(n) or "|cffffffff")..(n<0 and "-" or signed and "+" or "")..value.."c|r"
end

function U.place(obj,parent,x,y,w,h)
    obj:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    obj:SetSize(w,h)
    return obj
end
function U.label(parent,x,y,w,h,text,font,align)
    local f=U.place(parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight"),parent,x,y,w,h)
    f:SetJustifyH(align or "LEFT")
    f:SetWordWrap(false)
    f:SetText(text or "")
    return f
end
function U.fill(parent,x,y,w,h,r,g,b,a)
    local t=U.place(parent:CreateTexture(nil,"BACKGROUND"),parent,x,y,w,h)
    t:SetColorTexture(r,g,b,a)
    return t
end
function U.line(parent,x,y,w) U.fill(parent,x,y,w,1,.76,.32,.34) end
function U.button(parent,x,y,w,h,text,click)
    local b=U.place(CreateFrame("Button",nil,parent,"UIPanelButtonTemplate"),parent,x,y,w,h)
    b:SetText(text)
    b:SetScript("OnClick",click)
    return b
end
function U.arrowTitle(button,title,active,flipped,fallback)
    local atlas="auctionhouse-ui-sortarrow"
    if active and not button.wtpArrow and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        local arrow=button:CreateTexture(nil,"OVERLAY")
        arrow:SetAtlas(atlas)
        arrow:SetSize(12,8)
        arrow:SetPoint("RIGHT",button,"RIGHT",-9,0)
        button.wtpArrow=arrow
    end
    if button.wtpArrow then
        button.wtpArrow:SetShown(active)
        button.wtpArrow:SetRotation(flipped and math.pi or 0)
    elseif active then
        title=title..(fallback or (flipped and " v" or " ^"))
    end
    button:SetText(title)
end
function U.edit(parent,x,y,w,len)
    local b=U.place(CreateFrame("EditBox",nil,parent,"InputBoxTemplate"),parent,x,y,w,24)
    b:SetAutoFocus(false)
    b:SetMaxLetters(len)
    b:SetScript("OnEnterPressed",b.ClearFocus)
    b:SetScript("OnEscapePressed",b.ClearFocus)
    return b
end
function U.check(parent,x,y,w,text,fn)
    local b=U.place(CreateFrame("CheckButton",nil,parent,"UICheckButtonTemplate"),parent,x,y,24,24)
    b:SetHitRectInsets(0,-w,0,0)
    U.label(b,25,0,w,24,text,"GameFontHighlightSmall")
    if fn then b:SetScript("OnClick",function() fn(not not b:GetChecked()) end) end
    return b
end
function U.window(name,w,h,title)
    local frame=CreateFrame("Frame",name,UIParent,"BasicFrameTemplateWithInset")
    frame:SetSize(w,h)
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:SetClampedToScreen(true)
    frame:Hide()
    U.place(frame:CreateTexture(nil,"ARTWORK"),frame,13,2,18,18):SetTexture(U.logo)
    U.label(frame,24,1,w-48,20,title,"GameFontNormal","CENTER")
    table.insert(UISpecialFrames,name)
    return frame
end
function U.icon(parent,x,y,size)
    local t=U.place(parent:CreateTexture(nil,"ARTWORK"),parent,x,y,size,size)
    t:SetTexCoord(.07,.93,.07,.93)
    return t
end
function U.itemName(info,fallback)
    local colors=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[info.quality]
    return (colors and colors.hex or "|cffffffff")..fallback.."|r"
end
function U.setIcon(texture,item)
    texture:SetTexture(item and item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
end
function U.amount(text)
    if text=="" then return nil end
    local gold,fraction=text:match("^(%d+)%.?(%d*)$")
    if not gold or #fraction>4 then return false end
    local copper=tonumber(gold)*10000+tonumber((fraction.."0000"):sub(1,4))
    if not W.Fees.integer(copper,0) then return false end
    return copper
end
