-- HUI - Nameplates
-- The Hplates addon (v2.1) as HUI's nameplate module: same code, same look.
-- Its settings live in HUI's own (A.db.nameplates, defaults in Core.lua) and its
-- options are the Nameplates page of the settings window.
--
-- Restyles the default nameplates and shows ONLY debuffs cast by you.
-- Plates are found as unnamed children of WorldFrame and matched to units by
--   1) target  (the targeted plate has alpha 1, others are faded)
--   2) mouseover (plate highlight region is shown)
--   3) player name (player names are unique)
--   4) NPC name, only if exactly one visible plate has that name
-- or, with awesome_wotlk, exactly by unit.

local A = HUI
local MDP = {}
A.Plates = MDP

------------------------------------------------------------------------
-- Hardcoded
------------------------------------------------------------------------
local ICON_SPACING  = 2
local MAX_ICONS     = 6
local UPDATE_RATE   = 0.1
local FALLBACK_FONT = "Fonts\\FRIZQT__.TTF"
local NPC_NAME_FALLBACK = true
local INTERRUPT_HOLD = 1.0      -- seconds "Interrupted" stays visible
local PLATE_STRATA  = "LOW"     -- above chat bubbles (moved to BACKGROUND)

------------------------------------------------------------------------
-- Locals
------------------------------------------------------------------------
local WorldFrame = WorldFrame
local GetTime, UnitGUID, UnitExists, UnitDebuff, GetSpellInfo, UnitCastingInfo, UnitChannelInfo =
      GetTime, UnitGUID, UnitExists, UnitDebuff, GetSpellInfo, UnitCastingInfo, UnitChannelInfo
local UnitName, UnitIsPlayer, UnitPlayerControlled, UnitIsCharmed, UnitCanAttack =
      UnitName, UnitIsPlayer, UnitPlayerControlled, UnitIsCharmed, UnitCanAttack
local select, pairs, next, ceil, floor, abs, max, band, format, sort, wipe, lower =
      select, pairs, next, math.ceil, math.floor, math.abs, math.max, bit.band, string.format, table.sort, wipe, string.lower

local PLAYER_FLAG = COMBATLOG_OBJECT_TYPE_PLAYER or 0x400
local FLASH_TEX   = "Interface\\TargetingFrame\\UI-TargetingFrame-Flash"
local BUBBLE_TEX  = "Interface\\Tooltips\\ChatBubble-Background"
local CAST_UNITS  = { "target", "focus", "mouseover" }

local db   -- A.db.nameplates (see UseDB)
local function UseDB()
    db = A.db.nameplates
    MDP.db = db
end

-- plate font: chosen font, else the client's own (correct for ruRU, zhCN, koKR...)
local function Font()
    return (db and db.font) or STANDARD_TEXT_FONT or FALLBACK_FONT
end
MDP.Font = Font

-- SetFont fails on a missing/bad font file: fall back so SetText never errors
local function SF(fs, size)
    if not fs:SetFont(Font(), size, "OUTLINE") then
        fs:SetFont(STANDARD_TEXT_FONT or FALLBACK_FONT, size, "OUTLINE")
    end
end
MDP.SF = SF
local playerGUID
local plates      = {}
local numChildren = 0
local auras       = {}   -- auras[guid][spellId] = { id, name, icon, count, duration, expires }
local durCache    = {}
local playerGUIDs = {}
local npcGUIDs    = {}
local nameCount   = {}
local sortBuf     = {}
local castName, castTime, castNameN, castTimeN = {}, {}, {}, {}
local castSpell, castSpellN = {}, {}
local known       = {}   -- known[npcName][guid] = last time you hit it
local consensus   = {}   -- per tick: name -> shared aura list or false
local consPool    = {}   -- reusable lists per name
local FRIENDLY_FLAG = COMBATLOG_OBJECT_REACTION_FRIENDLY or 0x10
local myCast, otherCast = {}, {}   -- spellName -> last SPELL_CAST_SUCCESS time
local CAST_WINDOW = 1.5
local castEntries = 0

local UpdateColor                    -- defined below
local fresh, numFresh = {}, 0        -- plates shown in the last few frames

-- Identity memory: when a debuffed plate hides (camera turned, out of view)
-- we remember guid + name + health, and give that identity back to a plate
-- that re-appears with the same name and matching health.
local MEM_SIZE, MEM_TTL = 40, 15
local mem, memIdx, memLast = {}, 0, 0
for i = 1, MEM_SIZE do mem[i] = { t = 0 } end

local hider = CreateFrame("Frame")
hider:Hide()

MDP.plates = plates

------------------------------------------------------------------------
-- Aura storage
------------------------------------------------------------------------
local function Blacklisted(name)
    return name and db.blacklist[lower(name)] ~= nil
end

local function StripRealm(name)
    return name and (name:match("^([^%-]+)") or name)
end

------------------------------------------------------------------------
-- Totem spell icons: totem NPC name -> spell icon. The spell list is every
-- shaman totem (and Lightwell) in WotLK; names come from GetSpellInfo in the
-- client's language, base name plus the rank names ("Stoneclaw Totem IX").
------------------------------------------------------------------------
local TOTEM_SPELLS = {
    724, 2062, 2484, 2894, 3599, 3738, 5394, 5675, 5730, 6363, 6364, 6365, 6375,
    6377, 6390, 6391, 6392, 6495, 8071, 8075, 8143, 8154, 8155, 8160, 8161, 8170,
    8177, 8181, 8184, 8190, 8227, 8249, 8512, 10406, 10407, 10408, 10427, 10428,
    10437, 10438, 10442, 10462, 10463, 10478, 10479, 10495, 10496, 10497, 10526,
    10537, 10538, 10585, 10586, 10587, 10595, 10600, 10601, 16190, 16387, 25361,
    25508, 25509, 25525, 25528, 25533, 25552, 25557, 25560, 25563, 25567, 25570,
    25574, 30706, 57622, 57720, 57721, 57722, 58580, 58581, 58582, 58643, 58649,
    58652, 58656, 58699, 58703, 58704, 58731, 58734, 58737, 58739, 58741, 58745,
    58746, 58749, 58751, 58753, 58755, 58756, 58757, 58771, 58773, 58774,
}
-- indexed by the spell rank number: rank 1 has no suffix, rank 2 is "II" ...
local TOTEM_ROMAN = { "", " ii", " iii", " iv", " v", " vi", " vii", " viii", " ix", " x" }
local totemIconByName = {}   -- lower(name) -> icon texture
local totemNames = {}        -- lower(name) -> true (known totem names)
for _, id in ipairs(TOTEM_SPELLS) do
    local name, rank, icon = GetSpellInfo(id)
    if name and icon then
        local base = lower(name)
        totemIconByName[base], totemNames[base] = icon, true
        local n = rank and tonumber(rank:match("%d+"))
        if n and n > 1 and n <= 10 then
            local ranked = base .. TOTEM_ROMAN[n]
            totemIconByName[ranked], totemNames[ranked] = icon, true
        end
    end
end
local TOTEM_FALLBACK_ICON = select(3, GetSpellInfo(8143)) or "Interface\\Icons\\Spell_Nature_TremorTotem"

------------------------------------------------------------------------
-- Player-controlled minions. Pets and guardians show just their name;
-- totems show their spell icon. GUIDs come from combat log flags (type
-- PET / GUARDIAN, or OBJECT + control player) and unit checks; names are
-- remembered so plates without a GUID (clients without awesome_wotlk)
-- still work once a hostile minion with that name has been seen.
------------------------------------------------------------------------
local ZERO_GUID = "0x0000000000000000"
local TYPE_PET      = COMBATLOG_OBJECT_TYPE_PET or 0x1000
local TYPE_GUARDIAN = COMBATLOG_OBJECT_TYPE_GUARDIAN or 0x2000
local TYPE_OBJECT   = COMBATLOG_OBJECT_TYPE_OBJECT or 0x4000
local CTRL_PLAYER   = COMBATLOG_OBJECT_CONTROL_PLAYER or 0x100
local REACTION_HOSTILE = COMBATLOG_OBJECT_REACTION_HOSTILE or 0x40
local MINION_TYPE   = TYPE_PET + TYPE_GUARDIAN
local petGUIDs = {}      -- guid -> true (pets and guardians)
local petNames = {}      -- lower(name) -> true (hostile pets/guardians only)
local totemGUIDs = {}    -- guid -> true

local function IsMinionUnit(unit)
    if not UnitExists(unit) or UnitIsPlayer(unit) then return false end
    return UnitPlayerControlled(unit) or UnitIsCharmed(unit) or false
