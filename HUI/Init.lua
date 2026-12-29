-- HUI - Init + slash commands

local A = HUI

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" and name == "HUI" then
        A:LoadDB()
        A:ApplyGCPause()
        local _, class = UnitClass("player")
        local d = {
            PRIEST  = { Magic = true, Disease = true },
            PALADIN = { Magic = true, Poison = true, Disease = true },
            SHAMAN  = { Poison = true, Disease = true, Curse = true },
            DRUID   = { Curse = true, Poison = true },
            MAGE    = { Curse = true },
        }
        A.canDispel = d[class] or {}

        A:LockUIScale()
        A:HookColorPicker()
        A:RunOOC(function()
            local m = A.db.modules
            -- unit frames off: the game's own player / target / focus / target
            -- of target / pet / boss frames, in their own spots
            A.fontKey = "units"; if m.units ~= false then A:Safe("unit frames", function() A:BuildUnitFrames() end) end
            A:Safe("castbars", function() A:BuildCastbars() end)
            A:Safe("cooldown manager", function() A:BuildCDM() end)
            A.fontKey = "raid"; if m.raid then A:Safe("raid frames", function() A:BuildRaid() end) end
            A.fontKey = "units"; if m.party then A:Safe("party frames", function() A:BuildParty() end) end
            A:Safe("hide blizzard frames", function() A:HideBlizzard() end)
            if m.buffs then A:Safe("buffs", function() A:BuildBuffs() end) end
            if m.actionbars then A:Safe("action bars", function() A:BuildActionBars() end) end
            -- HUI's bag button only with HUI's action bars; off, the game's own
            -- bag buttons stay on its bar (the one-bag window still works)
            if m.actionbars then
                A:Safe("bag button", function() A:BuildBagButton() end)
            elseif m.bags then
                A:Safe("game bag buttons", function() A:UseGameBagButtons() end)
            end
            A.fontKey = "minimap"
            if m.minimap then
                A:Safe("minimap", function() A:BuildMinimap() end)
            elseif Minimap and Minimap.SetMaskTexture then
                -- module off: the game's round minimap
                Minimap:SetMaskTexture("Textures\\MinimapMask")
            end
            A.fontKey = "general"; if m.chat then A:Safe("chat", function() A:BuildChat() end) end
            if m.skins then A:Safe("window skins", function() A:BuildSkins() end) end
            A.fontKey = "bags"; if m.bags then A:Safe("bags", function() A:BuildBags() end) end
            A.fontKey = "general"; if m.tooltips then A:Safe("tooltips", function() A:BuildTooltips() end) end
            if m.nameplates then A:Safe("nameplates", function() A:BuildNameplates() end) end
            A.fontKey = "general"
            A:Safe("cursor & alerts", function() A:BuildCombatExtras() end)
            A:Safe("chat bubbles", function() A:BuildChatBubbles() end)
            A:Safe("quality of life", function() A:BuildQoL() end)
            A:Safe("events", function() A:RegisterUnitEvents() end)
            A:Safe("hidden frames", function() A:ApplyHiddenFrames() end)
            A:Safe("no pushed effect", function() A:NoPushedEffect() end)
            A:Safe("element scales", function()
                for key, h in pairs(A.scaleHandlers) do
                    if A:ModuleScale(key) ~= 1 then h(A:ModuleScale(key)) end
                end
            end)
            A.built = true
            A.builtScale = UIParent:GetEffectiveScale()
        end)
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        A:Print("loaded. Type |cffffff00/hui|r for settings.")
        if A.built then
            A:RunOOC(function()
                A:UpdateBarDefaults()
                for key, m in pairs(A.movers) do
                    if not A.db.positions[key] then A:ApplyPosition(key, m.frame) end
                end
            end)
            A:Safe("vehicle", function() A:UpdateVehicle() end)
            if A.PlaceBuffs then A:PlaceBuffs() end
        end
        -- building every frame leaves a lot of temporary data: free it while
        -- the loading screen is still up instead of carrying it into play
        collectgarbage("collect")
    end
end)

