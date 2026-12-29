-- HUI - Cooldown manager: class defaults
--
-- The layout a spec starts with the first time it's used (and after "Reset
-- spec to class default"). One block per class, one entry per talent tree
-- ([1] [2] [3], the order of the talent tabs); healing trees are left out.
-- Each tree: { top row }, { bottom row }.
--
-- An entry is:
--   a spell id                       12294
--   alternatives (first one known)   { 2825, 32182 }   -- Bloodlust / Heroism
--   a table with options             { id = 1943, aura = "Rupture", rules = { { c = "aura_below", v = 2, a = "glow" } } }
--     rules: { c = condition, a = action, v = number, aura = name or spell id,
--              andPrev = true (joins the rule above), col = { r =, g =, b = } }
--   an item                          { t = "item", id = 40211 }
--
-- To replace a class: set it up in game (/hui cdm), press "Export class
-- layouts" on the Cooldown Manager page and paste the text over the class
-- block below.

local A = HUI
local BL = { 2825, 32182 }   -- Bloodlust (Horde) / Heroism (Alliance)

-- grey while the aura isn't up (your debuff on the target / your buff)
local GREY_MISSING = { c = "aura_missing", a = "desat" }

-- Hunter's Mark: anyone's mark counts; glows (in or out of combat) when the
-- enemy you target has none
local HM = { id = 1130, anyCaster = true, rules = { { c = "debuff_missing", a = "glow", ooc = true }, GREY_MISSING } }

-- Faerie Fire: anyone's, the caster and the feral version are the same debuff
local FF_ANY = { 770, 16857 }

-- Mirror Image: its buff is Quad Core (mage T10 4-piece), a big cooldown buff
local MIRROR = { id = 55342, aura = { 70747, "Quad Core" } }