end

local function NoteMinionUnit(unit)
    if not IsMinionUnit(unit) then return end
    local g = UnitGUID(unit)
    local n = UnitName(unit)
    local key = n and lower(n)
    if key and totemNames[key] then
        if g then totemGUIDs[g] = true end
        return
    end
    if g then petGUIDs[g] = true end
    -- friendly pets (yours, party's) keep their GUID only: their names are
    -- common mob names too ("Cat", "Boar") and would mark the wrong plates
    if key and UnitCanAttack("player", unit) then petNames[key] = true end
end

local function NoteMinionFlags(guid, name, flags)
    if not flags or not guid or guid == ZERO_GUID then return end
    local n = name and StripRealm(name)
    local key = n and lower(n)
    if band(flags, MINION_TYPE) > 0 then
        petGUIDs[guid] = true
        if key and band(flags, REACTION_HOSTILE) > 0 then petNames[key] = true end
    elseif band(flags, TYPE_OBJECT) > 0 and band(flags, CTRL_PLAYER) > 0 then
        totemGUIDs[guid] = true
        if key then totemNames[key] = true end
    end
end

local function ScanGroupMinions()
    NoteMinionUnit("pet")
    for i = 1, 4 do NoteMinionUnit("partypet" .. i) end
    for i = 1, 40 do NoteMinionUnit("raidpet" .. i) end
    for i = 1, 4 do NoteMinionUnit("totem" .. i) end
end

------------------------------------------------------------------------
-- Battleground healer mark (like ElvUI): read the battlefield scoreboard
-- every 3 seconds; healing classes whose healing done is at least twice
-- their damage done are marked. Only active in a PvP instance.
------------------------------------------------------------------------
local HEALER_CLASS = { PALADIN = true, SHAMAN = true, DRUID = true, PRIEST = true }
local bgHealers = {}     -- lower(name) -> true
local inBG = false
local healerScanAt = 0

local function IsHealerClass(c)
    if not c then return false end
    if HEALER_CLASS[c] then return true end
    -- the scoreboard may hand back the localised class name instead of the token
    return c == _G.PALADIN or c == _G.SHAMAN or c == _G.DRUID or c == _G.PRIEST
end

local function ScanBGHealers()
    wipe(bgHealers)
    if not (GetNumBattlefieldScores and GetBattlefieldScore) then return end
    for i = 1, GetNumBattlefieldScores() do
        local name, _, _, _, _, _, _, _, _, class, damageDone, healingDone = GetBattlefieldScore(i)
        if name and class and IsHealerClass(class)
           and (healingDone or 0) > (damageDone or 0) * 2 then
            name = StripRealm(name)
            if name then bgHealers[lower(name)] = true end
        end
    end
end

local function UpdateBGState()
    local inInstance, instanceType = IsInInstance()
    inBG = (inInstance and instanceType == "pvp" and db and db.markHealers) and true or false
    if not inBG then wipe(bgHealers) end
end

-- Servers that put your real GUID on your aura events (Warmane etc.) are
-- "reliable": there unit scans may also ADD debuffs with caster "player"
-- (covers debuffs applied before a /reload). On caster-less servers
-- (AzerothCore bots) scans only refresh what the combat log confirmed.
local serverReliable = false
local PlateForUnit                    -- awesome_wotlk helper (defined below)

-- Scans through awesome_wotlk's "nameplateN" tokens only REFRESH timers and
-- stacks of debuffs the combat log already gave us: the client may report no
-- caster (or nothing at all) for those tokens, so they must never add or
-- remove anything. Removal there is left to SPELL_AURA_REMOVED / expiry.
local function ScanUnit(unit)
    local guid = UnitGUID(unit)
    if not guid then return end
    local refreshOnly = unit:find("^nameplate") ~= nil
    local list = auras[guid]
    if refreshOnly and not list then return end
    if not list and not serverReliable then return end
    if list then
        for _, a in pairs(list) do a.seen = false end
    end
    for i = 1, 40 do
        local name, _, icon, count, _, duration, expires, caster, _, _, spellId = UnitDebuff(unit, i)
        if not name then break end
        -- 3.3.5a UnitDebuff may not return a spell ID: then match by name
        local a = list and spellId and list[spellId]
        if not a and list then
            for _, e in pairs(list) do
                if e.name == name then a = e break end
            end
        end
        if not a and not refreshOnly and serverReliable and caster == "player" and not Blacklisted(name) then
            if not list then list = {}; auras[guid] = list end
            local key = spellId or name
            a = { id = spellId or 0 }
            list[key] = a
        end
        if a and caster == "player" then
            a.name, a.icon, a.count, a.seen = name, icon, count or 0, true
            a.duration = duration or 0
            a.expires  = (duration and duration > 0) and expires or 0
            if duration and duration > 0 and (spellId or a.id ~= 0) then durCache[spellId or a.id] = duration end
        end
    end
    if not list or refreshOnly then return end
    for id, a in pairs(list) do
        if not a.seen then list[id] = nil end
    end
    if not next(list) then auras[guid] = nil end
end

local function RemoveAura(guid, spellId, spellName)
    local list = auras[guid]
    if list then
        list[spellId] = nil
        if spellName then list[spellName] = nil end
        if not next(list) then auras[guid] = nil end
    end
end

function MDP.PurgeBlacklisted()
    for guid, list in pairs(auras) do
        for id, a in pairs(list) do
            if Blacklisted(a.name) then list[id] = nil end
        end
        if not next(list) then auras[guid] = nil end
    end
end

------------------------------------------------------------------------
-- Debuff icons (row above the plate, left-aligned with the bars)
------------------------------------------------------------------------
local function StyleIcon(p, f, i)
    local s = db.iconSize
    f:SetWidth(s); f:SetHeight(s)
    f:ClearAllPoints()
    if i == 1 then
        f:SetPoint("BOTTOMLEFT", p.hp, "TOPLEFT", 0, 3)  -- same left edge as the bars
    else
        f:SetPoint("LEFT", p.icons[i - 1], "RIGHT", ICON_SPACING, 0)
    end
    SF(f.time, db.timerSize)
    SF(f.count, db.timerSize > 8 and db.timerSize - 2 or 6)
end

local function CreateIcon(p, i)
    local f = CreateFrame("Frame", nil, p)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(0, 0, 0, 1)
    bg:SetPoint("TOPLEFT", -1, 1); bg:SetPoint("BOTTOMRIGHT", 1, -1)

    f.tex = f:CreateTexture(nil, "ARTWORK")
    f.tex:SetAllPoints()
    f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    f.time = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    f.time:SetPoint("CENTER", 0, 0)
    f.count = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    f.count:SetPoint("BOTTOMRIGHT", 1, 0)

    p.icons[i] = f
    StyleIcon(p, f, i)
    f:Hide()
    return f
end

local function HideIcons(p)
    for i = 1, p.numShown do p.icons[i]:Hide() end
    p.numShown = 0
end

------------------------------------------------------------------------
-- Layout
------------------------------------------------------------------------
local function UpdateHealthText(hp)
    local _, mx = hp:GetMinMaxValues()
    local v = hp:GetValue()
    if mx and mx > 0 then
        hp.pct:SetText(format("%.1f%%", v / mx * 100))
    else
        hp.pct:SetText("")
    end
end

-- Fit a name into maxW without "...": full name, else last word,
-- else last word trimmed by whole UTF-8 characters.
local function FitText(fs, text, maxW)
    fs:SetText(text)
    if not text or fs:GetStringWidth() <= maxW then return end
    local t = text:match("(%S+)%s*$") or text
    fs:SetText(t)
    while fs:GetStringWidth() > maxW and #t > 1 do
        t = t:gsub("[%z\1-\127\194-\244][\128-\191]*$", "")
        fs:SetText(t)
    end
end
MDP.FitText = FitText

local function NameMaxWidth()
    return max(10, db.width - db.fontSize * 3.8 - 6)
end
MDP.NameMaxWidth = function() return NameMaxWidth() end

local function LayoutPlate(p)
    local hp, w, h, ch, fs = p.hp, db.width, db.height, db.castHeight, db.fontSize
    hp:ClearAllPoints()
    hp:SetWidth(w); hp:SetHeight(h)
    hp:SetPoint("CENTER", p, "CENTER", 0, 0)

    SF(hp.pct, fs)
    SF(p.myName, fs)
    p.myName:SetHeight(max(h, fs + 4))
    FitText(p.myName, p.shownName, NameMaxWidth())

    -- cast bar under the health bar, borders share one pixel
    local cast = p.cast
    cast:SetWidth(w); cast:SetHeight(ch)
    SF(cast.text, fs)
    cast.text:SetWidth(max(10, w - fs * 2.6 - 6))
    cast.text:SetHeight(max(ch, fs + 4))
    SF(cast.time, fs)

    -- cast icon spans health + cast bar height
    local s = h + 1 + ch
    p.castIcon:SetWidth(s); p.castIcon:SetHeight(s)

    -- name-only pet label, totem icon and battleground healer mark
    SF(p.onlyName, fs + 2)
    p.onlyName:SetWidth(w)
    local ts = max(18, floor(h * 1.7))
    p.totemFrame:SetWidth(ts); p.totemFrame:SetHeight(ts)
    local hs = max(12, floor(h * 1.4))
    p.healerIcon:SetWidth(hs); p.healerIcon:SetHeight(hs)

    for i = 1, #p.icons do StyleIcon(p, p.icons[i], i) end
end

function MDP.ApplyLayout()
    for i = 1, #plates do LayoutPlate(plates[i]) end
end

function MDP.ApplyTexture()
    for i = 1, #plates do
        local hp, cast = plates[i].hp, plates[i].cast
        local r, g, b = hp:GetStatusBarColor()
        hp:SetStatusBarTexture(db.texture)
        hp:SetStatusBarColor(r, g, b)
        r, g, b = cast:GetStatusBarColor()
        cast:SetStatusBarTexture(db.texture)
        cast:SetStatusBarColor(r, g, b)
    end
end

------------------------------------------------------------------------
-- Cast bar (mirrors Blizzard's hidden cast bar)
------------------------------------------------------------------------
local function HideCast(p)
    p.holdUntil = nil
    p.cast:Hide()
    p.castIcon:Hide()
end

local function SetCastColor(p)
    local shielded = p.cbShield:IsShown() and true or false
    local c = shielded and db.shieldColor or db.castColor
    p.cast:SetStatusBarColor(c[1], c[2], c[3])
    p.castShield = shielded
end

function MDP.RefreshCastColors()
    for i = 1, #plates do
        local p = plates[i]
        if p.cast:IsShown() then
            if p.holdUntil then
                local c = db.interruptColor
                p.cast:SetStatusBarColor(c[1], c[2], c[3])
            else
                SetCastColor(p)
            end
        end
    end
end

local function ResolveCastName(p)
    if p.unit then
        local n, _, _, tex = UnitCastingInfo(p.unit)
        if not n then n, _, _, tex = UnitChannelInfo(p.unit) end
        if n then return n, tex end
    end
    local guid = p.guid
    if not guid and UnitExists("target") and p:GetAlpha() > 0.99 then guid = UnitGUID("target") end
    if not guid and p.highlight:IsShown() then guid = UnitGUID("mouseover") end
    local now = GetTime()
    if guid then
        for i = 1, 3 do
            local u = CAST_UNITS[i]
            if UnitGUID(u) == guid then
                local n, _, _, tex = UnitCastingInfo(u)
                if not n then n, _, _, tex = UnitChannelInfo(u) end
                if n then return n, tex end
            end
        end
        local t = castTime[guid]
        if t and now - t < 0.6 then return castName[guid], select(3, GetSpellInfo(castSpell[guid])) end
    end
    local nm = p.shownName
    if nm then
        local t = castTimeN[nm]
        if t and now - t < 0.6 then return castNameN[nm], select(3, GetSpellInfo(castSpellN[nm])) end
    end
end

-- Blizzard may fill its icon a moment after showing the cast bar:
-- prefer its texture, fall back to the icon from unit info / combat log
local function SetCastIcon(p, fallback)
    local tex = p.cbIcon:GetTexture() or fallback
    if tex and tex ~= p.castTex then
        p.castTex = tex
        p.castIconTex:SetTexture(tex)
    end
end

local function UpdateCastTime(p, v)
    local rem = p.channel and (v - p.castMin) or (p.castMax - v)
    if rem < 0 then rem = 0 end
    local tenth = floor(rem * 10 + 0.5)
    if tenth ~= p.castTenth then
        p.castTenth = tenth
        p.cast.time:SetText(format("%.1f", tenth / 10))
    end
end

local function CastOnShow(cb)
    local p = cb.plate
    p.holdUntil = nil
    local mn, mx = cb:GetMinMaxValues()
    local v = cb:GetValue()
    p.castMin, p.castMax, p.castLastV, p.channel, p.castTenth = mn, mx, v, nil, nil
    p.cast:SetMinMaxValues(mn, mx)
    p.cast:SetValue(v)
    p.castTex = nil
    p.castIconTex:SetTexture(nil)
    SetCastColor(p)
    local n, icon = ResolveCastName(p)
    SetCastIcon(p, icon)
    p.cast.text:SetText(n or "")
    p.needName = (not n) and (GetTime() + 0.5) or nil
    UpdateCastTime(p, v)
    p.cast:Show()
    p.castIcon:Show()
end

local function CastOnValue(cb, v)
    local p = cb.plate
    if p.holdUntil or not p.castMax then return end
    local mn, mx = cb:GetMinMaxValues()
    if mx ~= p.castMax or mn ~= p.castMin then      -- pushback / delay
        p.castMin, p.castMax = mn, mx
        p.cast:SetMinMaxValues(mn, mx)
    end
    if v < p.castLastV then p.channel = true end
    p.castLastV = v
    p.cast:SetValue(v)
    if p.castShield ~= (p.cbShield:IsShown() and true or false) then SetCastColor(p) end
    local bt = p.cbIcon:GetTexture()
    if bt and bt ~= p.castTex then SetCastIcon(p) end
    if p.needName then
        local n, icon = ResolveCastName(p)
        if n then
            p.cast.text:SetText(n); p.needName = nil
            if not p.castTex then SetCastIcon(p, icon) end
        elseif GetTime() > p.needName then
            p.needName = nil
        end
    end
    UpdateCastTime(p, v)
end

local function CastOnHide(cb)
    local p = cb.plate
    if not p:IsShown() or not p.castLastV then HideCast(p) return end
    local v = p.castLastV
    local rem = p.channel and (v - p.castMin) or (p.castMax - v)
    if rem > 0.2 then
        -- stopped early: show "Interrupted" on a full red bar for a moment
        local c = db.interruptColor
        p.cast:SetStatusBarColor(c[1], c[2], c[3])
        p.cast:SetValue(p.castMax)
        p.cast.text:SetText(INTERRUPTED or "Interrupted")
        p.cast.time:SetText("")
        p.holdUntil = GetTime() + INTERRUPT_HOLD
    else
        HideCast(p)
    end
end

------------------------------------------------------------------------
-- Hidden plates (by NPC name, or NPC ID once the plate's GUID is known)
------------------------------------------------------------------------
-- creature/vehicle GUID 0xF130 00 8FF7 000017 -> NPC ID 0x008FF7 = 36855
local function NpcID(guid)
    if not guid then return end
    local kind = guid:sub(3, 5)
    if kind ~= "F13" and kind ~= "F15" then return end
    return tonumber(guid:sub(7, 12), 16)
end
MDP.NpcID = NpcID

-- mode: "normal" | "hidden" (blacklist) | "pet" (name only) | "totem" (icon only)
local function ApplyPlateState(p, mode, icon, healer)
    if p.npMode == mode and p.npIcon == icon and p.npHealer == healer
       and p.npLabel == p.shownName then
        return
    end
    p.npMode, p.npIcon, p.npHealer, p.npLabel = mode, icon, healer, p.shownName
    local a = mode == "normal" and 1 or 0
    p.hp:SetAlpha(a)
    p.cast:SetAlpha(a)
    p.castIcon:SetAlpha(a)
    if p.raidIcon then p.raidIcon:SetAlpha(a) end
    if mode == "pet" then
        FitText(p.onlyName, p.shownName or "", db.width - 4)
        p.onlyName:Show()
        p.totemFrame:Hide()
        HideIcons(p)
    elseif mode == "totem" then
        p.onlyName:Hide()
        p.totemFrame.tex:SetTexture(icon or TOTEM_FALLBACK_ICON)
        p.totemFrame:Show()
        HideIcons(p)
    else
        p.onlyName:Hide()
        p.totemFrame:Hide()
        if mode ~= "normal" then HideIcons(p) end
    end
    if healer then p.healerIcon:Show() else p.healerIcon:Hide() end
end

local function CheckHidden(p)
    local nm, g = p.shownName, p.guid
    local bl = db.npBlacklist
    local hide = nm ~= nil and bl[lower(nm)] ~= nil
    if not hide and g then
        local id = NpcID(g)
        hide = id ~= nil and bl["#" .. id] ~= nil
    end
    local key = nm and lower(nm)
    local totem = false
    if not hide then
        if (key and (totemIconByName[key] or totemNames[key])) or (g and totemGUIDs[g]) then
            totem = true
        end
    end
    local pet = false
    if not hide and not totem then
        if (g and petGUIDs[g]) or (key and petNames[key])
           or (p.unit and IsMinionUnit(p.unit) and UnitCanAttack("player", p.unit)) then
            pet = true
        end
    end
    local mode = "normal"
    if hide then
        mode = "hidden"
    elseif totem then
        if db.totemIcons then mode = "totem" end
    elseif pet and db.nameOnlyPets then
        mode = "pet"
    end
    local healer = false
    if mode == "normal" and db.markHealers and key and bgHealers[key] then
        if p.unit then
            healer = (UnitIsPlayer(p.unit) or p.reaction == 1)
                     and UnitCanAttack("player", p.unit) and true or false
        else
            healer = p.reaction == 1
        end
    end
    local icon = totem and (totemIconByName[key or ""] or TOTEM_FALLBACK_ICON) or nil
    p.npName, p.npGUID = nm, g
    ApplyPlateState(p, mode, icon, healer)
end

function MDP.RefreshHiddenPlates()
    for i = 1, #plates do
        local p = plates[i]
        p.npName, p.npGUID = false, false
        p.npMode = nil
        CheckHidden(p)
    end
end

------------------------------------------------------------------------
-- Plate styling
------------------------------------------------------------------------
local function PlateOnShow(self)
    local p = self
    A:SetStrataSafe(p, PLATE_STRATA)
    LayoutPlate(p)
    p.guid, p.guidName = nil, nil
    p.sr = nil
    p.shownName = p.nameText:GetText()
    FitText(p.myName, p.shownName, NameMaxWidth())
    p.npName, p.npGUID = false, false
    p.npMode = nil
    CheckHidden(p)
    -- colour right away, then re-check every frame briefly in case
    -- Blizzard sets its reaction colour just after showing the plate
    UpdateColor(p)
    if not p.freshUntil then numFresh = numFresh + 1; fresh[numFresh] = p end
    p.freshUntil = GetTime() + 0.25
    UpdateHealthText(p.hp)
    if not p.cb:IsShown() then HideCast(p) end
end

local function PlateOnHide(self)
    self.unit = nil
    local guid = self.guid
    if guid and auras[guid] then
        memIdx = memIdx % MEM_SIZE + 1
        local r = mem[memIdx]
        local _, mx = self.hp:GetMinMaxValues()
        r.guid, r.name, r.hp, r.max = guid, self.guidName, self.hp:GetValue(), mx
        r.t = GetTime()
        memLast = r.t
    end
    self.guid, self.guidName = nil, nil
    self.myHL:Hide()
    HideCast(self)
    HideIcons(self)
end

local function Backdrop(frame)
    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(0, 0, 0, 0.85)
    bg:SetPoint("TOPLEFT", -1, 1); bg:SetPoint("BOTTOMRIGHT", 1, -1)
    return bg
end

local function StylePlate(f)
    local hp, cb = f:GetChildren()
    local glow, border, cbBorder, cbShield, cbIcon, highlight, name, level, bossIcon, raidIcon, eliteIcon = f:GetRegions()

    f.hp, f.cb, f.nameText, f.highlight, f.glow, f.cbShield, f.cbIcon =
        hp, cb, name, highlight, glow, cbShield, cbIcon
    f.icons, f.numShown = {}, 0

    -- hide Blizzard art; regions keep their state, which we read
    glow:SetTexture(nil)
    border:SetTexture(nil)
    bossIcon:SetTexture(nil)
    eliteIcon:SetTexture(nil)
    highlight:SetTexture(nil)
    for _, r in pairs({ name, level, cbBorder, cbShield, cbIcon }) do r:SetParent(hider) end
    cb:SetAlpha(0)                      -- Blizzard cast bar keeps running, invisibly

    -- health bar
    hp:SetStatusBarTexture(db.texture)
    Backdrop(hp)
    hp.pct = hp:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    hp.pct:SetPoint("RIGHT", hp, "RIGHT", -2, 0)
    hp.pct:SetTextColor(1, 1, 1)
    hp:HookScript("OnValueChanged", UpdateHealthText)

    local nm = hp:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    nm:SetPoint("LEFT", hp, "LEFT", 2, 0)
    nm:SetJustifyH("LEFT"); nm:SetJustifyV("MIDDLE")
    nm:SetNonSpaceWrap(false)
    nm:SetTextColor(1, 1, 1)
    f.myName = nm

    local hl = hp:CreateTexture(nil, "OVERLAY")
    hl:SetTexture(1, 1, 1, 0.18)
    hl:SetAllPoints(hp)
    hl:SetBlendMode("ADD")
    hl:Hide()
    f.myHL = hl

    f.raidIcon = raidIcon
    raidIcon:ClearAllPoints()
    raidIcon:SetPoint("LEFT", hp, "RIGHT", 4, 0)
    raidIcon:SetWidth(16); raidIcon:SetHeight(16)

    -- pet plates: just the name, centred where the health bar was
    local onlyName = f:CreateFontString(nil, "OVERLAY")
    onlyName:SetPoint("CENTER", f, "CENTER", 0, 0)
    onlyName:SetJustifyH("CENTER"); onlyName:SetJustifyV("MIDDLE")
    onlyName:SetNonSpaceWrap(false)
    onlyName:SetTextColor(1, 1, 1)
    onlyName:Hide()
    f.onlyName = onlyName

    -- totem plates: just the totem's spell icon
    local tf = CreateFrame("Frame", nil, f)
    tf:SetPoint("CENTER", f, "CENTER", 0, 0)
    Backdrop(tf):SetTexture(0, 0, 0, 1)
    tf.tex = tf:CreateTexture(nil, "ARTWORK")
    tf.tex:SetAllPoints()
    tf.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    tf:Hide()
    f.totemFrame = tf

    -- battleground healer mark, left of the health bar
    local hi = f:CreateTexture(nil, "OVERLAY")
    hi:SetPoint("RIGHT", hp, "LEFT", -4, 0)
    hi:SetTexture("Interface\\AddOns\\HUI\\media\\role_healer")
    hi:Hide()
    f.healerIcon = hi

    -- our cast bar
    local cast = CreateFrame("StatusBar", nil, f)
    cast:SetStatusBarTexture(db.texture)
    cast:SetPoint("TOP", hp, "BOTTOM", 0, -1)
    Backdrop(cast)
    cast.text = cast:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    cast.text:SetPoint("LEFT", cast, "LEFT", 2, 0)
    cast.text:SetJustifyH("LEFT"); cast.text:SetJustifyV("MIDDLE")
    cast.text:SetNonSpaceWrap(false)
    cast.time = cast:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    cast.time:SetPoint("RIGHT", cast, "RIGHT", -2, 0)
    cast:Hide()
    f.cast = cast

    local ci = CreateFrame("Frame", nil, f)
    ci:SetPoint("TOPRIGHT", hp, "TOPLEFT", -3, 0)
    Backdrop(ci):SetTexture(0, 0, 0, 1)
    f.castIconTex = ci:CreateTexture(nil, "ARTWORK")
    f.castIconTex:SetAllPoints()
    f.castIconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ci:Hide()
    f.castIcon = ci

    cb.plate = f
    cb:HookScript("OnShow", CastOnShow)
    cb:HookScript("OnHide", CastOnHide)
    cb:HookScript("OnValueChanged", CastOnValue)

    f:HookScript("OnShow", PlateOnShow)
    f:HookScript("OnHide", PlateOnHide)

    plates[#plates + 1] = f
    if f:IsShown() then
        PlateOnShow(f)
        if cb:IsShown() then CastOnShow(cb) end
    end
end

local function ScanChildren()
    local n = WorldFrame:GetNumChildren()
    if n == numChildren then return end
    for i = numChildren + 1, n do
        local f = select(i, WorldFrame:GetChildren())
        if f and not f.hp and not f:GetName() then
            local r = f:GetRegions()
            if r and r:GetObjectType() == "Texture" then
                local tex = r:GetTexture()
                if tex == FLASH_TEX then
                    StylePlate(f)
                elseif tex == BUBBLE_TEX then
                    A:SetStrataSafe(f, "BACKGROUND")   -- chat bubbles behind plates
                end
            end
        end
    end
    numChildren = n
end

------------------------------------------------------------------------
-- Health bar colour
------------------------------------------------------------------------
function UpdateColor(p)
    local hp = p.hp
    local r, g, b = hp:GetStatusBarColor()
    if not p.sr or abs(r - p.sr) > 0.02 or abs(g - p.sg) > 0.02 or abs(b - p.sb) > 0.02 then
        p.br, p.bg, p.bb = r, g, b
        if r > 0.9 and g < 0.2 and b < 0.2 then
            p.reaction = 1
        elseif r > 0.9 and g > 0.9 and b < 0.2 then
            p.reaction = 2
        else
            p.reaction = 0
        end
        p.sr, p.sg, p.sb = r, g, b
    end

    local c
    if db.aggroOn and p.reaction > 0 and p.glow:IsShown() then
        local gr, gg = p.glow:GetVertexColor()
        if gr > 0.9 and gg < 0.7 then c = db.aggroColor end
    end
    if not c and db.customColors then
        if p.reaction == 1 then c = db.hostileColor
        elseif p.reaction == 2 then c = db.neutralColor end
    end

    local nr, ng, nb
    if c then nr, ng, nb = c[1], c[2], c[3] else nr, ng, nb = p.br, p.bg, p.bb end
    if nr ~= p.sr or ng ~= p.sg or nb ~= p.sb then
        hp:SetStatusBarColor(nr, ng, nb)
        p.sr, p.sg, p.sb = nr, ng, nb
    end
end

------------------------------------------------------------------------
-- Rendering
------------------------------------------------------------------------
local function SortById(a, b) return a.id < b.id end

-- guid given: list is that mob's own table (expired entries are pruned)
-- guid nil:   list is a shared "consensus" list (read only)
local function Render(p, list, guid, now)
    local n = 0
    for id, a in pairs(list) do
        if a.expires > 0 and a.expires <= now then
            if guid then list[id] = nil end
        else
            n = n + 1
            sortBuf[n] = a
        end
    end
    if n == 0 and guid then auras[guid] = nil end
    for i = n + 1, #sortBuf do sortBuf[i] = nil end
    if n > 1 then sort(sortBuf, SortById) end
    if n > MAX_ICONS then n = MAX_ICONS end

    for i = 1, n do
        local a = sortBuf[i]
        local icon = p.icons[i] or CreateIcon(p, i)
        if icon.spell ~= a then
            icon.spell = a
            icon.tex:SetTexture(a.icon)
            icon.lastSec = nil
        end
        if a.expires > 0 then
            local left = a.expires - now
            local sec = left >= 60 and -ceil(left / 60) or ceil(left)
            if sec ~= icon.lastSec then
                icon.lastSec = sec
                icon.time:SetText(sec < 0 and (-sec .. "m") or sec)
            end
        elseif icon.lastSec ~= false then
            icon.lastSec = false
            icon.time:SetText("")
        end
        local c = a.count or 0
        if c ~= icon.lastCount then
            icon.lastCount = c
            icon.count:SetText(c > 1 and c or "")
        end
        icon:Show()
    end
    for i = n + 1, p.numShown do p.icons[i]:Hide() end
    p.numShown = n
end

local function AssignGUID(p, guid)
    if p.guid == guid then return end
    for i = 1, #plates do
        if plates[i].guid == guid then plates[i].guid = nil end
    end
    p.guid, p.guidName = guid, p.nameText:GetText()
end

-- best match: same name & max health, health dropped by the least
-- (at most 10%); refuse when two different mobs match equally well
local function TryRestore(p, now)
    local nm = p.nameText:GetText()
    if not nm then return end
    local hp = p.hp:GetValue()
    local _, mx = p.hp:GetMinMaxValues()
    local best, bestDrop, tie
    for i = 1, MEM_SIZE do
        local r = mem[i]
        if r.t > 0 and now - r.t < MEM_TTL and r.name == nm and r.max == mx and auras[r.guid] then
            local drop = r.hp - hp
            if drop >= 0 and drop <= mx * 0.1 then
                if not best or drop < bestDrop then
                    best, bestDrop, tie = r, drop, false
                elseif drop == bestDrop and r.guid ~= best.guid then
                    tie = true
                end
            end
        end
    end
    if not best or tie then return end
    for i = 1, #plates do
        local o = plates[i]
        if o ~= p and o.guid == best.guid and o:IsShown() then return end
    end
    AssignGUID(p, best.guid)
    best.t = 0
end

-- Same-name mobs we can't tell apart: if EVERY mob of that name you have
-- hit recently carries a debuff of yours (e.g. diseases spread with
-- Pestilence), show it on all unidentified plates of that name. Only if you
-- have hit at least as many such mobs as there are visible plates of that
-- name, so a mob you never touched can't show your debuffs. Timer shown is
-- the soonest expiry among them.
local function Consensus(nm, now)
    local c = consensus[nm]
    if c ~= nil then return c end
    consensus[nm] = false
    local set = known[nm]
    if not set then return false end
    local k, first = 0, nil
    for g, t in pairs(set) do
        if now - t > 60 then
            set[g] = nil
        else
            if not auras[g] then return false end
            k = k + 1
            first = first or g
        end
    end
    if k == 0 or k < (nameCount[nm] or 0) then return false end
    local list = consPool[nm]
    if list then wipe(list) else list = {}; consPool[nm] = list end
    for id, a in pairs(auras[first]) do
        local best = a
        for g in pairs(set) do
            local o = auras[g][id]
            if not o then best = nil break end
            if o.expires > 0 and (best.expires == 0 or o.expires < best.expires) then best = o end
        end
        if best then list[id] = best end
    end
    if next(list) then
        consensus[nm] = list
        return list
    end
    return false
end

local elapsedAcc = 0
local function OnUpdate(_, elapsed)
    if not db then return end
    -- every frame, but cheap: style new plates instantly, recolour fresh ones
    ScanChildren()
    if numFresh > 0 then
        local now = GetTime()
        for i = numFresh, 1, -1 do
            local p = fresh[i]
            if p:IsShown() then
                UpdateColor(p)
                if not p.guid and now - memLast < MEM_TTL then TryRestore(p, now) end
            end
            if now > p.freshUntil or not p:IsShown() then
                p.freshUntil = nil
                fresh[i] = fresh[numFresh]; fresh[numFresh] = nil
                numFresh = numFresh - 1
            end
        end
    end

    elapsedAcc = elapsedAcc + elapsed
    if elapsedAcc < UPDATE_RATE then return end
    elapsedAcc = 0

    local now = GetTime()
    if inBG and now >= healerScanAt then
        healerScanAt = now + 3
        ScanBGHealers()
    end
    local tGUID = UnitExists("target") and UnitGUID("target")
    local mGUID = UnitExists("mouseover") and UnitGUID("mouseover")

    wipe(nameCount)
    wipe(consensus)
    for i = 1, #plates do
        local p = plates[i]
        if p:IsShown() then
            local nm = p.nameText:GetText()
            if nm then nameCount[nm] = (nameCount[nm] or 0) + 1 end
        end
    end

    for i = 1, #plates do
        local p = plates[i]
        if p:IsShown() then
            local nm = p.nameText:GetText()
            if nm ~= p.shownName then
                p.shownName = nm
                FitText(p.myName, nm, NameMaxWidth())
            end
            if p.guid and p.guidName ~= nm then p.guid = nil end
            if p.unit then                       -- awesome_wotlk: exact identity
                local g = UnitGUID(p.unit)
                if g then
                    AssignGUID(p, g)
                    -- refresh exact timers/stacks every 0.5s, only on mobs with your debuffs
                    if auras[g] and (not p.nextScan or now >= p.nextScan) then
                        p.nextScan = now + 0.5
                        ScanUnit(p.unit)
                    end
                end
            end

            local hovered = p.highlight:IsShown()
            if hovered then p.myHL:Show() else p.myHL:Hide() end

            if tGUID and p:GetAlpha() > 0.99 then AssignGUID(p, tGUID) end
            if mGUID and hovered then AssignGUID(p, mGUID) end

            local guid, list = p.guid, nil
            if not guid and nm then
                guid = playerGUIDs[nm]
                if guid then
                    AssignGUID(p, guid)
                else
                    list = Consensus(nm, now)
                    if not list and NPC_NAME_FALLBACK and nameCount[nm] == 1 then
                        guid = npcGUIDs[nm]
                    end
                end
            end
            if guid then list = auras[guid] end

            CheckHidden(p)
            UpdateColor(p)

            if p.holdUntil and now >= p.holdUntil then HideCast(p) end

            if p.npMode ~= "normal" then
                if p.numShown > 0 then HideIcons(p) end
            elseif list then
                Render(p, list, guid, now)
            elseif p.numShown > 0 then
                HideIcons(p)
            end
        end
    end
end

------------------------------------------------------------------------
-- awesome_wotlk (https://github.com/FrostAtom/awesome_wotlk): nameplates
-- become units ("nameplateN") via NAME_PLATE_UNIT_ADDED/REMOVED and
-- C_NamePlate.GetNamePlateForUnit. Each plate then knows its exact GUID.
------------------------------------------------------------------------
-- The Warmane fork (iTargetingFrames_warmane / keoo88) publishes plain data
-- tables from AwesomeWotlkLib.dll: AW_NamePlates["nameplateN"] = native plate
-- frame (the same WorldFrame child we style). C_NamePlate there is only a Lua
-- shim from the AWNamePlateAPI addon, so read the dll's table directly and
-- fall back to C_NamePlate for upstream awesome_wotlk.
local function DetectAwesome()
    MDP.awesome = type(rawget(_G, "AW_NamePlates")) == "table"
        or (C_NamePlate and C_NamePlate.GetNamePlateForUnit) and true or false
    return MDP.awesome
end
DetectAwesome()

local function TryStyle(f)
    if f and not f.hp and not f:GetName() then
        local r = f:GetRegions()
        if r and r.GetTexture and r:GetTexture() == FLASH_TEX then StylePlate(f) end
    end
    return f and f.hp and f
end

function PlateForUnit(unit)
    local t = rawget(_G, "AW_NamePlates")
    local f = type(t) == "table" and t[unit]
    if not f and C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        f = C_NamePlate.GetNamePlateForUnit(unit)
    end
    if not f then return end
    ScanChildren()
    if TryStyle(f) then return f end
    for i = 1, select("#", f:GetChildren()) do          -- plate wrapped in a base frame
        local c = select(i, f:GetChildren())
        if TryStyle(c) then return c end
    end
end

------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------

local APPLY = { SPELL_AURA_APPLIED = true, SPELL_AURA_REFRESH = true }
local DOSE  = { SPELL_AURA_APPLIED_DOSE = true, SPELL_AURA_REMOVED_DOSE = true }
local GONE  = { SPELL_AURA_REMOVED = true, SPELL_AURA_BROKEN = true, SPELL_AURA_BROKEN_SPELL = true }
local DEATH = { UNIT_DIED = true, UNIT_DESTROYED = true }
local CASTS = { SPELL_CAST_START = true, SPELL_CAST_SUCCESS = true }

-- "Is the source me?" Warmane sends your GUID; AzerothCore can send a zero
-- GUID with only your name. The flags (mine + player character, 0x401) are
-- set on both and match only you - not pets, not bots, not other players.
local AFF_MINE  = COMBATLOG_OBJECT_AFFILIATION_MINE or 0x1
local playerName
local function IsMe(guid, flags, name)
    if guid == playerGUID then return true end
    if name and name == playerName then return true end   -- names are unique per realm
    return flags and band(flags, AFF_MINE) > 0 and band(flags, PLAYER_FLAG) > 0
end

------------------------------------------------------------------------
-- Ownership when the server doesn't send the caster's GUID
-- (AzerothCore: every aura event says "you"). Then a debuff only counts as
-- yours if it's a spell of your class AND you just acted.
------------------------------------------------------------------------
-- Debuffs your abilities apply that aren't in the spellbook, by spell ID so
-- the client gives us the names in its own language.
local INDIRECT = {
    DEATHKNIGHT = { 55095, 55078, 50510, 51735, 50536, 55741, 50436 }, -- Frost Fever, Blood Plague, Crypt Fever, Ebon Plague, Unholy Blight, Desecration, Icy Clutch
    WARLOCK     = { 17800, 32386, 18118 },                             -- Shadow Mastery, Shadow Embrace, Aftermath
    PRIEST      = { 33198, 48301 },                                    -- Misery, Mind Trauma
    MAGE        = { 12579, 22959, 12654, 12494, 7321, 12355 },         -- Winter's Chill, Improved Scorch, Ignite, Frostbite, Chilled, Impact
    HUNTER      = { 63468, 19185, 35101, 3355, 13797, 13812, 13810 },  -- Piercing Shots, Entrapment, Concussive Barrage, traps
    ROGUE       = { },
    PALADIN     = { 21183, 31803, 53742, 67, 61840 },                  -- Heart of the Crusader, Holy Vengeance, Blood Corruption, Vindication, Righteous Vengeance
    WARRIOR     = { 12721, 46857, 30069, 23694 },                      -- Deep Wounds, Trauma, Blood Frenzy, Improved Hamstring
    SHAMAN      = { 8034, 3600 },                                      -- Frostbrand Attack, Earthbind
    DRUID       = { 58181, 60433, 9007 },                              -- Infected Wounds, Earth and Moon, Pounce Bleed
}
-- rogue poisons: ranked names ("Deadly Poison IX") start with the base name
local POISONS = { 2818, 13218, 3409, 5760 }   -- Deadly, Wound, Crippling, Mind-numbing
local poisonNames = {}
local myClass
local indirectSet = {}
local bookSet, bookDirty = {}, true
local seenMyCast, lastMyAction = false, 0

-- real spellbook scan (GetSpellInfo(name) can answer for spells you don't know)
local function InBook(name)
    if bookDirty then
        wipe(bookSet)
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, num = GetSpellTabInfo(tab)
            for i = offset + 1, offset + num do
                local n = GetSpellName(i, BOOKTYPE_SPELL or "spell")
                if n then bookSet[n] = true end
            end
        end
        bookDirty = false
    end
    return bookSet[name] == true
end

local function LikelyMine(name, now)
    local indirect = indirectSet[name]
    if not indirect and myClass == "ROGUE" then
        for i = 1, #poisonNames do
            if name:find(poisonNames[i], 1, true) then indirect = true break end
        end
    end
    if indirect then
        return now - lastMyAction < 2
    end
    if InBook(name) then
        -- always require your own cast of it (test characters can know every
        -- class's spells, so "in the spellbook" alone proves nothing)
        local m = myCast[name]
        return m ~= nil and now - m < CAST_WINDOW
    end
    return false
end

local function OnCombatLog(_, event, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, spellId, spellName, _, auraType, amount)
    NoteMinionFlags(srcGUID, srcName, srcFlags)
    NoteMinionFlags(dstGUID, dstName, dstFlags)
    local fromMe = IsMe(srcGUID, srcFlags, srcName)
    if fromMe and event:sub(1, 10) ~= "SPELL_AURA" then lastMyAction = GetTime() end
    if CASTS[event] then
        if event == "SPELL_CAST_SUCCESS" and spellName then
            if fromMe then myCast[spellName] = GetTime(); seenMyCast = true
            else otherCast[spellName] = GetTime() end
        end
        -- remembered briefly so plate cast bars can show the spell name
        if srcGUID and not fromMe and srcGUID ~= ZERO_GUID then
            local now = GetTime()
            if not castTime[srcGUID] then
                castEntries = castEntries + 1
                if castEntries > 2000 then
                    wipe(castName); wipe(castTime); wipe(castNameN); wipe(castTimeN); wipe(castSpell); wipe(castSpellN)
                    castEntries = 0
                end
            end
            castName[srcGUID], castTime[srcGUID], castSpell[srcGUID] = spellName, now, spellId
            local n = StripRealm(srcName)
            if n then castNameN[n], castTimeN[n], castSpellN[n] = spellName, now, spellId end
        end
        return
    end
    if DEATH[event] then
        auras[dstGUID] = nil
        local set = dstName and known[dstName]
        if set then set[dstGUID] = nil end
        return
    end
    -- remember hostile NPCs you hit, by name (for same-name consensus)
    if fromMe and dstName and dstGUID ~= playerGUID and dstGUID ~= ZERO_GUID
       and band(dstFlags, PLAYER_FLAG) == 0 and band(dstFlags, FRIENDLY_FLAG) == 0 then
        local set = known[dstName]
        if not set then set = {}; known[dstName] = set end
        set[dstGUID] = GetTime()
    end
    if not fromMe or auraType ~= "DEBUFF" or dstGUID == ZERO_GUID then return end

    if APPLY[event] then
        if Blacklisted(spellName) then return end
        -- some servers (bots / AzerothCore) send other players' auras with
        -- you as the caster. Cast events carry the real caster: if someone
        -- else just cast this spell and you didn't, it isn't yours.
        local now = GetTime()
        if band(dstFlags, FRIENDLY_FLAG) > 0 then return end      -- debuffs on your own side don't matter
        local exact = srcGUID == playerGUID and srcGUID ~= ZERO_GUID
        if exact then serverReliable = true end
        if not exact and not LikelyMine(spellName, now) then
            return
        end
        local o, m = otherCast[spellName], myCast[spellName]
        if o and now - o < CAST_WINDOW and not (m and now - m < CAST_WINDOW) then
            return
        end
        local list = auras[dstGUID]
        if not list then list = {}; auras[dstGUID] = list end
        local a = list[spellId]
        if not a and list[spellName] then             -- scanned earlier without a spell ID
            a = list[spellName]
            list[spellName] = nil
            a.id = spellId
            list[spellId] = a
        end
        if not a then
            a = { id = spellId, count = 0 }
            list[spellId] = a
        end
        if event == "SPELL_AURA_APPLIED" then a.count = 0 end
        a.name = spellName
        a.icon = select(3, GetSpellInfo(spellId))
        local d = durCache[spellId] or 0
        a.duration = d
        a.expires  = d > 0 and (GetTime() + d) or 0

        local name = StripRealm(dstName)
        if name then
            if band(dstFlags, PLAYER_FLAG) > 0 then
                playerGUIDs[name] = dstGUID
            else
                npcGUIDs[name] = dstGUID
            end
        end
    elseif DOSE[event] then
        local list = auras[dstGUID]
        local a = list and (list[spellId] or list[spellName])
        if a then a.count = amount or 0 end
    elseif GONE[event] then
        RemoveAura(dstGUID, spellId, spellName)
    end
end

local function ReadPlayer()
    playerGUID = UnitGUID("player")
    playerName = UnitName("player")
    local _, cls = UnitClass("player")
    myClass = cls
    wipe(indirectSet); wipe(poisonNames)
    for _, id in ipairs(INDIRECT[cls] or {}) do
        local n = GetSpellInfo(id)
        if n then indirectSet[n] = true end
    end
    if cls == "ROGUE" then
        for _, id in ipairs(POISONS) do
            local n = GetSpellInfo(id)
            if n then poisonNames[#poisonNames + 1] = n end
        end
    end
    bookDirty = true
    DetectAwesome()
end

local function OnEvent(_, event, ...)
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        OnCombatLog(...)
    elseif event == "UNIT_AURA" then
        local unit = ...
        if unit == "target" or unit == "focus" or unit == "mouseover"
           or (MDP.awesome and unit:find("^nameplate")) then
            ScanUnit(unit)
        end
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        MDP.awesome = true
        local unit = ...
        NoteMinionUnit(unit)
        local p = PlateForUnit(unit)
        if p then
            p.unit = unit
            local g = UnitGUID(unit)
            if g then AssignGUID(p, g) end
            ScanUnit(unit)
        end
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local unit = ...
        for i = 1, #plates do
            if plates[i].unit == unit then plates[i].unit = nil end
        end
    elseif event == "PLAYER_TARGET_CHANGED" then
        NoteMinionUnit("target")
        ScanUnit("target")
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        NoteMinionUnit("mouseover")
        ScanUnit("mouseover")
    elseif event == "PLAYER_FOCUS_CHANGED" then
        NoteMinionUnit("focus")
        ScanUnit("focus")
    elseif event == "UNIT_PET" or event == "PARTY_MEMBERS_CHANGED" or event == "RAID_ROSTER_UPDATE" then
        ScanGroupMinions()
    elseif event == "PLAYER_REGEN_ENABLED" then
        local now = GetTime()
        for guid, list in pairs(auras) do
            for id, a in pairs(list) do
                if a.expires > 0 and a.expires <= now then list[id] = nil end
            end
            if not next(list) then auras[guid] = nil end
        end
        wipe(npcGUIDs); wipe(known); wipe(consPool); wipe(myCast); wipe(otherCast)
        wipe(castName); wipe(castTime); wipe(castNameN); wipe(castTimeN); wipe(castSpell); wipe(castSpellN)
        castEntries = 0
    elseif event == "PLAYER_ENTERING_WORLD" then
        ReadPlayer()
        ScanGroupMinions()
        UpdateBGState()
        if inBG then ScanBGHealers(); healerScanAt = GetTime() + 3 end
    elseif event == "SPELLS_CHANGED" then
        bookDirty = true
        wipe(auras); wipe(npcGUIDs); wipe(known); wipe(consPool)
    end
end

------------------------------------------------------------------------
-- HUI module
------------------------------------------------------------------------
-- the standalone addon styles the same plates: only one of the two can run
local function StandaloneOn()
    local name, _, _, enabled = GetAddOnInfo("Hplates")
    return name and enabled and true or false
end

function A:BuildNameplates()
    if self.plateDriver then return end
    if StandaloneOn() then
        local note = CreateFrame("Frame")
        note:RegisterEvent("PLAYER_ENTERING_WORLD")
        note:SetScript("OnEvent", function(f)
            f:UnregisterAllEvents()
            A:Print("the separate Hplates addon is on, so HUI's own nameplates are off. Disable Hplates in the AddOns list to use HUI's.")
        end)
        return
    end
    UseDB()
    ReadPlayer()   -- (also on entering the world; this covers a late build)

    local ev = CreateFrame("Frame")
    self.plateDriver = ev
    ev:SetScript("OnUpdate", A:PerfWrap("Nameplates: update", OnUpdate))
    ev:SetScript("OnEvent", A:PerfWrap("Nameplates: events", OnEvent))
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "COMBAT_LOG_EVENT_UNFILTERED", "UNIT_AURA",
        "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_FOCUS_CHANGED",
        "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED",
        "UNIT_PET", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE" }) do
        ev:RegisterEvent(e)
    end
    -- without the dll these events don't exist and RegisterEvent would error
    pcall(ev.RegisterEvent, ev, "NAME_PLATE_UNIT_ADDED")
    pcall(ev.RegisterEvent, ev, "NAME_PLATE_UNIT_REMOVED")
    self:RefreshNameplates()
end

-- settings changed (or loaded)
function A:RefreshNameplates()
    UseDB()
    if self.platePreview and self.platePreview:IsVisible() then self.platePreview.Refresh() end
    if not self.plateDriver then return end
    MDP.PurgeBlacklisted()
    MDP.ApplyLayout()
    MDP.ApplyTexture()
    MDP.RefreshCastColors()
    UpdateBGState()
    if inBG then ScanBGHealers(); healerScanAt = GetTime() + 3 end
    MDP.RefreshHiddenPlates()
    -- the game's own switches: enemy plates, casts on them (the cast bar mirrors
    -- the game's, so it has to be on) and spreading. Only when they differ.
    local function CVar(name, v)
        local cur = GetCVar(name)
        if cur and cur ~= v then SetCVar(name, v) end
    end
    CVar("nameplateShowEnemies", db.showEnemies and "1" or "0")
    CVar("showVKeyCastbar", "1")
    CVar("spreadnameplates", db.stack and "1" or "0")
end

local function Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

-- hidden debuffs: spell name or spell ID (stored by name, covers all ranks)
function A:BlacklistPlateAura(name, add)
    name = Trim(name)
    if name == "" then return end
    UseDB()
    local id = add and tonumber(name)
    if id then
        name = GetSpellInfo(id)
        if not name then return self:Print("unknown spell ID: " .. id) end
    end
    db.blacklist[lower(name)] = add and name or nil
    self:RefreshNameplates()
end

-- hidden plates: NPC name or NPC ID. Removing takes the stored key.
function A:BlacklistPlate(name, add)
    name = Trim(name)
    if name == "" then return end
    UseDB()
    if add then
        local id = tonumber(name)
        if id then db.npBlacklist["#" .. id] = "NPC ID " .. id
        else db.npBlacklist[lower(name)] = name end
    else
        db.npBlacklist[lower(name)] = nil
    end
    self:RefreshNameplates()
end

-- bar textures / fonts for the options: the game's, plus LibSharedMedia's when
-- another addon brings it
function A:PlateMedia(kind)
    local out, seen
    if kind == "font" then
        out = {
            { false, "Default (client)" },
            { "Fonts\\FRIZQT__.TTF", "Friz Quadrata" },
            { "Fonts\\ARIALN.TTF", "Arial Narrow" },
            { "Fonts\\skurri.ttf", "Skurri" },
            { "Fonts\\MORPHEUS.ttf", "Morpheus" },
        }
    else
        out = {
            { A.defaults.nameplates.texture, "Hplates Smooth" },
            { "Interface\\TargetingFrame\\UI-StatusBar", "Blizzard" },
            { "Interface\\RaidFrame\\Raid-Bar-Hp-Fill", "Blizzard Raid" },
            { "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar", "Skills Bar" },
            { "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill", "Bar Fill" },
            { "Interface\\Buttons\\WHITE8X8", "Flat" },
        }
    end
    seen = {}
    for _, o in ipairs(out) do if o[1] then seen[lower(o[1])] = true end end
    local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
    if LSM then
        for _, name in ipairs(LSM:List(kind)) do
            local path = LSM:Fetch(kind, name, true)
            if path and not seen[lower(path)] then
                seen[lower(path)] = true
                out[#out + 1] = { path, name }
            end
        end
    end
    return out
end

-- /hui plates: what is known about your target's plate
function A:PlateDebug()
    if not self.plateDriver then return self:Print("HUI's nameplates are off.") end
    local g = UnitExists("target") and UnitGUID("target")
    local found
    for i = 1, #plates do
        if g and plates[i].guid == g and plates[i]:IsShown() then found = plates[i] end
    end
    self:Print("target " .. tostring(UnitName("target")) .. "  guid " .. tostring(g) .. "  plate "
        .. (found and ("found, " .. found.numShown .. " debuff icons") or "none")
        .. "  awesome_wotlk " .. (MDP.awesome and "yes" or "no"))
    for _, a in pairs(g and auras[g] or {}) do self:Print("  yours: " .. tostring(a.name)) end
end

------------------------------------------------------------------------
-- Animated preview plate
------------------------------------------------------------------------
local MOCK_DEBUFFS = {
    { "Interface\\Icons\\Spell_Shadow_AbominationExplosion", 18, 0 },
    { "Interface\\Icons\\Spell_Shadow_UnstableAffliction_3", 15, 0 },
    { "Interface\\Icons\\Spell_Shadow_CurseOfSargeras",      24, 0 },
    { "Interface\\Icons\\Spell_Shadow_ShadowWordPain",       12, 3 },
}
local RED = { 1, 0, 0 }
local PREVIEW_H, PREVIEW_SCALE = 170, 1.5
local mock

local function BarBackdrop(frame, a)
    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(0, 0, 0, a or 0.85)
    bg:SetPoint("TOPLEFT", -1, 1); bg:SetPoint("BOTTOMRIGHT", 1, -1)
    return bg
end

local function MockFS(parent)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    MDP.SF(fs, 9)
    return fs
end

local function CreateMock(box)
    mock = CreateFrame("Frame", nil, box)
    mock:SetScale(PREVIEW_SCALE)
    mock:SetWidth(2); mock:SetHeight(2)
    mock:SetPoint("CENTER", box, "CENTER", 0, 0)

    local hp = CreateFrame("StatusBar", nil, mock)
    hp:SetMinMaxValues(0, 100)
    BarBackdrop(hp)
    hp.name = MockFS(hp)
    hp.name:SetPoint("LEFT", 2, 0)
    hp.name:SetJustifyH("LEFT"); hp.name:SetNonSpaceWrap(false)
    hp.pct = MockFS(hp)
    hp.pct:SetPoint("RIGHT", -2, 0)
    mock.hp = hp

    local cast = CreateFrame("StatusBar", nil, mock)
    cast:SetMinMaxValues(0, 1)
    cast:SetPoint("TOP", hp, "BOTTOM", 0, -1)
    BarBackdrop(cast)
    cast.text = MockFS(cast)
    cast.text:SetPoint("LEFT", 2, 0)
    cast.text:SetJustifyH("LEFT"); cast.text:SetNonSpaceWrap(false)
    cast.time = MockFS(cast)
    cast.time:SetPoint("RIGHT", -2, 0)
    mock.cast = cast

    local ci = CreateFrame("Frame", nil, mock)
    ci:SetPoint("TOPRIGHT", hp, "TOPLEFT", -3, 0)
    BarBackdrop(ci, 1)
    ci.tex = ci:CreateTexture(nil, "ARTWORK")
    ci.tex:SetAllPoints()
    ci.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    mock.ci = ci

    mock.icons = {}
    for i, d in ipairs(MOCK_DEBUFFS) do
        local f = CreateFrame("Frame", nil, mock)
        BarBackdrop(f, 1)
        f.tex = f:CreateTexture(nil, "ARTWORK")
        f.tex:SetAllPoints()
        f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        f.tex:SetTexture(d[1])
        f.time = MockFS(f)
        f.time:SetPoint("CENTER")
        f.count = MockFS(f)
        f.count:SetPoint("BOTTOMRIGHT", 1, 0)
        mock.icons[i] = f
    end

    local acc, t = 0, 0
    mock:SetScript("OnUpdate", function(self, el)
        acc = acc + el
        if acc < 0.03 then return end
        t = t + acc; acc = 0
        hp:SetValue(100 - (t * 3) % 90)
        hp.pct:SetText(string.format("%.1f%%", hp:GetValue()))
        local c
        if db.aggroOn and math.floor(t / 5) % 2 == 1 then c = db.aggroColor
        elseif db.customColors then c = db.hostileColor
        else c = RED end
        hp:SetStatusBarColor(c[1], c[2], c[3])

        -- cast cycle: kickable / interrupted / not kickable
        local k, ph, dur = math.floor(t / 3.6) % 3, t % 3.6, 2.4
        local show = true
        if k == 1 and ph >= 1.3 then
            if ph < 2.3 then
                c = db.interruptColor
                cast:SetValue(1)
                cast.text:SetText(INTERRUPTED or "Interrupted")
                cast.time:SetText("")
            else
                show = false
            end
        elseif ph < dur then
            c = (k == 2) and db.shieldColor or db.castColor
            cast:SetValue(ph / dur)
            cast.text:SetText(k == 2 and (GetSpellInfo(69057) or "Bone Spike Graveyard")
                                     or (GetSpellInfo(686) or "Shadow Bolt"))
            cast.time:SetText(string.format("%.1f", dur - ph))
            ci.tex:SetTexture(k == 2 and "Interface\\Icons\\Ability_Warrior_BloodNova"
                                       or "Interface\\Icons\\Spell_Shadow_ShadowBolt")
        else
            show = false
        end
        if show then
            cast:SetStatusBarColor(c[1], c[2], c[3])
            cast:Show(); ci:Show()
        else
            cast:Hide(); ci:Hide()
        end

        for i, d in ipairs(MOCK_DEBUFFS) do
            local icon = self.icons[i]
            icon.time:SetText(math.ceil(d[2] - t % d[2]))
            icon.count:SetText(d[3] > 1 and d[3] or "")
        end
    end)
end

local function LayoutMock()
    if not mock then return end
    local w, h, ch, fs = db.width, db.height, db.castHeight, db.fontSize
    local col = h + 1 + ch + 3
    local hp, cast, ci = mock.hp, mock.cast, mock.ci

    hp:ClearAllPoints()
    hp:SetWidth(w); hp:SetHeight(h)
    hp:SetPoint("CENTER", mock, "CENTER", col / 2, -(db.iconSize / 2) + 2)
    hp:SetStatusBarTexture(db.texture)
    MDP.SF(hp.name, fs)
    hp.name:SetHeight(math.max(h, fs + 4))
    MDP.FitText(hp.name, "Training Dummy", MDP.NameMaxWidth())
    MDP.SF(hp.pct, fs)

    cast:SetWidth(w); cast:SetHeight(ch)
    cast:SetStatusBarTexture(db.texture)
    MDP.SF(cast.text, fs)
    cast.text:SetWidth(math.max(10, w - fs * 2.6 - 6))
    cast.text:SetHeight(math.max(ch, fs + 4))
    MDP.SF(cast.time, fs)

    local s = h + 1 + ch
    ci:SetWidth(s); ci:SetHeight(s)

    for i, f in ipairs(mock.icons) do
        f:SetWidth(db.iconSize); f:SetHeight(db.iconSize)
        f:ClearAllPoints()
        if i == 1 then
            f:SetPoint("BOTTOMLEFT", hp, "TOPLEFT", 0, 3)
        else
            f:SetPoint("LEFT", mock.icons[i - 1], "RIGHT", 2, 0)
        end
        MDP.SF(f.time, db.timerSize)
        MDP.SF(f.count, db.timerSize > 8 and db.timerSize - 2 or 6)
    end
end

function A:CreatePlatePreview(parent)
    UseDB()
    local box = CreateFrame("Frame", nil, parent)
    box:SetHeight(PREVIEW_H)
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(box)
    bg:SetTexture(0.13, 0.14, 0.17, 1)
    CreateMock(box)
    box.Refresh = function() UseDB(); LayoutMock() end
    box:SetScript("OnShow", box.Refresh)
    self.platePreview = box
    LayoutMock()
    return box
end
