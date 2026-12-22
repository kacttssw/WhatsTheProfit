local _,W=...
local U=W.UI
BINDING_HEADER_WHATSTHEPROFIT="WhatsTheProfit"
BINDING_NAME_WHATSTHEPROFIT_TOGGLE="Toggle WhatsTheProfit"
function WhatsTheProfit_Toggle()
    if U.visible() then U.main:Hide() else U.open() end
end

local alias="/wtp"
for key in pairs(SlashCmdList) do
    local i=1
    while type(_G["SLASH_"..key..i])=="string" do
        if _G["SLASH_"..key..i]:lower()==alias then alias="/whatstheprofit" end
        i=i+1
    end
end
SLASH_WHATSTHEPROFIT1=alias
SlashCmdList.WHATSTHEPROFIT=function(input)
    if not W.options then return end
    local query=(input or ""):match("^%s*(.-)%s*$")
    local cmd=query:lower()
    if cmd=="" and U.visible() then return WhatsTheProfit_Toggle() end
    if InCombatLockdown() then return print("WTP: Retry out of combat.") end
    if cmd=="settings" then U.open() U.settings()
    elseif cmd=="reset" then U.resetPosition() U.open()
    elseif cmd=="credits" or cmd=="help" then U.info(cmd=="credits")
    elseif cmd=="" then WhatsTheProfit_Toggle()
    else U.open(query) end
end