-- All bars on, once per character (the game keeps these settings per
-- character): bottom left / right, right bar 1 and 2, lock action bars, always
-- show action bars and secure ability toggle. The game loads its own saved bar
-- settings late (VARIABLES_LOADED comes after PLAYER_LOGIN in 3.3.5) and would
-- undo it, so do it after that, or on entering the world if it already happened.
local bars = CreateFrame("Frame")
bars:RegisterEvent("VARIABLES_LOADED")
bars:RegisterEvent("PLAYER_ENTERING_WORLD")
bars:SetScript("OnEvent", function(self)
    if not A.db or InCombatLockdown() or not SetActionBarToggles then return end
    local who = (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
    A.db.barsToggledChars = A.db.barsToggledChars or {}
    if A.db.barsToggledChars[who] then return end
    A.db.barsToggledChars[who] = true
    SHOW_MULTI_ACTIONBAR_1, SHOW_MULTI_ACTIONBAR_2 = "1", "1"
    SHOW_MULTI_ACTIONBAR_3, SHOW_MULTI_ACTIONBAR_4 = "1", "1"
    -- "always show" keeps empty slots visible, so mouseover bars show their grid
    ALWAYS_SHOW_MULTI_ACTIONBAR = "1"
    SetActionBarToggles(1, 1, 1, 1, 1)
    LOCK_ACTIONBAR = "1"
    pcall(SetCVar, "lockActionBars", "1")
    pcall(SetCVar, "alwaysShowActionBars", "1")
    pcall(SetCVar, "secureAbilityToggle", "1")
    if MultiActionBar_Update then MultiActionBar_Update() end
    if A.RelayoutBars then A:RelayoutBars() end
end)

-- Multisampling: 1px borders only line up cleanly with MSAA on (4x or 8x).
-- If it's lower, raise it to 4x once and restart the graphics device. Tried only
-- once per value, so a card that can't do 4x doesn't restart the screen every login.
local msaa = CreateFrame("Frame")
msaa:RegisterEvent("PLAYER_ENTERING_WORLD")
msaa:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    if not A.db or not A.db.forceMSAA then return end
    local ok, cur = pcall(GetCVar, "gxMultisample")
    cur = ok and tonumber(cur) or nil
    if not cur or cur >= 4 then return end
    if A.db.msaaTried == cur then return end
    A.db.msaaTried = cur
    pcall(SetCVar, "gxMultisample", "4")
    A:Print("multisampling set to 4x for clean 1px borders.")
    if RestartGx then RestartGx() end
end)


-- The game applies your UI scale after HUI has built its frames, so sizes that
-- are measured in screen pixels (raid buttons, chat width, 1px borders) came
-- out too small. When the scale settles (or changes later), measure again.
function A:Repixel()
    if InCombatLockdown() then self.repixelDirty = true return end
    self.screenH = nil
    self:Safe("repixel borders", function()
        for f in pairs(self.bgFrames or {}) do
            if f.GetBackdrop and f:GetBackdrop() then
                local r, g, b, a = f:GetBackdropColor()
                local br, bg, bb, ba = f:GetBackdropBorderColor()
                local bd = f:GetBackdrop()
                bd.edgeSize = self:PX(f)
                f:SetBackdrop(bd)
                f:SetBackdropColor(r, g, b, a)
                f:SetBackdropBorderColor(br, bg, bb, ba)
            end
        end
        for f in pairs(self.allFrames or {}) do
            if f.atrBorder then f.atrBorder:SetThickness(f.borderSize or 1) end
        end
    end)
    if self.Elv and self.Elv[1].UpdateFrameTemplates then self:Safe("repixel skins", function() self.Elv[1]:UpdateFrameTemplates() end) end
    if self.LayoutMinimapButtons then self:Safe("repixel minimap buttons", function() self.LayoutMinimapButtons() end) end
    if self.ResizeChat then self:Safe("repixel chat", function() self:ResizeChat() end) end
    if self.LayoutRaid then self:Safe("repixel raid", function() self:LayoutRaid() end) end
    if self.LayoutParty then self:Safe("repixel party", function() self:LayoutParty() end) end
    if self.RelayoutBars then self:Safe("repixel bars", function() self:RelayoutBars() end) end
    if self.RefreshUnits then self:Safe("repixel units", function() self:RefreshUnits() end) end
    if self.RefreshCDM then self:Safe("repixel cooldown manager", function() self:RefreshCDM() end) end
    -- the UI scale changed: every frame keeps its distance (in screen pixels)
    -- from its anchor, only its size changes
    self:Safe("repixel positions", function() self:ReapplyPositions() end)