-- the 5% spell crit debuff: Improved Scorch or Shadow Mastery (Improved
-- Shadow Bolt), anyone's; shows the one applied last, grey with neither
local CRIT5 = { 22959, 17800 }
-- warlocks: Shadow Bolt tracks the same debuff (like the fire mage's Scorch)
local SB_CRIT5 = { id = 686, aura = CRIT5, anyCaster = true, newest = true, rules = { GREY_MISSING } }

-- the armor debuff: Expose Armor (a rogue's) when it's up, else Sunder Armor
-- stacks, anyone's
local ARMOR_DEBUFF = { 8647, 7386 }

-- death knights: diseases (grey until yours is on the target), Horn of
-- Winter (the buff on you, anyone's, not your ghoul's; grey and glowing when
-- missing, even on cooldown), the presence you're in
-- Icy Touch / Plague Strike show the disease they put up (Frost Fever /
-- Blood Plague), and only watch it on the target: its time, grey when it's
-- not up (tracker: no cooldown, runes or range)
local IT_GREY = { id = 45477, iconId = 55095, tracker = true, rules = { GREY_MISSING } }
local PS_GREY = { id = 45462, iconId = 55078, tracker = true, rules = { GREY_MISSING } }
local HOW = { id = 57330, anyCaster = true, noPet = true,
    rules = { { c = "aura_missing", a = "glow", ooc = true, evenCD = true }, GREY_MISSING } }
local PRESENCE = { id = 48265, presence = true }

-- a self buff to keep up (Vampiric Embrace, Inner Fire): in colour when up,
-- grey and glowing when missing (even on cooldown, out of combat too), no text
local function SELFBUFF(id)
    return { id = id, noText = true, noPet = true,
        rules = { { c = "aura_missing", a = "glow", ooc = true, evenCD = true }, GREY_MISSING } }
end

A.CDMClassDefaults = {
    WARRIOR = {
        [1] = {   -- Arms
            { 12294, 7384, 5308, { id = 772, rules = { GREY_MISSING } }, 1464, 46924 },
            { 2687, 12328, 1719, 78, 20252, 6552 },
        },
        [2] = {   -- Fury
            { { id = 23881, aura = "none", ignorePower = true, rules = { { c = "ready", a = "glow" } } },   -- Bloodthirst: only its cooldown; glows when ready (in combat)
              { id = 1680, ignorePower = true, rules = { { c = "ready", a = "glow" } } },           -- Whirlwind: glows when ready (in combat)
              { id = 1464, aura = 46916, countAlways = true },                 -- Slam: Slam! (Bloodsurge) charges, up to 2
              { id = 5308, rules = { { c = "target_hp", v = 20, a = "glow" } } },   -- Execute: glows with the target at 20% or less
              { id = 772, rules = { GREY_MISSING } },                          -- Rend: grey until it's on the target
              78,                                                              -- Heroic Strike (shows Cleave while Cleave is queued)
              { id = 7386, aura = ARMOR_DEBUFF, anyCaster = true, byName = true, rules = { GREY_MISSING } },   -- Sunder Armor: anyone's stacks (Expose Armor first); grey with neither
            },
            { 1719, { id = 12292, ignorePower = true }, 2687, 18499, 57755, 64382,                          -- Recklessness, Death Wish, Bloodrage, Berserker Rage, Heroic Throw, Shattering Throw
              { id = 6552, rules = {                                           -- Pummel: glows when there's nothing
                  { c = "spell_oncd", aura = 23881, a = "glow" },              --   better: Bloodthirst on cooldown
                  { c = "spell_oncd", aura = 1680, andPrev = true, a = "glow" },   -- and Whirlwind on cooldown
                  { c = "buff_missing", aura = 46916, andPrev = true, a = "glow" }, -- and no Bloodsurge (Slam!)
              } },
              { id = 7384, rules = { { c = "usable", a = "glow" } } },          -- Overpower: glows for 5 sec after a dodge
            },
        },
        [3] = {   -- Protection
            { 23922, 6572, { id = 20243, aura = ARMOR_DEBUFF, anyCaster = true, byName = true, rules = { GREY_MISSING } }, { id = 6343, rules = { GREY_MISSING } }, 46968, 12809 },
            { 2565, 871, 12975, 23920, 355, 72 },
        },
    },
    PALADIN = {
        [2] = {   -- Protection
            { 53595, 53600, { id = 20925, rules = { GREY_MISSING } }, 26573, 53408, 31935 },
            { 498, 62124, 54428, 31884, 853, 633 },
        },
        [3] = {   -- Retribution
            { 35395, 53408, 53385, 26573, 879, 24275 },
            { 31884, 54428, 853, 498, 62124, 633 },
        },
    },
    HUNTER = {
        [1] = {   -- Beast Mastery
            { 34026, 3044, 2643, { id = 1978, rules = { GREY_MISSING } }, 53351, 2973 },
            { 19574, 3045, 34477, 5384, HM, 19577 },
        },
        [2] = {   -- Marksmanship
            { 53209, { id = 19434, aura = "none" }, { id = 1978, rules = { GREY_MISSING } }, 53351, 13813, 2973 },
            { 3045, 23989, 34490, 34477, 5384, HM },
        },
        [3] = {   -- Survival
            { 53301, { id = 3674, rules = { GREY_MISSING } }, { id = 1978, rules = { GREY_MISSING } }, { id = 19434, aura = "none" }, 53351, 2973 },
            { 3045, 34477, 5384, HM, 13813, 781 },
        },
    },
    ROGUE = {
        [1] = {   -- Assassination
            { 1329, { id = 32645, rules = { GREY_MISSING } }, { id = 5171, rules = { GREY_MISSING } }, { id = 1943, rules = { GREY_MISSING } }, { id = 51662, rules = { GREY_MISSING } }, { id = 703, rules = { GREY_MISSING } } },
            { 14177, 1856, 57934, 1766, 31224, 408 },
        },
        [2] = {   -- Combat
            { 1752, { id = 5171, rules = { GREY_MISSING } }, { id = 1943, rules = { GREY_MISSING } }, 2098, 51690, 13877 },
            { 13750, 57934, 1856, 1766, 31224, 5277 },
        },
        [3] = {   -- Subtlety
            { { id = 16511, rules = { GREY_MISSING } }, 53, { id = 5171, rules = { GREY_MISSING } }, { id = 1943, rules = { GREY_MISSING } }, 2098, 51713 },
            { 36554, 14183, 14185, 1856, 1766, 31224 },
        },
    },
    PRIEST = {
        [3] = {   -- Shadow
            { { id = 34914, rules = { GREY_MISSING } }, { id = 589, rules = { GREY_MISSING } }, { id = 2944, rules = { GREY_MISSING } }, 8092, 15407, 32379 },
            { 34433, 47585, 14751, 586, 8122, SELFBUFF(15286), SELFBUFF(588) },   -- ..., Vampiric Embrace, Inner Fire
        },
    },
    DEATHKNIGHT = {
        [1] = {   -- Blood
            { 55050, 49998, IT_GREY, PS_GREY, 47541, 56815, PRESENCE },
            { 49028, 55233, 48982, 48792, 47528, 56222, HOW },
        },
        [2] = {   -- Frost
            { 45902, IT_GREY, PS_GREY, 49020, 49184, 45529, PRESENCE },   -- Blood Strike, Icy Touch, Plague Strike, Obliterate, Howling Blast, Blood Tap, presence
            { 51271, 47568, 47528, 48792, 49039, HOW },                    -- Unbreakable Armor, Empower Rune Weapon, Mind Freeze, Icebound Fortitude, Lichborne, Horn of Winter
        },
        [3] = {   -- Unholy
            { IT_GREY,                                                         -- Icy Touch (Frost Fever's picture): grey without your Frost Fever
              PS_GREY,                                                         -- Plague Strike (Blood Plague's picture): grey without your Blood Plague
              PRESENCE,                                                        -- the presence you're in
              { id = 66803, tracker = true, aura = { 66803, "Desolation" }, rules = { GREY_MISSING } },   -- Desolation buff: time left; grey when not up
              { id = 63560, rules = { GREY_MISSING } },                        -- Ghoul Frenzy: grey while your ghoul doesn't have it
            },
            { 49206, 47568, HOW },                                             -- Gargoyle, Empower Rune Weapon, Horn of Winter (+ your racial)
        },
    },
    SHAMAN = {
        [1] = {   -- Elemental
            { { id = 8050, rules = { GREY_MISSING } }, 51505, 403, 421, 8042, 51490 },
            { 16166, 2894, 57994, BL, 8190 },
        },
        [2] = {   -- Enhancement
            { { id = 17364, rules = { GREY_MISSING } }, 60103, 8042, { id = 8050, rules = { GREY_MISSING } }, 403, 1535 },
            { 51533, 30823, BL, 57994, 2894, 8190 },
        },
    },
    DRUID = {
        [1] = {   -- Balance
            { { id = 8921, rules = { GREY_MISSING } },                          -- Moonfire: grey when not on the target
              { id = 5570, rules = { GREY_MISSING } },                          -- Insect Swarm
              2912, 5176, 48505,                                                -- Starfire, Wrath, Starfall
              { id = 770, aura = FF_ANY, anyCaster = true, rules = { GREY_MISSING } },   -- Faerie Fire: anyone's
            },
            { 33831, 50516, 29166, 22812, 16914 },
        },
        [2] = {   -- Feral (cat and bear)
            { { id = 33876, aura = { 33876, 33878 }, anyCaster = true, rules = { GREY_MISSING } },   -- Mangle: cat or bear, anyone's
              { id = 1079, rules = { GREY_MISSING } },                          -- Rip
              { id = 1822, rules = { GREY_MISSING } },                          -- Rake
              { id = 52610, rules = { GREY_MISSING } },                         -- Savage Roar (your buff)
              22568,                                                            -- Ferocious Bite
              49376,                                                            -- Feral Charge - Cat
            },
            { 5217, 50334,                                                      -- Tiger's Fury, Berserk
              { id = 16857, aura = FF_ANY, anyCaster = true, rules = { GREY_MISSING } },  -- Faerie Fire (Feral): anyone's
              33745, 61336, 22812, 20484,                                       -- Lacerate, Survival Instincts, Barkskin, Rebirth
            },
        },
    },
    MAGE = {
        [1] = {   -- Arcane
            { 30451, 5143, 44425, 12042, 12043, 12051 },
            { MIRROR, 2139, 45438, 1953, 66 },
        },
        [2] = {   -- Fire
            { { id = 44457, rules = { GREY_MISSING } },                        -- Living Bomb: grey until it's on the target
              { id = 11366, aura = 48108, noGCD = true, rules = { { c = "buff_missing", aura = 48108, a = "desat" } } },   -- Pyroblast: Hot Streak's timer; grey without it
              { id = 70753, tracker = true, aura = { 70753, "Pushing the Limit" }, rules = { GREY_MISSING } },   -- Pushing the Limit (T10 2-piece haste buff): grey when not up
              { id = 12654, tracker = true, ignite = true, rules = { GREY_MISSING } },   -- Ignite: its last tick's damage, grey when not on the target
              11129,                                                           -- Combustion
              { id = 2948, aura = CRIT5, anyCaster = true, newest = true, rules = { GREY_MISSING } },   -- Scorch: the 5% crit debuff
            },
            { MIRROR, 2139, 45438, 1953, 31661, 12051 },
        },
        [3] = {   -- Frost
            { 116, 30455, 44572, 133, 12472, 11958 },
            { 31687, MIRROR, 2139, 45438, 1953, 122 },
        },
    },
    WARLOCK = {
        [1] = {   -- Affliction
            { { id = 48181, rules = { GREY_MISSING } }, { id = 30108, rules = { GREY_MISSING } }, { id = 172, rules = { GREY_MISSING } }, { id = 980, rules = { GREY_MISSING } }, SB_CRIT5, 1120 },
            { 6789, 1454, 29858, 5782, 5484, 1490 },
        },
        [2] = {   -- Demonology
            { SB_CRIT5, { id = 172, rules = { GREY_MISSING } }, { id = 348, rules = { GREY_MISSING } }, 29722, 6353, { id = 603, rules = { GREY_MISSING } } },
            { 47241, 47193, 50589, 1454, 29858, 6789 },
        },
        [3] = {   -- Destruction
            { { id = 348, rules = { GREY_MISSING } }, 17962, 50796, 29722, 17877, { id = 172, rules = { GREY_MISSING } } },
            { 30283, 1454, 29858, 6789, { id = 603, rules = { GREY_MISSING } }, 5782 },
        },
    },
}

-- the author's own layouts (exported profile), replacing these specs' defaults
A.CDMClassDefaults.DEATHKNIGHT = A.CDMClassDefaults.DEATHKNIGHT or {}
A.CDMClassDefaults.DEATHKNIGHT[2] = {
  [1] = {
    [1] = 45902,
    [2] = {
      ["id"] = 45477,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [3] = {
      ["id"] = 45462,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [4] = 49020,
    [5] = 49184,
    [6] = 45529,
    [7] = {
      ["id"] = 48265,
      ["presence"] = true,
    },
  },
  [2] = {
    [1] = 51271,
    [2] = 47568,
    [3] = 47528,
    [4] = 48792,
    [5] = 49039,
    [6] = {
      ["anyCaster"] = true,
      ["id"] = 57330,
      ["noPet"] = true,
      ["rules"] = {
        [1] = {
          ["a"] = "glow",
          ["c"] = "aura_missing",
          ["evenCD"] = true,
          ["ooc"] = true,
        },
        [2] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
  },
}
A.CDMClassDefaults.DEATHKNIGHT = A.CDMClassDefaults.DEATHKNIGHT or {}
A.CDMClassDefaults.DEATHKNIGHT[3] = {
  [1] = {
    [1] = 45902,
    [2] = {
      ["id"] = 45477,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [3] = {
      ["id"] = 45462,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [4] = 55090,
    [5] = 43265,
    [6] = {
      ["aura"] = {
        [1] = 66803,
        [2] = "Desolation",
      },
      ["id"] = 66803,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
      ["tracker"] = true,
    },
    [7] = {
      ["id"] = 48265,
      ["presence"] = true,
    },
  },
  [2] = {
    [1] = 49206,
    [2] = 63560,
    [3] = 47568,
    [4] = 47528,
    [5] = {
      ["countAlways"] = true,
      ["id"] = 49222,
      ["rules"] = {
        [1] = {
          ["a"] = "glow",
          ["c"] = "aura_missing",
          ["ooc"] = true,
        },
        [2] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
      ["stacksOnly"] = true,
    },
    [6] = 48792,
    [7] = {
      ["anyCaster"] = true,
      ["id"] = 57330,
      ["noPet"] = true,
      ["rules"] = {
        [1] = {
          ["a"] = "glow",
          ["c"] = "aura_missing",
          ["evenCD"] = true,
          ["ooc"] = true,
        },
        [2] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
  },
}
A.CDMClassDefaults.DRUID = A.CDMClassDefaults.DRUID or {}
A.CDMClassDefaults.DRUID[1] = {
  [1] = {
    [1] = {
      ["id"] = 8921,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [2] = {
      ["id"] = 5570,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [3] = 2912,
    [4] = 5176,
    [5] = 48505,
    [6] = {
      ["anyCaster"] = true,
      ["aura"] = {
        [1] = 770,
        [2] = 16857,
      },
      ["id"] = 770,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
  },
  [2] = {
    [1] = 33831,
    [2] = 50516,
    [3] = 29166,
    [4] = 22812,
    [5] = 16914,
  },
}
A.CDMClassDefaults.DRUID = A.CDMClassDefaults.DRUID or {}
A.CDMClassDefaults.DRUID[2] = {
  [1] = {
    [1] = {
      ["anyCaster"] = true,
      ["aura"] = {
        [1] = 33876,
        [2] = 33878,
      },
      ["id"] = 33876,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [2] = {
      ["id"] = 1079,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [3] = {
      ["id"] = 1822,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [4] = {
      ["id"] = 52610,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [5] = 22568,
    [6] = 49376,
  },
  [2] = {
    [1] = 5217,
    [2] = 50334,
    [3] = {
      ["anyCaster"] = true,
      ["aura"] = {
        [1] = 770,
        [2] = 16857,
      },
      ["id"] = 16857,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [4] = 33745,
    [5] = 61336,
    [6] = 22812,
    [7] = 20484,
  },
}
A.CDMClassDefaults.HUNTER = A.CDMClassDefaults.HUNTER or {}
A.CDMClassDefaults.HUNTER[2] = {
  [1] = {
    [1] = 53209,
    [2] = {
      ["aura"] = "none",
      ["id"] = 19434,
    },
    [3] = {
      ["id"] = 1978,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [4] = 53351,
    [5] = 13813,
    [6] = 2973,
  },
  [2] = {
    [1] = 3045,
    [2] = 23989,
    [3] = 34490,
    [4] = 34477,
    [5] = 5384,
    [6] = {
      ["anyCaster"] = true,
      ["id"] = 1130,
      ["rules"] = {
        [1] = {
          ["a"] = "glow",
          ["c"] = "debuff_missing",
          ["ooc"] = true,
        },
        [2] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
  },
}
A.CDMClassDefaults.MAGE = A.CDMClassDefaults.MAGE or {}
A.CDMClassDefaults.MAGE[2] = {
  [1] = {
    [1] = {
      ["id"] = 44457,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [2] = {
      ["aura"] = 48108,
      ["id"] = 11366,
      ["noGCD"] = true,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["aura"] = 48108,
          ["c"] = "buff_missing",
        },
      },
    },
    [3] = {
      ["anyCaster"] = true,
      ["aura"] = {
        [1] = 22959,
        [2] = 17800,
      },
      ["id"] = 2948,
      ["newest"] = true,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [4] = {
      ["id"] = 12654,
      ["ignite"] = true,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
      ["tracker"] = true,
    },
    [5] = 11129,
    [6] = {
      ["aura"] = {
        [1] = 70753,
        [2] = "Pushing the Limit",
      },
      ["id"] = 70753,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
      ["tracker"] = true,
    },
  },
  [2] = {
    [1] = {
      ["aura"] = {
        [1] = 70747,
        [2] = "Quad Core",
      },
      ["id"] = 55342,
    },
    [2] = 2139,
    [3] = 45438,
    [4] = 1953,
    [5] = 12051,
  },
}
A.CDMClassDefaults.PALADIN = A.CDMClassDefaults.PALADIN or {}
A.CDMClassDefaults.PALADIN[3] = {
  [1] = {
    [1] = 35395,
    [2] = 53408,
    [3] = 53385,
    [4] = 26573,
    [5] = 879,
    [6] = 24275,
  },
  [2] = {
    [1] = 31884,
    [2] = 54428,
    [3] = 853,
    [4] = 498,
    [5] = 62124,
    [6] = 633,
  },
}
A.CDMClassDefaults.PRIEST = A.CDMClassDefaults.PRIEST or {}
A.CDMClassDefaults.PRIEST[3] = {
  [1] = {
    [1] = {
      ["id"] = 34914,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [2] = {
      ["id"] = 589,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [3] = {
      ["id"] = 2944,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [4] = 8092,
    [5] = 15407,
    [6] = 32379,
  },
  [2] = {
    [1] = 34433,
    [2] = 47585,
    [3] = 14751,
    [4] = 586,
    [5] = 8122,
    [6] = {
      ["id"] = 15286,
      ["noPet"] = true,
      ["noText"] = true,
      ["rules"] = {
        [1] = {
          ["a"] = "glow",
          ["c"] = "aura_missing",
          ["evenCD"] = true,
          ["ooc"] = true,
        },
        [2] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [7] = {
      ["id"] = 588,
      ["noPet"] = true,
      ["noText"] = true,
      ["rules"] = {
        [1] = {
          ["a"] = "glow",
          ["c"] = "aura_missing",
          ["evenCD"] = true,
          ["ooc"] = true,
        },
        [2] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
  },
}
A.CDMClassDefaults.ROGUE = A.CDMClassDefaults.ROGUE or {}
A.CDMClassDefaults.ROGUE[2] = {
  [1] = {
    [1] = 1752,
    [2] = {
      ["id"] = 5171,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [3] = {
      ["id"] = 1943,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [4] = 2098,
    [5] = 51690,
    [6] = 13877,
  },
  [2] = {
    [1] = 13750,
    [2] = 57934,
    [3] = 1856,
    [4] = 1766,
    [5] = 31224,
    [6] = 5277,
  },
}
A.CDMClassDefaults.WARLOCK = A.CDMClassDefaults.WARLOCK or {}
A.CDMClassDefaults.WARLOCK[1] = {
  [1] = {
    [1] = {
      ["id"] = 48181,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [2] = {
      ["id"] = 30108,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [3] = {
      ["id"] = 172,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [4] = {
      ["id"] = 980,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [5] = 686,
    [6] = 1120,
  },
  [2] = {
    [1] = 6789,
    [2] = 1454,
    [3] = 29858,
    [4] = 5782,
    [5] = 5484,
    [6] = 1490,
  },
}
A.CDMClassDefaults.WARRIOR = A.CDMClassDefaults.WARRIOR or {}
A.CDMClassDefaults.WARRIOR[2] = {
  [1] = {
    [1] = {
      ["aura"] = "none",
      ["id"] = 23881,
      ["ignorePower"] = true,
      ["rules"] = {
        [1] = {
          ["a"] = "glow",
          ["c"] = "ready",
        },
      },
    },
    [2] = {
      ["id"] = 1680,
      ["ignorePower"] = true,
      ["rules"] = {
        [1] = {
          ["a"] = "glow",
          ["c"] = "ready",
        },
      },
    },
    [3] = {
      ["aura"] = 46916,
      ["countAlways"] = true,
      ["id"] = 1464,
    },
    [4] = {
      ["id"] = 5308,
      ["rules"] = {
        [1] = {
          ["a"] = "glow",
          ["c"] = "target_hp",
          ["v"] = 20,
        },
      },
    },
    [5] = {
      ["id"] = 772,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [6] = 78,
    [7] = {
      ["anyCaster"] = true,
      ["aura"] = {
        [1] = 8647,
        [2] = 7386,
      },
      ["byName"] = true,
      ["id"] = 7386,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
  },
  [2] = {
    [1] = 1719,
    [2] = {
      ["id"] = 12292,
      ["ignorePower"] = true,
    },
    [3] = 2687,
    [4] = 18499,
    [5] = 57755,
    [6] = 64382,
    [7] = {
      ["id"] = 6552,
      ["rules"] = {
        [1] = {
          ["a"] = "glow",
          ["aura"] = 23881,
          ["c"] = "spell_oncd",
        },
        [2] = {
          ["a"] = "glow",
          ["andPrev"] = true,
          ["aura"] = 1680,
          ["c"] = "spell_oncd",
        },
        [3] = {
          ["a"] = "glow",
          ["andPrev"] = true,
          ["aura"] = 46916,
          ["c"] = "buff_missing",
        },
      },
    },
    [8] = {
      ["id"] = 7384,
      ["rules"] = {
        [1] = {
          ["a"] = "glow",
          ["c"] = "usable",
        },
      },
    },
  },
}
A.CDMClassDefaults.WARRIOR = A.CDMClassDefaults.WARRIOR or {}
A.CDMClassDefaults.WARRIOR[3] = {
  [1] = {
    [1] = 23922,
    [2] = 6572,
    [3] = {
      ["anyCaster"] = true,
      ["aura"] = {
        [1] = 8647,
        [2] = 7386,
      },
      ["byName"] = true,
      ["id"] = 20243,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [4] = {
      ["id"] = 6343,
      ["rules"] = {
        [1] = {
          ["a"] = "desat",
          ["c"] = "aura_missing",
        },
      },
    },
    [5] = 46968,
    [6] = 12809,
  },
  [2] = {
    [1] = 2565,
    [2] = 871,
    [3] = 12975,
    [4] = 23920,
    [5] = 355,
    [6] = 72,
  },
}
