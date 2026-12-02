-- Configure the AI helper only when a real key has been saved in Hammerspoon.
-- Set AiHelper.apiKey once in the Hammerspoon Console; never commit the key.
local apiKey = hs.settings.get("AiHelper.apiKey")
if apiKey and apiKey ~= "" and apiKey ~= "<API_KEY>" then
    if hs.loadSpoon("AiHelper") then
        spoon.AiHelper:init({ provider = "openai", model = "gpt-4o" })
        spoon.AiHelper:bindHotkeys({ rewrite = {{"cmd", "alt", "ctrl"}, "R"} })
    end
end

if hs.loadSpoon("WindowManager") then
    spoon.WindowManager:bindHotkeys({})
end

local function reloadConfig(files)
    for _, file in ipairs(files) do
        if file:sub(-4) == ".lua" then
            hs.reload()
            return
        end
    end
end

-- Keep a reference so the watcher survives Lua garbage collection.
dotfilesWatcher = hs.pathwatcher.new(hs.configdir .. "/", reloadConfig):start()
hs.alert.show("Config loaded")