end

do
    local w, acc = CreateFrame("Frame"), 0
    w:RegisterEvent("PLAYER_REGEN_ENABLED")
    w:SetScript("OnEvent", function()
        if A.repixelDirty then A.repixelDirty = nil; A:Repixel() end
    end)
    w:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < 0.5 then return end
        acc = 0
        if not A.built then return end
        A:LockUIScale()
        local s = UIParent:GetEffectiveScale()
        if A.builtScale and math.abs(s - A.builtScale) > 0.0001 then
            A.builtScale = s
            A:Repixel()
        end
    end)
end

-- /hui (the window itself is in HUI_Options, loaded on first use)
SLASH_HUISETTINGS1 = "/hui"
SlashCmdList["HUISETTINGS"] = function(msg)
    msg = (msg or ""):lower()
    if msg == "unlock" or msg == "move" then A:Unlock()
    elseif msg == "lock" then A:Lock()
    elseif msg == "rolltest" then A:TestLootRolls()
    elseif msg == "findline" then A:FindLines()
    elseif msg == "perf" then A:PerfToggle()
    elseif msg == "mem" or msg == "memory" then A:PrintMemory()
    elseif msg == "fonttest" then A:FontTest()
    elseif msg == "cdm" then if A.CDMEdit then A:CDMEdit() end
    elseif msg == "plates" then if A.PlateDebug then A:PlateDebug() end
    elseif msg == "cdm status" then if A.CDMStatus then A:CDMStatus() end
    elseif msg == "scale" then
        local p = A:ScaleProbe() or {}
        A:Print(string.format("scale %.4f  eff %.4f  UI %.1f x %.1f  useUiScale %s  uiScale %s  res %s  win %s  px %.4f",
            p.scale or 0, p.eff or 0, p.uiw or 0, p.uih or 0, tostring(p.useUiScale), tostring(p.uiScale),
            tostring(p.gxResolution), tostring(p.gxWindow), p.px or 0))
    else A:ToggleConfig() end
end

------------------------------------------------------------------------
-- UI scale tip: the default layout is made for UI scale 0.7111 (at 1080p
-- that is exactly one game pixel per screen pixel). Asked once after login
-- while the game's UI scale is something else; "Don't show again" stops it.
------------------------------------------------------------------------
A.GOOD_UI_SCALE = 0.7111111
local function ScaleIsGood()
    local cur = tonumber(GetCVar("uiScale")) or 0
    return GetCVar("useUiScale") == "1" and math.abs(cur - A.GOOD_UI_SCALE) < 0.001
end

function A:ShowScalePopup()
    if self.scalePopup then self.scalePopup:Show() return end
    local f = CreateFrame("Frame", "HUIScalePopup", UIParent)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    self:SetTemplate(f, 0.97)
    f:SetWidth(360); f:SetHeight(150)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, "HUIScalePopup")

    local title = self:Font(f, 13, "CENTER")
    title:SetPoint("TOP", 0, -10)
    title:SetText("|cffc41f3bHUI|r  UI scale")
    local body = self:Font(f, 11, "CENTER")
    body:SetPoint("TOP", title, "BOTTOM", 0, -8)
    body:SetWidth(330)
    body:SetText(format("HUI's default layout is made for the game's UI scale at |cffffd200%.4f|r "
        .. "(Video > Resolution > Use UI Scale). Your UI scale is %s.\nSet it now?",
        A.GOOD_UI_SCALE, GetCVar("useUiScale") == "1" and format("%.4f", tonumber(GetCVar("uiScale")) or 0) or "off"))

    local cb = CreateFrame("CheckButton", "HUIScalePopupCheck", f, "UICheckButtonTemplate")
    cb:SetWidth(22); cb:SetHeight(22)
    cb:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 10, 34)
    local cbt = self:Font(f, 11, "LEFT")
    cbt:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    cbt:SetText("Don't show this again")

    local function close()
        if cb:GetChecked() then A.db.uiScaleAskDone = true end
        f:Hide()
    end
    local yes = self:CreateButton(f, "Set UI scale to " .. format("%.4f", A.GOOD_UI_SCALE), 190, 20, function()
        if InCombatLockdown() then return A:Print("can't change the UI scale in combat.") end
        SetCVar("useUiScale", "1")
        SetCVar("uiScale", tostring(A.GOOD_UI_SCALE))
        UIParent:SetScale(A.GOOD_UI_SCALE)
        A.db.uiScaleAskDone = true
        f:Hide()
        A:Print(format("UI scale set to %.4f.", A.GOOD_UI_SCALE))
    end)
    yes:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 10, 8)
    -- a glow around the button you most likely want
    f:SetScript("OnShow", function()
        if A.Glow then A.Glow.Start(yes, "pixel", { 1, 0.82, 0.2, 1 }, 4) end
    end)
    f:SetScript("OnHide", function()
        if A.Glow then A.Glow.Stop(yes) end
    end)
    if A.Glow then A.Glow.Start(yes, "pixel", { 1, 0.82, 0.2, 1 }, 4) end
    local no = self:CreateButton(f, "Not now", 140, 20, close)
    no:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 8)
    self.scalePopup = f
