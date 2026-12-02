-- ============================================================
-- BuzzardFrames: Indicators/CombatIndicator.lua
-- A crossed-swords icon on a raid/party frame while that member is in
-- combat (UnitAffectingCombat).
--
-- COST: event-driven only. UNIT_FLAGS fires when a unit's flags change
-- (combat entry / exit among them), not per frame; an event for a unit with
-- no group frame (every nameplate) is one table lookup and out. A full pass
-- over the shown frames runs only on roster changes and PLAYER_ENTERING_WORLD.
-- No OnUpdate, no timers.
--
-- UnitAffectingCombat can be a secret boolean: it is never branched on
-- then, only handed to Texture:SetAlphaFromBoolean.
--
-- Settings: their own AceDB (BuzzardFramesCombatDB), one account-wide
-- profile, edited from the options panel's "Combat Indicator" page.
-- ============================================================
local BF = LibStub("AceAddon-3.0"):GetAddon("BuzzardFrames")

local CreateFrame         = CreateFrame
local UnitAffectingCombat = UnitAffectingCombat
local UnitIsUnit          = UnitIsUnit
local issecretvalue       = issecretvalue or function() return false end

local CI = {}
BF.CombatIndicator = CI

BF.combatIndicatorDefaults = {
    profile = {
        enabled       = true,
        includePlayer = true,
        size          = 14,
        anchor        = "TOPRIGHT",
        offsetX       = -2,
        offsetY       = -2,
    },
}

local ICON      = "Interface\\CharacterFrame\\UI-StateIcon"
local ICON_TC   = { 0.5, 1, 0, 0.49 }   -- the crossed swords half
local eventFrame = CreateFrame("Frame")

local function Cfg()
    return CI.db and CI.db.profile
end

local function FrameUnit(frame)
    return frame.unit or (frame.GetAttribute and frame:GetAttribute("unit"))
end

-- ── Display ───────────────────────────────────────────────────

local function Icon(frame)
    local t = frame._bfCombatIcon
    if not t then
        local holder = CreateFrame("Frame", nil, frame)
        holder:SetAllPoints(frame)
        holder:SetFrameLevel(frame:GetFrameLevel() + 220)  -- with the status icons
        t = holder:CreateTexture(nil, "OVERLAY")
        t:SetTexture(ICON)
        t:SetTexCoord(ICON_TC[1], ICON_TC[2], ICON_TC[3], ICON_TC[4])
        t:Hide()
        frame._bfCombatIcon = t
    end
    return t
end

-- Style lives on the texture: re-applied only when settings change.
local styleGen = 1
local function Style(t, cfg)
    if t._bfGen == styleGen then return end
    t._bfGen = styleGen
    t:SetSize(cfg.size or 14, cfg.size or 14)
    t:ClearAllPoints()
    local a = cfg.anchor or "TOPRIGHT"
    t:SetPoint(a, t:GetParent(), a, cfg.offsetX or 0, cfg.offsetY or 0)
end

local function UpdateFrame(frame, unit, cfg)
    if not unit or (cfg.includePlayer == false and UnitIsUnit(unit, "player")) then
        if frame._bfCombatIcon then frame._bfCombatIcon:Hide() end
        return
    end
    local inCombat = UnitAffectingCombat(unit)
    if issecretvalue(inCombat) then
        local t = Icon(frame)
        Style(t, cfg)
        t:SetAlphaFromBoolean(inCombat, 1, 0)
        t:Show()
    elseif inCombat then
        local t = Icon(frame)
        Style(t, cfg)
        t:SetAlpha(1)
        t:Show()
    elseif frame._bfCombatIcon then
        frame._bfCombatIcon:Hide()
    end
end

-- Frames showing `unit`, straight from BF.frames_of_unit (rawget: a plain
-- read creates an entry), plus active twins.
local function UpdateUnit(unit)
    local cfg = Cfg()
    local fou = BF.frames_of_unit
    local bucket = fou and rawget(fou, unit)
    if bucket then
        for frame in next, bucket do UpdateFrame(frame, unit, cfg) end
    end
    local twins = BF.twinFrames
    if twins then
        for i = 1, #twins do
            local t = twins[i]
            if t._bf_twinActive and FrameUnit(t) == unit then UpdateFrame(t, unit, cfg) end
        end
    end
end

local function UpdateAll()
    local cfg = Cfg()
    if not (cfg and cfg.enabled) then return end
    local fou = BF.frames_of_unit
    if fou then
        for unit, bucket in next, fou do
            for frame in next, bucket do UpdateFrame(frame, unit, cfg) end
        end
    end
    local twins = BF.twinFrames
    if twins then
        for i = 1, #twins do
            local t = twins[i]
            if t._bf_twinActive then UpdateFrame(t, FrameUnit(t), cfg) end
        end
    end
end

local function HideAll()
    local reg = BF.registeredFrames
    if reg then
        for _, frame in next, reg do
            if frame._bfCombatIcon then frame._bfCombatIcon:Hide() end
        end
    end
    local twins = BF.twinFrames
    if twins then
        for i = 1, #twins do
            if twins[i]._bfCombatIcon then twins[i]._bfCombatIcon:Hide() end
        end
    end
end

-- ── Events ────────────────────────────────────────────────────

local rosterQueued = false
local function QueueUpdateAll()
    if rosterQueued then return end
    rosterQueued = true
    -- After the secure headers have reassigned their units.
    C_Timer.After(0.2, function()
        rosterQueued = false
        UpdateAll()
    end)
end

eventFrame:SetScript("OnEvent", function(_, event, unit)
    if event == "UNIT_FLAGS" then
        local fou = BF.frames_of_unit
        if unit and fou and rawget(fou, unit) then UpdateUnit(unit) end
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        UpdateUnit("player")
    elseif event == "PLAYER_LOGIN" then
        CI:Init()
    else  -- GROUP_ROSTER_UPDATE, PLAYER_ENTERING_WORLD
        QueueUpdateAll()
    end
end)
eventFrame:RegisterEvent("PLAYER_LOGIN")

-- ── Lifecycle ─────────────────────────────────────────────────

local EVENTS = {
    "UNIT_FLAGS", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD",
}

function CI:Init()
    if not self.db then
        self.db = LibStub("AceDB-3.0"):New("BuzzardFramesCombatDB", BF.combatIndicatorDefaults, true)
        BF.combatIndicatorDB = self.db
    end
    self:Refresh()
end

-- Settings changed: restyle, re-register, redraw.
function CI:Refresh()
    styleGen = styleGen + 1
    local cfg = Cfg()
    for i = 1, #EVENTS do eventFrame:UnregisterEvent(EVENTS[i]) end
    if not (cfg and cfg.enabled) then
        HideAll()
        return
    end
    for i = 1, #EVENTS do eventFrame:RegisterEvent(EVENTS[i]) end
    UpdateAll()
end
