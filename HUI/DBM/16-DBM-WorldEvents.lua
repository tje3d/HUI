-- DBM-WorldEvents/localization.en.lua
HUIDBM_Defer("DBM-WorldEvents", function(...)
local L

------------------------------
--  The Crown Chemical Co.  --
------------------------------
L = DBM:GetModLocalization("ApothecaryTrio")

L:SetGeneralLocalization({
	name = "Apothecary Trio"
})

L:SetTimerLocalization({
	HummelActive		= "Hummel becomes active",
	BaxterActive		= "Baxter becomes active",
	FryeActive			= "Frye becomes active"
})

L:SetOptionLocalization({
	TrioActiveTimer		= "Show timers for when Apothecary Trio becomes active"
})

L:SetMiscLocalization({
	SayCombatStart		= "Did they bother to tell you who I am and why I am doing this?"
})

----------------------------
--  The Frost Lord Ahune  --
----------------------------
L = DBM:GetModLocalization("Ahune")

L:SetGeneralLocalization({
	name = "Ahune"
})

L:SetWarningLocalization({
--	Submerged		= "Ahune has submerged",
	Emerged			= "Ahune has emerged",
	specWarnAttack	= "Ahune is vulnerable - Attack now!"
})

L:SetTimerLocalization({
	SubmergeTimer	= "Submerge",
	EmergeTimer		= "Emerge",
	TimerCombat		= "Combat starts"
})

L:SetOptionLocalization({
--	Submerged		= "Show warning when Ahune submerges",
	Emerged			= "Show warning when Ahune emerges",
	specWarnAttack	= "Show special warning when Ahune becomes vulnerable",
	SubmergeTimer	= "Show timer for submerge",
	EmergeTimer		= "Show timer for emerge",
	TimerCombat		= "Show timer for start of combat",
})

L:SetMiscLocalization({
	Pull			= "The Ice Stone has melted!"
})

----------------------
--  Coren Direbrew  --
----------------------
L = DBM:GetModLocalization("CorenDirebrew")

L:SetGeneralLocalization({
	name = "Coren Direbrew"
})

L:SetWarningLocalization({
	specWarnBrew		= "Get rid of the brew before she tosses you another one!",
	specWarnBrewStun	= "HINT: You were bonked, remember to drink the brew next time!"
})

L:SetOptionLocalization({
	specWarnBrew		= "Show special warning for $spell:47376",
	specWarnBrewStun	= "Show special warning for $spell:47340"
})

L:SetMiscLocalization({
	YellBarrel	= "Barrel on me!"
})

-----------------------------
--  The Headless Horseman  --
-----------------------------
L = DBM:GetModLocalization("HeadlessHorseman")

L:SetGeneralLocalization({
	name = "Headless Horseman"
})

L:SetWarningLocalization({
	WarnPhase				= "Phase %d",
	warnHorsemanSoldiers	= "Pulsing Pumpkins spawning",
	warnHorsemanHead		= "Head of the Horseman Active"
})

L:SetOptionLocalization({
	WarnPhase				= "Show a warning for each phase change",
	warnHorsemanSoldiers	= "Show warning for Pulsing Pumpkin spawn",
	warnHorsemanHead		= "Show warning for Head of the Horseman spawning",
	specWarnHorsemanHead	= "Show special warning for Whirlwind (2nd and later head spawn)"
})

L:SetMiscLocalization({
	HorsemanSummon		= "Horseman rise...", -- 22695
	HorsemanHead		= "Get over here, you idiot!", -- 22415
	HorsemanSoldiers	= "Soldiers arise, stand and fight! Bring victory at last to this fallen knight!", -- 23861
	SayCombatEnd		= "This end have I reached before.  What new adventure lies in store?" -- 23455
})

-----------------------------
--  Warmane Annual Events  --
----------------------------
--  Tower Defense (2024)  --
----------------------------
L = DBM:GetModLocalization("WarmaneTowerDefense")

L:SetGeneralLocalization({
	name = "Tower Defense (2024)"
})

-- L:SetWarningLocalization({
-- })

-- L:SetTimerLocalization({
-- })

-- L:SetOptionLocalization({
-- })

L:SetTimerLocalization({
	TimerRound			= "Round %d (%s)",
})

L:SetOptionLocalization({
	TimerRound			= "Upon round victory, show timer to begin the next round (with round number and whether it is a Boss or Adds round)"
})

L:SetMiscLocalization({
	RoundStart			= "Round (%d+) starts now!",
	RoundComplete		= "Round (%d+) complete! Buy your upgrades at the vendor now.",
	RoundFailed			= "Your defense has failed", -- , you have survived (%d) round!
	EqUneqWeapons		= "Unequip/equip weapons if $spell:28410 is cast on you. For equipping to work, create a COMPLETE (with the weapons of choice that will be equipped) equipment set named \"pve\".",
})

end)