end

do
    local f, t = CreateFrame("Frame"), 0
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function(self)
        self:UnregisterAllEvents()
        -- a few seconds after login, when the loading screen is gone
        self:SetScript("OnUpdate", function(s, el)
            t = t + el
            if t < 4 then return end
            s:SetScript("OnUpdate", nil)
            if A.db and not A.db.uiScaleAskDone and not ScaleIsGood() and not InCombatLockdown() then
                A:ShowScalePopup()
            end
        end)
    end)
end


------------------------------------------------------------------------
-- /hui fonttest: Russian sample text in the game's font files, to check
-- which ones have Cyrillic letters (missing letters show as gaps / boxes).
-- Pasting Cyrillic into the 3.3.5 chat can't test this: the client reads
-- the clipboard as non-Unicode text and turns those letters into "?".
------------------------------------------------------------------------
function A:FontTest()
    local f = self.fontTestFrame
    if f then if f:IsShown() then f:Hide() else f:Show() end return end
    f = CreateFrame("Frame", "HUIFontTest", UIParent)
    self.fontTestFrame = f
    f:SetFrameStrata("DIALOG")
    self:SetTemplate(f, 0.97)
    f:SetWidth(620)
    f:SetPoint("CENTER", 0, 80)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, "HUIFontTest")
    local SAMPLE = "Привет мир! АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ абвгдеёжзийклмнопрстуфхцчшщъыьэюя 12345"
    local fonts = {
        { "Fonts\\skurri.ttf", "skurri.ttf (combat text)" },
        { "Fonts\\FRIZQT__.TTF", "FRIZQT__.TTF (main text)" },
        { "Fonts\\ARIALN.TTF", "ARIALN.TTF (chat, numbers)" },
        { "Fonts\\MORPHEUS.ttf", "MORPHEUS.ttf (quests, mail)" },
        { A.media.font, "HUI font" },
    }
    local y = -10
    local title = self:Font(f, 13, "LEFT")
    title:SetPoint("TOPLEFT", 10, y)
    title:SetText("|cffc41f3bHUI|r font test  (Esc closes)  -  gaps or boxes = that font has no Cyrillic")
    y = y - 22
    for _, fd in ipairs(fonts) do
        local lab = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        lab:SetPoint("TOPLEFT", 10, y)
        lab:SetText(fd[2])
        local fs = f:CreateFontString(nil, "OVERLAY")
        local ok = fs:SetFont(fd[1], 16, "")
        if not ok then fs:SetFont(STANDARD_TEXT_FONT, 12, "") end
        fs:SetPoint("TOPLEFT", 10, y - 14)
        fs:SetWidth(600)
        fs:SetJustifyH("LEFT")
        fs:SetText(ok and SAMPLE or "(file not found)")
        y = y - 14 - math.max(20, fs:GetStringHeight()) - 8
    end
    f:SetHeight(-y + 4)
    f:Show()
    -- the same text in the chat (chat font)
    DEFAULT_CHAT_FRAME:AddMessage("|cffc41f3bHUI|r font test: " .. SAMPLE)
end
