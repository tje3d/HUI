-- HUI - DBM inside HUI, loaded only when needed
-- DBM (DBM-Warmane) normally ships as one addon per raid. Here its code is
-- stored inside HUI as compressed text (DBM\Data) and only unpacked and run
-- when it is needed: inside a dungeon / raid / battleground, when the Boss
-- Mods settings page or the test bars are used, or on /dbm. Until then it
-- costs only the compressed text. It can also be switched off completely
-- (see "On / off" below), so another DBM can be used instead.
--
-- DBM's calls to GetAddOnInfo, LoadAddOn, IsAddOnLoaded... were renamed at
-- build time to the HUIDBM_* versions below, which present each packed part
-- as a "virtual addon".

HUIDBM_private = {}

local real = {
    GetNumAddOns = GetNumAddOns, GetAddOnInfo = GetAddOnInfo, GetAddOnMetadata = GetAddOnMetadata,
    IsAddOnLoaded = IsAddOnLoaded, LoadAddOn = LoadAddOn, EnableAddOn = EnableAddOn,
}

local virtual, vlist = {}, {}
local locale = GetLocale()
local booted = false
local onLoad = {}

------------------------------------------------------------------------
-- On / off: HUI's DBM can be switched off (Boss Mods > "Use HUI's built-in
-- DBM") so a different DBM build (another server's) can be used instead. A
-- separately installed and enabled DBM-Core also turns it off by itself, as
-- two copies would fight over the same DBM globals.
------------------------------------------------------------------------
-- nil until HUI's saved settings are loaded, then false (on), "off" or "standalone"
local disabled = nil

-- HUI.toc lists DBM's saved variables so HUI's copy keeps its settings. The
-- game loads them into the same globals another DBM uses, so while HUI's copy
-- is off its own values are kept aside (HUIDB.dbmStash) and the other DBM's
-- values are put back; when it is switched on again they are restored.
-- (keep these in step with the SavedVariables lines in HUI.toc)
local SV_ACCOUNT = {
    "DBT_AllPersistentOptions", "DBM_AllSavedOptions", "DBM_MinimapIcon",
    "DBMAzeroth_AllSavedVars", "DBMChamberOfAspects_AllSavedVars", "DBMColiseum_AllSavedVars",
    "DBMEyeOfEternity_AllSavedVars", "DBMIcecrown_AllSavedVars", "DBMNaxx_AllSavedVars",
    "DBMOnyxia_AllSavedVars", "DBMPartyWotLK_AllSavedVars", "DBMPvP_AllSavedVars",
    "DBMUlduar_AllSavedVars", "DBMVoA_AllSavedVars", "DBMWorldEvents_AllSavedVars",
}
local SV_CHAR = {
    "DBM_UsedProfile", "DBM_UseDualProfile", "DBM_CharSavedRevision", "DBM_SavedOptions",
    "DBMAzeroth_SavedStats", "DBMChamberOfAspects_SavedStats", "DBMColiseum_SavedStats",
    "DBMEyeOfEternity_SavedStats", "DBMIcecrown_SavedStats", "DBMNaxx_SavedStats",
    "DBMOnyxia_SavedStats", "DBMPartyWotLK_SavedStats", "DBMUlduar_SavedStats",
    "DBMVoA_SavedStats", "DBMWorldEvents_SavedStats",
}

-- this file runs before HUI's saved variables are loaded: whatever is in these
-- globals now belongs to a DBM that loaded before HUI
local before = {}
for _, k in ipairs(SV_ACCOUNT) do before[k] = _G[k] end
for _, k in ipairs(SV_CHAR) do before[k] = _G[k] end

local function Grab(list)
    local t = {}
    for _, k in ipairs(list) do t[k] = _G[k] end
    return t
end
local function Put(list, t)
    for _, k in ipairs(list) do _G[k] = t[k] end
end

local function StandaloneDBM()
    local ok, name, _, _, enabled = pcall(real.GetAddOnInfo, "DBM-Core")
    return ok and name and enabled and true or false
end

