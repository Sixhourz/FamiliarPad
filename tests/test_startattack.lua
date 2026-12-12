-- Start Attack, per spell (Core/StartAttack.lua; spec doc "Start Attack, per spell", board StartAttack):
--  1. Off: the press is today's, byte for byte.
--  2. On, melee: the cast, then /startattack on the target or the soft enemy.
--  3. A wand: !Shoot only after an instant spell; a spell with a cast time gets no attack line.
--  4. A hunter: !Auto Shot only after an instant shot.
--  5. A spell that also helps: the target only, no soft enemy.
--  6. Ground spells, auto attacks and spells that break on damage never have it; no Options row.
--  7. Too long: the soft enemy goes, then the attack line; never the cast.
--  8. Quick Bind's Options with the spell in hand: "Start Attack: Off", Cross flips it in place,
--     the list stays open; no row for a spell that can't have it.
--  9. Changing it in a fight writes nothing until the fight ends; rings and Hold too.

local STRIKE, FROSTBOLT, FIRE_BLAST, ARCANE_MISSILES, HOLY_SHOCK = 999101, 116, 2136, 5143, 20473
local GOUGE, ATTACK, SHOOT, AUTO_SHOT, ARCANE_SHOT, AIMED, BLIZZARD = 1776, 6603, 5019, 75, 3044, 19434, 10
local LONG = 999102
local WAND = 5240

local castTimes = {}
function BeforeLoad()
	MOCK.geometry = true
	MOCK.cvarValues.GamePadEmulateShift = "none"
	local spells = {
		[STRIKE] = "Holy Strike", [FROSTBOLT] = "Frostbolt", [FIRE_BLAST] = "Fire Blast",
		[ARCANE_MISSILES] = "Arcane Missiles", [HOLY_SHOCK] = "Holy Shock", [GOUGE] = "Gouge",
		[ATTACK] = "Attack", [SHOOT] = "Shoot", [AUTO_SHOT] = "Auto Shot", [ARCANE_SHOT] = "Arcane Shot",
		[AIMED] = "Aimed Shot", [BLIZZARD] = "Blizzard", [LONG] = ("Very Long Strike Name "):rep(10),
	}
	for id, name in pairs(spells) do
		MOCK.spells[id] = { name, 135000 + id % 1000 }
		MOCK.known[id] = true
	end
	castTimes[FROSTBOLT], castTimes[AIMED] = 2500, 3000
	local info = C_Spell.GetSpellInfo
	C_Spell.GetSpellInfo = function(id)
		local found = info(id)
		if found then
			found.castTime = castTimes[found.spellID] or 0
		end
		return found
	end
	C_Spell.GetSpellSubtext = function() return "" end
	C_Spell.IsSpellHarmful = function(id) return id ~= ATTACK or true end
	C_Spell.IsSpellHelpful = function(id) return id == HOLY_SHOCK end
	MOCK.itemTypes[WAND] = { "Weapon", "Wands", "INVTYPE_RANGEDRIGHT", 2, 19 }
end

