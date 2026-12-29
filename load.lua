-- Universal loader
-- Usage: loadstring(game:HttpGet("<raw url to load.lua>"))()

local PLACE_ID = 114933900009778

-- TODO: replace with the real raw GitHub URL once the repo is pushed, e.g.
-- https://raw.githubusercontent.com/<user>/<repo>/main/scripts/oxycontin.lua
local SCRIPT_URL = "https://raw.githubusercontent.com/darkflareplays8/dev-scripts/main/scripts/oxycontin.lua"
local LOCAL_PATH = "scripts/oxycontin.lua"

if game.PlaceId ~= PLACE_ID then
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Universal Loader",
            Text = "wrong game gng",
            Duration = 5,
        })
    end)
    return
end

local source

-- Prefer the local file when the executor can read it; fall back to GitHub.
if readfile and isfile then
    local ok, exists = pcall(isfile, LOCAL_PATH)
    if ok and exists then
        local okRead, data = pcall(readfile, LOCAL_PATH)
        if okRead then
            source = data
        end
    end
end

if not source then
    local ok, data = pcall(function()
        return game:HttpGet(SCRIPT_URL)
    end)
    if ok and type(data) == "string" and #data > 0 then
        source = data
    else
        warn("[loader] could not fetch " .. SCRIPT_URL .. ": " .. tostring(data))
        return
    end
end

local chunk, err = loadstring(source, "oxycontin.lua")
if not chunk then
    warn("[loader] compile error: " .. tostring(err))
    return
end

local ok, runErr = pcall(chunk)
if not ok then
    warn("[loader] runtime error: " .. tostring(runErr))
end