local function DecideOnOff()
    local db = type(HUIDB) == "table" and HUIDB or nil
    local bm = db and type(db.bm) == "table" and db.bm or nil
    if bm and bm.dbm == false then
        disabled = "off"
    elseif StandaloneDBM() then
        disabled = "standalone"
    else
        disabled = false
    end
    local who = (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")

    if disabled then
        if db then
            -- keep HUI's own DBM settings aside, once (later logins only see
            -- what the other DBM left in these globals)
            db.dbmStash = type(db.dbmStash) == "table" and db.dbmStash or {}
            local s = db.dbmStash
            s.chars = s.chars or {}
            if not s.account then s.account = Grab(SV_ACCOUNT) end
            if not s.chars[who] then s.chars[who] = Grab(SV_CHAR) end
        end
        -- give the other DBM back its own values
        Put(SV_ACCOUNT, before)
        Put(SV_CHAR, before)
        -- the packed code is never needed this session
        for _, v in ipairs(vlist) do v.blob = nil end
        onLoad = {}
        collectgarbage("collect")
    elseif db and type(db.dbmStash) == "table" then
        -- switched back on: HUI's DBM settings from before it was switched off
        local s = db.dbmStash
        if s.account then Put(SV_ACCOUNT, s.account); s.account = nil end
        if s.chars and s.chars[who] then Put(SV_CHAR, s.chars[who]); s.chars[who] = nil end
        if not s.account and not (s.chars and next(s.chars)) then db.dbmStash = nil end
    end
end

-- false while HUI's DBM may run; "off" (switched off in the settings) or
-- "standalone" (another DBM is installed and enabled) when it never does
function HUIDBM_IsDisabled() return disabled or false end

