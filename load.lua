local PLACE_ID = 114933900009778
local SCRIPT_URL = "https://raw.githubusercontent.com/darkflareplays8/dev-scripts/main/scripts/recon_scripts.lua"
local CACHE_BUSTER = "?t=" .. tostring(os.time()) .. tostring(math.random(100000, 999999))
local LOCAL_PATH = "scripts/recon_scripts.lua"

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
        return game:HttpGet(SCRIPT_URL .. CACHE_BUSTER)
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