-- DBM-WorldEvents/Holidays/ApothecaryTrio.lua
HUIDBM_Defer("DBM-WorldEvents", function(...)
local mod	= DBM:NewMod("ApothecaryTrio", "DBM-WorldEvents", 1)
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20220925182747")
mod:SetCreatureID(36272, 36296, 36565)

mod:SetReCombatTime(10)
mod:RegisterCombat("combat")

mod:RegisterEvents(
	"CHAT_MSG_MONSTER_SAY"
)

mod:RegisterEventsInCombat(
	"SPELL_CAST_START 68821",
	"SPELL_PERIODIC_DAMAGE 68927 68934",
	"SPELL_PERIODIC_MISSED 68927 68934"
)

local warnChainReaction			= mod:NewCastAnnounce(68821, 3, nil, nil, "Melee", 2)

local specWarnGTFO				= mod:NewSpecialWarningGTFO(68927, nil, nil, nil, 1, 8)

local timerHummel				= mod:NewTimer(10.5, "HummelActive", 2457, nil, false, "TrioActiveTimer")
local timerBaxter				= mod:NewTimer(18.5, "BaxterActive", 2457, nil, false, "TrioActiveTimer")
local timerFrye					= mod:NewTimer(26.5, "FryeActive", 2457, nil, false, "TrioActiveTimer")
local timerChainReaction		= mod:NewCastTimer(3, 68821)

mod:AddBoolOption("TrioActiveTimer", true, "timer", nil, 1)

function mod:SPELL_CAST_START(args)
	if args.spellId == 68821 and self:AntiSpam(3, 1) then
		warnChainReaction:Show()
		timerChainReaction:Start()
	end
end

function mod:SPELL_PERIODIC_DAMAGE(_, _, _, destGUID, _, _, spellId, spellName)
	if (spellId == 68927 or spellId == 68934) and destGUID == UnitGUID("player") and self:AntiSpam(3, 2) then
		specWarnGTFO:Show(spellName)
		specWarnGTFO:Play("watchfeet")
	end
end
mod.SPELL_PERIODIC_MISSED = mod.SPELL_PERIODIC_DAMAGE

function mod:CHAT_MSG_MONSTER_SAY(msg)
	if msg == L.SayCombatStart or msg:find(L.SayCombatStart) then
		self:SendSync("TrioPulled")
	end
end

function mod:OnSync(msg)
	if msg == "TrioPulled" then
		if self.Options.TrioActiveTimer then
			timerHummel:Start()
			timerBaxter:Start()
			timerFrye:Start()
		end
	end
end

end)

-- DBM-WorldEvents/Holidays/Ahune.lua
HUIDBM_Defer("DBM-WorldEvents", function(...)
local mod	= DBM:NewMod("Ahune", "DBM-WorldEvents", 1)
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20220925182747")
mod:SetCreatureID(25740)--25740 Ahune, 25755, 25756 the two types of adds

mod:SetReCombatTime(10)
mod:RegisterCombat("combat")
mod:SetMinCombatTime(15)

mod:RegisterEvents(
	"CHAT_MSG_SAY"
)

mod:RegisterEventsInCombat(
	"SPELL_AURA_APPLIED 45954",
	"SPELL_AURA_REMOVED 45954"
)

local warnSubmerged				= mod:NewSpellAnnounce(37751, 2, "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\CryptFiendBurrow.blp")
local warnEmerged				= mod:NewAnnounce("Emerged", 2, "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\CryptFiendUnBurrow.blp")

local specWarnAttack			= mod:NewSpecialWarning("specWarnAttack", nil, nil, nil, 1, 2)

local timerCombatStart			= mod:NewCombatTimer(10)--roleplay for first pull
local timerEmerge				= mod:NewTimer(33.5, "EmergeTimer", "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\CryptFiendUnBurrow.blp", nil, nil, 6)
local timerSubmerge				= mod:NewTimer(92, "SubmergeTimer", "Interface\\AddOns\\HUI\\DBM\\DBM-Core\\textures\\CryptFiendBurrow.blp", nil, nil, 6)--Variable, 92-96

function mod:OnCombatStart(delay)
	if self:AntiSpam(4, 1) then
		timerSubmerge:Start(95-delay)--first is 95, rest are 92
	end
end

function mod:SPELL_AURA_APPLIED(args)
	if args.spellId == 45954 and self:AntiSpam(4, 1) then -- Ahunes Shield
		warnEmerged:Show()
		timerSubmerge:Start()
	end
end

function mod:SPELL_AURA_REMOVED(args)
	if args.spellId == 45954 then -- Ahunes Shield
		warnSubmerged:Show()
		timerEmerge:Start()
		specWarnAttack:Show()
		specWarnAttack:Play("changetarget")
	end
end

function mod:CHAT_MSG_SAY(msg)
	if msg == L.Pull then
		timerCombatStart:Start()
		self:Schedule(10, DBM.StartCombat, DBM, self, 0)
	end
end

end)

