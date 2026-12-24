local _,W=...
local U=W.UI
local dialog,info
local function makeSettings()
    dialog=U.window("WhatsTheProfitOptions",364,354,"WhatsTheProfit  •  Settings")
    dialog:SetPoint("CENTER",UIParent,"CENTER")
    dialog:SetFrameStrata("FULLSCREEN_DIALOG")
    U.label(dialog,20,34,320,22,"Economy    ·    AH Only","GameFontNormal")
    U.label(dialog,20,63,220,22,"Auction House fee (%)")
    U.label(dialog,20,93,226,22,"Warn above this age (days)")
    dialog.fee=U.edit(dialog,256,62,78,5)
    dialog.days=U.edit(dialog,256,92,78,3)
    dialog.days:SetNumeric(true)
    U.line(dialog,18,128,328)
    dialog.filters=U.check(dialog,16,139,270,"Remember filters")
    dialog.position=U.check(dialog,16,165,270,"Remember window position")
    dialog.warnings=U.check(dialog,16,191,270,"Show market warnings")
    U.button(dialog,18,227,184,24,"Reset window position",function() U.resetPosition() end)
    dialog.message=U.label(dialog,20,256,320,42,"","GameFontHighlightSmall")
    dialog.message:SetWordWrap(true)
    U.button(dialog,18,309,90,25,"Defaults",function() U.settings(W.Settings.defaults()) end)
    U.button(dialog,165,309,82,25,"Cancel",function() dialog:Hide() end)
    U.button(dialog,252,309,90,25,"Save",function()
        local text=dialog.fee:GetText():gsub(",",".")
        local fee=text:match("^%d+%.?%d?%d?$") and tonumber(text)
        local days=tonumber(dialog.days:GetText())
        if not fee or fee>=100 or not W.Fees.integer(days,0,365) then
            dialog.message:SetText(U.warn.."Enter 0–99.99% and 0–365 whole days.|r")
            return
        end
        local opt=W.options
        opt.feeBps=math.floor(fee*100+.5)
        opt.maxAgeDays=days
        opt.rememberFilters=not not dialog.filters:GetChecked()
        opt.rememberPosition=not not dialog.position:GetChecked()
        opt.warnings=not not dialog.warnings:GetChecked()
        if not opt.rememberPosition then opt.x,opt.y=nil,nil else U.savePosition() end
        W.Settings.persist()
        dialog:Hide()
        U.refresh()
    end)
end
function U.settings(opts)
    if not dialog then makeSettings() end
    opts=opts or W.options
    dialog.fee:SetText(string.format("%.2f",opts.feeBps/100))
    dialog.days:SetText(tostring(opts.maxAgeDays))
    dialog.filters:SetChecked(opts.rememberFilters)
    dialog.position:SetChecked(opts.rememberPosition)
    dialog.warnings:SetChecked(opts.warnings)
    dialog.message:SetText("Fee is rounded up once per batch. Missing prices are always flagged.")
    dialog:Show()
end
function U.info(credits)
    if not info then
        info=U.window("WhatsTheProfitInfo",372,266,"WhatsTheProfit")
        info:SetPoint("CENTER",UIParent,"CENTER")
        info:SetFrameStrata("FULLSCREEN_DIALOG")
        info.text=U.label(info,22,34,328,204,"","GameFontHighlight")
        info.text:SetWordWrap(true)
    end
    if credits then
        info.text:SetText(U.gold.."Kacttus Software|r\n\nWhatsTheProfit for World of Warcraft: Forever\n\nProfession data from the game client.\nAuction prices provided by Auctionator.\n\nWorld of Warcraft belongs to Blizzard Entertainment.")
    else
        info.text:SetText(U.gold.."What should I craft?|r\n\nOpen each profession. Choose Learned, Unlearned [U] or All. Search by name, ID or item link. Click a column to sort or a recipe to simulate a batch.\n\nBudget applies to one craft. Estimates exclude recipe costs. Check requirements, prices and supply before buying. Sales are not guaranteed.\n\n/wtp settings   •   /wtp reset   •   /wtp credits")
    end
    info:Show()
end
