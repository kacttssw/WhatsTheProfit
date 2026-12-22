-- Run from the repository root. Load the product in TOC order without WoW.
local W = {}
local runtime = setmetatable({SlashCmdList={},CreateFrame=function()
    return {RegisterEvent=function() end, SetScript=function() end}
end}, {__index=_G})
runtime._G=runtime
for line in io.lines("WhatsTheProfit/WhatsTheProfit.toc") do
    local path = line:match("^%s*([^#%s]+%.lua)%s*$")
    if path then
        path = path:gsub("\\", "/")
        assert(not path:find("Probe") and not path:find("Preview"), "Unexpected runtime script: " .. path)
        setfenv(assert(loadfile("WhatsTheProfit/" .. path)),runtime)("WhatsTheProfit", W)
    end
end
assert(W.Economy and W.Fees and not W.salt and not W.recipe)
assert(loadfile("tests/economy.lua"))(W.Economy)
assert(loadfile("tests/integration.lua"))()
assert(loadfile("tests/ui.lua"))()

-- Keep the probe's fake game API out of the product environment.
local probe = assert(loadfile("tests/diagnostics.lua"))
local env = setmetatable({}, {__index=_G})
env._G = env
setfenv(probe, env)()
assert(_G.WhatsTheProfitDiagnostics == nil)
