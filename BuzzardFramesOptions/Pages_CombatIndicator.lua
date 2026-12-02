-- ============================================================
-- BuzzardFramesOptions: Pages_CombatIndicator.lua
-- The Combat Indicator page: a crossed-swords icon on a raid/party frame
-- while that member is in combat.
--
-- Storage: BF().combatIndicatorDB.profile (BuzzardFrames/Indicators/
-- CombatIndicator.lua), account-wide. Every change calls the module's
-- Refresh, which restyles and redraws.
-- ============================================================
local BuzzardFramesOptions = _G.BuzzardFramesOptions

local function BF() return _G.BuzzardFrames end

local function Cfg()
    local bf = BF()
    local db = bf and bf.combatIndicatorDB
    return db and db.profile
end

local function Default(key)
    local bf = BF()
    local d = bf and bf.combatIndicatorDefaults
    return d and d.profile[key]
end

local function Get(key)
    return function()
        local c = Cfg()
        return c and c[key]
    end
end

local function Set(key)
    return function(_, ctx, v)
        local c = Cfg()
        if not c then return end
        c[key] = v
        local ci = BF() and BF().CombatIndicator
        if ci then ci:Refresh() end
        if ctx and ctx.app then ctx.app:RefreshPage() end
    end
end

local function Off()
    local c = Cfg()
    return not (c and c.enabled)
end

local ANCHORS = {
    { value = "TOPLEFT",     text = "Top Left" },
    { value = "TOP",         text = "Top" },
    { value = "TOPRIGHT",    text = "Top Right" },
    { value = "LEFT",        text = "Left" },
    { value = "CENTER",      text = "Center" },
    { value = "RIGHT",       text = "Right" },
    { value = "BOTTOMLEFT",  text = "Bottom Left" },
    { value = "BOTTOM",      text = "Bottom" },
    { value = "BOTTOMRIGHT", text = "Bottom Right" },
}

local function Slider(key, label, min, max)
    return { control = "slider", label = label, id = key,
             default = Default(key), hidden = Off,
             min = min, max = max, step = 1,
             get = Get(key), set = Set(key) }
end

function BuzzardFramesOptions:CombatIndicatorPage()
    return {
        groups = {
            { preset = "bare", fields = {
                { control = "note", wide = true,
                  text = "A crossed-swords icon on a raid/party frame while "
                      .. "that member is in combat. It only updates when "
                      .. "someone enters or leaves combat, so it costs "
                      .. "next to nothing." },
            }},
            { title = "Combat Indicator", preset = "form", fields = {
                { control = "switch", label = "Show Combat Indicator", wide = true,
                  desc = "Show an icon on a group member's frame while they "
                      .. "are in combat.",
                  id = "enabled", default = Default("enabled"),
                  get = Get("enabled"), set = Set("enabled") },
                { control = "switch", label = "Include Me",
                  desc = "Show it on your own frame too.",
                  id = "includePlayer", default = Default("includePlayer"),
                  hidden = Off, get = Get("includePlayer"), set = Set("includePlayer") },
            }},
            { title = "Style", preset = "form", fields = {
                Slider("size", "Icon Size", 8, 32),
                { control = "dropdown", label = "Position", options = ANCHORS,
                  id = "anchor", default = Default("anchor"), hidden = Off,
                  get = Get("anchor"), set = Set("anchor") },
                Slider("offsetX", "X Offset", -40, 40),
                Slider("offsetY", "Y Offset", -40, 40),
            }},
        },
    }
end