function Run(ns)
	local UI = ns.UI
	local Quick = UI.QuickBind
	ns.db.welcomed = true
	SlashCmdList.FAMILIARPAD("debug")
	local ranged
	local wasInventory = GetInventoryItemID
	GetInventoryItemID = function(_, slot) return slot == 18 and ranged or nil end
	local r3
	local function Press(id)
		ns.SetBind("", "r3", "combat", { kind = "spell", id = id })
		MOCK.Flush()
		r3 = _G["FamiliarPadButton" .. ns.SPOT.r3.index]
		return r3:GetAttribute("n-combat-macrotext"), r3:GetAttribute("n-combat-type"), r3:GetAttribute("n-combat-spell")
	end
	local ENEMY = "[harm,nodead][@softenemy,harm,nodead]"

	-- 1.
	MOCK.class = "PALADIN"
	local text, kind, spell = Press(STRIKE)
	equal(text, nil, "Off: no macro")
	equal(kind, "spell", "Off: today's press, a spell")
	equal(spell, STRIKE, "the spell itself")
	check(not ns.StartAttackOn("Holy Strike"), "Off at first")

	-- 2.
	ns.SetStartAttack("Holy Strike", true)
	MOCK.Flush()
	text = Press(STRIKE)
	equal(text, "/cast Holy Strike\n/startattack " .. ENEMY, "On, melee: cast then /startattack")
	check(ns.StartAttackOn("holy strike"), "kept by name, every rank")
	-- (A rule's macro, Core/Rules.lua: the attack line after its cast too.)
	contains(ns.RuleMacro({ action = { kind = "spell", id = STRIKE } }) or "", "/startattack", "a rule's cast also starts the attack")
	-- (Choose Action's tooltip, UI.FillActionTip: a green "Start Attack: On" under the game's lines.)
	local lines = {}
	local tip = { SetSpellByID = function() end, AddLine = function(_, text, r, g) table.insert(lines, { text, r, g }) end }
	UI.FillActionTip(tip, { action = { kind = "spell", id = STRIKE } })
	equal(lines[1] and lines[1][1], "Start Attack: On", "Choose Action's tooltip says Start Attack: On")
	equal(lines[1] and lines[1][3], UI.COLOR.green[2], "in green")
	SlashCmdList.FAMILIARPAD("check")
	contains(ns.LogText() .. table.concat(MOCK.printed, "\n"), "Start Attack On: holy strike", "/fpad check lists it")
	ns.SetStartAttack("Holy Strike", false)
	MOCK.Flush()
	lines = {}
	UI.FillActionTip(tip, { action = { kind = "spell", id = STRIKE } })
	equal(#lines, 0, "Off: no line")
	local _, back = Press(STRIKE)
	equal(back, "spell", "Off again: today's press")

	-- 3.
	MOCK.class = "MAGE"
	ranged = WAND
	ns.SetStartAttack("Fire Blast", true)
	ns.SetStartAttack("Frostbolt", true)
	ns.SetStartAttack("Arcane Missiles", true)
	MOCK.Flush()
	equal(Press(FIRE_BLAST), "/cast Fire Blast\n/cast [equipped:Wands,harm,nodead][equipped:Wands,@softenemy,harm,nodead] !Shoot",
		"a wand, an instant spell: !Shoot after it")
	equal(Press(FROSTBOLT), "/cast Frostbolt", "a wand, a cast time: no Shoot (it would cut the cast)")
	equal(Press(ARCANE_MISSILES), "/cast Arcane Missiles", "a channel: no Shoot either")
	ranged = nil
	MOCK.Fire("PLAYER_EQUIPMENT_CHANGED", 18, true)
	MOCK.Flush()
	equal(r3:GetAttribute("n-combat-macrotext"), "/cast Arcane Missiles\n/startattack " .. ENEMY,
		"the wand taken off: written again, melee")

	-- 4.
	MOCK.class = "HUNTER"
	ns.SetStartAttack("Arcane Shot", true)
	ns.SetStartAttack("Aimed Shot", true)
	MOCK.Flush()
	equal(Press(ARCANE_SHOT), "/cast Arcane Shot\n/cast " .. ENEMY .. " !Auto Shot", "a hunter's instant shot: !Auto Shot")
	equal(Press(AIMED), "/cast Aimed Shot", "a shot with a cast time: nothing after it")

	-- 5.
	MOCK.class = "PALADIN"
	ns.SetStartAttack("Holy Shock", true)
	MOCK.Flush()
	equal(Press(HOLY_SHOCK), "/cast Holy Shock\n/startattack [@target,harm,nodead]", "helps too: the target only")

	-- 6.
	check(not ns.StartAttackFits(GOUGE), "Gouge breaks on damage: never")
	check(not ns.StartAttackFits(ATTACK), "Attack itself: never")
	check(not ns.StartAttackFits(BLIZZARD), "a ground spell: never")
	ns.char.startAttack.gouge = true
	local _, gougeKind = Press(GOUGE)
	equal(gougeKind, "spell", "Gouge on, by a saved file: still today's press")
	ns.char.startAttack.gouge = nil

	-- 7.
	ns.SetStartAttack(MOCK.spells[LONG][1], true)
	MOCK.Flush()
	text = Press(LONG)
	check(text and #text <= 255, "never over 255")
	check(text and text:find("^/cast Very Long"), "the cast always stays")
	check(text and not text:find("softenemy"), "the soft enemy left out first")
	contains(ns.LogText(), "too long, the soft enemy left out", "said in the log")

	-- 8.
	ns.SetStartAttack("Holy Strike", false)
	ns.SetBind("", "r3", "combat", nil)
	MOCK.Flush()
	check(Quick.Enter({ carry = { action = { kind = "spell", id = STRIKE }, text = "Holy Strike" } }), "Quick Bind with Holy Strike in hand")
	MOCK.Pad("PADFORWARD")
	check(UI.ChoiceListShown(), "Options opens")
	local found
	for _ = 1, 4 do
		local at = UI.ChoiceListAt()
		if at and at[1] == "startattack" then
			found = at
			break
		end
		MOCK.Pad("PADDDOWN")
	end
	equal(found and found[2], "Start Attack: Off", "the row, Off")
	MOCK.Pad("PAD1")
	check(UI.ChoiceListShown(), "Cross flips it in place: the list stays open")
	equal(UI.ChoiceListAt() and UI.ChoiceListAt()[2], "Start Attack: On", "now On")
	check(ns.StartAttackOn("Holy Strike"), "saved")
	MOCK.Pad("PAD2")
	check(not UI.ChoiceListShown(), "Circle closes the list")
	check(Quick.IsOpen(), "Quick Bind still open, the spell in hand")
	Quick.Leave()
	-- (the author's game, 12 Dec 8:18 AM: drawing the banner with a Start Attack spell in hand hit
	-- QuickBind.lua's ATTACK_CHIP as a nil global. Open it with the spell On in hand, and press on.)
	local ok, opened = pcall(Quick.Enter, { carry = { action = { kind = "spell", id = STRIKE }, text = "Holy Strike" } })
	check(ok, "no Lua error drawing the banner: " .. tostring(opened))
	check(ok and opened, "Quick Bind again, Start Attack On in hand")
	local mark = Quick.Frame() and Quick.Frame().attack
	check(mark and mark:IsShown(), "the banner shows Start Attack's mark after the name")
	Quick.Leave()
	Quick.Enter({ carry = { action = { kind = "spell", id = GOUGE }, text = "Gouge" } })
	MOCK.Pad("PADFORWARD")
	local any = false
	for _ = 1, 4 do
		local at = UI.ChoiceListAt()
		any = any or (at and at[1] == "startattack")
		MOCK.Pad("PADDDOWN")
	end
	check(not any, "Gouge in hand: no Start Attack row")
	MOCK.Pad("PAD2")
	Quick.Leave()

	-- 9.
	ns.SetStartAttack("Holy Strike", false)
	ns.SetBind("", "r3", "combat", { kind = "spell", id = STRIKE })
	MOCK.Flush()
	MOCK.EnterCombat()
	ns.SetStartAttack("Holy Strike", true)
	equal(r3:GetAttribute("n-combat-type"), "spell", "in a fight: nothing written")
	MOCK.LeaveCombat()
	MOCK.Flush()
	equal(r3:GetAttribute("n-combat-macrotext"), "/cast Holy Strike\n/startattack " .. ENEMY, "after it: written")
	ns.SetBind("", "r3", "hold", { kind = "spell", id = STRIKE })
	MOCK.Flush()
	equal(r3:GetAttribute("n-hold-macrotext"), "/cast Holy Strike\n/startattack " .. ENEMY, "a Hold of it too")
	ns.SetBind("", "r3", "hold", nil)
	ns.SetBind("", "r3", "combat", nil)
	GetInventoryItemID = wasInventory
end
