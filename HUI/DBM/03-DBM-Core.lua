-- DBM-Core/DBM-TimerTracker.lua
HUIDBM_Run(function(...)
local CallbackHandler = LibStub("CallbackHandler-1.0")
local AddOn = LibStub("AceAddon-3.0"):NewAddon("DBM-TimerTracker", "AceConsole-3.0", "AceEvent-3.0", "AceTimer-3.0", "AceHook-3.0")
AddOn.callbacks = AddOn.callbacks or CallbackHandler:New(AddOn)
TT = AddOn:NewModule("Enhanced_TimerTracker", "AceHook-3.0", "AceEvent-3.0")
AddOn.RegisteredModules = {}
AddOn.RegisteredInitialModules = {}
local ipairs = ipairs
local unpack = unpack
local floor, fmod, modf = math.floor, math.fmod, math.modf
local LSM = LibStub("LibSharedMedia-3.0")
local GetTime = GetTime
local GetBattlefieldScore, GetNumBattlefieldScores, GetUnitName, UnitFactionGroup = GetBattlefieldScore, GetNumBattlefieldScores, GetUnitName, UnitFactionGroup
local function GetBattlefieldFaction(unit) -- workaround to detect faction in Cross-Faction BG
	if not unit then return UnitFactionGroup("player") end
	local numScores = GetNumBattlefieldScores()
	if numScores == 0 then return UnitFactionGroup("player")
	else
		local unitName = GetUnitName(unit, true)
		for i = 1, numScores do
			local name, _, _, _, _, faction = GetBattlefieldScore(i)
			if name == unitName then
				if faction == 0 then
					return "Horde"
				else
					return "Alliance"
				end
			end
		end
	end
end
local media = {}
LSM:Register("statusbar", "ElvUI Norm", [[Interface\AddOns\HUI\DBM\DBM-Core\textures\NormTex2.tga]])
LSM:Register("background", "ElvUI Blank", [[Interface\BUTTONS\WHITE8X8]])
media.blankTex = LSM:Fetch("background", "ElvUI Blank")
media.glossTex = LSM:Fetch("statusbar",  "ElvUI Norm")

local timerTypes = {
	["30-120"] = {1, 30, 120},
	["60-120"] = {1, 60, 120},
	["120-120"] = {1, 120, 120},
	["15-60"] = {1, 15, 60},
	["30-60"] = {1, 30, 60},
	["60-60"] = {1, 60, 60},
}

local chatMessage = {
	-- enUS
	-- WSG
	["The battle for Warsong Gulch begins in 30 seconds. Prepare yourselves!"] = timerTypes["30-120"],
	["The battle for Warsong Gulch begins in 1 minute."] = timerTypes["60-120"],
	["The battle for Warsong Gulch begins in 2 minutes."] = timerTypes["120-120"],
	-- AB
	["The Battle for Arathi Basin begins in 30 seconds. Prepare yourselves!"] = timerTypes["30-120"],
	["The Battle for Arathi Basin begins in 1 minute."] = timerTypes["60-120"],
	["The battle for Arathi Basin begins in 2 minutes."] = timerTypes["120-120"],
	-- EotS
	["The Battle for Eye of the Storm begins in 30 seconds."] = timerTypes["30-120"],
	["The Battle for Eye of the Storm begins in 1 minute."] = timerTypes["60-120"],
	["The battle for Eye of the Storm begins in 2 minutes."] = timerTypes["120-120"],
	-- AV
	["The Battle for Alterac Valley begins in 30 seconds. Prepare yourselves!"] = timerTypes["30-120"],
	["30 seconds until the battle for Alterac Valley begins."] = timerTypes["30-120"],
	["The Battle for Alterac Valley begins in 1 minute."] = timerTypes["60-120"],
	["1 minute until the battle for Alterac Valley begins."] = timerTypes["60-120"],
	["The Battle for Alterac Valley begins in 2 minutes."] = timerTypes["120-120"],
	-- SotA
	["The battle for Strand of the Ancients begins in 30 seconds. Prepare yourselves!."] = timerTypes["30-120"],
	["The battle for Strand of the Ancients begins in 1 minute."] = timerTypes["60-120"],
	["The battle for Strand of the Ancients begins in 2 minutes."] = timerTypes["120-120"],
	-- SotA 2 round
	["Round 2 begins in 30 seconds. Prepare yourselves!"] = timerTypes["30-60"],
	["Round 2 of the Battle for the Strand of the Ancients begins in 1 minute."] = timerTypes["60-60"],
	-- Other
	["The battle will begin in 30 seconds!"] = timerTypes["30-120"],
	["The battle will begin in 1 minute."] = timerTypes["60-120"],
	["The battle will begin in two minutes."] = timerTypes["120-120"],
	["The battle begins in 30 seconds!"] = timerTypes["30-120"],
	["The battle begins in 1 minute!"] = timerTypes["60-120"],
	["The battle begins in 2 minutes!"] = timerTypes["120-120"],
	-- Arena
	["Fifteen seconds until the Arena battle begins!"] = timerTypes["15-60"],
	["Thirty seconds until the Arena battle begins!"] = timerTypes["30-60"],
	["One minute until the Arena battle begins!"] = timerTypes["60-60"],

	-- deDE
	-- WSG
	["Der Kampf um die Kriegshymnenschlucht beginnt in 30 Sekunden. Haltet Euch bereit!"] = timerTypes["30-120"],
	["Der Kampf um die Kriegshymnenschlucht beginnt in 1 Minute."] = timerTypes["60-120"],
	-- AV
	["Der Kampf um das Alteractal beginnt in 30 Sekunden."] = timerTypes["30-120"],
	["Der Kampf um das Alteractal beginnt in 1 Minute."] = timerTypes["60-120"],
	-- SotA 2 round
	["Runde 2 beginnt in 30 Sekunden. Macht Euch bereit!"] = timerTypes["30-60"],
	["Runde 2 der Schlacht um den Strand der Uralten beginnt in 1 Minute."] = timerTypes["60-60"],
	-- Other
	["Die Schlacht beginnt in 30 Sekunden!"] = timerTypes["30-120"],
	["Die Schlacht beginnt in 1 Minute!"] = timerTypes["60-120"],
	["Die Schlacht beginnt in 2 Minuten!"] = timerTypes["120-120"],
	-- Arena
	["Noch fünfzehn Sekunden bis der Arenakampf beginnt!"] = timerTypes["15-60"],
	["Noch dreißig Sekunden bis der Arenakampf beginnt!"] = timerTypes["30-60"],
	["Noch eine Minute bis der Arenakampf beginnt!"] = timerTypes["60-60"],

	-- esES & esMX
	-- WSG
	["La batalla por la Garganta Grito de Guerra comenzará en 30 segundos. ¡Preparaos!"] = timerTypes["30-120"],
	["La batalla por la Garganta Grito de Guerra comenzará en 1 minuto."] = timerTypes["60-120"],
	-- AV
	["30 segundos para que dé comienzo la batalla por el Valle de Alterac."] = timerTypes["30-120"],
	["1 minuto para que dé comienzo la batalla por el Valle de Alterac."] = timerTypes["60-120"],
	-- SotA 2 round
	["La ronda 2 comenzará en 30 segundos. ¡Preparaos!"] = timerTypes["30-60"],
	["La ronda 2 de la batalla por la Playa de los Ancestros comenzará en 1 minuto."] = timerTypes["60-60"],
	-- Other
	["¡La batalla comienza en treinta segundos!"] = timerTypes["30-120"],
	["¡La batalla comienza en un minuto!"] = timerTypes["60-120"],
	["¡La batalla comienza en dos minutos!"] = timerTypes["120-120"],
	-- Arena
	["¡Quince segundos para que comience la batalla de arena!"] = timerTypes["15-60"],
	["¡Treinta segundos hasta que comience la batalla en arena!"] = timerTypes["30-60"],
	["¡Un minuto hasta que dé comienzo la batalla en arena!"] = timerTypes["60-60"],

	-- frFR
	-- WSG
	["La bataille pour le goulet des Chanteguerres commence dans 30 secondes. Préparez-vous !"] = timerTypes["30-120"],
	["La bataille pour le goulet des Chanteguerres commence dans 1 minute."] = timerTypes["60-120"],
	-- AV
	["La bataille pour la vallée d’Alterac commence dans 30 secondes."] = timerTypes["30-120"],
	["La bataille pour la vallée d’Alterac commence dans 1 minute."] = timerTypes["60-120"],
	-- SotA 2 round
	["Début de la deuxième manche dans 30 secondes. Préparez-vous !"] = timerTypes["30-60"],
	["Deuxième manche de la bataille du rivage des Anciens dans 1 minute."] = timerTypes["60-60"],
	-- Other
	["La bataille commence dans 30 secondes !"] = timerTypes["30-120"],
	["La bataille commence dans 1 minute !"] = timerTypes["60-120"],
	["La bataille commence dans 2 minutes !"] = timerTypes["120-120"],
	-- Arena
	["Le combat commence dans quinze secondes !"] = timerTypes["15-60"],
	["Le combat d’arène commence dans trente secondes !"] = timerTypes["30-60"],
	["Le combat d’arène commence dans une minute !"] = timerTypes["60-60"],

	-- koKR
	-- WSG
	["30초 후 전쟁노래 협곡 전투가 시작됩니다. 준비하십시오!"] = timerTypes["30-120"],
	["1분 후 전쟁노래 협곡 전투가 시작됩니다!"] = timerTypes["60-120"],
	-- AV
	["알터랙 계곡 전투 개시 30초 전..."] = timerTypes["30-120"],
	["알터랙 계곡 전투 개시 1분 전..."] = timerTypes["60-120"],
	-- SotA 2 round
	["30초 후 두 번째 전투가 시작됩니다. 준비하세요!"] = timerTypes["30-60"],
	["1분 후 고대의 해안 두 번째 전투가 시작됩니다."] = timerTypes["60-60"],
	-- Other
	["30초 후 전투가 시작됩니다!"] = timerTypes["30-120"],
	["1분 후 전투가 시작됩니다!"] = timerTypes["60-120"],
	["2분 후 전투가 시작됩니다!"] = timerTypes["120-120"],
	-- Arena
	["투기장 전투 시작 15초 전입니다!"] = timerTypes["15-60"],
	["투기장 전투 시작 30초 전입니다!"] = timerTypes["30-60"],
	["투기장 전투 시작 1분 전입니다!"] = timerTypes["60-60"],

	-- ruRU
	-- Ущелье Песни Войны
	["Битва за Ущелье Песни Войны начнется через 30 секунд. Приготовьтесь!"] = timerTypes["30-120"],
	["Битва за Ущелье Песни Войны начнется через 30 секунд. Приготовиться!"] = timerTypes["30-120"],
	["Битва за Ущелье Песни Войны начнется через 1 минуту."] = timerTypes["60-120"],
	["Сражение в Ущелье Песни Войны начнется через 2 минуты."] = timerTypes["120-120"],
	-- Низина Арати
	["Битва за Низину Арати начнется через 30 секунд. Приготовьтесь!"] = timerTypes["30-120"],
	["Битва за Низину Арати начнется через 30 секунд."] = timerTypes["30-120"],
	["Битва за Низину Арати начнется через 1 минуту."] = timerTypes["60-120"],
	["Битва за Низину Арати начнется через минуту."] = timerTypes["60-120"],
	["Сражение в Низине Арати начнется через 2 минуты."] = timerTypes["120-120"],
	-- Око Бури
	["Битва за Око Бури начнется через 30 секунд."] = timerTypes["30-120"],
	["Битва за Око Бури начнется через 1 минуту."] = timerTypes["60-120"],
	["Сражение в Око Бури начнется через 2 минуты."] = timerTypes["120-120"],
	-- Альтеракская долина
	["Сражение на Альтеракской долине начнется через 30 секунд. Приготовьтесь!"] = timerTypes["30-120"],
	["30 секунд до начала битвы в Альтеракской долине."] = timerTypes["30-120"],
	["Сражение на Альтеракской долине начнется через 1 минуту."] = timerTypes["60-120"],
	["До начала сражения за Альтеракскую долину остается 1 минута."] = timerTypes["60-120"],
	["Сражение на Альтеракской долине начнется через 2 минуты."] = timerTypes["120-120"],
	-- Берег Древних
	["Битва за Берег Древних начнется через 30 секунд. Приготовьтесь!"] = timerTypes["30-120"],
	["Сражение за Берег Древних начнется через 30 секунд. Готовьтесь!"] = timerTypes["30-120"],
	["Битва за Берег Древних начнется через 1 минуту."] = timerTypes["60-120"],
	["Сражение за Берег Древних начнется через 1 минуту."] = timerTypes["60-120"],
	["Битва за Берег Древних начнется через 2 минуты."] = timerTypes["120-120"],
	-- Берег древних 2-й раунд
	["Второй раунд начнется через 30 секунд. Приготовьтесь!"] = timerTypes["30-60"],
	["Второй раунд начинается через 30 секунд. Приготовьтесь!"] = timerTypes["30-60"],
	["Второй раунд битвы за Берег Древних начнется через 1 минуту."] = timerTypes["60-60"],
	["Второй раунд сражения за Берег Древних начнется через 1 минуту."] = timerTypes["60-60"],
	-- Другие
	["Битва начнется через 30 секунд!"] = timerTypes["30-120"],
	["Битва начнется через 30 секунд."] = timerTypes["30-120"],
	["Битва начнется через 1 минуту."] = timerTypes["60-120"],
	["Битва начнется через минуту!"] = timerTypes["60-120"],
	["Битва начнется через 60 секунд."] = timerTypes["60-120"],
	["Битва начнется через 2 минуты!"] = timerTypes["120-120"],
	-- Арена
	["15 секунд до начала боя на арене!"] = timerTypes["15-60"],
	["Пятнадцать секунд до начала боя на арене!"] = timerTypes["15-60"],
	["30 секунд до начала боя на арене!"] = timerTypes["30-60"],
	["Тридцать секунд до начала боя на арене !"] = timerTypes["30-60"],
	["1 минута до начала боя на арене!"] = timerTypes["60-60"],
	["Одна минута до начала боя на арене!"] = timerTypes["60-60"],

	-- zhCN
	-- WSG
	["战歌峡谷战斗将在30秒钟内开始。做好准备！"] = timerTypes["30-120"],
	["战歌峡谷战斗将在1分钟内开始。"] = timerTypes["60-120"],
	-- AV
	["奥特兰克山谷的战斗将在30秒之后开始。"] = timerTypes["30-120"],
	["奥特兰克山谷的战斗将在1分钟之后开始。"] = timerTypes["60-120"],
	-- SotA 2 round
	["第2轮比赛将在30秒后开始。备战！"] = timerTypes["30-60"],
	["远古海滩的第2轮比赛将在1分钟后开始。"] = timerTypes["60-60"],
	-- Other
	["战斗将在30秒后开始！"] = timerTypes["30-120"],
	["战斗将在1分钟后开始！"] = timerTypes["60-120"],
	["战斗将在2分钟后开始！"] = timerTypes["120-120"],
	-- Arena
	["竞技场战斗将在十五秒后开始！"] = timerTypes["15-60"],
	["竞技场战斗将在三十秒后开始！"] = timerTypes["30-60"],
	["竞技场战斗将在一分钟后开始！"] = timerTypes["60-60"],

	-- zhTW
	-- WSG
	["戰歌峽谷戰鬥將在30秒鐘內開始。做好準備!"] = timerTypes["30-120"],
	["戰歌峽谷戰鬥將在1分鐘內開始。"] = timerTypes["60-120"],
	-- AV
	["奧特蘭克山谷30秒後開始戰鬥。"] = timerTypes["30-120"],
	["奧特蘭克山谷一分鐘後開始戰鬥。"] = timerTypes["60-120"],
	-- SotA 2 round
	["第2回合將在30秒後開始。做好準備!"] = timerTypes["30-60"],
	["遠祖灘頭的第2回合戰鬥將在1分鐘後開始。"] = timerTypes["60-60"],
	-- Other
	["戰鬥在30秒內開始!"] = timerTypes["30-120"],
	["戰鬥在1分鐘內開始!"] = timerTypes["60-120"],
	["戰鬥在2分鐘內開始!"] = timerTypes["120-120"],
	-- Arena
	["15秒後競技場戰鬥開始!"] = timerTypes["15-60"],
	["30秒後競技場戰鬥開始!"] = timerTypes["30-60"],
	["1分鐘後競技場戰鬥開始!"] = timerTypes["60-60"]
}

local TIMER_MINUTES_DISPLAY = "%d:%02d"
local TIMER_TYPE_PVP = 1
local TIMER_TYPE_CHALLENGE_MODE = 2
local TIMER_TYPE_PLAYER_COUNTDOWN = 3

-- SOUND KITS
local SOUNDKIT = {
	UI_COUNTDOWN_BAR_STATE_STARTS = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\Timer\\TempMono.ogg", -- 158958
	UI_COUNTDOWN_BAR_STATE_FINISHED = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\Timer\\TempMono.ogg", -- 158959
	UI_COUNTDOWN_MEDIUM_NUMBER_FINISHED = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\Timer\\TempMono.ogg", -- 158960
	UI_COUNTDOWN_TIMER = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\Timer\\UI_BattlegroundCountdown_Timer.ogg", -- 158565
	UI_COUNTDOWN_FINISHED = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\Timer\\UI_BattlegroundCountdown_End.ogg", -- 158566
	UI_BATTLEGROUND_COUNTDOWN_TIMER = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\Timer\\UI_BattlegroundCountdown_Timer.ogg", -- 25477
	UI_BATTLEGROUND_COUNTDOWN_FINISHED = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\Timer\\UI_BattlegroundCountdown_End.ogg", -- 25478
}

local TIMER_DATA = {
	[1] = {mediumMarker = 11, largeMarker = 6, updateInterval = 10},
	[2] = {mediumMarker = 100, largeMarker = 100, updateInterval = 100},
	[3] = {mediumMarker = 31, largeMarker = 11, updateInterval = 10, finishedSoundKitID = SOUNDKIT.UI_COUNTDOWN_FINISHED, bigNumberSoundKitID = SOUNDKIT.UI_COUNTDOWN_TIMER, mediumNumberFinishedSoundKitID = SOUNDKIT.UI_COUNTDOWN_MEDIUM_NUMBER_FINISHED, barShowSoundKitID = SOUNDKIT.UI_COUNTDOWN_BAR_STATE_STARTS, barHideSoundKitID = SOUNDKIT.UI_COUNTDOWN_BAR_STATE_FINISHED}
}

local TIMER_NUMBERS_SETS = {}
TIMER_NUMBERS_SETS["BigGold"] = {
	texture = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\Timer\\BigTimerNumbers",
	w = 256, h = 170, texW = 1024, texH = 512,
	numberHalfWidths = {
		35/128, -- 0
		14/128, -- 1
		33/128, -- 2
		32/128, -- 3
		36/128, -- 4
		32/128, -- 5
		33/128, -- 6
		29/128, -- 7
		31/128, -- 8
		31/128, -- 9
	}
}
local scale = UIParent:GetEffectiveScale()
local pixel, ratio = 1, 768 / GetScreenHeight()
AddOn.mult = (pixel / scale) - ((pixel - ratio) / scale)

function AddOn:Scale(x)
	local mult = AddOn.mult
	return mult * floor(x / mult + 0.5)
end

local function Size(frame, width, height)
	assert(width)
	frame:SetSize(AddOn:Scale(width), AddOn:Scale(height or width))
end

local function Width(frame, width)
	assert(width)
	frame:SetWidth(AddOn:Scale(width))
end

local function Height(frame, height)
	assert(height)
	frame:SetHeight(AddOn:Scale(height))
end

local function Point(obj, arg1, arg2, arg3, arg4, arg5)
	if arg2 == nil then arg2 = obj:GetParent() end

	if type(arg2) == "number" then arg2 = AddOn:Scale(arg2) end
	if type(arg3) == "number" then arg3 = AddOn:Scale(arg3) end
	if type(arg4) == "number" then arg4 = AddOn:Scale(arg4) end
	if type(arg5) == "number" then arg5 = AddOn:Scale(arg5) end

	obj:SetPoint(arg1, arg2, arg3, arg4, arg5)
end

local function addapi(object)
	local mt = getmetatable(object).__index
	if not object.Size then mt.Size = Size end
	if not object.Point then mt.Point = Point end
	if not object.Width then mt.Width = Width end
	if not object.Height then mt.Height = Height end
end

local function CreateAlphaAnim(group, order, duration, change, delay, smoothing)
	local anim = group:CreateAnimation("Alpha")
	anim:SetOrder(order)
	anim:SetDuration(duration)
	anim:SetChange(change)

	if delay then
		anim:SetStartDelay(delay)
	end
	if smoothing then
		anim:SetSmoothing(smoothing)
	end
end

local function CreateScaleAnim(group, order, duration, scale, delay, smoothing)
	local anim = group:CreateAnimation("Scale")
	anim:SetOrder(order)
	anim:SetDuration(duration)
	anim:SetScale(scale, scale)

	if delay then
		anim:SetStartDelay(delay)
	end
	if smoothing then
		anim:SetSmoothing(smoothing)
	end
end

local function Timer_OnShow(self)
	self.time = self.endTime - GetTime()

	if self.time <= 0 then
		self:Hide()
		self.isFree = true
	elseif self.StartNumbers:IsPlaying() then
		self.StartNumbers:Stop()
		self.StartNumbers:Play()
		self.StartGlowNumbers:Stop()
		self.StartGlowNumbers:Play()
	end
end

local function StartNumbers_OnPlay(self)
	local timer = self:GetParent():GetParent()
	TT:SetTexNumbers(timer, timer.Digit1, timer.Digit2)
end

local function StartNumbers_OnFinished(self)
	local timer = self:GetParent():GetParent()
	timer.time = timer.time - 1

	if timer.time > 0 then
		if timer.time < TIMER_DATA[timer.type].largeMarker and not self.anchorCenter then
			TT:SwitchToLargeDisplay(timer)
		end

		timer.StartNumbers:Play()
		timer.StartGlowNumbers:Play()
	else
		if DBM.Options.PlayTTCountdownFinished then
			if TIMER_DATA[timer.type].finishedSoundKitID then
				PlaySoundFile(TIMER_DATA[timer.type].finishedSoundKitID)
			else
				PlaySoundFile(SOUNDKIT.UI_BATTLEGROUND_COUNTDOWN_FINISHED)
			end
		end
		timer.anchorCenter = false
		timer.isFree = true
		timer.GoTextureAnim:Play()
		timer.GoTextureGlowAnim:Play()
	end
end

local function FadeBarIn_OnPlay(self)
	local timer = self:GetParent():GetParent()
	timer.StatusBar:Show()
end

local function FadeBarOut_OnFinished(self)
	local timer = self:GetParent():GetParent()
	timer.time = timer.time - 0.9
	timer.StatusBar:Hide()
	timer.StartNumbers:Play()
	timer.StartGlowNumbers:Play()
end

function TT:ColorGradient(perc, ...)
	if perc >= 1 then
		return select(select("#", ...) - 2, ...)
	elseif perc <= 0 then
		return ...
	end

	local num = select("#", ...) / 3
	local segment, relperc = modf(perc*(num - 1))
	local r1, g1, b1, r2, g2, b2 = select((segment*3) + 1, ...)

	return r1 + (r2 - r1)*relperc, g1 + (g2 - g1)*relperc, b1 + (b2 - b1)*relperc
end

function TT:CreateTimerBar()
	local timer = CreateFrame("Frame", "DBM_GoldTimer"..(#self.timerList + 1), UIParent)
	timer:Size(206, 26)

	timer.GoFrame = CreateFrame("Frame", "$parentGoFrame", timer)
	timer.GoFrame:SetFrameLevel(1)
	timer.GoFrame:SetAlpha(0)
	timer.GoFrame:SetSize(256, 256)
	timer.GoFrame:SetPoint("CENTER", UIParent)
	timer.GoTextureAnim = timer.GoFrame:CreateAnimationGroup()
	CreateScaleAnim(timer.GoTextureAnim, 1, 0, 0.25)
	CreateAlphaAnim(timer.GoTextureAnim, 1, 0, 1)
	CreateScaleAnim(timer.GoTextureAnim, 2, 0.4, 4, nil, "OUT")
	CreateScaleAnim(timer.GoTextureAnim, 3, 0.2, 1.4, 0.6, "OUT")
	CreateAlphaAnim(timer.GoTextureAnim, 3, 0.2, -1, 0.6, "OUT")

	timer.GoTexture = timer.GoFrame:CreateTexture()
	timer.GoTexture:SetAllPoints()

	timer.GoGlowFrame = CreateFrame("Frame", "$parentGoGlowFrame", timer)
	timer.GoGlowFrame:SetFrameLevel(2)
	timer.GoGlowFrame:SetAlpha(0)
	timer.GoGlowFrame:SetAllPoints(timer.GoFrame)
	timer.GoTextureGlowAnim = timer.GoGlowFrame:CreateAnimationGroup()
	CreateScaleAnim(timer.GoTextureGlowAnim, 1, 0, 0.25)
	CreateAlphaAnim(timer.GoTextureGlowAnim, 1, 0, 1)
	CreateScaleAnim(timer.GoTextureGlowAnim, 2, 0.4, 4, nil, "OUT")
	CreateAlphaAnim(timer.GoTextureGlowAnim, 2, 0.4, -1, nil, "IN")

	timer.GoTextureGlow = timer.GoGlowFrame:CreateTexture()
	timer.GoTextureGlow:SetAllPoints()

	timer.DigitFrame = CreateFrame("Frame", "$parentDigitFrame", timer)
	timer.DigitFrame:SetFrameLevel(1)
	timer.DigitFrame:SetAlpha(0)
	timer.StartNumbers = timer.DigitFrame:CreateAnimationGroup()
	CreateScaleAnim(timer.StartNumbers, 1, 0, 0.25)
	CreateAlphaAnim(timer.StartNumbers, 1, 0, -1)
	CreateAlphaAnim(timer.StartNumbers, 2, 0, 1)
	CreateScaleAnim(timer.StartNumbers, 3, 0.3, 4, nil, "OUT")
	CreateScaleAnim(timer.StartNumbers, 4, 0.1, 1.2, 0.6)
	CreateAlphaAnim(timer.StartNumbers, 4, 0.1, -1, 0.6)
	timer.StartNumbers:SetScript("OnPlay", StartNumbers_OnPlay)
	timer.StartNumbers:SetScript("OnFinished", StartNumbers_OnFinished)

	timer.Digit1 = timer.DigitFrame:CreateTexture()
	timer.Digit2 = timer.DigitFrame:CreateTexture()

	timer.DigitGlowFrame = CreateFrame("Frame", "$parentDigitGlowFrame", timer)
	timer.DigitGlowFrame:SetFrameLevel(2)
	timer.DigitGlowFrame:SetAlpha(0)
	timer.StartGlowNumbers = timer.DigitGlowFrame:CreateAnimationGroup()
	CreateScaleAnim(timer.StartGlowNumbers, 1, 0, 0.25)
	CreateAlphaAnim(timer.StartGlowNumbers, 1, 0, 1)
	CreateScaleAnim(timer.StartGlowNumbers, 2, 0.3, 4, nil, "OUT")
	CreateAlphaAnim(timer.StartGlowNumbers, 2, 0.3, -1, nil, "IN")

	timer.Digit1.Glow = timer.DigitGlowFrame:CreateTexture()
	timer.Digit1.Glow:SetAllPoints(timer.Digit1)
	timer.Digit2.Glow = timer.DigitGlowFrame:CreateTexture()
	timer.Digit2.Glow:SetAllPoints(timer.Digit2)

	timer.StatusBar = CreateFrame("StatusBar", "$parentStatusBar", timer)
	timer.StatusBar:Hide()
	timer.StatusBar:Size(195, 13)
	timer.StatusBar:Point("TOP", 0, -2)
	timer.StatusBar:SetStatusBarTexture(media.glossTex)

	timer.StatusBar.Background = timer.StatusBar:CreateTexture("$parentBackground", "BORDER")
	timer.StatusBar.Background:SetAllPoints()
	timer.StatusBar.Background:SetTexture(media.blankTex)

	timer.StatusBar.Text = timer.StatusBar:CreateFontString("$parentTimeText", "OVERLAY", "GameFontHighlight")
	timer.StatusBar.Text:SetPoint("CENTER", 0, 0)

	timer.FadeBarIn = timer.StatusBar:CreateAnimationGroup()
	CreateAlphaAnim(timer.FadeBarIn, 1, 0, -1)
	CreateAlphaAnim(timer.FadeBarIn, 2, 1.9, 1)
	timer.FadeBarIn:SetScript("OnPlay", FadeBarIn_OnPlay)

	timer.FadeBarOut = timer.StatusBar:CreateAnimationGroup()
	CreateAlphaAnim(timer.FadeBarOut, 1, 0.9, -1)
	timer.FadeBarOut:SetScript("OnFinished", FadeBarOut_OnFinished)

	timer:SetScript("OnShow", Timer_OnShow)

	return timer
end

function TT:CreateTimer(timerType, timeSeconds, totalTime)
	if not timerType then return end

	local timer
	local isTimerRunning = false

	for _, frame in ipairs(self.timerList) do
		if frame.type == timerType and not frame.isFree then
			timer = frame
			isTimerRunning = true
			break
		end
	end

	if isTimerRunning and timer.type ~= TIMER_TYPE_PLAYER_COUNTDOWN then
		if not timer.StartNumbers:IsPlaying() then
			timer.time = timeSeconds
			timer.endTime = GetTime() + timeSeconds
		end
	else
		for _, frame in ipairs(self.timerList) do
			if frame.isFree then
				timer = frame
				break
			end
		end

		if timer and timer.type == TIMER_TYPE_PLAYER_COUNTDOWN then
			self:FreeTimerTrackerTimer(timer)
		end

		if not timer then
			timer = self:CreateTimerBar()
			self.timerList[#self.timerList + 1] = timer
		end

		timer:ClearAllPoints()
		timer:Point("TOP", 0, -100 - (24 * #self.timerList))

		timer.isFree = false
		timer.type = timerType
		timer.time = timeSeconds
		timer.endTime = GetTime() + timeSeconds
		timer.totalTime = totalTime
		timer.StatusBar:SetMinMaxValues(0, totalTime)
		timer.style = TIMER_NUMBERS_SETS["BigGold"]

		timer.Digit1:Size(timer.style.w / 2, timer.style.h / 2)
		timer.Digit2:Size(timer.style.w / 2, timer.style.h / 2)
		timer.Digit1.width = timer.style.w / 2
		timer.Digit2.width = timer.style.w / 2
		timer.Digit1:SetTexture(timer.style.texture)
		timer.Digit2:SetTexture(timer.style.texture)
		timer.Digit1.Glow:SetTexture(timer.style.texture.."Glow")
		timer.Digit2.Glow:SetTexture(timer.style.texture.."Glow")

		timer.updateTime = TIMER_DATA[timer.type].updateInterval
		timer:SetScript("OnUpdate", self.BigNumberOnUpdate)
		timer:Show()
	end

	self:SetGoTexture(timer)
end

function TT:BigNumberOnUpdate(elapsed)
	self.time = self.endTime - GetTime()
	self.updateTime = self.updateTime - elapsed

	if self.time < TIMER_DATA[self.type].mediumMarker then
		if (self.time < TIMER_DATA[self.type].largeMarker) and not self.anchorCenter then
			TT:SwitchToLargeDisplay(self)
		elseif self.anchorCenter then
			self.anchorCenter = false
		end

		self:SetScript("OnUpdate", nil)

		if self.barShowing then
			self.barShowing = false
			self.FadeBarOut:Play()
			if TIMER_DATA[self.type].barHideSoundKitID then
				PlaySoundFile(TIMER_DATA[self.type].barHideSoundKitID)
			end
		else
			self.StartNumbers:Play()
			self.StartGlowNumbers:Play()
		end
	elseif not self.barShowing then
		self.FadeBarIn:Play()
		self.barShowing = true
		if TIMER_DATA[self.type].barShowSoundKitID then
			PlaySoundFile(TIMER_DATA[self.type].barShowSoundKitID)
		end
	elseif self.updateTime <= 0 then
		self.updateTime = TIMER_DATA[self.type].updateInterval
	end

	self.StatusBar:SetValue(self.time)
	local minutes, seconds = floor(self.time / 60), floor(fmod(self.time, 60))
	self.StatusBar.Text:SetFormattedText(TIMER_MINUTES_DISPLAY, minutes, seconds)

	local r, g, b = TT:ColorGradient((self.time - 10) / self.totalTime, 1,0,0, 1,1,0, 0,1,0)
	self.StatusBar:SetStatusBarColor(r, g, b)
	self.StatusBar.Background:SetVertexColor(r * 0.25, g * 0.25, b * 0.25)
end

function TT:SetTexNumbers(timer, ...)
	local digits = {...}
	local timeDigits = floor(timer.time)
	local style = timer.style

	local texCoW = style.w / style.texW
	local texCoH = style.h / style.texH
	local columns = floor(style.texW / style.w)

	local digit, l, r, t, b
	local numberOffset, numShown = 0, 0
	local i = 1

	while digits[i] do
		if timeDigits > 0 then
			digit = fmod(timeDigits, 10)

			digits[i].hw = style.numberHalfWidths[digit + 1] * digits[i].width
			numberOffset = numberOffset + digits[i].hw

			l = fmod(digit, columns) * texCoW
			r = l + texCoW
			t = floor(digit / columns) * texCoH
			b = t + texCoH

			digits[i]:SetTexCoord(l, r, t, b)
			digits[i].Glow:SetTexCoord(l, r, t, b)

			timeDigits = floor(timeDigits / 10)
			numShown = numShown + 1
		else
			digits[i]:SetTexCoord(0, 0, 0, 0)
			digits[i].Glow:SetTexCoord(0, 0, 0, 0)
		end

		i = i + 1
	end

	if numberOffset > 0 then
		if DBM.Options.PlayTTCountdown then
			if TIMER_DATA[timer.type].bigNumberSoundKitID and numShown < TIMER_DATA[timer.type].largeMarker then
				PlaySoundFile(TIMER_DATA[timer.type].bigNumberSoundKitID)
			else
				PlaySoundFile(SOUNDKIT.UI_BATTLEGROUND_COUNTDOWN_TIMER)
			end
		end
		digits[1]:ClearAllPoints()

		if timer.anchorCenter then
			digits[1]:Point("CENTER", UIParent, "CENTER", numberOffset - digits[1].hw, 0)
		else
			digits[1]:Point("CENTER", timer, "CENTER", numberOffset - digits[1].hw, 0)
		end

		for j = 2, numShown do
			digits[j]:ClearAllPoints()
			digits[j]:Point("CENTER", digits[j - 1], "CENTER", -(digits[j].hw + digits[j - 1].hw), 0)
		end
	end
end

function TT:SetGoTexture(timer)
	if timer.type == TIMER_TYPE_PVP then
		local factionGroup = GetBattlefieldFaction("player")

		if factionGroup and factionGroup ~= "Neutral" then
			timer.GoTexture:SetTexture("Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\Timer\\"..factionGroup.."-Logo")
			timer.GoTextureGlow:SetTexture("Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\Timer\\"..factionGroup.."Glow-Logo")
		end
	elseif timer.type == TIMER_TYPE_CHALLENGE_MODE then
		timer.GoTexture:SetTexture("Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\Timer\\Challenges-Logo")
		timer.GoTextureGlow:SetTexture("Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\Timer\\ChallengesGlow-Logo")
	elseif timer.type == TIMER_TYPE_PLAYER_COUNTDOWN then
		timer.GoTexture:SetTexture("")
		timer.GoTextureGlow:SetTexture("")
	end
end

function TT:SwitchToLargeDisplay(timer)
	timer.Digit1:Size(timer.style.w, timer.style.h)
	timer.Digit2:Size(timer.style.w, timer.style.h)
	timer.Digit1.width = timer.style.w
	timer.Digit2.width = timer.style.w
	timer.anchorCenter = true
	if TIMER_DATA[timer.type].mediumNumberFinishedSoundKitID then
		PlaySoundFile(TIMER_DATA[timer.type].mediumNumberFinishedSoundKitID)
	end
end

function TT:ReleaseTimers()
	for _, timer in ipairs(self.timerList) do
		timer.barShowing = false
		timer.isFree = true
	end
end

function TT:FreeTimerTrackerTimer(timer)
	timer.time = nil
	timer.type = nil
	timer.isFree = true
	timer.barShowing = false
	timer:SetScript("OnUpdate", nil)
	timer.FadeBarOut:Stop()
	timer.FadeBarIn:Stop()
	timer.StartNumbers:Stop()
	timer.GoTextureAnim:Stop()
	timer.StatusBar:Hide()
end

function TT:OnEvent(event, ...)
	if not DBM.Options.PlayTT then return end
	if event == "START_TIMER" then
		local timerType, timeSeconds, totalTime  = ...
		self:CreateTimer(timerType, timeSeconds + 0.1, totalTime + 0.1)
	elseif event == "CHAT_MSG_BG_SYSTEM_NEUTRAL" then
		local msg = ...
		if msg and chatMessage[msg] then
			self:CreateTimer(unpack(chatMessage[msg]))
		end
	elseif event == "PLAYER_ENTERING_WORLD" then
		for _, timer in pairs(self.timerList) do
			if timer.type == TIMER_TYPE_PVP then
				self:FreeTimerTrackerTimer(timer)
			end
		end
	end
end

function TT:ToggleState(force)
	if DBM or force then
		self.timerList = self.timerList or {}

		--self:RegisterEvent("CHAT_MSG_BG_SYSTEM_NEUTRAL", "OnEvent")
		self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnEvent")

	else
		--self:UnregisterEvent("CHAT_MSG_BG_SYSTEM_NEUTRAL")
		self:UnregisterEvent("PLAYER_ENTERING_WORLD")

		self:ReleaseTimers()
	end
end

function TT:Initialize()
	if not DBM then return end

	self:ToggleState()
end

local function InitializeCallback()
	TT:Initialize()
end

function AddOn:CallLoadedModule(obj, silent, object, index)
	local name, func
	if type(obj) == "table" then name, func = unpack(obj) else name = obj end
	local module = name and self:GetModule(name, silent)

	if not module then return end
	if func and type(func) == "string" then
		AddOn:RegisterCallback(name, module[func], module)
	elseif func and type(func) == "function" then
		AddOn:RegisterCallback(name, func, module)
	elseif module.Initialize then
		AddOn:RegisterCallback(name, module.Initialize, module)
	end

	AddOn.callbacks:Fire(name)

	if object and index then object[index] = nil end
end

function AddOn:RegisterInitialModule(name, func)
	self.RegisteredInitialModules[#self.RegisteredInitialModules + 1] = (func and {name, func}) or name
end

function AddOn:RegisterModule(name, func)
	if self.initialized then
		AddOn:CallLoadedModule((func and {name, func}) or name)
	else
		self.RegisteredModules[#self.RegisteredModules + 1] = (func and {name, func}) or name
	end
end

function AddOn:InitializeInitialModules()
	for index, object in ipairs(AddOn.RegisteredInitialModules) do
		AddOn:CallLoadedModule(object, true, AddOn.RegisteredInitialModules, index)
	end
end

function AddOn:InitializeModules()
	for index, object in ipairs(AddOn.RegisteredModules) do
		AddOn:CallLoadedModule(object, true, AddOn.RegisteredModules, index)
	end
end

if not ElvUI then
	local handled = {["Frame"] = true}
	local object = CreateFrame("Frame")
	addapi(object)
	addapi(object:CreateTexture())
	addapi(object:CreateFontString())
	object = EnumerateFrames()
	while object do
		if not handled[object:GetObjectType()] then
			addapi(object)
			handled[object:GetObjectType()] = true
		end

		object = EnumerateFrames(object)
	end
	addapi(GameFontNormal)
end
AddOn:RegisterModule(TT:GetName(), InitializeCallback)

end, ...)

-- DBM-Core/DBM-BossBannerToast.lua
HUIDBM_Run(function(...)
-- ************************************************************************************************************************************************************
-- **** BOSS BANNER *******************************************************************************************************************************************
-- ************************************************************************************************************************************************************
local _, private = "DBM-Core", HUIDBM_private
--------------
--  Locals  --
--------------
local strfind, strformat, tostring = strfind, string.format, tostring
local next, pairs, tconcat, tinsert, wipe = next, pairs, table.concat, tinsert, table.wipe
local max, tonumber = max, tonumber

local CreateFrame = CreateFrame
local GetCurrentMapAreaID = GetCurrentMapAreaID
local GetCurrentMapContinent = GetCurrentMapContinent
local GetItemInfo = GetItemInfo
local GetLocale = GetLocale
local GetLootSlotInfo = GetLootSlotInfo
local GetLootSlotLink = GetLootSlotLink
local GetNumLootItems = GetNumLootItems
local GetRealZoneText = GetRealZoneText
local IsDressableItem = IsDressableItem
local PlaySoundFile = PlaySoundFile
local UnitIsDead = UnitIsDead
local UnitIsFriend = UnitIsFriend
local UnitGUID = UnitGUID
local UnitName = UnitName

local ITEM_QUALITY_COLORS = ITEM_QUALITY_COLORS
--local ITEM_SET_NAME = ITEM_SET_NAME

local L = DBM_CORE_L

local BB_EXPAND_TIME = 0.25			-- time to expand per item
local BB_EXPAND_HEIGHT = 50			-- pixels to expand per item
local BB_MAX_LOOT = 8				-- changed retail value from 7 to 8, since TOC Tribute chest (gob 195665) can drop 8 items

local BB_STATE_BANNER_IN = 1		-- banner is animating in
local BB_STATE_KILL_HOLD = 2		-- banner is holding with kill info
local BB_STATE_SWITCH = 3			-- banner is switching from kill to loot look
local BB_STATE_LOOT_EXPAND = 4		-- banner is expanding for loot items
local BB_STATE_LOOT_INSERT = 5		-- loot item is being inserted. banner will hold for longer than insertion animation to catch more loot.
local BB_STATE_BANNER_OUT = 6		-- banner is animating out

local SOUNDKIT = {
	["UI_RAID_BOSS_DEFEATED"] = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\UI_Raid_Boss_Defeated_01.ogg", -- 50111
	["UI_PERSONAL_LOOT_BANNER"] = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\UI_Raid_Loot_Banner_01.ogg", -- 50893
}

--Hard code STANDARD_TEXT_FONT since skinning mods like to taint it (or worse, set it to nil, wtf?)
local standardFont
local BBfont = nil -- keep Luacheck happy
if LOCALE_koKR then
	standardFont = "Fonts\\2002.TTF"
elseif LOCALE_zhCN then
	standardFont = "Fonts\\ARKai_T.ttf"
elseif LOCALE_zhTW then
	standardFont = "Fonts\\blei00d.TTF"
elseif LOCALE_ruRU then
	standardFont = "Fonts\\FRIZQT___CYR.TTF"
else
	standardFont = "Fonts\\FRIZQT__.TTF"
end

-- math toolkit
local function round(value, dp)
	return tonumber(strformat("%."..(dp or 14).."f", tostring(value)))
end

-- Animations
local function CreateScaleAnim(group, order, duration, scaleX, scaleY, delay, smoothing, endDelay, originPoint, originOffsetX, originOffsetY)
	local anim = group:CreateAnimation("Scale")
	anim:SetOrder(order)
	anim:SetDuration(duration)
	anim:SetScale(scaleX, scaleY) -- Multipliers. Example: fromScaleX="5" toScaleX="1" is 1/5

	if delay then
		anim:SetStartDelay(delay)
	end
	if endDelay then
		anim:SetEndDelay(endDelay)
	end
	if smoothing then
		anim:SetSmoothing(smoothing)
	end
	if originPoint then
		anim:SetOrigin(originPoint, originOffsetX or 0, originOffsetY or 0)
	end
end

local function CreateAlphaAnim(group, order, duration, change, delay, smoothing, endDelay)
	local anim = group:CreateAnimation("Alpha")
	anim:SetOrder(order)
	anim:SetDuration(duration)
	anim:SetChange(change)

	if delay then
		anim:SetStartDelay(delay)
	end
	if endDelay then
		anim:SetEndDelay(endDelay)
	end
	if smoothing then
		anim:SetSmoothing(smoothing)
	end
	-- OnFinished scripts do not work to set alpha since the group resets the alpha of the region back to its original value on the first frame after OnFinished.
end

local function CreateTranslationAnim(group, order, duration, xOffset, yOffset, delay, smoothing, endDelay)
	local anim = group:CreateAnimation("Translation")
	anim:SetOrder(order)
	anim:SetDuration(duration)
	anim:SetOffset(xOffset, yOffset)

	if delay then
		anim:SetStartDelay(delay)
	end
	if endDelay then
		anim:SetEndDelay(endDelay)
	end
	if smoothing then
		anim:SetSmoothing(smoothing)
	end
end

-- Loot Handling
local tooltipTextCache
local tooltipSwitchCounter = 0
local function GameTooltipCacheName(self)
	-- Fetch tooltip text from mouseover to also catch gob container name (e.g. Treasure chest).

	-- Don't keep cache indefinitely. Main use is to preserve the gob container name.
	tooltipSwitchCounter = tooltipSwitchCounter + 1
	if tooltipSwitchCounter > 2 then -- REVIEW!
		tooltipTextCache = nil
	end

	if not self:IsOwned(UIParent) then return end -- Only cache if tooltip refers to UIParent (used by gob tooltips). Discards many false positives like PlayerFrame, Interface Options, ElvUI, etc, that are picked up by below color text.

	-- Will fail with Interact with Target keybind if mouseover on something else, so attempt to mitigate it by restricting the caching to tooltips with only yellow text on the first line (can't restrict to only 1 line since there is, at least, one chest, on Hodir [gob 194201] - Rare Cache of Winter - which will have more than 1 line with the Quest [13822] "Heroic: Hodir's Sigil")
	local rt, gt, bt, at = _G["GameTooltipTextLeft1"]:GetTextColor()
	if round(rt) == 0.99999780301005 and round(gt) == 0.82352757453918 and round(bt) == 0 and round(at) == 0.99999779462814 then -- yellow text from gob
		tooltipSwitchCounter = 0
		tooltipTextCache = _G["GameTooltipTextLeft1"]:GetText()
	end
end
GameTooltip:SetScript("OnShow", GameTooltipCacheName) -- Tooltip fetching resulting in unreliable results, where on a split frame it would not update the text (either nil or different than expected), so run it always to catch it as fast as possible. Will fail if mouseover another unit, since TT updates before LOOT_OPENED.

local encounterLootCache = {}
local locale = GetLocale()
local function BossBanner_FetchAndSyncLootItems(self)
	local numLootItems = GetNumLootItems()
	local encounterId = self.encounterID
	local encounterName = self.encounterName or "Unknown encounter"
	local targetNpcDead = not UnitIsFriend("player", "target") and UnitIsDead("target")
	local lootSourceTTName = tooltipTextCache -- Not reliable to fetch tooltip text here (see above)
	local lootSourceMobName = targetNpcDead and UnitName("target") -- targeted loot always refreshes in time
	local lootSourceName = lootSourceMobName or lootSourceTTName -- Prefer target unit rather than mouseover (chances of this being wrong are lower than the inverse)
	local lootSourceGUID = targetNpcDead and UnitGUID("target")
	local lootSourceID = lootSourceGUID or lootSourceName

	-- build encounter loot cache
	encounterLootCache[encounterId] = encounterLootCache[encounterId] or {}

	-- check if looted corpse belongs to the DBM boss mod
	DBM:Debug("BossBanner for "..encounterId.." ("..encounterName.."), with loot arguments --> lootSourceGUID: "..tostring(lootSourceGUID).. " ; lootSourceName: "..tostring(lootSourceName).. " ; TT name: "..tostring(_G["GameTooltipTextLeft1"]:GetText()), 3)
	if lootSourceGUID then
		local lootSourceCID = DBM:GetCIDFromGUID(lootSourceGUID)
		DBM:Debug("BossBanner: pre-check on CID: "..tostring(lootSourceCID).." and lootSouceName: "..tostring(lootSourceName).." and lootSourceMobName: "..tostring(lootSourceMobName)..". Npcdead is: "..tostring(targetNpcDead), 3)
		if lootSourceName == lootSourceMobName then
			local encounterBossMod = DBM:GetModByName(encounterId)

			if not encounterBossMod then
				DBM:Debug("BossBanner: no mod found for encounter "..tostring(encounterId)..". Ending fetching and syncing process.")
				return
			end

			if encounterBossMod.combatInfo.killMobs then -- Mod has multiple mobs
				local found = false
				for mobId in pairs(encounterBossMod.combatInfo.killMobs) do -- key checking required, as value can be either true or false
					if mobId == lootSourceCID then
						found = true
						break
					end
				end
				if not found then
					DBM:Debug("BossBanner: LootSourceCID ("..lootSourceCID..") does not belong to DBM mod (multiboss). Ending fetching and syncing process.", 3)
					return
				end
			else
				if encounterBossMod.creatureId ~= lootSourceCID then
					DBM:Debug("BossBanner: LootSourceCID ("..lootSourceCID..") does not belong to DBM mod. Ending fetching and syncing process.", 3)
					return
				end
			end
		end
	end

	-- check if lootSourceID exists
	if not lootSourceID then
		DBM:Debug("BossBanner: no lootSourceID. Ending fetching and syncing process.", 3)
		return
	end

	-- check if player already opened loot window
	if encounterLootCache[encounterId][lootSourceID] and encounterLootCache[encounterId][lootSourceID].looted then
		DBM:Debug("BossBanner: Boss/Container ("..lootSourceID..") already looted. Ending fetching and syncing process.", 3)
		return
	end

	encounterLootCache[encounterId][lootSourceID] = encounterLootCache[encounterId][lootSourceID] or {}
	encounterLootCache[encounterId][lootSourceID].looted = true

	local tempLootItemCounter = {}
	if numLootItems > 0 then
		for slot = 1, numLootItems do
			local texture, _, quantity = GetLootSlotInfo(slot) -- texture, itemName, quantity, quality, locked
			local itemLink = GetLootSlotLink(slot)
			-- Duplicate loot items cannot be distinguished from each other. Only by lootslot, which will only be preserved during looting while loot window is open. If loot window reopened after item(s) have been looted, it will be repopulated with ascending index.
			-- Dump: value=GetLootSlotLink(3)
			-- [1]="|cffa335ee|Hitem:50603:0:0:0:0:0:0:0:80|h[Cryptmaker]|h|r"
			-- Dump: value=GetLootSlotLink(4)
			-- [1]="|cffa335ee|Hitem:50603:0:0:0:0:0:0:0:80|h[Cryptmaker]|h|r"
			if itemLink then
				local _, _, _, _, itemID --[[_, _, Color, Ltype, Id, Enchant, Gem1, Gem2, Gem3, Gem4, Suffix, unique, LinkLvl, Name]] = strfind(itemLink, "|?c?(%x*)|?H?([^:]*):?(%d+):?(%d*):?(%d*):?(%d*):?(%d*):?(%d*):?(%-?%d*):?(%-?%d*):?(%d*)|?h?%[?([^%[%]]*)%]?|?h?|?r?")
				local finalItem = tostring(slot == numLootItems)

				encounterLootCache[encounterId][lootSourceID][itemID] = encounterLootCache[encounterId][lootSourceID][itemID] or {}
				tempLootItemCounter[itemID] = (tempLootItemCounter[itemID] or 0) + 1

				if next(encounterLootCache[encounterId][lootSourceID][itemID]) == nil then
					tinsert(encounterLootCache[encounterId][lootSourceID][itemID], false) -- insert it this way to account for duplicates. Boolean will be used in the Core sync handler
				else

					for key, synced in ipairs(encounterLootCache[encounterId][lootSourceID][itemID]) do
						if key < tempLootItemCounter[itemID] and not synced then
							tinsert(encounterLootCache[encounterId][lootSourceID][itemID], false) -- insert it this way to account for duplicates. Boolean will be used in the Core sync handler
							break
						end
					end
				end

				if finalItem == "true" then
					wipe(tempLootItemCounter)
				end

				DBM:Debug("BossBanner: Sending sync (v3) with the following args: "..locale..", "..encounterId..", "..encounterName..", "..lootSourceName..", "..tostring(lootSourceGUID)..", "..itemID..", "..itemLink..", "..tostring(quantity)..", "..tostring(slot)..", "..texture..", "..finalItem, 3)
				private.sendSync("DBMv4-L", ("%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s"):format(--[[version:]]"3", locale, encounterId, encounterName, lootSourceName, tostring(lootSourceGUID), itemID, itemLink, tostring(quantity), tostring(slot), texture, finalItem)) -- needs to be less than 255 characters, otherwise it won't be sent
			end
		end
	end
end

-- https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_FrameXML/TopBannerManager.lua
------------------------------------------------------------------
-- Top Banner Display Manager
--
-- Manager for displaying large UI elements at the top of the HUD.
--
-- Frames that want to display must have the following functions defined:
-- PlayBanner(self, [data, [isExclusiveQueued]])
-- StopBanner(self)
--
-- The following functions are optional:
-- ResumeBanner(self) -- restart banner animation
--
------------------------------------------------------------------
local TopBannerMgr = {}
local TopBannerQueue = {}

local function TopBannerManager_Show(frame, data, isExclusiveQueued)
	local banner = {frame = frame, data = data}
	if TopBannerMgr.currentBanner then
		-- queue up this frame to play later
		if (isExclusiveQueued) then
			-- check if multiple instances of this frame should be queued
			for _, queuedBanner in pairs(TopBannerQueue) do
				if (isExclusiveQueued(banner, queuedBanner)) then
					return
				end
			end
		end
		tinsert(TopBannerQueue, banner)
	else
		TopBannerMgr.currentBanner = banner
		frame:PlayBanner(data)
	end
end

-- LOADING_SCREEN events not currently supported on 3.3.5a
--[[local function TopBannerManager_LoadingScreenEnabled()
	if TopBannerMgr.currentBanner then
		TopBannerMgr.currentBanner.frame:StopBanner()
	end
end

local function TopBannerManager_LoadingScreenDisabled()
	local currentBanner = TopBannerMgr.currentBanner
	if currentBanner and currentBanner.frame.ResumeBanner then
		currentBanner.frame:ResumeBanner(currentBanner.data)
	else
		TopBannerManager_BannerFinished()
	end
end]]

local function TopBannerManager_BannerFinished()
	if #TopBannerQueue > 0 then
		TopBannerMgr.currentBanner = table.remove(TopBannerQueue, 1)
--		TopBannerMgr.currentBanner.frame:PlayBanner(TopBannerMgr.currentBanner.data) -- Needs investigation, crashes the client!
		DBM:Schedule(0, TopBannerMgr.currentBanner.frame.PlayBanner, TopBannerMgr.currentBanner.frame, TopBannerMgr.currentBanner.data)
	else
		if TopBannerMgr.currentBanner and next(TopBannerMgr.currentBanner.frame.pendingLoot) then -- has pending loot, send next. Checking for currentBanner to prevent nil Lua error on right-click
			TopBannerMgr.currentBanner.data.mode = "LOOT" -- change mode to LOOT, since KILL would show kill banner again
			DBM:Schedule(0, TopBannerMgr.currentBanner.frame.PlayBanner, TopBannerMgr.currentBanner.frame, TopBannerMgr.currentBanner.data)
		else
			TopBannerMgr.currentBanner = nil
		end
	end
end

--[[local function TopBannerManager_IsIdle()
	return TopBannerMgr.currentBanner == nil
end]]

------------------------------------------------------------------
-- https://www.townlong-yak.com/framexml/live/Helix/AtlasInfo.lua
local AtlasInfo = {
--	["Interface/LevelUp/BossBanner"]={
		["BossBanner-BottomFillagree"]={66, 28, 0.865234, 0.994141, 0.314453, 0.369141, false, false, "1x"},
		["BossBanner-SkullCircle"]={44, 44, 0.865234, 0.951172, 0.134766, 0.220703, false, false, "1x"},
		["BossBanner-TopFillagree"]={176, 74, 0.244141, 0.587891, 0.576172, 0.720703, false, false, "1x"},
		["BossBanner-RedFlash"]={92, 92, 0.00195312, 0.181641, 0.810547, 0.990234, false, false, "1x"},
		["BossBanner-LeftFillagree"]={72, 40, 0.591797, 0.732422, 0.576172, 0.654297, false, false, "1x"},
		["BossBanner-RightFillagree"]={72, 40, 0.736328, 0.876953, 0.576172, 0.654297, false, false, "1x"},
		["BossBanner-SkullSpikes"]={50, 66, 0.865234, 0.962891, 0.00195312, 0.130859, false, false, "1x"},
		["BossBanner-BgBanner-Bottom"]={440, 112, 0.00195312, 0.861328, 0.00195312, 0.220703, false, false, "1x"},
		["BossBanner-BgBanner-Top"]={440, 112, 0.00195312, 0.861328, 0.224609, 0.443359, false, false, "1x"},
		["LootBanner-IconGlow"]={40, 40, 0.865234, 0.943359, 0.447266, 0.525391, false, false, "1x"},
		["LootBanner-ItemBg"]={269, 41, 0.244141, 0.769531, 0.724609, 0.804688, false, false, "1x"},
		["LootBanner-LootBagCircle"]={44, 44, 0.865234, 0.951172, 0.224609, 0.310547, false, false, "1x"},
		["BossBanner-BgBanner-Mid"]={440, 64, 0.00195312, 0.861328, 0.447266, 0.572266, false, false, "1x"},
		["BossBanner-RedLightning"]={122, 118, 0.00195312, 0.240234, 0.576172, 0.806641, false, false, "1x"},
--	}, -- Interface/LevelUp/BossBanner
}

local function SetAtlas(textureObject, atlasName, useAtlasSize)
	local atlas = AtlasInfo[atlasName]
	if textureObject and atlas then
		textureObject:SetTexture("Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\BossBannerToast\\BossBanner") -- hardcode texture, since there is only one required for this Toast
		textureObject:SetTexCoord(atlas[3], atlas[4], atlas[5], atlas[6])
		if useAtlasSize then
			textureObject:SetSize(atlas[1], atlas[2])
		end
		return textureObject
	end
end

------------------------------------------------------------------
-- https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_FrameXML/BossBannerToast.xml
-- BossBanner frame from XML
local BossBanner = CreateFrame("Frame", "BossBanner", UIParent)
BossBanner:Hide()
BossBanner:SetSize(128, 156)
BossBanner:SetPoint("TOP", UIParent, 0, -120)
BossBanner:EnableMouse(true) -- required for Mouse scripts
BossBanner:SetAlpha(1)
BossBanner.LootFrames = {}
BossBanner.encounterLootCache = encounterLootCache -- custom, for debugging purposes

local bossBannerEffectiveScale = BossBanner:GetEffectiveScale() -- workaround to 3.3.5a bug with UIScale not being accounted for in Translation animations

-- BORDER
BossBanner.BannerTop = BossBanner:CreateTexture("BannerTop", "BORDER")
local BannerTop = BossBanner.BannerTop
BannerTop:SetBlendMode("BLEND")
BannerTop = SetAtlas(BannerTop, "BossBanner-BgBanner-Top", true)
BannerTop:SetPoint("TOP", 0, -44)
--BannerTop:SetAlpha(0)

BossBanner.BannerTopGlow = BossBanner:CreateTexture("BannerTopGlow", "BORDER")
local BannerTopGlow = BossBanner.BannerTopGlow
BannerTopGlow:SetBlendMode("ADD")
BannerTopGlow = SetAtlas(BannerTopGlow, "BossBanner-BgBanner-Top", true)
BannerTopGlow:SetPoint("TOP", 0, -44)
BannerTopGlow:SetAlpha(0)

BossBanner.BannerBottom = BossBanner:CreateTexture("BannerBottom", "BORDER")
local BannerBottom = BossBanner.BannerBottom
BannerBottom:SetBlendMode("BLEND")
BannerBottom = SetAtlas(BannerBottom, "BossBanner-BgBanner-Bottom", true)
BannerBottom:SetPoint("BOTTOM", 0, 0)
--BannerBottom:SetAlpha(0)

BossBanner.BannerBottomGlow = BossBanner:CreateTexture("BannerBottomGlow", "BORDER")
local BannerBottomGlow = BossBanner.BannerBottomGlow
BannerBottomGlow:SetBlendMode("ADD")
BannerBottomGlow = SetAtlas(BannerBottomGlow, "BossBanner-BgBanner-Bottom", true)
BannerBottomGlow:SetPoint("BOTTOM", 0, 0)
BannerBottomGlow:SetAlpha(0)

-- BACKGROUND
BossBanner.BannerMiddle = BossBanner:CreateTexture("BannerMiddle", "BACKGROUND")
local BannerMiddle = BossBanner.BannerMiddle
BannerMiddle = SetAtlas(BannerMiddle, "BossBanner-BgBanner-Mid", true)
BannerMiddle:SetBlendMode("BLEND")
BannerMiddle:SetPoint("TOPLEFT", BannerTop, 0, -34)
BannerMiddle:SetPoint("BOTTOMRIGHT", BannerBottom, 0, 25)
--BannerMiddle:SetAlpha(0)

BossBanner.BannerMiddleGlow = BossBanner:CreateTexture("BannerMiddleGlow", "BACKGROUND")
local BannerMiddleGlow = BossBanner.BannerMiddleGlow
BannerMiddleGlow = SetAtlas(BannerMiddleGlow, "BossBanner-BgBanner-Mid", true)
BannerMiddleGlow:SetBlendMode("ADD")
BannerMiddleGlow:SetPoint("TOPLEFT", BannerTop, 0, -34)
BannerMiddleGlow:SetPoint("BOTTOMRIGHT", BannerBottom, 0, 25)
BannerMiddleGlow:SetAlpha(0)

-- OVERLAY
BossBanner.SkullCircle = BossBanner:CreateTexture("SkullCircle", "OVERLAY")
local SkullCircle = BossBanner.SkullCircle
SkullCircle:SetBlendMode("BLEND")
SkullCircle = SetAtlas(SkullCircle, "BossBanner-SkullCircle", true)
SkullCircle:SetPoint("CENTER", BannerTop, 0, 36)
--SkullCircle:SetAlpha(0)

BossBanner.LootCircle = BossBanner:CreateTexture("LootCircle", "OVERLAY")
local LootCircle = BossBanner.LootCircle
LootCircle:SetBlendMode("BLEND")
LootCircle = SetAtlas(LootCircle, "LootBanner-LootBagCircle", true)
LootCircle:SetPoint("CENTER", BannerTop, 0, 36)
--LootCircle:SetAlpha(0)

-- BossBanner.RedFlash = BossBanner:CreateTexture("RedFlash", "OVERLAY") -- unused, see below on sublevel 4
-- local RedFlash = BossBanner.RedFlash
-- RedFlash:SetBlendMode("ADD")
-- RedFlash = SetAtlas(RedFlash, "BossBanner-RedFlash", true)
-- RedFlash:SetPoint("CENTER", SkullCircle, 0, 3)
-- RedFlash:SetAlpha(0)

-- ARTWORK
BossBanner.BottomFillagree = BossBanner:CreateTexture("BottomFillagree", "ARTWORK")
local BottomFillagree = BossBanner.BottomFillagree
BottomFillagree:SetBlendMode("BLEND")
BottomFillagree = SetAtlas(BottomFillagree, "BossBanner-BottomFillagree", true)
BottomFillagree:SetPoint("BOTTOM", 0, 8)
--BottomFillagree:SetAlpha(0)

BossBanner.SkullSpikes = BossBanner:CreateTexture("SkullSpikes", "ARTWORK")
local SkullSpikes = BossBanner.SkullSpikes
SkullSpikes:SetBlendMode("BLEND")
SkullSpikes = SetAtlas(SkullSpikes, "BossBanner-SkullSpikes", true)
SkullSpikes:SetPoint("CENTER", SkullCircle, -1, 6)
--SkullSpikes:SetAlpha(0)

BossBanner.RightFillagree = BossBanner:CreateTexture("RightFillagree", "ARTWORK")
local RightFillagree = BossBanner.RightFillagree
RightFillagree:SetBlendMode("BLEND")
RightFillagree = SetAtlas(RightFillagree, "BossBanner-RightFillagree", true)
RightFillagree:SetPoint("CENTER", SkullCircle, 47, 6) -- edited to final position
--RightFillagree:SetAlpha(0)

BossBanner.LeftFillagree = BossBanner:CreateTexture("LeftFillagree", "ARTWORK")
local LeftFillagree = BossBanner.LeftFillagree
LeftFillagree:SetBlendMode("BLEND")
LeftFillagree = SetAtlas(LeftFillagree, "BossBanner-LeftFillagree", true)
LeftFillagree:SetPoint("CENTER", SkullCircle, -47, 6) -- edited to final position
--LeftFillagree:SetAlpha(0)

BossBanner.Title = BossBanner:CreateFontString("Title", "ARTWORK", "QuestFont_Large") -- REVIEW for non latin locales. Retail uses QuestFont_Enormous with 30 value height
local Title = BossBanner.Title
Title:SetHeight(30) -- Doesn't increase text height, only FontString height
local titleFont, _, titleFlag = Title:GetFont()
Title:SetFont(titleFont, 30, titleFlag) -- Doesn't reach size 30. Client limitation. SetTextHeight would pixelify the font, so keep it tiny
Title:SetText(L.BOSS_YOU_DEFEATED)
Title:SetPoint("TOP", BannerTop, 0, -47)
Title:SetTextColor(1, 0, 0, 0)
Title:SetAlpha(1) -- Workaround for alpha animation bug. Keep it below SetTextColor, since it sets alpha to zero

BossBanner.SubTitle = BossBanner:CreateFontString("SubTitle", "ARTWORK", "GameFontNormalLarge")
local SubTitle = BossBanner.SubTitle
SubTitle:SetText(L.BOSS_KILL_SUBTITLE)
SubTitle:SetPoint("TOP", BottomFillagree, "BOTTOM", 0, 0)
SubTitle:SetTextColor(1, 0, 0, 0)
SubTitle:SetAlpha(1) -- Workaround for alpha animation bug. Keep it below SetTextColor, since it sets alpha to zero

-- OVERLAY, texture sublevel 2
BossBanner.FlashBurst = BossBanner:CreateTexture("FlashBurst", "OVERLAY", nil, 2)
local FlashBurst = BossBanner.FlashBurst
FlashBurst:SetBlendMode("ADD")
FlashBurst = SetAtlas(FlashBurst, "BossBanner-RedLightning", true)
FlashBurst:SetPoint("CENTER", SkullSpikes, 15, -4)
FlashBurst:SetAlpha(0.01)

BossBanner.FlashBurstLeft = BossBanner:CreateTexture("FlashBurstLeft", "OVERLAY", nil, 2)
local FlashBurstLeft = BossBanner.FlashBurstLeft
FlashBurstLeft:SetBlendMode("ADD")
FlashBurstLeft = SetAtlas(FlashBurstLeft, "BossBanner-RedLightning", true)
FlashBurstLeft:SetPoint("CENTER", SkullSpikes, -15, -4)
FlashBurstLeft:SetAlpha(0.01)

-- OVERLAY, texture sublevel 3
BossBanner.FlashBurstCenter = BossBanner:CreateTexture("FlashBurstCenter", "OVERLAY", nil, 3)
local FlashBurstCenter = BossBanner.FlashBurstCenter
FlashBurstCenter:SetBlendMode("ADD")
FlashBurstCenter = SetAtlas(FlashBurstCenter, "BossBanner-RedLightning", true)
FlashBurstCenter:SetPoint("CENTER", SkullSpikes)
FlashBurstCenter:SetAlpha(0.01)

-- OVERLAY, texture sublevel 4
BossBanner.RedFlash = BossBanner:CreateTexture("RedFlash", "OVERLAY", nil, 4) -- retail writes RedFlash twice, but the animation runs on this texture
local RedFlash = BossBanner.RedFlash
RedFlash:SetBlendMode("ADD")
RedFlash = SetAtlas(RedFlash, "BossBanner-RedFlash", true)
RedFlash:SetPoint("CENTER", SkullSpikes, 1, -4)
RedFlash:SetAlpha(0.01)


-- OnItemEnter/Leave functions, for the loot frame
local function BossBanner_OnLootItemEnter(self)
	-- no tooltip when banner is animating out
	if BossBanner.animState ~= BB_STATE_BANNER_OUT and not BossBanner.showingTooltip then -- avoid OnEnter spam by checking for tooltip being visible
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetHyperlink(self:GetParent().itemLink)
		GameTooltip:Show()
		BossBanner.showingTooltip = true
	end
end

local function BossBanner_OnLootItemLeave() -- self
	if BossBanner.showingTooltip then
		GameTooltip:Hide()
		BossBanner.showingTooltip = false
	end
end

-- Loot frame factory, based on BossBannerLootFrameTemplate
local function createLootFrame(parent)
	local frame = CreateFrame("Frame", nil, parent)
	frame:SetSize(269, 44)

	local effectiveScale = frame:GetEffectiveScale()

	-- Background texture
	frame.Background = frame:CreateTexture(nil, "BACKGROUND")
	local Background = frame.Background
	Background:SetBlendMode("BLEND")
	Background = SetAtlas(Background, "LootBanner-ItemBg", true)
	Background:SetPoint("CENTER")

	-- Icon texture
	frame.Icon = frame:CreateTexture(nil, "BORDER")
	local Icon = frame.Icon
	Icon:SetSize(37, 37)
	Icon:SetPoint("LEFT", --[[124]] 14, 0) -- Workaround for Translation last frame flicker of IconHitBox animations 124 initial point is mimicked in animations. Also prevents the need for OnFinished SetPoint
	Icon:SetTexture("Interface\\Icons\\inv_misc_bag_felclothbag")

	-- FontString for Item Count
	frame.Count = frame:CreateFontString(nil, "ARTWORK", "NumberFontNormal")
	local Count = frame.Count
	if BBfont then
		Count:SetFont(BBfont, 14 + DBM.Options.BBFontSize, DBM.Options.BBFontStyle)
		if DBM.Options.BBFontShadow then
			Count:SetShadowOffset(1, -1)
		end
	end
	Count:SetJustifyH("RIGHT")
	Count:SetPoint("BOTTOMRIGHT", Icon, -5, 2)
	Count:Hide()

	-- FontString for Item Name
	frame.ItemName = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalMed3") -- Same as retail GameFontNormalMed2
	local ItemName = frame.ItemName
	if BBfont then
		ItemName:SetFont(BBfont, 14 + DBM.Options.BBFontSize, DBM.Options.BBFontStyle)
		if DBM.Options.BBFontShadow then
			ItemName:SetShadowOffset(1, -1)
		end
	end
	ItemName:SetWordWrap(false) -- try to mimic maxLines = 1
	ItemName:SetJustifyH("LEFT")
	ItemName:SetSize(204, 0)
	ItemName:SetPoint("TOPLEFT", frame, 56, -7)

	-- FontString for Set Name (hidden)
	frame.SetName = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	local SetName = frame.SetName
	if BBfont then
		SetName:SetFont(BBfont, 12 + DBM.Options.BBFontSize, DBM.Options.BBFontStyle)
		if DBM.Options.BBFontShadow then
			SetName:SetShadowOffset(1, -1)
		end
	end
	SetName:SetWordWrap(false) -- try to mimic maxLines = 1
	SetName:SetJustifyH("LEFT")
	SetName:SetSize(204, 0)
	SetName:SetPoint("TOPLEFT", ItemName, "BOTTOMLEFT", 0, 0)
	SetName:SetTextColor(0, 1.0, 0)
	SetName:Hide()

	-- FontString for Player Name (originally), re-used for looted Boss name)
	frame.PlayerName = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	local PlayerName = frame.PlayerName
	if BBfont then
		PlayerName:SetFont(BBfont, 12 + DBM.Options.BBFontSize, DBM.Options.BBFontStyle)
		if DBM.Options.BBFontShadow then
			PlayerName:SetShadowOffset(1, -1)
		end
	end
	PlayerName:SetWordWrap(false) -- try to mimic maxLines = 1
	PlayerName:SetJustifyH("LEFT")
	PlayerName:SetSize(204, 0)
	PlayerName:SetPoint("TOPLEFT", ItemName, "BOTTOMLEFT", 0, 0)

	-- Icon Hitbox Frame
	frame.IconHitBox = CreateFrame("Frame", nil, frame)
	local IconHitBox = frame.IconHitBox
	IconHitBox:SetSize(37, 37)
	IconHitBox:SetPoint("CENTER", Icon)
	IconHitBox:EnableMouse(true) -- required for Mouse scripts

	-- IconBorder (hidden)
	IconHitBox.IconBorder = IconHitBox:CreateTexture(nil, "BORDER")
	local IconBorder = IconHitBox.IconBorder
	IconBorder:SetTexture("Interface\\Common\\WhiteIconFrame")
	IconBorder:SetSize(37, 37)
	IconBorder:SetPoint("CENTER")
	IconBorder:Hide()

	-- Glow Texture
	IconHitBox.Glow = IconHitBox:CreateTexture(nil, "ARTWORK")
	local Glow = IconHitBox.Glow
	Glow:SetBlendMode("ADD")
	Glow = SetAtlas(Glow, "LootBanner-IconGlow", true)
	Glow:SetPoint("CENTER")
	Glow:SetVertexColor(0.63921568627451, 0.2078431372549, 0.93333333333333)
	Glow:SetAlpha(0) -- Workaround to SetAlpha bug on OnFinished

	-- GlowWhite Texture
	IconHitBox.GlowWhite = IconHitBox:CreateTexture(nil, "ARTWORK")
	local GlowWhite = IconHitBox.GlowWhite
	GlowWhite:SetBlendMode("ADD")
	GlowWhite = SetAtlas(GlowWhite, "LootBanner-IconGlow", true)
	GlowWhite:SetPoint("CENTER")
	GlowWhite:SetAlpha(0) -- Workaround to SetAlpha bug on OnFinished

	-- Icon Overlay
	IconHitBox.IconOverlay = IconHitBox:CreateTexture(nil, "OVERLAY", nil, 1)
	local IconOverlay = IconHitBox.IconOverlay
	IconOverlay:SetSize(37, 37)
	IconOverlay:SetPoint("CENTER")
	IconOverlay:Hide()

	-- Icon Overlay 2
	IconHitBox.IconOverlay2 = IconHitBox:CreateTexture(nil, "OVERLAY", nil, 2)
	local IconOverlay2 = IconHitBox.IconOverlay2
	IconOverlay2:SetSize(37, 37)
	IconOverlay2:SetPoint("CENTER")
	IconOverlay2:Hide()

	-- Add the frame to the LootFrames table
	tinsert(parent.LootFrames, frame)

	-- Add scripts
	-- Add OnLoad script manually
	IconHitBox.UpdateTooltip = function(owner)
		BossBanner_OnLootItemEnter(owner)
	end
	IconHitBox:SetScript("OnEnter", BossBanner_OnLootItemEnter)
	IconHitBox:SetScript("OnLeave", BossBanner_OnLootItemLeave)

	-- Animations
	Background.animForAnim = Background:CreateAnimationGroup()
	Icon.animForAnim = Icon:CreateAnimationGroup()
	IconBorder.animForAnim = IconBorder:CreateAnimationGroup()
	IconOverlay.animForAnim = IconOverlay:CreateAnimationGroup()
	IconOverlay2.animForAnim = IconOverlay2:CreateAnimationGroup()
	Glow.animForAnim = Glow:CreateAnimationGroup()
	IconHitBox.animForAnim = IconHitBox:CreateAnimationGroup()
	GlowWhite.animForAnim = GlowWhite:CreateAnimationGroup()
	ItemName.animForAnim = ItemName:CreateAnimationGroup()
	PlayerName.animForAnim = PlayerName:CreateAnimationGroup()
	SetName.animForAnim = SetName:CreateAnimationGroup()

	-- Animation
	CreateAlphaAnim(Background.animForAnim, 1, 0, -1) -- Workaround to SetAlpha bug on OnFinished. fromAlpha="0" toAlpha="1"
	CreateAlphaAnim(Background.animForAnim, 1, 0.45, 1)

	CreateAlphaAnim(Icon.animForAnim, 1, 0, -1, 0.1) -- Workaround to SetAlpha bug on OnFinished. fromAlpha="0" toAlpha="1"
	CreateAlphaAnim(Icon.animForAnim, 1, 0.25, 1, 0.1)

	CreateAlphaAnim(IconBorder.animForAnim, 1, 0, -1, 0.1) -- Workaround to SetAlpha bug on OnFinished. fromAlpha="0" toAlpha="1"
	CreateAlphaAnim(IconBorder.animForAnim, 1, 0.25, 1, 0.1)

	CreateAlphaAnim(IconOverlay.animForAnim, 1, 0, -1, 0.1) -- Workaround to SetAlpha bug on OnFinished. fromAlpha="0" toAlpha="1"
	CreateAlphaAnim(IconOverlay.animForAnim, 1, 0.25, 1, 0.1)

	CreateAlphaAnim(IconOverlay2.animForAnim, 1, 0, -1, 0) -- Workaround to SetAlpha bug on OnFinished. fromAlpha="0" toAlpha="1"
	CreateAlphaAnim(IconOverlay2.animForAnim, 1, 0.25, 1, 0)

	CreateTranslationAnim(Icon.animForAnim, 1, 0, 110*effectiveScale, 0)
	CreateTranslationAnim(Icon.animForAnim, 1, 0.4, -110*effectiveScale, 0, 0.25, "OUT")

	CreateTranslationAnim(IconHitBox.animForAnim, 1, 0, 110*effectiveScale, 0)
	CreateTranslationAnim(IconHitBox.animForAnim, 1, 0.4, -110*effectiveScale, 0, 0.25, "OUT") -- group, order, duration, xOffset, yOffset, delay, smoothing

	CreateAlphaAnim(Glow.animForAnim, 1, 0, -1) -- Workaround to SetAlpha bug on OnFinished. fromAlpha="0" toAlpha="1"
	CreateAlphaAnim(Glow.animForAnim, 1, 0.15, 1, nil, "IN")
	CreateAlphaAnim(Glow.animForAnim, 1, 0.10, 1, 0.15) -- Workaround to SetAlpha bug on OnFinished. fromAlpha="1" toAlpha="0"
	CreateAlphaAnim(Glow.animForAnim, 1, 1, -1, 0.25) -- REVIEW order of this animation. May change order and delays

	CreateAlphaAnim(GlowWhite.animForAnim, 1, 0, -1) -- Workaround to SetAlpha bug on OnFinished. fromAlpha="0" toAlpha="1"
	CreateAlphaAnim(GlowWhite.animForAnim, 1, 0.25, 1, nil, "IN")
	CreateAlphaAnim(GlowWhite.animForAnim, 1, 0.25, -1, 0.25) --  REVIEW order
--	CreateScaleAnim(GlowWhite.animForAnim, 1, 0, 1, 1)
	CreateScaleAnim(GlowWhite.animForAnim, 1, 0.25, 1.25, 1.25, nil, "IN_OUT") -- group, order, duration, scaleX, scaleY, delay, smoothing)

	CreateAlphaAnim(ItemName.animForAnim, 1, 0, -1, 0.4)
	CreateAlphaAnim(ItemName.animForAnim, 1, 0.25, 1, 0.4)

	CreateAlphaAnim(PlayerName.animForAnim, 1, 0, -1, 0.4)
	CreateAlphaAnim(PlayerName.animForAnim, 1, 0.25, 1, 0.4)

	CreateAlphaAnim(SetName.animForAnim, 1, 0, -1, 0.4)
	CreateAlphaAnim(SetName.animForAnim, 1, 0.25, 1, 0.4)

	-- AnimationGroup
	frame.Anim = {}
	local Anim = frame.Anim
	Anim.Background = Background.animForAnim
	Anim.Icon = Icon.animForAnim
	Anim.IconBorder = IconBorder.animForAnim
	Anim.IconOverlay = IconOverlay.animForAnim
	Anim.IconOverlay2 = IconOverlay2.animForAnim
	Anim.Glow = Glow.animForAnim
	Anim.IconHitBox = IconHitBox.animForAnim
	Anim.GlowWhite = GlowWhite.animForAnim
	Anim.ItemName = ItemName.animForAnim
	Anim.PlayerName = PlayerName.animForAnim
	Anim.SetName = SetName.animForAnim

	Anim.Background.DebugName = "Background"
	Anim.Icon.DebugName = "Icon"
	Anim.IconBorder.DebugName = "IconBorder"
	Anim.IconOverlay.DebugName = "IconOverlay"
	Anim.IconOverlay2.DebugName = "IconOverlay2"
	Anim.Glow.DebugName = "Glow"
	Anim.IconHitBox.DebugName = "IconHitBox"
	Anim.GlowWhite.DebugName = "GlowWhite"
	Anim.ItemName.DebugName = "ItemName"
	Anim.PlayerName.DebugName = "PlayerName"
	Anim.SetName.DebugName = "SetName"

--	local animCounter, animFinishedCounter = 0,0
	Anim.Play = function(self)
		-- Add OnPlay functionality manually
		-- SetAlpha cannot be set manually with OnPlay/OnFinished scripts, due to 3.3.5a animation system limitation. It will blink for 1 frame since AnimationGroup resets alpha to previous value.
--		Icon:SetPoint("LEFT", 124, 0)

		-- Play the AnimationGroup
		for _, anim in pairs(self) do
			if type(anim) == "table" then
--				animCounter = animCounter + 1
				anim:Stop()
				anim:Play()
				--[[
				anim:SetScript("OnFinished", function()
					animFinishedCounter = animFinishedCounter + 1
					if animFinishedCounter == animCounter then
						Anim.OnFinished()
					end
				end)
				]]
			end
		end
	end

	--[[ Add OnFinished functionality manually
	Anim.OnFinished = function()
		animCounter, animFinishedCounter = 0,0
		Icon:SetPoint("LEFT", 14, 0)
	end]]

	-- Return the frame
	return frame
end

-- Frames
local bossBannerLootFrame = createLootFrame(BossBanner)
bossBannerLootFrame:Hide()
bossBannerLootFrame:SetPoint("TOP", 0, -84)

-- Animations
-- AnimationGroup: AnimIn
SkullCircle.animForAnimIn = SkullCircle:CreateAnimationGroup()
BannerTop.animForAnimIn = BannerTop:CreateAnimationGroup()
BannerBottom.animForAnimIn = BannerBottom:CreateAnimationGroup()
BannerMiddle.animForAnimIn = BannerMiddle:CreateAnimationGroup()
BottomFillagree.animForAnimIn = BottomFillagree:CreateAnimationGroup()
SkullSpikes.animForAnimIn = SkullSpikes:CreateAnimationGroup()
RightFillagree.animForAnimIn = RightFillagree:CreateAnimationGroup()
LeftFillagree.animForAnimIn = LeftFillagree:CreateAnimationGroup()
BannerTopGlow.animForAnimIn = BannerTopGlow:CreateAnimationGroup()
BannerBottomGlow.animForAnimIn = BannerBottomGlow:CreateAnimationGroup()
BannerMiddleGlow.animForAnimIn = BannerMiddleGlow:CreateAnimationGroup()
RedFlash.animForAnimIn = RedFlash:CreateAnimationGroup()
FlashBurst.animForAnimIn = FlashBurst:CreateAnimationGroup()
FlashBurstLeft.animForAnimIn = FlashBurstLeft:CreateAnimationGroup()
FlashBurstCenter.animForAnimIn = FlashBurstCenter:CreateAnimationGroup()
Title.animForAnimIn = Title:CreateAnimationGroup()
SubTitle.animForAnimIn = SubTitle:CreateAnimationGroup()

-- Order 1 of AnimIn (0.15s duration)
CreateScaleAnim(SkullCircle.animForAnimIn, 1, 0, 5, 5)
CreateScaleAnim(SkullCircle.animForAnimIn, 1, 0.15, 0.2, 0.2)
CreateAlphaAnim(SkullCircle.animForAnimIn, 1, 0, -1)
CreateAlphaAnim(SkullCircle.animForAnimIn, 1, 0.1, 1)

-- Order 2 of AnimIn (with order 1 set to 0.15s endDelay)
CreateAlphaAnim(BannerTop.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(BannerTop.animForAnimIn, 2, 0.25, 1, 0.2)
CreateScaleAnim(BannerTop.animForAnimIn, 1, 0, 0.1, 1, 0.15)
CreateScaleAnim(BannerTop.animForAnimIn, 2, 0.3, 10, 1, 0.1)

CreateAlphaAnim(BannerBottom.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(BannerBottom.animForAnimIn, 2, 0.25, 1, 0.2)
CreateScaleAnim(BannerBottom.animForAnimIn, 1, 0, 0.1, 1, 0.15)
CreateScaleAnim(BannerBottom.animForAnimIn, 2, 0.3, 10, 1, 0.1)

CreateAlphaAnim(BannerMiddle.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(BannerMiddle.animForAnimIn, 2, 0.25, 1, 0.2)
CreateScaleAnim(BannerMiddle.animForAnimIn, 1, 0, 0.1, 1, 0.15)
CreateScaleAnim(BannerMiddle.animForAnimIn, 2, 0.3, 10, 1, 0.1)

CreateAlphaAnim(BottomFillagree.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(BottomFillagree.animForAnimIn, 2, 0.15, 1)

CreateScaleAnim(SkullSpikes.animForAnimIn, 1, 0, 0.5, 0.5, 0.15)
CreateScaleAnim(SkullSpikes.animForAnimIn, 2, 0.1, 2, 2, 0.1)
CreateAlphaAnim(SkullSpikes.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(SkullSpikes.animForAnimIn, 2, 0.1, 1)

CreateAlphaAnim(RightFillagree.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(RightFillagree.animForAnimIn, 2, 0.1, 1)
--CreateTranslationAnim(RightFillagree.animForAnimIn, 1, 0, -37*bossBannerEffectiveScale, 0, 0.15)
CreateTranslationAnim(RightFillagree.animForAnimIn, 2, 0.15, 37*bossBannerEffectiveScale, 0, 0.15)
CreateScaleAnim(RightFillagree.animForAnimIn, 1, 0, 0.5, 0.5, 0.15, nil, nil, "BOTTOMLEFT")
CreateScaleAnim(RightFillagree.animForAnimIn, 2, 0.15, 2, 2, 0.15, nil, nil, "BOTTOMLEFT")
RightFillagree.animForAnimIn:SetScript("OnFinished", function()
	RightFillagree:SetPoint("CENTER", SkullCircle, "CENTER", 47, 6)
end)

CreateAlphaAnim(LeftFillagree.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(LeftFillagree.animForAnimIn, 2, 0.1, 1)
--CreateTranslationAnim(LeftFillagree.animForAnimIn, 1, 0, 37*bossBannerEffectiveScale, 0, 0.15)
CreateTranslationAnim(LeftFillagree.animForAnimIn, 2, 0.15, -37*bossBannerEffectiveScale, 0, 0.15)
CreateScaleAnim(LeftFillagree.animForAnimIn, 1, 0, 0.5, 0.5, 0.15, nil, nil, "BOTTOMRIGHT")
CreateScaleAnim(LeftFillagree.animForAnimIn, 2, 0.15, 2, 2, 0.15, nil, nil, "BOTTOMRIGHT")
LeftFillagree.animForAnimIn:SetScript("OnFinished", function()
	LeftFillagree:SetPoint("CENTER", SkullCircle, "CENTER", -47, 6)
end)

CreateAlphaAnim(BannerTopGlow.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(BannerTopGlow.animForAnimIn, 2, 0.25, 1, 0.9)
CreateScaleAnim(BannerTopGlow.animForAnimIn, 1, 0, 0.5, 1, 0.15)
CreateScaleAnim(BannerTopGlow.animForAnimIn, 2, 0.5, 3.2, 1, 0.9)
CreateAlphaAnim(BannerTopGlow.animForAnimIn, 2, 0.6, -1, 1.1)

CreateAlphaAnim(BannerBottomGlow.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(BannerBottomGlow.animForAnimIn, 2, 0.25, 1, 0.9)
CreateScaleAnim(BannerBottomGlow.animForAnimIn, 1, 0, 0.5, 1, 0.15)
CreateScaleAnim(BannerBottomGlow.animForAnimIn, 2, 0.5, 3.2, 1, 0.9)
CreateAlphaAnim(BannerBottomGlow.animForAnimIn, 2, 0.6, -1, 1.1)

CreateAlphaAnim(BannerMiddleGlow.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(BannerMiddleGlow.animForAnimIn, 2, 0.25, 1, 0.9)
CreateScaleAnim(BannerMiddleGlow.animForAnimIn, 1, 0, 0.5, 1, 0.15)
CreateScaleAnim(BannerMiddleGlow.animForAnimIn, 2, 0.5, 3.2, 1, 0.9)
CreateAlphaAnim(BannerMiddleGlow.animForAnimIn, 2, 0.6, -1, 1.1)

CreateAlphaAnim(Title.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(Title.animForAnimIn, 2, 0.25, 1, 0.2)

CreateAlphaAnim(SubTitle.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(SubTitle.animForAnimIn, 1, 0.25, 1, 0.2)

CreateAlphaAnim(RedFlash.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(RedFlash.animForAnimIn, 2, 0.1, 1)
CreateScaleAnim(RedFlash.animForAnimIn, 1, 0, 2.5, 2.5, 0.15)
CreateScaleAnim(RedFlash.animForAnimIn, 2, 0.25, 0.4, 0.4, nil, "IN")
CreateAlphaAnim(RedFlash.animForAnimIn, 2, 0.5, -1, 0.25)

CreateAlphaAnim(FlashBurst.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(FlashBurst.animForAnimIn, 2, 0.25, 1, 0.25)
CreateScaleAnim(FlashBurst.animForAnimIn, 1, 0, 1, 0.75, 0.15, nil, nil, "LEFT")
CreateScaleAnim(FlashBurst.animForAnimIn, 2, 0.4, 1.25, 1, 0.25, nil, nil, "LEFT")
--CreateTranslationAnim(FlashBurst.animForAnimIn, 1, 0, 0, 0, nil, nil, 0.15)
CreateTranslationAnim(FlashBurst.animForAnimIn, 2, 0.5, 10*bossBannerEffectiveScale, 0, 0.25)
CreateAlphaAnim(FlashBurst.animForAnimIn, 2, 0.4, -1, 0.25)

CreateAlphaAnim(FlashBurstLeft.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(FlashBurstLeft.animForAnimIn, 2, 0.25, 1, 0.25)
CreateScaleAnim(FlashBurstLeft.animForAnimIn, 1, 0, 1, 0.75, 0.15, nil, nil, "RIGHT")
CreateScaleAnim(FlashBurstLeft.animForAnimIn, 2, 0.5, 1.25, 1, 0.25, nil, nil, "RIGHT")
--CreateTranslationAnim(FlashBurstLeft.animForAnimIn, 1, 0, 0, 0, nil, nil, 0.15)
CreateTranslationAnim(FlashBurstLeft.animForAnimIn, 2, 0.5, -10*bossBannerEffectiveScale, 0, 0.25)
CreateAlphaAnim(FlashBurstLeft.animForAnimIn, 2, 0.5, -1, 0.25)

CreateAlphaAnim(FlashBurstCenter.animForAnimIn, 1, 0, -1, nil, nil, 0.15)
CreateAlphaAnim(FlashBurstCenter.animForAnimIn, 2, 0.25, 1, 0.25)
CreateScaleAnim(FlashBurstCenter.animForAnimIn, 1, 0, 1, 1, 0.15)
CreateScaleAnim(FlashBurstCenter.animForAnimIn, 2, 0.5, 1.25, 1.25, 0.25)
CreateAlphaAnim(FlashBurstCenter.animForAnimIn, 2, 0.5, -1, 0.25)

BossBanner.AnimIn = {}
local AnimIn = BossBanner.AnimIn
AnimIn.SkullCircle = SkullCircle.animForAnimIn
AnimIn.BannerTop = BannerTop.animForAnimIn
AnimIn.BannerBottom = BannerBottom.animForAnimIn
AnimIn.BannerMiddle = BannerMiddle.animForAnimIn
AnimIn.BottomFillagree = BottomFillagree.animForAnimIn
AnimIn.SkullSpikes = SkullSpikes.animForAnimIn
AnimIn.RightFillagree = RightFillagree.animForAnimIn
AnimIn.LeftFillagree = LeftFillagree.animForAnimIn
AnimIn.BannerTopGlow = BannerTopGlow.animForAnimIn
AnimIn.BannerBottomGlow = BannerBottomGlow.animForAnimIn
AnimIn.BannerMiddleGlow = BannerMiddleGlow.animForAnimIn
AnimIn.RedFlash = RedFlash.animForAnimIn
AnimIn.FlashBurst = FlashBurst.animForAnimIn
AnimIn.FlashBurstLeft = FlashBurstLeft.animForAnimIn
AnimIn.FlashBurstCenter = FlashBurstCenter.animForAnimIn
AnimIn.Title = Title.animForAnimIn
AnimIn.SubTitle = SubTitle.animForAnimIn

AnimIn.Play = function(self)
	if BossBanner.AnimOut:IsPlaying() then
		BossBanner.AnimOut:Stop()
	end

	LeftFillagree:SetPoint("CENTER", SkullCircle, "CENTER", -10, 6)
	RightFillagree:SetPoint("CENTER", SkullCircle, "CENTER", 10, 6)
	SkullCircle:SetAlpha(1)
	LootCircle:SetAlpha(0)

	for _, anim in pairs(self) do
		if type(anim) == "table" then -- reject functions
			anim:Stop()
			anim:Play()
		end
	end
end

AnimIn.Stop = function(self)
	for _, anim in pairs(self) do
		if type(anim) == "table" then
			anim:Stop()
		end
	end
end

-- AnimationGroup: AnimSwitch
SkullCircle.animForAnimSwitch = SkullCircle:CreateAnimationGroup()
Title.animForAnimSwitch = Title:CreateAnimationGroup()
SubTitle.animForAnimSwitch = SubTitle:CreateAnimationGroup()
LootCircle.animForAnimSwitch = LootCircle:CreateAnimationGroup()

CreateAlphaAnim(SkullCircle.animForAnimSwitch, 1, 0, 1)
CreateAlphaAnim(SkullCircle.animForAnimSwitch, 1, 0.5, -1)

CreateAlphaAnim(Title.animForAnimSwitch, 1, 0, 1)
CreateAlphaAnim(Title.animForAnimSwitch, 1, 0.25, -1)

CreateAlphaAnim(SubTitle.animForAnimSwitch, 1, 0, 1)
CreateAlphaAnim(SubTitle.animForAnimSwitch, 1, 0.25, -1)

CreateAlphaAnim(LootCircle.animForAnimSwitch, 1, 0, 0)
CreateAlphaAnim(LootCircle.animForAnimSwitch, 1, 0.5, 1)

BossBanner.AnimSwitch = {}
local AnimSwitch = BossBanner.AnimSwitch
AnimSwitch.SkullCircle = SkullCircle.animForAnimSwitch
AnimSwitch.Title = Title.animForAnimSwitch
AnimSwitch.SubTitle = SubTitle.animForAnimSwitch
AnimSwitch.LootCircle = LootCircle.animForAnimSwitch

AnimSwitch.Play = function(self)
	-- intended final alpha, and animation will workaround OnFinished alpha bug
	SkullCircle:SetAlpha(0)
	Title:SetAlpha(0)
	SubTitle:SetAlpha(0)
	LootCircle:SetAlpha(1)

	for _, anim in pairs(self) do
		if type(anim) == "table" then
			anim:Stop()
			anim:Play()
		end
	end
end

AnimSwitch.Stop = function(self)
	for _, anim in pairs(self) do
		if type(anim) == "table" then
			anim:Stop()
		end
	end
end

local function BossBanner_OnAnimOutFinished(self) -- moved up from retail source code, to avoid globals
	local banner = self:GetParent()
	banner.animState = nil
	banner.lootShown = 0
	banner:Hide()
	banner:SetHeight(banner.baseHeight)
	-- Disabling all of these SetAlpha due to 3.3.5a animation bug that holds attributes like alpha hostage until AnimationGroup OnFinished ends.
	-- banner.BannerTop:SetAlpha(0)
	-- banner.BannerBottom:SetAlpha(0)
	-- banner.BannerMiddle:SetAlpha(0)
	-- banner.BottomFillagree:SetAlpha(0)
	-- banner.SkullSpikes:SetAlpha(0)
	-- banner.RightFillagree:SetAlpha(0)
	-- banner.LeftFillagree:SetAlpha(0)
	-- banner.Title:SetAlpha(0)
	-- banner.SubTitle:SetAlpha(0)
	-- banner.FlashBurst:SetAlpha(0)
	-- banner.FlashBurstLeft:SetAlpha(0)
	-- banner.FlashBurstCenter:SetAlpha(0)
	-- banner.RedFlash:SetAlpha(0)
	for i = 1, #banner.LootFrames do
		banner.LootFrames[i]:Hide()
	end
	banner:SetHeight(banner.baseHeight)
	TopBannerManager_BannerFinished()
end

-- AnimationGroup: AnimOut
BossBanner.AnimOut = BossBanner:CreateAnimationGroup()
CreateAlphaAnim(BossBanner.AnimOut, 1, 0, 1)
CreateAlphaAnim(BossBanner.AnimOut, 1, 0.5, -1)
BossBanner.AnimOut:SetScript("OnFinished", function(self)
	BossBanner_OnAnimOutFinished(self)
end)

------------------------------------------------------------------
-- https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_FrameXML/BossBannerToast.lua
local function BossBanner_AnimBannerIn(self)
	self.lootShown = 0		-- how many items the UI is displaying
	self.AnimIn:Play()
end

local function BossBanner_AnimKillHold() -- self
	-- nothing here
end

local function BossBanner_AnimSwitch(self, entry)
	if next(self.pendingLoot) then
		-- we have loot
		self.AnimSwitch:Play()
		if DBM.Options.PlayBBSound then
			PlaySoundFile(SOUNDKIT.UI_PERSONAL_LOOT_BANNER)
		end
		entry.duration = 0.5
	else
		entry.duration = 0
	end
end

local function BossBanner_AnimLootExpand(self, entry)
	-- don't need to expand for first item
	if self.lootShown > 0 and self.lootShown < BB_MAX_LOOT and next(self.pendingLoot) then
		entry.duration = BB_EXPAND_TIME
	else
		entry.duration = 0
	end
end

local function SetItemButtonQuality(button, quality)
	if button and button.IconBorder then
		button.IconBorder:SetTexture("Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\WhiteIconFrame")

		local color = quality and ITEM_QUALITY_COLORS[quality]
		button.IconBorder:SetVertexColor(color.r, color.g, color.b)
	end
end

local colorRarity = {
	["ff9d9d9d"] = 0,	-- Poor
	["ffffffff"] = 1,	-- Common
	["ff1eff00"] = 2,	-- Uncommon
	["ff0070dd"] = 3,	-- Rare
	["ffa335ee"] = 4,	-- Epic
	["ffff8000"] = 5,	-- Legendary
	["ffe6cc80"] = 6,	-- Artifact/Heirloom
}

local function findSetName(text)
    -- Pattern to match (X/Y) at the end of a string
    local pattern = "(.+)%s?%((%d+)/(%d+)%)$"

	local setName, current, total = text:match(pattern)

	if setName then
		return setName:trim(), tonumber(current), tonumber(total)
	end

    return nil  -- Set name not found
end

local itemScanTooltip
local function BossBanner_ConfigureLootFrame(lootFrame, data) -- moved up from retail source code, to avoid globals
	-- data: { itemID = itemID, quantity = quantity, slot = slot, lootSourceName = lootSourceName, itemLink = itemLink, texture = texture }
	local _, itemName, itemRarity, itemTexture, colorString, rarityColor, setName
	itemName, _, itemRarity, _, _, _, _, _, _, itemTexture = GetItemInfo(data.itemLink)

	if not itemTexture then -- uncached item
		DBM:Debug("BossBanner caught an uncached item: " .. data.itemLink)
		-- retrieve itemName and itemRarity from itemLink
		_, _, colorString, _, _, _, _, _, _, _, _, _, _, itemName = strfind(data.itemLink, "|?c?(%x*)|?H?([^:]*):?(%d+):?(%d*):?(%d*):?(%d*):?(%d*):?(%d*):?(%-?%d*):?(%-?%d*):?(%d*)|?h?%[?([^%[%]]*)%]?|?h?|?r?")
		itemRarity = colorRarity[colorString]

		itemTexture = data.texture
	end

	if IsDressableItem(data.itemLink) then -- is gear
		-- retrieve item set through a hidden tooltip
		itemScanTooltip = itemScanTooltip or CreateFrame("GameTooltip", "BossBannerItemScanningTooltip", nil, "GameTooltipTemplate")
		itemScanTooltip:SetOwner(UIParent, "ANCHOR_NONE")
		itemScanTooltip:SetHyperlink(data.itemLink)
		for i = 2, itemScanTooltip:NumLines() do
			local text = _G["BossBannerItemScanningTooltipTextLeft"..i]:GetText()
			setName = findSetName(text)
			if setName then
				break
			end
		end
	end

	lootFrame.ItemName:SetText(itemName)
	rarityColor = ITEM_QUALITY_COLORS[itemRarity]
	lootFrame.ItemName:SetTextColor(rarityColor.r, rarityColor.g, rarityColor.b)
	lootFrame.Background:SetVertexColor(rarityColor.r, rarityColor.g, rarityColor.b)
	lootFrame.Icon:SetTexture(itemTexture)

	SetItemButtonQuality(lootFrame.IconHitBox, itemRarity)

	if data.quantity > 1 then
		lootFrame.Count:Show()
		lootFrame.Count:SetText(data.quantity)
	else
		lootFrame.Count:Hide()
	end

	if setName then
		lootFrame.ItemName:ClearAllPoints()
		lootFrame.ItemName:SetPoint("TOPLEFT", 56, -2)
		lootFrame.SetName:SetText(("Set: %s"):format(setName))
		lootFrame.SetName:Show()
		lootFrame.PlayerName:ClearAllPoints()
		lootFrame.PlayerName:SetPoint("TOPLEFT", lootFrame.SetName, "BOTTOMLEFT", 0, 0)
	else
		lootFrame.ItemName:ClearAllPoints()
		lootFrame.ItemName:SetPoint("TOPLEFT", 56, -7)
		lootFrame.SetName:Hide()
		lootFrame.PlayerName:ClearAllPoints()
		lootFrame.PlayerName:SetPoint("TOPLEFT", lootFrame.ItemName, "BOTTOMLEFT", 0, 0)
	end

	lootFrame.PlayerName:SetText(data.lootSourceName) -- Will be used for looted Boss/Treasure Chest name, so replaced data.playerName with a custom value
--	local classColor = RAID_CLASS_COLORS[data.className]
--	lootFrame.PlayerName:SetTextColor(classColor.r, classColor.g, classColor.b)
	lootFrame.itemLink = data.itemLink
end

local function BossBanner_AnimLootInsert(self, entry)
	local key, data = next(self.pendingLoot)
	if key and self.lootShown < BB_MAX_LOOT then
		-- we have an item, show it
		self.pendingLoot[key] = nil
		self.lootShown = self.lootShown + 1
		local lootFrame = self.LootFrames[self.lootShown]
		if not lootFrame then
			lootFrame = createLootFrame(self)
			lootFrame:SetPoint("TOP", self.LootFrames[self.lootShown - 1], "BOTTOM", 0, -6)
		end
		BossBanner_ConfigureLootFrame(lootFrame, data)
		lootFrame:Show()
		lootFrame.Anim:Play()
		-- loop back if more items
		if next(self.pendingLoot) and self.lootShown < BB_MAX_LOOT then
			BossBanner.SetAnimState(self, BB_STATE_LOOT_EXPAND)
			return true
		end
	end
	if self.lootShown > 0 then
		entry.duration = 4
	else
		entry.duration = 0
	end
end

local function BossBanner_AnimBannerOut(self) -- self, entry
	self.AnimOut:Play()
end

local BB_ANIMATION_CONTROL = {
	[BB_STATE_BANNER_IN] =	{ duration = 1.85,	onStartFunc = BossBanner_AnimBannerIn },
	[BB_STATE_KILL_HOLD] =	{ duration = 2,		onStartFunc = BossBanner_AnimKillHold },
	[BB_STATE_SWITCH] =		{ duration = nil,	onStartFunc = BossBanner_AnimSwitch },
	[BB_STATE_LOOT_EXPAND] ={ duration = nil,	onStartFunc = BossBanner_AnimLootExpand },
	[BB_STATE_LOOT_INSERT] ={ duration = nil,	onStartFunc = BossBanner_AnimLootInsert },

	-- The duration for BB_STATE_BANNER_OUT only needs to be longer than the animation time of AnimOut,
	-- which is 0.5 seconds. BossBanner_OnAnimOutFinished will then preempt the state machine and end the animation.
	[BB_STATE_BANNER_OUT] =	{ duration = 5,	onStartFunc = BossBanner_AnimBannerOut },
}

local function BossBanner_BeginAnims(self, animState)
	BossBanner.SetAnimState(self, animState or BB_STATE_BANNER_IN)
end

function BossBanner.SetAnimState(self, animState)
	local entry = BB_ANIMATION_CONTROL[animState]
	if entry then
		local redirected = entry.onStartFunc(self, entry)
		if not redirected then
			self.animState = animState
			self.animTimeLeft = entry.duration
		end
	else
		self.animState = nil
		self.animTimeLeft = nil
	end
end

local defaultTranslationOffsetsTable = {
	["RightFillagree-From"] = {-37, 0},
	["RightFillagree-To"] = {37, 0},
	["LeftFillagree-From"] = {37, 0},
	["LeftFillagree-To"] = {-37, 0},
--	["FlashBurst-From"] = {0, 0},
	["FlashBurst-To"] = {10, 0},
--	["FlashBurstLeft-From"] = {0, 0},
	["FlashBurstLeft-To"] = {-10, 0},
	["LootFrame-Icon-From"] = {110, 0},
	["LootFrame-Icon-To"] = {-110, 0},
}

local xOffset, yOffset
local function validateOffsets(animation, defaultkey, effectiveScale)
	xOffset, yOffset = animation:GetOffset()
	if round(xOffset, 0) ~= round((defaultTranslationOffsetsTable[defaultkey][1]*effectiveScale), 0) then -- due to inconsistent precision with floats, use round for a preventive measure
		xOffset = defaultTranslationOffsetsTable[defaultkey][1]*effectiveScale
	end
	if round(yOffset, 0) ~= round((defaultTranslationOffsetsTable[defaultkey][2]*effectiveScale), 0) then -- due to inconsistent precision with floats, use round for a preventive measure
		yOffset = defaultTranslationOffsetsTable[defaultkey][2]*effectiveScale
	end

	animation:SetOffset(xOffset, yOffset)
end

local function fixTranslationAnim()
	local effectiveScale = BossBanner:GetEffectiveScale() -- Lootframes inherit from this too, so keep it as is
--	local rightFillagreeTranslationAnimFrom = (select(3, BossBanner.RightFillagree.animForAnimIn:GetAnimations()))
--	local rightFillagreeTranslationAnimTo = (select(4, BossBanner.RightFillagree.animForAnimIn:GetAnimations()))
	local rightFillagreeTranslationAnimTo = (select(3, BossBanner.RightFillagree.animForAnimIn:GetAnimations()))
--	local leftFillagreeTranslationAnimFrom = (select(3, BossBanner.LeftFillagree.animForAnimIn:GetAnimations()))
--	local leftFillagreeTranslationAnimTo = (select(4, BossBanner.LeftFillagree.animForAnimIn:GetAnimations()))
	local leftFillagreeTranslationAnimTo = (select(3, BossBanner.LeftFillagree.animForAnimIn:GetAnimations()))
--	local flashBurstTranslationAnimTo = (select(6, BossBanner.FlashBurst.animForAnimIn:GetAnimations()))
--	local flashBurstLeftTranslationAnimTo = (select(6, BossBanner.FlashBurstLeft.animForAnimIn:GetAnimations()))
	local flashBurstTranslationAnimTo = (select(5, BossBanner.FlashBurst.animForAnimIn:GetAnimations()))
	local flashBurstLeftTranslationAnimTo = (select(5, BossBanner.FlashBurstLeft.animForAnimIn:GetAnimations()))

	local lootFrameIconTranslationAnimFrom, lootFrameIconTranslationAnimTo

--	validateOffsets(rightFillagreeTranslationAnimFrom, "RightFillagree-From", effectiveScale)
	validateOffsets(rightFillagreeTranslationAnimTo, "RightFillagree-To", effectiveScale)
--	validateOffsets(leftFillagreeTranslationAnimFrom, "LeftFillagree-From", effectiveScale)
	validateOffsets(leftFillagreeTranslationAnimTo, "LeftFillagree-To", effectiveScale)
	validateOffsets(flashBurstTranslationAnimTo, "FlashBurst-To", effectiveScale)
	validateOffsets(flashBurstLeftTranslationAnimTo, "FlashBurstLeft-To", effectiveScale)

	for _, lootFrame in ipairs(BossBanner.LootFrames) do
		lootFrameIconTranslationAnimFrom, lootFrameIconTranslationAnimTo = select(3, lootFrame.Icon.animForAnim:GetAnimations())
		validateOffsets(lootFrameIconTranslationAnimFrom, "LootFrame-Icon-From", effectiveScale)
		validateOffsets(lootFrameIconTranslationAnimTo, "LootFrame-Icon-To", effectiveScale)

		lootFrameIconTranslationAnimFrom, lootFrameIconTranslationAnimTo = lootFrame.IconHitBox.animForAnim:GetAnimations()
		validateOffsets(lootFrameIconTranslationAnimFrom, "LootFrame-Icon-From", effectiveScale)
		validateOffsets(lootFrameIconTranslationAnimTo, "LootFrame-Icon-To", effectiveScale)
	end
end

local function BossBanner_Play(self, data)
	if data then
		fixTranslationAnim()
		if data.mode == "KILL" then
			self.Title:SetAlpha(1)
			self.SubTitle:SetAlpha(1)
			self.Title:SetText(data.name)
			self.SubTitle:Show()
			self.Title:Show()
			self:Show()
			self.encounterID = data.encounterID
			self.encounterName = data.name
			BossBanner_BeginAnims(self)
			if DBM.Options.PlayBBSound then
				PlaySoundFile(SOUNDKIT.UI_RAID_BOSS_DEFEATED)
			end
		elseif data.mode == "LOOT" then
			self.BannerTop:SetAlpha(1)
			self.BannerBottom:SetAlpha(1)
			self.BannerMiddle:SetAlpha(1)
			self.RightFillagree:SetAlpha(1)
			self.LeftFillagree:SetAlpha(1)
			self.BottomFillagree:SetAlpha(1)
			self.SkullSpikes:SetAlpha(1)
			self.SkullCircle:SetAlpha(0)
			self.LootCircle:SetAlpha(1)
			self.Title:Hide()
			self.SubTitle:Hide()
			self:Show()
			BossBanner_BeginAnims(self, BB_STATE_LOOT_EXPAND)
			if DBM.Options.PlayBBSound then
				PlaySoundFile(SOUNDKIT.UI_PERSONAL_LOOT_BANNER)
			end
		end
	end
end

local function BossBanner_Stop(self)
	self.AnimIn:Stop()
	self.AnimSwitch:Stop()
	self.AnimOut:Stop()
	self:Hide()
end

local function BossBanner_IsExclusiveQueued() -- moved up from retail source code, to avoid globals
	return true
end


function BossBanner:OnEvent(event, ...)
	if not DBM.Options.EnableBB then return end
	DBM:Debug("DBM BossBanner:OnEvent called with the following args--> event: "..event..", vararg: "..tconcat({...}, ", "), 3)
	if event == "BOSS_KILL" then
		wipe(self.pendingLoot)
		local encounterID, name = ...
		TopBannerManager_Show(self, { encounterID = encounterID, name = name, mode = "KILL" }, BossBanner_IsExclusiveQueued)
		DBM:Unschedule(BossBanner.ClearEncounterCache)
		DBM:Schedule(150, BossBanner.ClearEncounterCache, BossBanner)
	elseif event == "ENCOUNTER_LOOT_RECEIVED" and DBM.Options.PlayBBLoot then -- encounterId, itemID, itemLink, quantity, slot, texture, lootSourceName, lootSourceGUID
		local encounterID, itemID, itemLink, quantity, slot, texture, lootSourceName = ...
		-- local _, instanceType = GetInstanceInfo()
		if encounterID == self.encounterID --[[and (instanceType == "party" or instanceType == "raid")]] then
			-- add loot to pending list
			local data = { itemID = itemID, quantity = quantity, slot = slot, lootSourceName = lootSourceName, itemLink = itemLink, texture = texture } -- added texture to circumvent uncached items
			tinsert(self.pendingLoot, data)
			-- check state
			if ( self.animState == BB_STATE_LOOT_INSERT and self.lootShown < BB_MAX_LOOT ) then
				-- show it now
				BossBanner.SetAnimState(self, BB_STATE_LOOT_EXPAND)
			elseif ( not self.animState and self.lootShown == 0 ) then
				-- banner is not displaying and have not done loot for this encounter yet
				-- TODO: animate in kill banner
				TopBannerManager_Show(self, { encounterID = encounterID, name = nil, mode = "LOOT" }, BossBanner_IsExclusiveQueued)
			end
		end
	end
end

local function BossBanner_OnLoad(self)
	self.PlayBanner = BossBanner_Play
	self.StopBanner = BossBanner_Stop
	self:RegisterEvent("LOOT_OPENED")
	self.pendingLoot = {}
	self.baseHeight = self:GetHeight()
end

local function keyPairsConcat(table, separator)
	local array = {}
	for k in pairs(table) do
		tinsert(array, k)
	end
	if not array then return "" end
	return tconcat(array, separator or ", ")
end

local function BossBanner_OnEvent(self, event)
	if event == "LOOT_OPENED" then
		if self.encounterID then
			local encounterBossMod = DBM:GetModByName(self.encounterID)
			-- check if DBM mod exists/is loaded
			if not encounterBossMod then
				DBM:Debug("BossBanner: no mod found for encounter "..tostring(self.encounterID)..". Loot fetching denied.", 3)
				return
			end

			-- check if player is in DBM mod mapID/zone
			local zoneName = GetRealZoneText()
			local mapID = GetCurrentMapAreaID() > 4 and GetCurrentMapAreaID() or GetCurrentMapContinent() -- workaround to support world bosses mod loading
			local encounterBossModMapOrZone = encounterBossMod.zones
			DBM:Debug("BossBanner: Before fetching loot, checking encounter "..tostring(self.encounterID).." zones {"..keyPairsConcat(encounterBossModMapOrZone).."}, for map: "..tostring(mapID).." or zone: "..tostring(zoneName)..". Results are: map-"..tostring(encounterBossModMapOrZone[mapID])..", zone-"..tostring(encounterBossModMapOrZone[zoneName]), 3)
			if not encounterBossModMapOrZone[mapID] and not encounterBossModMapOrZone[zoneName] then
				DBM:Debug("BossBanner: Looting outside of zone for encounter "..tostring(self.encounterID)..". Loot fetching denied.", 3)
				return
			end
			DBM:Debug("BossBanner: Loot fetching allowed for encounter "..tostring(self.encounterID), 3)
			BossBanner_FetchAndSyncLootItems(self)
		end
	end
end

local function BossBanner_OnUpdate(self, elapsed)
	if not self.animState then
		return
	end
	self.animTimeLeft = self.animTimeLeft - elapsed
	if self.animState == BB_STATE_LOOT_EXPAND then
		local newHeight = self.baseHeight + (self.lootShown * BB_EXPAND_HEIGHT) - (max(self.animTimeLeft, 0) / BB_EXPAND_TIME * BB_EXPAND_HEIGHT)
		self:SetHeight(newHeight)
	elseif self.animState == BB_STATE_LOOT_INSERT and self.showingTooltip then
		-- keep it at 2 seconds left
		self.animTimeLeft = 2
	end
	if ( self.animTimeLeft <= 0 ) then
		BossBanner.SetAnimState(self, self.animState + 1)
		if ( not self.animTimeLeft ) then
			self.animState = nil
		end
	end
end

local function BossBanner_OnMouseDown(...)
	local frame, button = ...
	if button == "RightButton" then
		BossBanner_Stop(frame)
		wipe(frame.pendingLoot) -- prevent pending loot from refiring BossBanner on my workaround in TopBannerManager_BannerFinished
		BossBanner_OnAnimOutFinished(frame.AnimOut) -- passing a children frame of BossBanner to reuse code of self:GetParent, without disrupting the retail diff.
--		TopBannerManager_BannerFinished(frame) -- disabling this since it does not properly cancel the banner, and will cause previous shown loot to populate lootframes. This is a bug that is present on Retail blizzard code. To work around it, fire BossBanner_OnAnimOutFinished instead.
	end
end

BossBanner_OnLoad(BossBanner) -- simulate OnLoad script
BossBanner:SetScript("OnEvent", BossBanner_OnEvent)
BossBanner:SetScript("OnUpdate", BossBanner_OnUpdate)
BossBanner:SetScript("OnMouseDown", BossBanner_OnMouseDown)

function BossBanner:ClearEncounterCache()
	wipe(self.pendingLoot)
	self.encounterID = nil
	DBM:Debug("BossBanner:ClearEncounterCache called", 3)
end

function BossBanner:UpdateStyle()
	if not DBM.Options.OverrideBBFont then return end
	BBfont = DBM.Options.BBFont == "standardFont" and standardFont or DBM.Options.BBFont
	Title:SetFont(BBfont, 30 + DBM.Options.BBFontSize, DBM.Options.BBFontStyle)
	SubTitle:SetFont(BBfont, 16 + DBM.Options.BBFontSize, DBM.Options.BBFontStyle)
	if DBM.Options.BBFontShadow then
		Title:SetShadowOffset(1, -1)
		SubTitle:SetShadowOffset(1, -1)
	else
		Title:SetShadowOffset(0, 0)
		SubTitle:SetShadowOffset(0, 0)
	end

	for _, lootFrame in ipairs(BossBanner.LootFrames) do
		lootFrame.Count:SetFont(BBfont, 14 + DBM.Options.BBFontSize, DBM.Options.BBFontStyle)
		lootFrame.ItemName:SetFont(BBfont, 14 + DBM.Options.BBFontSize, DBM.Options.BBFontStyle)
		lootFrame.SetName:SetFont(BBfont, 12 + DBM.Options.BBFontSize, DBM.Options.BBFontStyle)
		lootFrame.PlayerName:SetFont(BBfont, 12 + DBM.Options.BBFontSize, DBM.Options.BBFontStyle)

		if DBM.Options.BBFontShadow then
			lootFrame.Count:SetShadowOffset(1, -1)
			lootFrame.ItemName:SetShadowOffset(1, -1)
			lootFrame.SetName:SetShadowOffset(1, -1)
			lootFrame.PlayerName:SetShadowOffset(1, -1)
		else
			lootFrame.Count:SetShadowOffset(0, 0)
			lootFrame.ItemName:SetShadowOffset(0, 0)
			lootFrame.SetName:SetShadowOffset(0, 0)
			lootFrame.PlayerName:SetShadowOffset(0, 0)
		end
	end
end

function BossBanner:Test(mode)
	if mode == "KILL" then
		-- self:OnEvent("BOSS_KILL", "TestMod", "DBM Boss Test") -- goes into queue manager, so not great for testing
		BossBanner_Play(self, { encounterID = "TestMod", name = "DBM Test Boss", mode = "KILL" })
	elseif mode == "LOOT" then
		self.encounterID = "TestMod"
		self.encounterName = "DBM Test Boss"
		self.lootShown = 0		-- how many items the UI is displaying

		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 3377, "|cff9d9d9d|Hitem:3377:0:0:0:0:0:0:0:80|h[Canvas Bracers]|h|r", 1, 1, "Interface\\Icons\\INV_Bracer_13","Large Battered Chest", "") -- grey loot (from chest)
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 2770, "|cffffffff|Hitem:2770:0:0:0:0:0:0:0:80|h[Copper Ore]|h|r", 4, 2, "Interface\\Icons\\INV_Ore_Copper_01", "Large Battered Chest", "") -- white loot (from chest), with count
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 2977, "|cff1eff00|Hitem:2977:0:0:0:0:0:0:0:80|h[Veteran Armor]|h|r", 1, 3, "Interface\\Icons\\INV_Chest_Chain_09", "Large Battered Chest", "") -- green loot (from chest)
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 45087, "|cff0070dd|Hitem:45087:0:0:0:0:0:0:0:80|h[Runed Orb]|h|r", 1, 4, "Interface\\Icons\\inv_misc_runedorb_01", "Auriaya", "0xF1300082EB000A6D") -- blue loot (from boss)
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 45857, "|cffa335ee|Hitem:45857:0:0:0:0:0:0:0:80|h[Archivum Data Disc]|h|r", 1, 5, "Interface\\Icons\\INV_Misc_Platnumdisks", "Runemaster Molgeim", "0xF13000809F00091F") -- purple loot (from boss), quest item
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 45466, "|cffa335ee|Hitem:45466:0:0:0:0:0:0:0:80|h[Scale of Fates]|h|r", 1, 6, "Interface\\Icons\\INV_SpiritShard_02", "Cache of Storms", "") -- purple loot (from chest)
--		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 45246, "|cffa335ee|Hitem:45246:0:0:0:0:0:0:0:80|h[Golem-Shard Sticker]|h|r", 1, 7, "Interface\\Icons\\INV_Weapon_Shortblade_78", "XT-002 Deconstructor", "0xF15000820D0001AB#") -- purple loot (from boss)
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 51172, "|cffa335ee|Hitem:51172:0:0:0:0:0:0:0:80|h[Sanctified Lightsworn Handguards]|h|r", 1, 7, "Interface\\Icons\\inv_gauntlets_85", "Toravon the Ice Watcher", "0xF13000962100000F") -- purple loot (from boss), setitem
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 45038, "|cffff8000|Hitem:45038:0:0:0:0:0:0:0:80|h[Fragment of Val'anyr]|h|r", 1, 8, "Interface\\Icons\\INV_Ingot_Titansteel_red", "Cache of Storms", "") -- legendary loot (from chest)
	else
		self:OnEvent("BOSS_KILL", "TestMod", "DBM Boss Test")

		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 3377, "|cff9d9d9d|Hitem:3377:0:0:0:0:0:0:0:80|h[Canvas Bracers]|h|r", 1, 1, "Interface\\Icons\\INV_Bracer_13","Large Battered Chest", "") -- grey loot (from chest)
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 2770, "|cffffffff|Hitem:2770:0:0:0:0:0:0:0:80|h[Copper Ore]|h|r", 4, 2, "Interface\\Icons\\INV_Ore_Copper_01", "Large Battered Chest", "") -- white loot (from chest), with count
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 2977, "|cff1eff00|Hitem:2977:0:0:0:0:0:0:0:80|h[Veteran Armor]|h|r", 1, 3, "Interface\\Icons\\INV_Chest_Chain_09", "Large Battered Chest", "") -- green loot (from chest)
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 45087, "|cff0070dd|Hitem:45087:0:0:0:0:0:0:0:80|h[Runed Orb]|h|r", 1, 4, "Interface\\Icons\\inv_misc_runedorb_01", "Auriaya", "0xF1300082EB000A6D") -- blue loot (from boss)
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 45857, "|cffa335ee|Hitem:45857:0:0:0:0:0:0:0:80|h[Archivum Data Disc]|h|r", 1, 5, "Interface\\Icons\\INV_Misc_Platnumdisks", "Runemaster Molgeim", "0xF13000809F00091F") -- purple loot (from boss), quest item
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 45466, "|cffa335ee|Hitem:45466:0:0:0:0:0:0:0:80|h[Scale of Fates]|h|r", 1, 6, "Interface\\Icons\\INV_SpiritShard_02", "Cache of Storms", "") -- purple loot (from chest)
--		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 45246, "|cffa335ee|Hitem:45246:0:0:0:0:0:0:0:80|h[Golem-Shard Sticker]|h|r", 1, 7, "Interface\\Icons\\INV_Weapon_Shortblade_78", "XT-002 Deconstructor", "0xF15000820D0001AB#") -- purple loot (from boss)
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 51172, "|cffa335ee|Hitem:51172:0:0:0:0:0:0:0:80|h[Sanctified Lightsworn Handguards]|h|r", 1, 7, "Interface\\Icons\\inv_gauntlets_85", "Toravon the Ice Watcher", "0xF13000962100000F") -- purple loot (from boss), setitem
		self:OnEvent("ENCOUNTER_LOOT_RECEIVED", "TestMod", 45038, "|cffff8000|Hitem:45038:0:0:0:0:0:0:0:80|h[Fragment of Val'anyr]|h|r", 1, 8, "Interface\\Icons\\INV_Ingot_Titansteel_red", "Cache of Storms", "") -- legendary loot (from chest)
	end
end

end, ...)

-- DBM-Core/modules/Commands.lua
HUIDBM_Run(function(...)
local _, private = "DBM-Core", HUIDBM_private
local L = DBM_CORE_L

local LibStub = _G["LibStub"]
local LibLatency, LibDurability, AceTimer = LibStub("LibLatency", true), LibStub("LibDurability", true), LibStub("AceTimer-3.0")

local IsInGroup = private.IsInGroup

local playerName = UnitName("player")

local function strFromTime(time)
	if type(time) ~= "number" then time = 0 end
	time = floor(time)
	if time < 60 then
		return L.TIMER_FORMAT_SECS:format(time)
	elseif time % 60 == 0 then
		return L.TIMER_FORMAT_MINS:format(time/60)
	else
		return L.TIMER_FORMAT:format(time/60, time % 60)
	end
end

local function Pull(timer)
	local isTank = UnitGroupRolesAssigned("player")
	local LFGTankException = IsPartyLFG() and isTank --Tanks in LFG need to be able to send pull timer even if someone refuses to pass lead. LFG locks roles so no one can abuse this.
	if (DBM:GetRaidRank() == 0 and IsInGroup() and not LFGTankException) or select(2, IsInInstance()) == "pvp" or DBM:IsEncounterInProgress() then
		return DBM:AddMsg(L.ERROR_NO_PERMISSION)
	end
	if timer > 0 and timer < 3 then
		return DBM:AddMsg(L.TIME_TOO_SHORT)
	end
	local targetName = (UnitExists("target") and UnitIsEnemy("player", "target")) and UnitName("target") or nil--Filter non enemies in case player isn't targetting bos but another player/pet
	if targetName then
		private.sendSync("DBMv4-PT", timer .. "\t" .. DBM:GetCurrentArea() .. "\t" .. targetName)
	else
		private.sendSync("DBMv4-PT", timer .. "\t" .. DBM:GetCurrentArea())
	end
	-- Old chat message (requested)
	if IsInGroup() then
		local channel = ((GetNumRaidMembers() == 0) and "PARTY") or "RAID_WARNING"
		DBM:Unschedule(SendChatMessage)
		-- Pull announcer
		local savedDifficulty = DBM:GetCurrentInstanceDifficulty()
		if savedDifficulty:find("heroic") then
			SendChatMessage("{rt8} "..L.ANNOUNCE_PULL_MODE:format(PLAYER_DIFFICULTY2).." {rt8}", channel)
		elseif savedDifficulty:find("normal") then
			SendChatMessage(L.ANNOUNCE_PULL_MODE:format(PLAYER_DIFFICULTY1), channel)
		end
		SendChatMessage(L.ANNOUNCE_PULL:format(timer, playerName), channel)
		if timer > 7 then DBM:Schedule(timer - 7, SendChatMessage, L.ANNOUNCE_PULL:format(7, playerName), channel) end
		if timer > 5 then DBM:Schedule(timer - 5, SendChatMessage, L.ANNOUNCE_PULL:format(5, playerName), channel) end
		if timer > 3 then DBM:Schedule(timer - 3, SendChatMessage, L.ANNOUNCE_PULL:format(3, playerName), channel) end
		if timer > 2 then DBM:Schedule(timer - 2, SendChatMessage, L.ANNOUNCE_PULL:format(2, playerName), channel) end
		if timer > 1 then DBM:Schedule(timer - 1, SendChatMessage, L.ANNOUNCE_PULL:format(1, playerName), channel) end
		DBM:Schedule(timer, SendChatMessage, L.ANNOUNCE_PULL_NOW, channel)
	end
end

local stringWorkaround
local function Break(timer)
	if IsInGroup() and (DBM:GetRaidRank() == 0 or IsPartyLFG()) or DBM:IsEncounterInProgress() or select(2, IsInInstance()) == "pvp" then--No break timers if not assistant or if it's dungeon/raid finder/BG
		DBM:AddMsg(L.ERROR_NO_PERMISSION)
		return
	end
	if timer > 60 then
		DBM:AddMsg(L.BREAK_USAGE)
		return
	end
	timer = timer * 60 -- convert minutes to seconds
	private.sendSync("DBMv4-BT", timer)
	-- Old chat message (requested)
	if IsInGroup() then
		local channel = ((GetNumRaidMembers() == 0) and "PARTY") or "RAID_WARNING"
		DBM:Unschedule(SendChatMessage)

		local hour, minute = GetGameTime()
		minute = minute+(timer/60)
		if minute >= 60 then
			hour = hour + 1
			minute = minute - 60
		end
		minute = floor(minute)
		if minute < 10 then
			minute = tostring(0 .. minute)
		end
		stringWorkaround = stringWorkaround or CreateFrame("Button") -- ugly workaround for SendChatMessage not error with invalid escape sequence | coming from strFromTime; applied below with b:GetText(b:SetFormattedText(strFromTime(timer),3))
		SendChatMessage(L.BREAK_START:format(stringWorkaround:GetText(stringWorkaround:SetFormattedText(strFromTime(timer),3)).." ("..hour..":"..minute..")", playerName), channel)
		if timer/60 > 5 then DBM:Schedule(timer - 5*60, SendChatMessage, L.BREAK_MIN:format(5), channel) end
		if timer/60 > 2 then DBM:Schedule(timer - 2*60, SendChatMessage, L.BREAK_MIN:format(2), channel) end
		if timer/60 > 1 then DBM:Schedule(timer - 1*60, SendChatMessage, L.BREAK_MIN:format(1), channel) end
		if timer > 30 then DBM:Schedule(timer - 30, SendChatMessage, L.BREAK_SEC:format(30), channel) end
		DBM:Schedule(timer, SendChatMessage, L.ANNOUNCE_BREAK_OVER:format(hour..":"..minute), channel)
	end
end

local ShowLag, ShowDurability
do
	local tconcat, tinsert, tsort = table.concat, table.insert, table.sort

	local function SortLag(v1, v2)
		return (v1.worldlag or 0) < (v2.worldlag or 0)
	end

	function ShowLag()
		local sortLag, noLagResponse = {}, {}
		for _, v in pairs(DBM:GetRaidRoster()) do
			tinsert(sortLag, v)
		end
		tsort(sortLag, SortLag)
		DBM:AddMsg(L.LAG_HEADER)
		for _, v in ipairs(sortLag) do
			local name = v.name
			local playerColor = RAID_CLASS_COLORS[DBM:GetRaidClass(name)]
			if playerColor then
				name = ("|r|cff%.2x%.2x%.2x%s|r|cff%.2x%.2x%.2x"):format(playerColor.r * 255, playerColor.g * 255, playerColor.b * 255, name, 0.41 * 255, 0.8 * 255, 0.94 * 255)
			end
			if v.worldlag then
				DBM:AddMsg(L.LAG_ENTRY:format(name, v.worldlag, v.homelag), false)
			else
				tinsert(noLagResponse, v.name)
			end
		end
		if #noLagResponse > 0 then
			DBM:AddMsg(L.LAG_FOOTER:format(tconcat(noLagResponse, ", ")), false)
		end
	end

	if LibLatency then
		LibLatency:Register("DBM", function(homelag, worldlag, sender)
			if not sender then
				return
			end
			local player = DBM:GetRaidRoster()[sender]
			if player then
				player.homelag = homelag
				player.worldlag = worldlag
			end
		end)
	end

	local function SortDurability(v1, v2)
		return (v1.durpercent or 0) < (v2.durpercent or 0)
	end

	function ShowDurability()
		local sortDur, noDurResponse = {}, {}
		for _, v in pairs(DBM:GetRaidRoster()) do
			tinsert(sortDur, v)
		end
		tsort(sortDur, SortDurability)
		DBM:AddMsg(L.DUR_HEADER)
		for _, v in ipairs(sortDur) do
			local name = v.name
			local playerColor = RAID_CLASS_COLORS[DBM:GetRaidClass(name)]
			if playerColor then
				name = ("|r|cff%.2x%.2x%.2x%s|r|cff%.2x%.2x%.2x"):format(playerColor.r * 255, playerColor.g * 255, playerColor.b * 255, name, 0.41 * 255, 0.8 * 255, 0.94 * 255)
			end
			if v.durpercent then
				DBM:AddMsg(L.DUR_ENTRY:format(name, v.durpercent, v.durbroken), false)
			else
				tinsert(noDurResponse, v.name)
			end
		end
		if #noDurResponse > 0 then
			DBM:AddMsg(L.LAG_FOOTER:format(tconcat(noDurResponse, ", ")), false)
		end
	end

	if LibDurability then
		LibDurability:Register("DBM", function(percent, broken, sender)
			if not sender then
				return
			end
			local player = DBM:GetRaidRoster()[sender]
			if player then
				player.durpercent = percent
				player.durbroken = broken
			end
		end)
	end
end

if not _G["BigWigs"] then
	--Register pull and break slash commands for BW converts, if BW isn't loaded
	--This shouldn't raise an issue since BW SHOULD load before DBM in any case they are both present.
	SLASH_DEADLYBOSSMODSPULL1 = "/pull"
	SlashCmdList["DEADLYBOSSMODSPULL"] = function(msg)
		Pull(tonumber(msg) or 10)
	end
	SLASH_DEADLYBOSSMODSBREAK1 = "/break"
	SlashCmdList["DEADLYBOSSMODSBREAK"] = function(msg)
		Break(tonumber(msg) or 10)
	end
end

SLASH_DEADLYBOSSMODSRPULL1 = "/rpull"
SlashCmdList["DEADLYBOSSMODSRPULL"] = function()
	Pull(30)
end

--local trackedHudMarkers = {}
SLASH_DEADLYBOSSMODS1 = "/dbm"
SlashCmdList["DEADLYBOSSMODS"] = function(msg)
	if not private.dbmIsEnabled then
		DBM:ForceDisableSpam()
		return
	end
	local cmd = msg:lower()
	if cmd == "ver" or cmd == "version" then
		DBM:ShowVersions(false)
	elseif cmd == "ver2" or cmd == "version2" then
		DBM:ShowVersions(true)
	elseif cmd == "unlock" or cmd == "move" then
		DBT:ShowMovableBar()
	elseif cmd == "help2" then
		for _, v in ipairs(L.SLASHCMD_HELP2) do
			DBM:AddMsg(v)
		end
	elseif cmd == "help" then
		for _, v in ipairs(L.SLASHCMD_HELP) do
			DBM:AddMsg(v)
		end
	elseif cmd:sub(1, 13) == "timer endloop" then
		DBM:CreatePizzaTimer(time, "", nil, nil, nil, true)
	elseif cmd:sub(1, 5) == "timer" then
		local time, text = msg:match("^%w+ ([%d:]+) (.+)$")
		if not time and not text then
			for _, v in ipairs(L.TIMER_USAGE) do
				DBM:AddMsg(v)
			end
			return
		end
		local min, sec = string.split(":", time)
		min = tonumber(min or "") or 0
		sec = tonumber(sec or "")
		if min and not sec then
			sec = min
			min = 0
		end
		DBM:CreatePizzaTimer(min * 60 + sec, text)
	elseif cmd:sub(1, 6) == "ltimer" then
		local time, text = msg:match("^%w+ ([%d:]+) (.+)$")
		if not time and not text then
			DBM:AddMsg(L.PIZZA_ERROR_USAGE)
			return
		end
		local min, sec = string.split(":", time)
		min = tonumber(min or "") or 0
		sec = tonumber(sec or "")
		if min and not sec then
			sec = min
			min = 0
		end
		DBM:CreatePizzaTimer(min * 60 + sec, text, nil, nil, true)
	elseif cmd:sub(1, 15) == "broadcast timer" then--Standard Timer
		local permission = true
		if DBM:GetRaidRank() == 0 then
			DBM:AddMsg(L.ERROR_NO_PERMISSION)
			permission = false
		end
		local time, text = msg:match("^%w+ %w+ ([%d:]+) (.+)$")
		if not time and not text then
			DBM:AddMsg(L.PIZZA_ERROR_USAGE)
			return
		end
		local min, sec = string.split(":", time)
		min = tonumber(min or "") or 0
		sec = tonumber(sec or "")
		if min and not sec then
			sec = min
			min = 0
		end
		DBM:CreatePizzaTimer(min * 60 + sec, text, permission)
	elseif cmd:sub(1, 16) == "broadcast ltimer" then
		local permission = true
		if DBM:GetRaidRank() == 0 then
			DBM:AddMsg(L.ERROR_NO_PERMISSION)
			permission = false
		end
		local time, text = msg:match("^%w+ %w+ ([%d:]+) (.+)$")
		if not time and not text then
			DBM:AddMsg(L.PIZZA_ERROR_USAGE)
			return
		end
		local min, sec = string.split(":", time)
		min = tonumber(min or "") or 0
		sec = tonumber(sec or "")
		if min and not sec then
			sec = min
			min = 0
		end
		DBM:CreatePizzaTimer(min * 60 + sec, text, permission, nil, true)
	elseif cmd:sub(0,5) == "break" then
		Break(tonumber(cmd:sub(6)) or 5)
	elseif cmd:sub(1, 4) == "pull" then
		Pull(tonumber(cmd:sub(5)) or 10)
	elseif cmd:sub(1, 5) == "rpull" then
		Pull(30)
	elseif cmd:sub(1, 3) == "lag" then
		if not LibLatency then
			DBM:AddMsg(L.UPDATE_REQUIRES_RELAUNCH)
			return
		end
		LibLatency:RequestLatency()
		DBM:AddMsg(L.LAG_CHECKING)
		AceTimer:ScheduleTimer(ShowLag, 5)
	elseif cmd:sub(1, 10) == "durability" then
		if not LibDurability then
			DBM:AddMsg(L.UPDATE_REQUIRES_RELAUNCH)
			return
		end
		LibDurability:RequestDurability()
		DBM:AddMsg(L.DUR_CHECKING)
		AceTimer:ScheduleTimer(ShowDurability, 5)
--	elseif cmd:sub(1, 3) == "hud" then
--		if DBM:HasMapRestrictions() then
--			DBM:AddMsg(L.NO_HUD)
--			return
--		end
--		local hudType, target, duration = string.split(" ", cmd:sub(4):trim())
--		if hudType == "" then
--			for _, v in ipairs(L.HUD_USAGE) do
--				DBM:AddMsg(v)
--			end
--			return
--		end
--		local hudDuration = tonumber(duration) or 1200 -- If no duration defined. 20 minutes to cover even longest of fights
--		if type(hudType) == "string" and hudType:trim() ~= "" then
--			if hudType == "hide" then
--				for _, name in ipairs(trackedHudMarkers) do
--					DBM.HudMap:FreeEncounterMarkerByTarget(12345, name)
--				end
--				table.wipe(trackedHudMarkers)
--				return
--			end
--			if not target then
--				DBM:AddMsg(L.HUD_INVALID_TARGET)
--				return
--			end
--			local uId
--			if target == "target" and UnitExists("target") then
--				uId = "target"
--			elseif target == "focus" and UnitExists("focus") then
--				uId = "focus"
--			else -- Try to use it as player name
--				uId = DBM:GetRaidUnitId(target)
--			end
--			if not uId then
--				DBM:AddMsg(L.HUD_INVALID_TARGET)
--				return
--			end
--			if UnitIsUnit("player", uId) and not DBM.Options.DebugMode then -- Don't allow hud to self, except if debug mode is enabled, then hud to self useful for testing
--				DBM:AddMsg(L.HUD_INVALID_SELF)
--				return
--			end
--			local targetName = UnitName(uId)
--			if hudType == "arrow" then
--				local playerName = UnitName("player")
--				local _, targetClass = UnitClass(uId)
--				local color2 = RAID_CLASS_COLORS[targetClass]
--				local m1 = DBM.HudMap:RegisterRangeMarkerOnPartyMember(12345, "party", playerName, 0.1, hudDuration, 0, 1, 0, 1, nil, false):Appear()
--				local m2 = DBM.HudMap:RegisterRangeMarkerOnPartyMember(12345, "party", targetName, 0.75, hudDuration, color2.r, color2.g, color2.b, 1, nil, false):Appear()
--				tinsert(trackedHudMarkers, playerName)
--				tinsert(trackedHudMarkers, targetName)
--				m2:EdgeTo(m1, nil, hudDuration, 0, 1, 0, 1)
--				DBM:AddMsg(L.HUD_SUCCESS:format(DBM:strFromTime(hudDuration)))
--			elseif hudType == "dot" then
--				local _, targetClass = UnitClass(uId)
--				local color2 = RAID_CLASS_COLORS[targetClass]
--				DBM.HudMap:RegisterRangeMarkerOnPartyMember(12345, "party", targetName, 0.75, hudDuration, color2.r, color2.g, color2.b, 1, nil, false):Appear()
--				tinsert(trackedHudMarkers, targetName)
--				DBM:AddMsg(L.HUD_SUCCESS:format(DBM:strFromTime(hudDuration)))
--			elseif hudType == "green" then
--				DBM.HudMap:RegisterRangeMarkerOnPartyMember(12345, "highlight", targetName, 3.5, hudDuration, 0, 1, 0, 0.5, nil, false):Pulse(0.5, 0.5)
--				tinsert(trackedHudMarkers, targetName)
--				DBM:AddMsg(L.HUD_SUCCESS:format(DBM:strFromTime(hudDuration)))
--			elseif hudType == "red" then
--				DBM.HudMap:RegisterRangeMarkerOnPartyMember(12345, "highlight", targetName, 3.5, hudDuration, 1, 0, 0, 0.5, nil, false):Pulse(0.5, 0.5)
--				tinsert(trackedHudMarkers, targetName)
--				DBM:AddMsg(L.HUD_SUCCESS:format(DBM:strFromTime(hudDuration)))
--			elseif hudType == "yellow" then
--				DBM.HudMap:RegisterRangeMarkerOnPartyMember(12345, "highlight", targetName, 3.5, hudDuration, 1, 1, 0, 0.5, nil, false):Pulse(0.5, 0.5)
--				tinsert(trackedHudMarkers, targetName)
--				DBM:AddMsg(L.HUD_SUCCESS:format(DBM:strFromTime(hudDuration)))
--			elseif hudType == "blue" then
--				DBM.HudMap:RegisterRangeMarkerOnPartyMember(12345, "highlight", targetName, 3.5, hudDuration, 0, 0, 1, 0.5, nil, false):Pulse(0.5, 0.5)
--				tinsert(trackedHudMarkers, targetName)
--				DBM:AddMsg(L.HUD_SUCCESS:format(DBM:strFromTime(hudDuration)))
--			elseif hudType == "icon" then
--				local icon = GetRaidTargetIndex(uId)
--				if not icon then
--					DBM:AddMsg(L.HUD_INVALID_ICON)
--					return
--				end
--				DBM.HudMap:RegisterRangeMarkerOnPartyMember(12345, DBM:IconNumToString(icon):lower(), targetName, 3.5, hudDuration, 1, 1, 1, 0.5, nil, false):Pulse(0.5, 0.5)
--				tinsert(trackedHudMarkers, targetName)
--				DBM:AddMsg(L.HUD_SUCCESS:format(DBM:strFromTime(hudDuration)))
--			else
--				DBM:AddMsg(L.HUD_INVALID_TYPE)
--			end
--		end
	elseif cmd:sub(1, 5) == "arrow" then
		if DBM:HasMapRestrictions() then
			DBM:AddMsg(L.NO_ARROW)
			return
		end
		local x, y = string.split(" ", cmd:sub(6):trim())
		local xNum, yNum = tonumber(x or ""), tonumber(y or "")
		if xNum and yNum then
			DBM.Arrow:ShowRunTo(xNum, yNum, 0)
			return
		elseif type(x) == "string" and x:trim() ~= "" then
			local subCmd = x:trim()
			if subCmd== "hide" then
				DBM.Arrow:Hide()
				return
			elseif subCmd == "move" then
				DBM.Arrow:Move()
				return
			elseif subCmd == "target" then
				DBM.Arrow:ShowRunTo("target")
				return
			elseif subCmd == "focus" then
				DBM.Arrow:ShowRunTo("focus")
				return
--			elseif subCmd == "map" then
--				DBM.Arrow:ShowRunTo(yNum, zNum, 0, nil, true)
--				return
			elseif DBM:GetRaidUnitId(DBM:Capitalize(subCmd)) then
				DBM.Arrow:ShowRunTo(DBM:Capitalize(subCmd))
				return
			end
		end
		for _, v in ipairs(L.ARROW_ERROR_USAGE) do
			DBM:AddMsg(v)
		end
	elseif cmd:sub(1, 7) == "lockout" or cmd:sub(1, 3) == "ids" then
		if DBM:GetRaidRank(playerName) == 0 then
			return DBM:AddMsg(L.ERROR_NO_PERMISSION)
		end
		if GetNumRaidMembers() == 0 then
			return DBM:AddMsg(L.ERROR_NO_RAID)
		end
		DBM:RequestInstanceInfo()
	elseif cmd:sub(1, 10) == "debuglevel" then
		local level = tonumber(cmd:sub(11)) or 1
		if level < 1 or level > 3 then
			DBM:AddMsg("Invalid Value. Debug Level must be between 1 and 3.")
			return
		end
		DBM.Options.DebugLevel = level
		DBM:AddMsg("Debug Level is " .. level)
	elseif cmd:sub(1, 5) == "debug" then
		DBM.Options.DebugMode = not DBM.Options.DebugMode
		DBM:AddMsg("Debug Message is " .. (DBM.Options.DebugMode and "ON" or "OFF"))
		private:GetModule("DevTools"):OnDebugToggle()
	elseif cmd:sub(1, 4) == "test" then
		DBM:DemoMode()
	elseif cmd:sub(1, 8) == "whereiam" or cmd:sub(1, 8) == "whereami" then
		local x, y = GetPlayerMapPosition("player")
		local map, mapx, mapy = GetMapInfo()
		local mapID = GetCurrentMapAreaID() or "nil"
		if DBM:HasMapRestrictions() then
			DBM:AddMsg(("Location Information\nYou are at zone %s (%s).\nLocal Map ID %u (%s)"):format(map, GetRealZoneText(map), mapID, GetZoneText()))
		else
			DBM:AddMsg(("Location Information\nYou are at zone %s (%s): x=%f, y=%f.\nLocal Map ID %u (%s): x=%f, y=%f"):format(map, GetRealZoneText(map), x, y, mapID, GetZoneText(),mapx, mapy))
		end
	elseif cmd:sub(1, 7) == "request" then
		DBM:Unschedule(DBM.RequestTimers)
		DBM:RequestTimers(1)
		DBM:RequestTimers(2)
		DBM:RequestTimers(3)
	elseif cmd:sub(1, 6) == "silent" then
		DBM.Options.SilentMode = not DBM.Options.SilentMode
		DBM:AddMsg(L.SILENTMODE_IS .. (DBM.Options.SilentMode and "ON" or "OFF"))
	elseif cmd:sub(1, 10) == "musicstart" then
		DBM:TransitionToDungeonBGM(true)
	elseif cmd:sub(1, 9) == "musicstop" then
		DBM:TransitionToDungeonBGM(false, true)
	elseif cmd:sub(1, 9) == "infoframe" then
		if DBM.InfoFrame:IsShown() then
			DBM.InfoFrame:Hide()
		else
			DBM.InfoFrame:Show(5, "test")
		end
	elseif cmd:sub(1, 10) == "aggroframe" then
		if DBM.InfoFrame:IsShown() then
			DBM.InfoFrame:Hide()
		else
			DBM.InfoFrame:SetHeader(L.INFOFRAME_AGGRO)
			DBM.InfoFrame:Show(7, "playeraggro", 1)
		end
	else
		DBM:LoadGUI()
	end
end

end, ...)

-- DBM-Core/modules/Hyperlinks.lua
HUIDBM_Run(function(...)
local L = DBM_CORE_L

local frame, text, ignore, cancel

local function CreateOurFrame()
	frame = CreateFrame("Frame", "DBMHyperLinks", UIParent)
	frame.backdropInfo = {
		bgFile		= "Interface\\DialogFrame\\UI-DialogBox-Background-Dark", -- 312922
		edgeFile	= "Interface\\DialogFrame\\UI-DialogBox-Border", -- 131072
		tile		= true,
		tileSize	= 16,
		edgeSize	= 16,
		insets		= { left = 1, right = 1, top = 1, bottom = 1 }
	}
	frame:SetBackdrop(frame.backdropInfo)
	frame:SetSize(500, 80)
	frame:SetPoint("TOP", UIParent, "TOP", 0, -200)
	frame:SetFrameStrata("DIALOG")

	text = frame:CreateFontString()
	text:SetFontObject(ChatFontNormal)
	text:SetWidth(470)
	text:SetWordWrap(true)
	text:SetPoint("TOP", frame, "TOP", 0, -15)

	local accept = CreateFrame("Button", nil, frame)
	accept:SetNormalTexture("Interface\\Buttons\\UI-DialogBox-Button-Up") -- 130763
	accept:SetPushedTexture("Interface\\Buttons\\UI-DialogBox-Button-Down") -- 130761
	accept:SetHighlightTexture("Interface\\Buttons\\UI-DialogBox-Button-Highlight", "ADD") -- 130762
	accept:SetSize(128, 35)
	accept:SetPoint("BOTTOM", frame, "BOTTOM", -75, 0)
	accept:SetScript("OnClick", function()
		DBM:AddToPizzaIgnore(ignore)
		DBT:CancelBar(cancel)
		frame:Hide()
	end)

	local atext = accept:CreateFontString()
	atext:SetFontObject(ChatFontNormal)
	atext:SetPoint("CENTER", accept, "CENTER", 0, 5)
	atext:SetText(YES)

	local decline = CreateFrame("Button", nil, frame)
	decline:SetNormalTexture("Interface\\Buttons\\UI-DialogBox-Button-Up") -- 130763
	decline:SetPushedTexture("Interface\\Buttons\\UI-DialogBox-Button-Down") -- 130761
	decline:SetHighlightTexture("Interface\\Buttons\\UI-DialogBox-Button-Highlight", "ADD") -- 130762
	decline:SetSize(128, 35)
	decline:SetPoint("BOTTOM", frame, "BOTTOM", 75, 0)
	decline:SetScript("OnClick", function()
		frame:Hide()
	end)

	local dtext = decline:CreateFontString()
	dtext:SetFontObject(ChatFontNormal)
	dtext:SetPoint("CENTER", decline, "CENTER", 0, 5)
	dtext:SetText(NO)
	DBM:PlaySound(850)
end

local function LinkHook(self, link)
	local _, linkType, arg1, arg2, arg3, arg4, arg5, arg6 = strsplit(":", link)
	if linkType ~= "DBM" then
		return
	end
	if arg1 == "cancel" then
		DBT:CancelBar(link:match("DBM:cancel:(.+):nil$"))
	elseif arg1 == "ignore" then
		cancel = link:match("DBM:ignore:(.+):[^%s:]+$")
		ignore = link:match(":([^:]+)$")
		if not frame then
			CreateOurFrame()
		end
		text:SetText(L.PIZZA_CONFIRM_IGNORE:format(ignore))
		frame:Show()
	elseif arg1 == "update" then
		DBM:ShowUpdateReminder(arg2, arg3) -- displayVersion, revision
	elseif arg1 == "news" then
		DBM:ShowUpdateReminder(nil, nil, L.COPY_URL_DIALOG_NEWS, "https://patreon.com/posts/dbm-9-1-9-false-55047651")
	elseif arg1 == "noteshare" then
		local mod = DBM:GetModByName(arg2 or "")
		if mod then
			DBM:ShowNoteEditor(mod, arg3, arg4, arg5, arg6)--modvar, ability, text, sender
		else--Should not happen, since mod was verified before getting this far, but just in case
			DBM:Debug("Bad note share, mod not valid")
		end
	end
end

DEFAULT_CHAT_FRAME:HookScript("OnHyperlinkClick", LinkHook) -- Handles the weird case that the default chat frame is not one of the normal chat frames (3rd party chat frames or whatever causes this)
local i = 1
while _G["ChatFrame" .. i] do
	if _G["ChatFrame" .. i] ~= DEFAULT_CHAT_FRAME then
		_G["ChatFrame" .. i]:HookScript("OnHyperlinkClick", LinkHook)
	end
	i = i + 1
end

end, ...)

-- DBM-Core/modules/MinimapButton.lua
HUIDBM_Run(function(...)
local _, private = "DBM-Core", HUIDBM_private
local L = DBM_CORE_L

local LibStub = _G["LibStub"]

if not LibStub("LibDataBroker-1.1", true) or not LibStub("LibDBIcon-1.0") then
	function DBM:ToggleMinimapButton() end -- NOOP
	return
end

local dataBroker = LibStub("LibDataBroker-1.1"):NewDataObject("DBM", {
	type	= "launcher",
	label	= "DBM",
	icon	= "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\dbm_airhorn" -- old icon: "Interface\\Icons\\INV_Helmet_87"
})
private.dataBroker = dataBroker

function dataBroker.OnClick(self, button) -- self, button
	if IsShiftKeyDown() then return end
	if IsAltKeyDown() and button == "RightButton" then
		DBM.Options.SilentMode = DBM.Options.SilentMode == false and true or false
		DBM:AddMsg(L.SILENTMODE_IS .. (DBM.Options.SilentMode and "ON" or "OFF"))
	else
		DBM:LoadGUI()
	end
end

function dataBroker.OnTooltipShow(GameTooltip)
	GameTooltip:SetText(L.MINIMAP_TOOLTIP_HEADER, 1, 1, 1)
	GameTooltip:AddLine(("%s (%s)"):format(DBM.DisplayVersion, DBM:ShowRealDate(DBM.Revision)), NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, 1)
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.MINIMAP_TOOLTIP_FOOTER, RAID_CLASS_COLORS.MAGE.r, RAID_CLASS_COLORS.MAGE.g, RAID_CLASS_COLORS.MAGE.b, 1)
	GameTooltip:AddLine(L.LDB_TOOLTIP_HELP1, RAID_CLASS_COLORS.MAGE.r, RAID_CLASS_COLORS.MAGE.g, RAID_CLASS_COLORS.MAGE.b)
	GameTooltip:AddLine(L.LDB_TOOLTIP_HELP2, RAID_CLASS_COLORS.MAGE.r, RAID_CLASS_COLORS.MAGE.g, RAID_CLASS_COLORS.MAGE.b)
end

do
	local LibDBIcon = LibStub("LibDBIcon-1.0")

	function DBM:ToggleMinimapButton()
		DBM_MinimapIcon.hide = not DBM_MinimapIcon.hide
		if DBM_MinimapIcon.hide then
			LibDBIcon:Hide("DBM")
		else
			LibDBIcon:Show("DBM")
		end
	end
end

end, ...)

-- DBM-Core/modules/Notes.lua
HUIDBM_Run(function(...)
local _, private = "DBM-Core", HUIDBM_private
local L = DBM_CORE_L

local IsInGroup = private.IsInGroup
local SendAddonMessage = SendAddonMessage

local frame, fontstring, editBox, button3

local function CreateOurFrame()
	frame = CreateFrame("Frame", "DBMNotesEditor", UIParent)
	frame:SetFrameStrata("FULLSCREEN_DIALOG") -- yes, this isn't a fullscreen dialog, but I want it to be in front of other DIALOG frames (like DBM GUI which might open this frame...)
	frame:SetWidth(430)
	frame:SetHeight(140)
	frame:SetPoint("TOP", 0, -230)
	frame.backdropInfo = {
		bgFile		= "Interface\\DialogFrame\\UI-DialogBox-Background", -- 131071
		edgeFile	= "Interface\\DialogFrame\\UI-DialogBox-Border", -- 131072
		tile		= true,
		tileSize	= 32,
		edgeSize	= 32,
		insets		= { left = 11, right = 12, top = 12, bottom = 11 }
	}
	frame:SetBackdrop(frame.backdropInfo)
	fontstring = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	fontstring:SetWidth(410)
	fontstring:SetHeight(0)
	fontstring:SetPoint("TOP", 0, -16)
	editBox = CreateFrame("EditBox", nil, frame)
	do
		local editBoxLeft = editBox:CreateTexture(nil, "BACKGROUND")
		editBoxLeft:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Left") -- 130959
		editBoxLeft:SetHeight(32)
		editBoxLeft:SetWidth(32)
		editBoxLeft:SetPoint("LEFT", -14, 0)
		editBoxLeft:SetTexCoord(0, 0.125, 0, 1)
		local editBoxRight = editBox:CreateTexture(nil, "BACKGROUND")
		editBoxRight:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Right") -- 130960
		editBoxRight:SetHeight(32)
		editBoxRight:SetWidth(32)
		editBoxRight:SetPoint("RIGHT", 6, 0)
		editBoxRight:SetTexCoord(0.875, 1, 0, 1)
		local editBoxMiddle = editBox:CreateTexture(nil, "BACKGROUND")
		editBoxMiddle:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Right") -- 130960
		editBoxMiddle:SetHeight(32)
		editBoxMiddle:SetWidth(1)
		editBoxMiddle:SetPoint("LEFT", editBoxLeft, "RIGHT")
		editBoxMiddle:SetPoint("RIGHT", editBoxRight, "LEFT")
		editBoxMiddle:SetTexCoord(0, 0.9375, 0, 1)
	end
	editBox:SetHeight(32)
	editBox:SetWidth(250)
	editBox:SetPoint("TOP", fontstring, "BOTTOM", 0, -4)
	editBox:SetFontObject("GameFontHighlight")
	editBox:SetTextInsets(0, 0, 0, 1)
	editBox:SetFocus()
	editBox:SetText("")
	local fontstringFooter = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	fontstringFooter:SetWidth(410)
	fontstringFooter:SetHeight(0)
	fontstringFooter:SetPoint("TOP", editBox, "BOTTOM", 0, 0)
	fontstringFooter:SetText(L.NOTEFOOTER)
	local button = CreateFrame("Button", nil, frame)
	button:SetHeight(24)
	button:SetWidth(75)
	button:SetPoint("BOTTOM", 80, 13)
	button:SetNormalFontObject("GameFontNormal")
	button:SetHighlightFontObject("GameFontHighlight")
	button:SetNormalTexture(button:CreateTexture(nil, nil, "UIPanelButtonUpTexture"))
	button:SetPushedTexture(button:CreateTexture(nil, nil, "UIPanelButtonDownTexture"))
	button:SetHighlightTexture(button:CreateTexture(nil, nil, "UIPanelButtonHighlightTexture"))
	button:SetText(OKAY)
	button:SetScript("OnClick", function(self)
		frame.mod.Options[frame.modvar .. "SWNote"] = editBox:GetText() or ""
		frame.mod = nil
		frame.modvar = nil
		frame.abilityName = nil
		frame:Hide()
	end)
	local button2 = CreateFrame("Button", nil, frame)
	button2:SetHeight(24)
	button2:SetWidth(75)
	button2:SetPoint("BOTTOM", 0, 13)
	button2:SetNormalFontObject("GameFontNormal")
	button2:SetHighlightFontObject("GameFontHighlight")
	button2:SetNormalTexture(button2:CreateTexture(nil, nil, "UIPanelButtonUpTexture"))
	button2:SetPushedTexture(button2:CreateTexture(nil, nil, "UIPanelButtonDownTexture"))
	button2:SetHighlightTexture(button2:CreateTexture(nil, nil, "UIPanelButtonHighlightTexture"))
	button2:SetText(CANCEL)
	button2:SetScript("OnClick", function(self)
		frame.mod = nil
		frame.modvar = nil
		frame.abilityName = nil
		frame:Hide()
	end)
	button3 = CreateFrame("Button", nil, frame)
	button3:SetHeight(24)
	button3:SetWidth(75)
	button3:SetPoint("BOTTOM", -80, 13)
	button3:SetNormalFontObject("GameFontNormal")
	button3:SetHighlightFontObject("GameFontHighlight")
	button3:SetNormalTexture(button3:CreateTexture(nil, nil, "UIPanelButtonUpTexture"))
	button3:SetPushedTexture(button3:CreateTexture(nil, nil, "UIPanelButtonDownTexture"))
	button3:SetHighlightTexture(button3:CreateTexture(nil, nil, "UIPanelButtonHighlightTexture"))
	button3:SetText(SHARE_QUEST_ABBREV)
	button3:SetScript("OnClick", function(self)
		local syncText = editBox:GetText() or ""
		if syncText == "" then
			DBM:AddMsg(L.NOTESHAREERRORBLANK)
		elseif IsInGroup(2) and IsInInstance() then--For BGs, LFR and LFG (we also check IsInInstance() so if you're in queue but fighting something outside like a world boss, it'll sync in "RAID" instead)
			DBM:AddMsg(L.NOTESHAREERRORGROUPFINDER)
		else
			local msg = frame.mod.id.."\t"..frame.modvar.."\t"..syncText.."\t"..frame.abilityName
			if GetNumRaidMembers() > 0 then
				SendAddonMessage(private.DBMPrefix .. "-NS", msg, "RAID")
				DBM:AddMsg(L.NOTESHARED)
			elseif GetNumPartyMembers() > 0 then
				SendAddonMessage(private.DBMPrefix .. "-NS", msg, "PARTY")
				DBM:AddMsg(L.NOTESHARED)
			else--Solo
				DBM:AddMsg(L.NOTESHAREERRORSOLO)
			end
		end
	end)
end

function DBM:ShowNoteEditor(mod, modvar, abilityName, syncText, sender)
	if not frame then
		CreateOurFrame()
	else
		if frame:IsShown() and syncText then
			self:AddMsg(L.NOTESHAREERRORALREADYOPEN)
			return
		end
	end
	frame:Show()
	frame.mod = mod
	frame.modvar = modvar
	frame.abilityName = abilityName
	if syncText then
		button3:Hide()--Don't show share button in shared notes
		fontstring:SetText(L.NOTESHAREDHEADER:format(sender, abilityName))
		editBox:SetText(syncText)
	else
		button3:Show()
		fontstring:SetText(L.NOTEHEADER:format(abilityName))
		if type(mod.Options[modvar .. "SWNote"]) == "string" then
			editBox:SetText(mod.Options[modvar .. "SWNote"])
		else
			editBox:SetText("")
		end
	end
end

end, ...)

-- DBM-Core/modules/Sounds.lua
HUIDBM_Run(function(...)
local tinsert, unpack = table.insert, unpack

local CL = DBM_COMMON_L

do
	local counts = {
		{	text	= "Corsica",value	= "Corsica", path = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\Sounds\\Corsica\\", max = 10},
		{	text	= "Koltrane",value	= "Kolt", path = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\Sounds\\Kolt\\", max = 10},
		{	text	= "Smooth",value	= "Smooth", path = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\Sounds\\Smooth\\", max = 10},
		{	text	= "Smooth (Reverb)",value	= "SmoothR", path = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\Sounds\\SmoothReverb\\", max = 10},
		{	text	= "Pewsey",value	= "Pewsey", path = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\Sounds\\Pewsey\\", max = 10},
		{	text	= "Bear (Child)",value = "Bear", path = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\Sounds\\Bear\\", max = 10},
		{	text	= "Moshne",	value	= "Mosh", path = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\Sounds\\Mosh\\", max = 5},
		{	text	= "Anshlun (ptBR)",value = "Anshlun", path = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\Sounds\\Anshlun\\", max = 10},
		{	text	= "Neryssa (ptBR)",value = "Neryssa", path = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\Sounds\\Neryssa\\", max = 10},
	}
	local hasCached = false
	local cachedTable
	DBM.Counts = counts -- @Deprecated: Use new utility functions

	function DBM:GetCountSounds()
		if not hasCached then
			cachedTable = {unpack(counts)}
		end
		return cachedTable
	end

	function DBM:AddCountSound(text, value, path, max)
		tinsert(counts, {
			text	= text,
			value	= value or text,
			path	= path,
			max		= max or 10
		})
		hasCached = false
	end
end

do
	local victory = {
		{text = CL.NONE,value  = "None"},
		{text = CL.RANDOM,value  = "Random"},
		{text = "Blakbyrd: FF Fanfare",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\Victory\\bbvictory.ogg", length=4},
		{text = "SMG: FF Fanfare",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\Victory\\SmoothMcGroove_Fanfare.ogg", length=4},
	}
	local hasCached = false
	local cachedTable
	DBM.Victory = victory -- @Deprecated: Use new utility functions

	function DBM:GetVictorySounds()
		if not hasCached then
			cachedTable = {unpack(victory)}
		end
		return cachedTable
	end

	function DBM:AddVictorySound(text, value, length)
		tinsert(victory, {
			text	= text,
			value	= value,
			length	= length
		})
		hasCached = false
	end
end

do
	local defeat = {
		{text = CL.NONE,value  = "None"},
		{text = CL.RANDOM,value  = "Random"},
		{text = "Alizabal: Incompetent Raiders",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\VO_BH_ALIZABAL_RESET_01.ogg", length=4},
		{text = "Bwonsamdi: Over Your Head",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\VO_801_Bwonsamdi_35_M.ogg", length=4},
		{text = "Bwonsamdi: Pour Little Thing",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\VO_801_Bwonsamdi_37_M.ogg", length=4},
		{text = "Bwonsamdi: Impressive Death",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\VO_801_Bwonsamdi_38_M.ogg", length=4},
		{text = "Bwonsamdi: All That Armor",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\VO_801_Bwonsamdi_50_M.ogg", length=4},
		{text = "Kologarn: You Fail",value = "Sound\\Creature\\Kologarn\\UR_Kologarn_Slay02.wav", length=4},
		{text = "Hodir: Tragic",value = "Sound\\Creature\\Hodir\\UR_Hodir_Slay01.wav", length=4},
		{text = "Scrollsage Nola: Cycle",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\VO_801_Scrollsage_Nola_34_F.ogg", length=4},
		{text = "Thorim: Failures",value = "Sound\\Creature\\Thorim\\UR_Thorim_P1Wipe01.wav", length=4},
		{text = "Valithria: Failures",value = "Sound\\Creature\\ValithriaDreamwalker\\IC_Valithria_Berserk01.wav", length=4},
		{text = "Yogg-Saron: Laugh",value = "Sound\\Creature\\YoggSaron\\UR_YoggSaron_Slay01.wav", length=4},
	}

	local hasCached = false
	local cachedTable
	DBM.Defeat = defeat -- @Deprecated: Use new utility functions

	function DBM:GetDefeatSounds()
		if not hasCached then
			cachedTable = {unpack(defeat)}
		end
		return cachedTable
	end

	function DBM:AddDefeatSound(text, value, length)
		tinsert(defeat, {
			text	= text,
			value	= value,
			length	= length
		})
		hasCached = false
	end
end

do
	-- Filtered list of media assigned to dungeon/raid background music catagory
	local dungeonMusic = {
		{text = CL.NONE,value  = "None"},
		{text = CL.RANDOM,value  = "Random"},
		{text = "Anduin Part 1 B",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\MUS_70_AnduinPt1_B.mp3", length=140},-- Soundkit: 68230
		{text = "Nightsong",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\MUS_NightElves_GU01.mp3", length=160},-- Soundkit: 71181
		{text = "Ulduar: Titan Orchestra",value = "Sound\\Music\\ZoneMusic\\UlduarRaidInt\\UR_TitanOrchestraIntro.mp3", length=102},-- Soundkit: 15873
	}

	local hasCached = false
	local cachedTable
	DBM.DungeonMusic = dungeonMusic -- @Deprecated: Use new utility functions

	function DBM:GetDungeonMusic()
		if not hasCached then
			cachedTable = {unpack(dungeonMusic)}
		end
		return cachedTable
	end

	function DBM:AddDungeonMusic(text, value, length)
		tinsert(dungeonMusic, {
			text	= text,
			value	= value,
			length	= length
		})
		hasCached = false
	end
end

do
	-- Filtered list of media assigned to boss/encounter background music catagory
	local battleMusic = {
		{text = CL.NONE,value  = "None"},
		{text = CL.RANDOM,value  = "Random"},
		{text = "Anduin Part 2 B",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\MUS_70_AnduinPt2_B.mp3", length=111},-- Soundkit: 68230
		{text = "Bronze Jam",value = "Sound\\Music\\ZoneMusic\\IcecrownRaid\\IR_BronzeJam.mp3", length=116},-- Soundkit: 118800
		{text = "Invincible",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\MUS_Invincible.mp3", length=197},-- Soundkit: 49536
	}

	local hasCached = false
	local cachedTable
	DBM.BattleMusic = battleMusic -- @Deprecated: Use new utility functions

	function DBM:GetBattleMusic()
		if not hasCached then
			cachedTable = {unpack(battleMusic)}
		end
		return cachedTable
	end

	function DBM:AddBattleMusic(text, value, length)
		tinsert(battleMusic, {
			text	= text,
			value	= value,
			length	= length
		})
		hasCached = false
	end
end

do
	-- Contains all music media, period
	local music = {
		{text = CL.NONE,value  = "None"},
		{text = CL.RANDOM,value  = "Random"},
		{text = "Anduin Part 1 B",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\MUS_70_AnduinPt1_B.mp3", length=140},-- Soundkit: 68230
		{text = "Anduin Part 2 B",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\MUS_70_AnduinPt2_B.mp3", length=111},-- Soundkit: 68230
		{text = "Bronze Jam",value = "Sound\\Music\\ZoneMusic\\IcecrownRaid\\IR_BronzeJam.mp3", length=116},-- Soundkit: 118800
		{text = "Invincible",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\MUS_Invincible.mp3", length=197},-- Soundkit: 49536
		{text = "Nightsong",value = "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\sounds\\RetailSupport\\MUS_NightElves_GU01.mp3", length=160},-- Soundkit: 71181
		{text = "Ulduar: Titan Orchestra",value = "Sound\\Music\\ZoneMusic\\UlduarRaidInt\\UR_TitanOrchestraIntro.mp3", length=102},-- Soundkit: 15873
	}
	local hasCached = false
	local cachedTable
	DBM.Music = music -- @Deprecated: Use new utility functions

	function DBM:GetMusic()
		if not hasCached then
			cachedTable = {unpack(music)}
		end
		return cachedTable
	end

	function DBM:AddMusic(text, value, length)
		tinsert(music, {
			text	= text,
			value	= value,
			length	= length
		})
		hasCached = false
	end
end

end, ...)

-- DBM-Core/modules/UpdateReminder.lua
HUIDBM_Run(function(...)
local L = DBM_CORE_L

local frame, fontstring, fontstringFooter, editBox, urlText

local function CreateOurFrame()
	frame = CreateFrame("Frame", "DBMUpdateReminder", UIParent)
	frame:SetFrameStrata("FULLSCREEN_DIALOG") -- yes, this isn't a fullscreen dialog, but I want it to be in front of other DIALOG frames (like DBM GUI which might open this frame...)
	frame:SetWidth(430)
	frame:SetHeight(140)
	frame:SetPoint("TOP", 0, -230)
	frame.backdropInfo = {
		bgFile		= "Interface\\DialogFrame\\UI-DialogBox-Background", -- 131071
		edgeFile	= "Interface\\DialogFrame\\UI-DialogBox-Border", -- 131072
		tile		= true,
		tileSize	= 32,
		edgeSize	= 32,
		insets		= { left = 11, right = 12, top = 12, bottom = 11 },
	}
	frame:SetBackdrop(frame.backdropInfo)
	fontstring = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	fontstring:SetWidth(410)
	fontstring:SetHeight(0)
	fontstring:SetPoint("TOP", 0, -16)
	editBox = CreateFrame("EditBox", nil, frame)
	do
		local editBoxLeft = editBox:CreateTexture(nil, "BACKGROUND")
		editBoxLeft:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Left") -- 130959
		editBoxLeft:SetHeight(32)
		editBoxLeft:SetWidth(32)
		editBoxLeft:SetPoint("LEFT", -14, 0)
		editBoxLeft:SetTexCoord(0, 0.125, 0, 1)
		local editBoxRight = editBox:CreateTexture(nil, "BACKGROUND")
		editBoxRight:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Right") -- 130960
		editBoxRight:SetHeight(32)
		editBoxRight:SetWidth(32)
		editBoxRight:SetPoint("RIGHT", 6, 0)
		editBoxRight:SetTexCoord(0.875, 1, 0, 1)
		local editBoxMiddle = editBox:CreateTexture(nil, "BACKGROUND")
		editBoxMiddle:SetTexture("Interface\\ChatFrame\\UI-ChatInputBorder-Right") -- 130960
		editBoxMiddle:SetHeight(32)
		editBoxMiddle:SetWidth(1)
		editBoxMiddle:SetPoint("LEFT", editBoxLeft, "RIGHT")
		editBoxMiddle:SetPoint("RIGHT", editBoxRight, "LEFT")
		editBoxMiddle:SetTexCoord(0, 0.9375, 0, 1)
	end
	editBox:SetHeight(32)
	editBox:SetWidth(250)
	editBox:SetPoint("TOP", fontstring, "BOTTOM", 0, -4)
	editBox:SetFontObject("GameFontHighlight")
	editBox:SetTextInsets(0, 0, 0, 1)
	editBox:SetFocus()
	editBox:SetScript("OnTextChanged", function(self)
		editBox:SetText(urlText)
		editBox:HighlightText()
	end)
	fontstringFooter = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	fontstringFooter:SetWidth(410)
	fontstringFooter:SetHeight(0)
	fontstringFooter:SetPoint("TOP", editBox, "BOTTOM", 0, 0)
	local button = CreateFrame("Button", nil, frame)
	button:SetHeight(24)
	button:SetWidth(75)
	button:SetPoint("BOTTOM", 0, 13)
	button:SetNormalFontObject("GameFontNormal")
	button:SetHighlightFontObject("GameFontHighlight")
	button:SetNormalTexture(button:CreateTexture(nil, nil, "UIPanelButtonUpTexture"))
	button:SetPushedTexture(button:CreateTexture(nil, nil, "UIPanelButtonDownTexture"))
	button:SetHighlightTexture(button:CreateTexture(nil, nil, "UIPanelButtonHighlightTexture"))
	button:SetText(OKAY)
	button:SetScript("OnClick", function()
		frame:Hide()
	end)

end

function DBM:ShowUpdateReminder(newVersion, newRevision, text, url)
	urlText = url or "https://github.com/DeadlyBossMods/DeadlyBossMods/wiki"
	if not frame then
		CreateOurFrame()
	end
	editBox:SetText(url or "https://github.com/DeadlyBossMods/DeadlyBossMods/wiki")
	editBox:HighlightText()
	frame:Show()
	if newVersion then
		fontstring:SetText(L.UPDATEREMINDER_HEADER:format(newVersion, newRevision))
		fontstringFooter:SetText(L.UPDATEREMINDER_FOOTER)
	elseif text then
		fontstring:SetText(text)
		fontstringFooter:SetText(L.UPDATEREMINDER_FOOTER_GENERIC)
	end
end

end, ...)

-- DBM-Core/modules/objects/Localization.lua
HUIDBM_Run(function(...)
local L = DBM_CORE_L

local returnKey = {
	__index = function(_, k)
		return k
	end
}

local defaultCatLocalization = {
	__index = setmetatable({
		timer				= L.OPTION_CATEGORY_TIMERS,
		announce			= L.OPTION_CATEGORY_WARNINGS,
		announceother		= L.OPTION_CATEGORY_WARNINGS_OTHER,
		announcepersonal	= L.OPTION_CATEGORY_WARNINGS_YOU,
		announcerole		= L.OPTION_CATEGORY_WARNINGS_ROLE,
		specialannounce		= L.OPTION_CATEGORY_SPECWARNINGS,
		sound				= L.OPTION_CATEGORY_SOUNDS,
		yell				= L.OPTION_CATEGORY_YELLS,
		icon				= L.OPTION_CATEGORY_ICONS,
		nameplate			= L.OPTION_CATEGORY_NAMEPLATES,
		misc				= MISCELLANEOUS
	}, returnKey)
}

local defaultTimerLocalization = {
	__index = setmetatable({
		timer_berserk = L.GENERIC_TIMER_BERSERK,
		timer_combat = L.GENERIC_TIMER_COMBAT
	}, returnKey)
}

local defaultAnnounceLocalization = {
	__index = setmetatable({
		warning_berserk = L.GENERIC_WARNING_BERSERK
	}, returnKey)
}

local defaultOptionLocalization = {
	__index = setmetatable({
		timer_berserk = L.OPTION_TIMER_BERSERK,
		timer_combat = L.OPTION_TIMER_COMBAT,
		HealthFrame = L.OPTION_HEALTH_FRAME -- Old mod health frame localization
	}, returnKey)
}

local defaultMiscLocalization = {
	__index = {}
}

local modLocalizationPrototype = {}

function modLocalizationPrototype:SetGeneralLocalization(t)
	for i, v in pairs(t) do
		self.general[i] = v
	end
end

function modLocalizationPrototype:SetWarningLocalization(t)
	for i, v in pairs(t) do
		self.warnings[i] = v
	end
end

function modLocalizationPrototype:SetTimerLocalization(t)
	for i, v in pairs(t) do
		self.timers[i] = v
	end
end

function modLocalizationPrototype:SetOptionLocalization(t)
	for i, v in pairs(t) do
		self.options[i] = v
	end
end

function modLocalizationPrototype:SetOptionCatLocalization(t)
	for i, v in pairs(t) do
		self.cats[i] = v
	end
end

function modLocalizationPrototype:SetMiscLocalization(t)
	for i, v in pairs(t) do
		self.miscStrings[i] = v
	end
end

local modLocalizations = {}

function DBM:CreateModLocalization(name)
	name = tostring(name)
	local obj = {
		general = setmetatable({}, returnKey),
		warnings = setmetatable({}, defaultAnnounceLocalization),
		options = setmetatable({}, defaultOptionLocalization),
		timers = setmetatable({}, defaultTimerLocalization),
		miscStrings = setmetatable({}, defaultMiscLocalization),
		cats = setmetatable({}, defaultCatLocalization),
	}
	setmetatable(obj, {
		__index = modLocalizationPrototype
	})
	modLocalizations[name] = obj
	return obj
end

function DBM:GetModLocalization(name)
	name = tostring(name)
	return modLocalizations[name] or self:CreateModLocalization(name)
end

end, ...)