-- DBM-WorldEvents/Holidays/CorenDirebrew.lua
HUIDBM_Defer("DBM-WorldEvents", function(...)
local mod	= DBM:NewMod("CorenDirebrew", "DBM-WorldEvents", 1)
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20220925182747")
mod:SetCreatureID(23872)
mod:SetReCombatTime(10)

mod:RegisterCombat("combat")

mod:RegisterEventsInCombat(
	"SPELL_CAST_START 47310",
	"SPELL_AURA_APPLIED 47376 47340 47442 51413",
	"SPELL_AURA_REMOVED 47340 47442 51413"
)

local warnDisarm			= mod:NewCastAnnounce(47310, 2, nil, nil, "Melee")
local warnBarrel			= mod:NewTargetAnnounce(47442, 4)

--local specWarnDisarm		= mod:NewSpecialWarningRun(47310, mod:IsMelee())
local specWarnBrew			= mod:NewSpecialWarning("specWarnBrew", nil, nil, nil, 1, 7)
local specWarnBrewStun		= mod:NewSpecialWarning("specWarnBrewStun")
local yellBarrel			= mod:NewYell(47442, L.YellBarrel, "Tank")

--local timerBrew				= mod:NewTargetTimer(10, 47376)
local timerBarrel			= mod:NewTargetTimer(8, 47442, nil, nil, nil, 3)
local timerBrewStun			= mod:NewTargetTimer(6, 47340, nil, false, nil, 3)
local timerDisarm			= mod:NewCastTimer(4, 47310, nil, "Melee", 2, 2)

function mod:SPELL_CAST_START(args)
	if args.spellId == 47310 then
		warnDisarm:Show()
		timerDisarm:Start()
	end
end

function mod:SPELL_AURA_APPLIED(args)
	local spellId = args.spellId
	if spellId == 47376 then											-- Brew
--		timerBrew:Start(args.destName)
		if args:IsPlayer() then
			specWarnBrew:Show()
			specWarnBrew:Play("useitem")
		end
	elseif spellId == 47340 then										-- Brew Stun
		timerBrewStun:Start(args.destName)
		if args:IsPlayer() then
			specWarnBrewStun:Show()
		end
	elseif args:IsSpellID(47442, 51413) then								-- Barreled!
		warnBarrel:Show(args.destName)
		timerBarrel:Start(args.destName)
		if args:IsPlayer() then
			yellBarrel:Yell()
		end
	end
end

function mod:SPELL_AURA_REMOVED(args)
--	if args.spellId == 47376 then											-- Brew
--		timerBrew:Cancel(args.destName)
	if args.spellId == 47340 then										-- Brew Stun
		timerBrewStun:Cancel(args.destName)
	elseif args:IsSpellID(47442, 51413) then								-- Barreled!
		timerBarrel:Cancel(args.destName)
	end
end

end)

