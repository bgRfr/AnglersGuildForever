-- Angler's Guild - "movie mode": everything very low, the bobber splash loud,
-- sound kept when the game is in the background. A second click restores everything.
local ADDON, ns = ...
local L = ns.L

local Sound = {}
ns.Sound = Sound

-- Every setting that movie mode touches (saved before, restored after)
local CVARS = {
    "Sound_EnableAllSound", "Sound_EnableSFX", "Sound_EnableMusic", "Sound_EnableAmbience",
    "Sound_EnableDialog", "Sound_EnableSoundWhenGameIsInBackground",
    "Sound_MasterVolume", "Sound_SFXVolume", "Sound_MusicVolume", "Sound_AmbienceVolume", "Sound_DialogVolume",
}

local function Get(name)
    if C_CVar and C_CVar.GetCVar then return C_CVar.GetCVar(name) end
    return GetCVar and GetCVar(name)
end
local function Set(name, value)
    if Get(name) == nil then return end -- this client has no such setting
    if C_CVar and C_CVar.SetCVar then C_CVar.SetCVar(name, tostring(value)) else SetCVar(name, tostring(value)) end
end

local function State() return ns.db.state end

function Sound.IsActive()
    return State().movie ~= nil
end

local function ApplyLevels()
    local s = ns.db.settings.sound
    Set("Sound_SFXVolume", ("%.2f"):format(s.fishVolume))
    local o = ("%.2f"):format(s.othersLevel)
    Set("Sound_MusicVolume", o)
    Set("Sound_AmbienceVolume", o)
    Set("Sound_DialogVolume", o)
end

function Sound.Enable()
    if Sound.IsActive() then return end
    local saved = {}
    for _, name in ipairs(CVARS) do saved[name] = Get(name) end
    State().movie = saved
    Set("Sound_EnableAllSound", 1)
    Set("Sound_EnableSFX", 1)
    Set("Sound_EnableSoundWhenGameIsInBackground", 1)
    Set("Sound_MasterVolume", "1.0")
    ApplyLevels()
    ns.Print(L.SOUND_ON)
    ns.Fire("SOUND_UPDATE")
end

function Sound.Restore(silent)
    local saved = State().movie
    if not saved then return end
    for name, value in pairs(saved) do
        if value ~= nil then Set(name, value) end
    end
    State().movie = nil
    if not silent then ns.Print(L.SOUND_OFF) end
    ns.Fire("SOUND_UPDATE")
end

function Sound.Toggle()
    if Sound.IsActive() then Sound.Restore() else Sound.Enable() end
end

-- Mouse wheel / slider on the speaker: volume of the splash
function Sound.SetFishVolume(v)
    v = math.max(0, math.min(1, v))
    ns.db.settings.sound.fishVolume = v
    if Sound.IsActive() then ApplyLevels() end
    ns.Fire("SOUND_UPDATE")
end

function Sound.SetOthersLevel(v)
    ns.db.settings.sound.othersLevel = math.max(0, math.min(0.5, v))
    if Sound.IsActive() then ApplyLevels() end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:SetScript("OnEvent", function(_, event)
    -- leaving the game (or a crash before): the original sound settings always come back
    if event == "PLAYER_LOGOUT" or event == "PLAYER_LOGIN" then
        Sound.Restore(true)
    end
end)