function HUIDBM_Register(name, meta, lod)
    local v = { name = name, meta = meta, lod = lod, loaded = false, priv = {} }
    virtual[name] = v
    vlist[#vlist + 1] = v
end

-- packed code: raw-deflate data in pieces, plus the files it holds
function HUIDBM_Blob(name, names, lens, pieces)
    local v = virtual[name]
    if v then v.blob = { names = names, lens = lens, pieces = pieces } end
end

local function Unpack(v)
    local b = v.blob
    if not b then return nil end
    v.blob = nil   -- the packed text is not needed again
    local LD = LibStub and LibStub("LibDeflate", true)
    if not LD then return nil, "LibDeflate missing" end
    local data = LD:DecompressDeflate(table.concat(b.pieces))
    if not data then return nil, "could not unpack " .. v.name end
    local files, pos = {}, 1
    for i, len in ipairs(b.lens) do
        files[i] = { b.names[i], data:sub(pos, pos + len - 1) }
        pos = pos + len
    end
    return files
end

local function Run(v, private)
    local files, err = Unpack(v)
    if not files then
        if err then geterrorhandler()("HUI DBM: " .. err) end
        return
    end
    for _, f in ipairs(files) do
        local fn, cerr = loadstring(f[2], "@Interface\\AddOns\\HUI\\DBM\\" .. f[1])
        if fn then
            local ok, rerr = pcall(fn, v.name, private or v.priv)
            if not ok then geterrorhandler()(rerr) end
        else
            geterrorhandler()(cerr)
        end
    end
end

------------------------------------------------------------------------
-- Virtual addon API (used by DBM's own code)
------------------------------------------------------------------------
local realIdx
local function RealList()
    if realIdx then return realIdx end
    realIdx = {}
    for i = 1, real.GetNumAddOns() do
        local n = real.GetAddOnInfo(i)
        if n and not n:find("^DBM%-") then realIdx[#realIdx + 1] = i end
    end
    return realIdx
end

local function Resolve(a)
    if type(a) == "number" then
        local r = RealList()
        if a <= #r then return nil, r[a] end
        return vlist[a - #r]
    end
    if type(a) == "string" then
        local v = virtual[a]
        if v then return v end
        if a:find("^DBM%-") then return false end
    end
    return nil, a
end

function HUIDBM_GetNumAddOns() return #RealList() + #vlist end

function HUIDBM_GetAddOnInfo(a)
    local v, r = Resolve(a)
    if v then
        return v.name, v.meta.Title or v.name, v.meta.Notes or "", 1, 1, nil, "INSECURE"
    elseif v == false or r == nil then
        return nil
    end
    local ok, a1, a2, a3, a4, a5, a6, a7 = pcall(real.GetAddOnInfo, r)
    if ok then return a1, a2, a3, a4, a5, a6, a7 end
end

function HUIDBM_GetAddOnMetadata(a, field)
    local v, r = Resolve(a)
    if v then
        return v.meta[field .. "-" .. locale] or v.meta[field]
    elseif v == false or r == nil then
        return nil
    end
    local ok, val = pcall(real.GetAddOnMetadata, r, field)
    if ok then return val end
end

function HUIDBM_IsAddOnLoaded(a)
    local v, r = Resolve(a)
    if v then return v.loaded and 1 or nil end
    if v == false or r == nil then return nil end
    return real.IsAddOnLoaded(r)
end

function HUIDBM_EnableAddOn(a)
    local v, r = Resolve(a)
    if v or v == false then return end
    return real.EnableAddOn(r)
end

function HUIDBM_LoadAddOn(a)
    local v, r = Resolve(a)
    if v == false then return nil, "MISSING" end
    if not v then return real.LoadAddOn(r) end
    if disabled then return nil, "DISABLED" end
    if not booted and not HUIDBM_Boot() then return nil, "DISABLED" end
    if v.loaded then return 1 end
    v.loaded = true
    Run(v)
    return 1
end

------------------------------------------------------------------------
-- Boot: unpack and start DBM
------------------------------------------------------------------------
function HUIDBM_IsBooted() return booted end

-- size of the packed DBM text still held (until DBM is unpacked), in KB
function HUIDBM_PackedKB()
    local n = 0
    for _, v in ipairs(vlist) do
        if v.blob then for _, piece in ipairs(v.blob.pieces) do n = n + #piece end end
    end
    return n / 1024
end

function HUIDBM_OnLoad(fn)
    if booted then pcall(fn) else onLoad[#onLoad + 1] = fn end
end

function HUIDBM_Boot()
    if booted then return true end
    if disabled ~= false then return false end   -- switched off (or settings not loaded yet)
    booted = true
    local t = debugprofilestop and debugprofilestop()
    local packed0 = HUIDBM_PackedKB()
    collectgarbage("collect")
    local m0 = collectgarbage("count")
    for _, name in ipairs({ "DBM-StatusBarTimers", "DBM-Core" }) do
        local v = virtual[name]
        if v then
            v.loaded = true
            Run(v, HUIDBM_private)
        end
    end
    if not DBM then return false end
    -- what DBM normally does when its addon finishes loading
    local ok, err = pcall(DBM.ADDON_LOADED, DBM, "DBM-Core")
    if not ok then geterrorhandler()(err) end
    -- libraries that wait for PLAYER_LOGIN / ADDON_LOADED, which already happened
    local AA = LibStub("AceAddon-3.0", true)
    if AA and AA.frame and AA.frame:GetScript("OnEvent") then
        pcall(AA.frame:GetScript("OnEvent"), AA.frame, "PLAYER_LOGIN")
    end
    local LGT = LibStub("LibGroupTalents-1.0", true)
    if LGT and LGT.PLAYER_LOGIN then pcall(LGT.PLAYER_LOGIN, LGT) end
    local icon = LibStub("LibDBIcon-1.0", true)
    if icon and not icon.loggedIn and icon.objects then
        icon.loggedIn = true
        for name, o in pairs(icon.objects) do
            if icon.Refresh then pcall(icon.Refresh, icon, name) end
            if o.Show then o:Show() end
        end
    end
    if DBM.PLAYER_ENTERING_WORLD then pcall(DBM.PLAYER_ENTERING_WORLD, DBM) end
    for _, fn in ipairs(onLoad) do
        local ok2, err2 = pcall(fn)
        if not ok2 then geterrorhandler()(err2) end
    end
    onLoad = {}
    collectgarbage("collect")
    -- (unpacking freed part of the packed text: add it back)
    HUIDBM_memKB = collectgarbage("count") - m0 + (packed0 - HUIDBM_PackedKB())
    if t and DEFAULT_CHAT_FRAME and HUIDB and HUIDB.bmDebug then
        DEFAULT_CHAT_FRAME:AddMessage(("HUI: boss mods loaded in %.0f ms"):format(debugprofilestop() - t))
    end
    return true
end

-- start automatically inside instances (dungeon, raid, battleground)
local function Check()
    if booted or disabled ~= false then return end
    local inInstance, kind = IsInInstance()
    if inInstance and (kind == "party" or kind == "raid" or kind == "pvp") then
        HUIDBM_Boot()
    end
end
-- /dbm works before DBM is loaded: load it, then pass the command on
-- (only while HUI's DBM is on: otherwise /dbm belongs to the other DBM)
local function RegisterSlash()
    SLASH_HUIDBM1 = "/dbm"
    SlashCmdList.HUIDBM = function(msg)
        HUIDBM_Boot()
        local h = SlashCmdList.DEADLYBOSSMODS
        if h then h(msg or "") end
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
f:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        -- HUI's saved settings (and DBM's saved variables) are in now. This
        -- frame was made before HUI's Init.lua, so it runs before HUI builds.
        if name ~= "HUI" then return end
        self:UnregisterEvent("ADDON_LOADED")
        DecideOnOff()
        if disabled then
            self:UnregisterAllEvents()
        else
            RegisterSlash()
        end
        return
    end
    Check()
    if booted then self:UnregisterAllEvents() end
end)