-- DBM-WorldEvents/Holidays/HeadlessHorseman.lua
HUIDBM_Defer("DBM-WorldEvents", function(...)
local mod	= DBM:NewMod("HeadlessHorseman", "DBM-WorldEvents", 1)
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20241122155852")
mod:SetCreatureID(23682, 23775)

mod:SetReCombatTime(10)
mod:RegisterCombat("combat")
--mod:RegisterKill("say", L.SayCombatEnd)

mod:RegisterEvents(
	"CHAT_MSG_SAY"
)

mod:RegisterEventsInCombat(
	"SPELL_AURA_APPLIED 42380 42514",
	"UNIT_SPELLCAST_SUCCEEDED",
	"CHAT_MSG_MONSTER_SAY",
	"PARTY_KILL",
	"UNIT_DIED"
)

local warnConflag				= mod:NewTargetAnnounce(42380, 3)
local warnSquashSoul			= mod:NewTargetAnnounce(42514, 2, nil, false, 2)
local warnPhase					= mod:NewAnnounce("WarnPhase", 2, "136116")
local warnHorsemanSoldiers		= mod:NewAnnounce("warnHorsemanSoldiers")
local warnHorsemanHead			= mod:NewAnnounce("warnHorsemanHead", 3)

local specWarnHorsemanHead		= mod:NewSpecialWarning("specWarnHorsemanHead")

local timerCombatStart			= mod:NewCombatTimer(21.7)--roleplay for first pull
local timerConflag				= mod:NewTargetTimer(4, 42380)
local timerSquashSoul			= mod:NewTargetTimer(15, 42514)

function mod:SPELL_AURA_APPLIED(args)
	local spellId = args.spellId
	if spellId == 42380 then					-- Conflagration
		warnConflag:Show(args.destName)
		timerConflag:Start(args.destName)
	elseif spellId == 42514 then				-- Squash Soul
		warnSquashSoul:Show(args.destName)
		timerSquashSoul:Start(args.destName)
	end
end

function mod:UNIT_SPELLCAST_SUCCEEDED(_, spellName)
--	"<48.6> Headless Horseman:Possible Target<Omegal>:target:Headless Horseman Climax - Command, Head Repositions::0:42410", -- [35]
	if spellName == GetSpellInfo(42410) then
		self:SendSync("HeadRepositions")
--	"<23.0> Headless Horseman:Possible Target<nil>:target:Headless Horseman Climax, Body Stage 1::0:42547", -- [1]
	elseif spellName == GetSpellInfo(42547) then
		self:SendSync("BodyStage1")
--	"<49.0> Headless Horseman:Possible Target<Omegal>:target:Headless Horseman Climax, Body Stage 2::0:42548", -- [7]
	elseif spellName == GetSpellInfo(42548) then
		self:SendSync("BodyStage2")
--	"<70.6> Headless Horseman:Possible Target<Omegal>:target:Headless Horseman Climax, Body Stage 3::0:42549", -- [13]
	elseif spellName == GetSpellInfo(42549) then
		self:SendSync("BodyStage3")
	end
end

--Use syncing since these unit events require "target" or "focus" to detect.
--At least someone in group should be targeting this stuff and sync it to those that aren't (like a healer)
function mod:OnSync(event)
	if event == "HeadRepositions" then
		warnHorsemanHead:Show()
	elseif event == "BodyStage1" then
		warnPhase:Show(1)
	elseif event == "BodyStage2" then
		warnPhase:Show(2)
	elseif event == "BodyStage3" then
		warnPhase:Show(3)
	end
end

function mod:CHAT_MSG_MONSTER_SAY(msg)
	if msg == L.HorsemanHead then											-- No combatlog event for head spawning, Emote works iffy(head doesn't emote First time, only 2nd and forward)
		specWarnHorsemanHead:Show()
	elseif msg == L.HorsemanSoldiers and self:AntiSpam(5, 1) then	-- Warning for adds spawning. No CLEU or UNIT event for it.
		warnHorsemanSoldiers:Show()
	end
end

function mod:CHAT_MSG_SAY(msg)
	if msg == L.HorsemanSummon and self:AntiSpam(5) then		-- Summoned
		timerCombatStart:Start()
	end
end

function mod:UNIT_DIED(args) -- 2024/10/22: found one log where only PARTY_KILL was fired, no UNIT_DIED
	if not self:IsInCombat() then return end
	if self:GetCIDFromGUID(args.destGUID) == 23775 then
		DBM:EndCombat(self)
	end
end
mod.PARTY_KILL = mod.UNIT_DIED

end)

-- DBM-WorldEvents/WarmaneEvents/TowerDefense.lua
HUIDBM_Defer("DBM-WorldEvents", function(...)
local mod	= DBM:NewMod("WarmaneTowerDefense", "DBM-WorldEvents", 2)
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20250107102914")
mod:SetUsedIcons(1, 2, 3, 4, 5)
mod:SetHotfixNoticeRev(20241231000000)
mod.noStatistics = true -- needed to avoid Start/End chat messages, as well as other interactions not really suited for this event (wave based)

mod:RegisterCombat("emote_regex", L.RoundStart)
mod:SetWipeTime(100) -- random number, just to reach waves/not assume wipe

mod:RegisterEvents(
	"CHAT_MSG_RAID_BOSS_EMOTE"
)

mod:RegisterEventsInCombat(
	"SPELL_CAST_START 21099",
	"SPELL_CAST_SUCCESS 15847 28410 34162",
	"SPELL_AURA_APPLIED 36096 66009 20475 21098 22067 28410 41142 44535",
	"SPELL_AURA_APPLIED_DOSE 41142",
	"SPELL_AURA_REMOVED 28410",
	"SPELL_DAMAGE",
	"SPELL_MISSED",
	"UNIT_SPELLCAST_START target focus"
)

-- General
local warnBossNow					= mod:NewCountAnnounce(31315, 1) -- not really a count, but used for boss name

local timerToResurrect				= mod:NewNextTimer(30, 44535, nil, nil, nil, 6)
-- local timerCombatStart				= mod:NewCombatTimer(30)

mod:RemoveOption("HealthFrame")
mod:AddBoolOption("TimerRound", true, "timer", nil, 1, 1)

-- Trash
mod:AddTimerLine(DBM_COMMON_L.ADDS)
local specWarnSpellReflectDispel	= mod:NewSpecialWarningDispel(36096, "MagicDispeller", nil, nil, 1, 2)
local specWarnHandOfProtectionDispel= mod:NewSpecialWarningDispel(66009, "ImmunityDispeller", nil, nil, 1, 2)

-- Bosses
mod:AddTimerLine(string.upper(string.format("|cffff7d0a%s|r", BOSSES)))
-- Dragons
mod:AddTimerLine("Dragons")
local timerTailSweep				= mod:NewVarTimer("v15-20", 15847, nil, nil, nil, 2, nil, DBM_COMMON_L.DEADLY_ICON, nil, 1, 2) -- 5s variance [15-20] (Lordaeron Horde [2024-12-27]@[13:17:37]) - "Tail Sweep-15847-npc:6836-432 = pull:1152.8, 18.2, 16.3, 18.7, 16.7, 16.3, 16.3, 17.3, 19.6, 16.4"

-- Azuregos (400052)
mod:AddTimerLine("Azuregos")
local warnReflection				= mod:NewSpellAnnounce(22067, 2)

local specWarnChillDispel			= mod:NewSpecialWarningDispel(21098, "MagicDispeller", nil, nil, 1, 2)

local timerFrostBreath				= mod:NewVarTimer("v15-20", 21099, nil, "Tank|Healer", nil, 5, nil, DBM_COMMON_L.TANK_ICON) -- 5s variance [15-20] (Lordaeron Horde [2024-12-27]@[13:17:37]) - "Frost Breath-21099-npc:6836-432 = pull:1148.1, 18.7, 16.1, 18.6, 15.9, 19.5, 16.5, 15.2, 20.0, 15.8"
local timerNextChill				= mod:NewNextTimer(15, 21098, nil, nil, nil, 2) -- (Lordaeron Horde [2024-12-27]@[13:17:37]) - "Chill-21098-npc:6836-432 = pull:1160.1[+41], 14.7[+10], 0.1[+20], 15.0[+38], 14.9[+26], 15.0[+18], 15.0[+21], 14.9[+21], 15.0[+18], 14.9[+8], 0.1[+18], 14.9, 0.1[+4], 14.9"

-- Ysondre (400025)
mod:AddTimerLine("Ysondre")
local warnMindControlSoon			= mod:NewSoonAnnounce(28410, 4)
local warnMindControl				= mod:NewTargetNoFilterAnnounce(28410, 3)

local timerMindControlActive		= mod:NewBuffActiveTimer(20, 28410, nil, nil, nil, 5)
local timerNextMindControl			= mod:NewNextTimer(45, 28410, nil, nil, nil, 3) -- (Lordaeron Horde [2024-12-27]@[13:17:37]) - "Chains of Kel'Thuzad-28410-npc:6809-976 = pull:385.1, 0.0, 0.0, 0.0, 0.0, 45.0, 0.0, 0.0, 0.0, 0.0, 45.0, 0.0, 0.0, 0.0, 0.0"

mod:AddSetIconOption("SetIconOnMindControl", 28410, true, 0, {1, 2, 3, 4, 5})
mod:AddBoolOption("EqUneqWeapons", mod:IsDps(), nil, nil, nil, nil, 28410)

-- Shade of Aran (400024)
mod:AddTimerLine("Shade of Aran")
local specWarnCounterspellStopCast	= mod:NewSpecialWarningCast(29961, "SpellCaster", nil, nil, 1, 2)
local specWarnIceBurstRun			= mod:NewSpecialWarningRun(69108, "Melee", nil, nil, 4, 2)
local specWarnLivingBombMoveAway	= mod:NewSpecialWarningMoveAway(20475, "Melee", nil, nil, 1, 2) -- Shared with Ragnaros too

mod:AddRangeFrameOption(15, 69108)

-- Ragnaros (400049)
mod:AddTimerLine("Ragnaros")
local specWarnWrathOfRagnarosRun	= mod:NewSpecialWarningRun(20566, "Melee", nil, nil, 4, 2)

-- Illidan Stormrage (400022)
mod:AddTimerLine("Illidan Stormrage")

local specWarnAuraofDreadDefensive	= mod:NewSpecialWarningStack(41142, nil, 6, nil, 1, 2)

-- Void Reaver (400051)
mod:AddTimerLine("Void Reaver")
local warnWarStompSoon				= mod:NewSoonAnnounce(41534, 2)

local specWarnWarStompRun			= mod:NewSpecialWarningRun(41534, "Melee", nil, nil, 4, 2)
local specWarnArcaneOrbDodge		= mod:NewSpecialWarningDodge(34190, nil, nil, nil, 1, 2) -- No event for this cast, only damage and aura applied

local mindControlledTargets = {}
local activeBoss -- don't sync, due to localization
local counterspellName = DBM:GetSpellInfo(29961)
local iceBurstSpellName = DBM:GetSpellInfo(69108)
local wrathOfRagnarosSpellName = DBM:GetSpellInfo(20566)
mod.vb.roundCounter = 0
mod.vb.isBossRound = false
mod.vb.mindControlIcon = 1

local playerClass = select(2, UnitClass("player"))
local isHunter = playerClass == "HUNTER"

local function resurrectionTicker(self)
	timerToResurrect:Start() -- removed Restart to catch all early refreshes
	self:Schedule(30, resurrectionTicker, self)
end

local function announceMindControlTargets(self)
	warnMindControl:Show(table.concat(mindControlledTargets, "<, >"))
	timerMindControlActive:Start()
	table.wipe(mindControlledTargets)
	self.vb.mindControlIcon = 1
end

local function checkWeaponRemovalSetting(self)
	if not self.Options.EqUneqWeapons then return false end
end

local function UnW(self)
	if self:IsEquipmentSetAvailable("pve") then
		PickupInventoryItem(16)
		PutItemInBackpack()
		PickupInventoryItem(17)
		PutItemInBackpack()
		DBM:Debug("MH and OH unequipped", 2)
		if isHunter then
			PickupInventoryItem(18)
			PutItemInBackpack()
			DBM:Debug("Ranged unequipped", 2)
		end
	end
end

local function EqW(self)
	if self:IsEquipmentSetAvailable("pve") then
		DBM:Debug("trying to equip pve")
		UseEquipmentSet("pve")
	end
end

local function onBossCombatStart(self, npcId)
	if npcId == 400022 then -- Illidan Stormrage
		warnBossNow:Play("behindboss")
		-- To do:
		-- Check for Curse of Tongues
		-- Check for Fire Resistance Aura
		-- Check for Shadow Resistance Aura
--	elseif npcId == 400024 then -- Shade of Aran
	elseif npcId == 400025 then -- Ysondre
		warnBossNow:Play("dragonnow")
		-- To do:
		-- Dragon: attack on the sides
		-- Check for Curse of Tongues
		-- Check for Nature Resistance
--	elseif npcId == 400049 then-- Ragnaros
--	elseif npcId == 400051 then-- Void Reaver
	elseif npcId == 400052 then-- Azuregos
		warnBossNow:Play("dragonnow")
		-- To do:
		-- Dragon: attack on the sides
		-- Check for Curse of Tongues
	end
end

-- function mod:OnCombatStart(delay)
-- end

function mod:SPELL_CAST_START(args)
	local spellId = args.spellId
	if spellId == 21099 then -- Frost Breath
		timerFrostBreath:Start()
	end
end

function mod:SPELL_CAST_SUCCESS(args)
	local spellId = args.spellId
	if spellId == 15847 then -- Tail Sweep
		timerTailSweep:Start()
	elseif spellId == 28410 then -- Chains of Kel'Thuzad (Mind Control)
		warnMindControlSoon:Schedule(20)
		timerNextMindControl:Start()
		if (args.destName == UnitName("player") or args:IsPlayer()) and checkWeaponRemovalSetting(self) then
			DBM:Debug("Unequipping", 2)
			UnW(self)
			UnW(self)
		end
		if #mindControlledTargets > 0 then -- reset icon and wipe table if it's not already empty, since there's no boss detection for each wave
			table.wipe(mindControlledTargets)
			self.vb.mindControlIcon = 1
		end
	elseif spellId == 34162 then -- Pounding (after cast success, starts channeling for 5s)
		warnWarStompSoon:Show()
		specWarnWarStompRun:Schedule(5)
		specWarnWarStompRun:ScheduleVoice(5, "runout")
	end
end

function mod:SPELL_AURA_APPLIED(args)
	local spellId = args.spellId
	if spellId == 36096 and args:IsDestTypeHostile() and self:AntiSpam(5, 1) then -- Spell Reflection
		specWarnSpellReflectDispel:Show(args.destName)
		specWarnSpellReflectDispel:Play("helpdispel")
	elseif spellId == 66009 and args:IsDestTypeHostile() and self:AntiSpam(5, 2) then -- Hand of Protection
		specWarnHandOfProtectionDispel:Show(args.destName)
		specWarnHandOfProtectionDispel:Play("helpdispel")
	elseif spellId == 20475 and args:IsPlayer() then -- Living Bomb
		specWarnLivingBombMoveAway:Show()
		specWarnLivingBombMoveAway:Play("runout")
	elseif spellId == 21098 and args:IsDestTypePlayer() and self:AntiSpam(5, 3) then -- Chill
		timerNextChill:Start()
		if self:CheckDispelFilter("magic") then
			specWarnChillDispel:Show(args.destName)
			specWarnChillDispel:Play("helpdispel")
		end
	elseif spellId == 22067 then -- Reflection
		warnReflection:Show()
	elseif spellId == 28410 then -- Chains of Kel'Thuzad (Mind Control)
		mindControlledTargets[#mindControlledTargets + 1] = args.destName
		if self.Options.SetIconOnMindControl then
			self:SetIcon(args.destName, self.vb.mindControlIcon)
		end
		self.vb.mindControlIcon = self.vb.mindControlIcon + 1
		self:Unschedule(announceMindControlTargets)
		if #mindControlledTargets >= 5 then
			announceMindControlTargets(self)
		else
			self:Schedule(1, announceMindControlTargets, self)
		end
	elseif spellId == 41142 then -- Aura of Dread
		local amount = args.amount or 1
		if args:IsPlayer() and amount == 6 then -- Only warn once when you reach 6 stacks, to reduce spam (even though option says higher than 6 stacks)
			specWarnAuraofDreadDefensive:Show(amount)
			specWarnAuraofDreadDefensive:Play("defensive") -- Defensives or Immunities (if available - Cloak of Shadows, Divine Shield, Anti-Magic Shell)
		end
	elseif spellId == 44535 and self:AntiSpam(5, 8) then -- Spirit Heal (mass resurrection)
		self:SendSync("TowerDefense-SpiritHeal")
	end
end
mod.SPELL_AURA_APPLIED_DOSE = mod.SPELL_AURA_APPLIED

function mod:SPELL_AURA_REMOVED(args)
	local spellId = args.spellId
	if spellId == 28410 then -- Chains of Kel'Thuzad (Mind Control)
		if self.Options.SetIconOnMindControl then
			self:SetIcon(args.destName, 0)
		end
		if (args.destName == UnitName("player") or args:IsPlayer()) and checkWeaponRemovalSetting(self) then
			DBM:Debug("Equipping scheduled", 2)
			EqW(self)
			self:Schedule(0.1, EqW, self)
		end
	end
end

function mod:SPELL_DAMAGE(_, _, _, destGUID, destName, _, spellId, spellName)
	if spellId == 34190 and self:AntiSpam(7, 4) then -- Arcane Orb (Silence on hit)
		specWarnArcaneOrbDodge:Show(spellName)
		specWarnArcaneOrbDodge:Play("silencesoon")
	end
	-- Check for which boss is active
	if self.vb.isBossRound and not activeBoss then
		local bossCreatureId = DBM:GetCIDFromGUID(destGUID)
		if bossCreatureId == 400022 -- Illidan Stormrage
		or bossCreatureId == 400024 -- Shade of Aran
		or bossCreatureId == 400025 -- Ysondre
		or bossCreatureId == 400049 -- Ragnaros
		or bossCreatureId == 400051 -- Void Reaver
		or bossCreatureId == 400052 -- Azuregos
		then
			activeBoss = destName
			warnBossNow:Show(activeBoss)
			onBossCombatStart(self, bossCreatureId)
		end
	end
end
mod.SPELL_MISSED = mod.SPELL_DAMAGE

-- sync due to lack of IEEU boss1
function mod:UNIT_SPELLCAST_START(unit, spellName)
	if spellName == iceBurstSpellName and self:AntiSpam(1, 5) then -- Ice Burst
		self:SendSync("TowerDefense-IceBurst")
	elseif spellName == counterspellName and self:GetUnitCreatureId(unit) == 400024 and self:AntiSpam(1, 6) then -- Counterspell
		self:SendSync("TowerDefense-Counterspell")
	elseif spellName == wrathOfRagnarosSpellName and self:AntiSpam(1, 7) then -- Wrath of Ragnaros
		self:SendSync("TowerDefense-WrathOfRagnaros")
	end
end

function mod:CHAT_MSG_RAID_BOSS_EMOTE(msg)
	if msg:match(L.RoundStart) then
		self.vb.roundCounter = tonumber(msg:match(L.RoundStart))
		DBM:AddSpecialEventToTranscriptorLog("Started round" .. tostring(self.vb.roundCounter))
		activeBoss = nil
		if (self.vb.roundCounter % 4) == 0 then -- Boss spawns every 4 rounds
			self.vb.isBossRound = true
		else
			self.vb.isBossRound = false
		end
	-- elseif msg == "30" then
	-- 	timerCombatStart:Start()
	elseif msg:match(L.RoundComplete) then -- victory
		DBM:EndCombat(self)
		DBM:AddSpecialEventToTranscriptorLog("Completed round" .. tostring(self.vb.roundCounter))
		self:Unschedule(resurrectionTicker)
		self:UnregisterShortTermEvents()
		-- Custom bar that's bound to core so timer doesn't stop when mod stops its own timers
		if self.Options.TimerRound then
			local nextRound = self.vb.roundCounter + 1
			local nextRoundIsBoss = (nextRound % 4) == 0
			DBT:CreateBar(45, self.localization.timers.TimerRound:format(nextRound, nextRoundIsBoss and DBM_COMMON_L.MYTHIC_ICON..DBM_COMMON_L.BOSS or DBM_COMMON_L.ADDS), "Interface\\Icons\\Ability_Warrior_OffensiveStance", nil, nil, nil, nil, self.Options.TimerRoundTColor, nextRoundIsBoss and DBM_COMMON_L.MYTHIC_ICON or nil, nil, nil, self.Options.TimerRoundCVoice, 5)
		end

		if self.Options.RangeFrame then
			DBM.RangeCheck:Hide()
		end
	elseif msg:find(L.RoundFailed) then -- wipe
		DBM:EndCombat(self, true)
		DBM:AddSpecialEventToTranscriptorLog("Wiped on round" .. tostring(self.vb.roundCounter))
		self:Unschedule(resurrectionTicker)
		self:UnregisterShortTermEvents()

		if self.Options.RangeFrame then
			DBM.RangeCheck:Hide()
		end
	end
end

function mod:OnSync(msg)
	if msg == "TowerDefense-IceBurst" then
		specWarnIceBurstRun:Show()
		specWarnIceBurstRun:Play("runout")

		if self.Options.RangeFrame then
			DBM.RangeCheck:SetBossRange(15, self:GetBossUnitByCreatureId(400024)) -- Shade of Aran
			self:Schedule(3, DBM.RangeCheck.DisableBossMode, DBM.RangeCheck) -- boss casted for 2.86s with Curse of Tongues, 2.20s without
			--DBM.RangeCheck:SetHideTime(3) -- Hide is not properly hiding boss radar, but restoring to a previous state that does not exist and defaults to range check.
		end
	elseif msg == "TowerDefense-Counterspell" then
		specWarnCounterspellStopCast:Show()
		specWarnCounterspellStopCast:Play("stopcast")
	elseif msg == "TowerDefense-WrathOfRagnaros" then
		specWarnWrathOfRagnarosRun:Show()
		specWarnWrathOfRagnarosRun:Play("runout")
	elseif msg == "TowerDefense-SpiritHeal" then
		self:Unschedule(resurrectionTicker)
		resurrectionTicker(self)
	end
end

end)
