-- New Spell Prompt (Core/NewRank.lua N1 to N6, UI/NewRankPrompt.lua; the author 18 Dec, card "Yes, keep the
-- game's placing"):
--  N1. Off, nothing is asked.
--  N2. Asked after learning a new spell: in the spellbook, not passive, no rank or Rank 1. Never in a fight,
--      never with the trainer's window open; after the game's push has landed.
--  N3. "{bottom} Bind New Spell: X", or "{bottom} Move New Spell: X ({rt} + {bottom})" when it is on a button.
--  N4. Cross opens Quick Bind with it in hand, or its button picked; Circle is Not now for that spell.
--  N5. Several learned: one at a time, in the order learned. 60 s with no answer: the rest dropped too.
--  N6. A rank waiting first.
--  N7. Not at a talent group change.

local CONSEC, EXO, HOLY_SHOCK, SEAL = 26573, 879, 20473, 20154
local HL1, HL2 = 635, 639
local AURA_MASTERY = 31821 -- (passive)
local RECIPE = 2149 -- (not in the spellbook: a recipe)

function BeforeLoad()
	MOCK.cvarValues.GamePadEmulateShift = "none"
	MOCK.class = "PALADIN"
	MOCK.spells[CONSEC] = { "Consecration", 135926, "Rank 1" }
	MOCK.spells[EXO] = { "Exorcism", 135903, "Rank 1" }
	MOCK.spells[HOLY_SHOCK] = { "Holy Shock", 135972, "" }
	MOCK.spells[SEAL] = { "Seal of Righteousness", 132325, "" }
	MOCK.spells[HL1] = { "Holy Light", 135920, "Rank 1" }
	MOCK.spells[HL2] = { "Holy Light", 135920, "Rank 2" }
	MOCK.spells[AURA_MASTERY] = { "Aura Mastery", 135872, "" }
	MOCK.spells[RECIPE] = { "Handstitched Leather Boots", 132539, "" }
	for _, id in ipairs({ SEAL, HL1 }) do
		MOCK.known[id] = true
	end
	C_Spell.GetSpellSubtext = function(id) return MOCK.spells[id] and MOCK.spells[id][3] or "" end
	C_Spell.IsSpellDataCached = function() return true end
	C_Spell.GetSpellDescription = C_Spell.GetSpellDescription or function() return "Holy damage." end
	-- (The twin's book says nothing is passive: Aura Mastery is, here.)
	local item = C_SpellBook.GetSpellBookItemInfo
	C_SpellBook.GetSpellBookItemInfo = function(...)
		local info = item(...)
		if info and info.spellID == AURA_MASTERY then
			info.isPassive = true
		end
		return info
	end
	MOCK.spellbook = { { "Holy", 135920, { SEAL, HL1, HL2, CONSEC, EXO, HOLY_SHOCK, AURA_MASTERY } } }
end

-- A learn, as the game sends it; the game's own push lands where it lands (slot), then the settle.
local function Learn(id, slot)
	MOCK.known[id] = true
	MOCK.Fire("LEARNED_SPELL_IN_SKILL_LINE", id, 1)
	if slot then
		MOCK.actions[slot] = { "spell", id }
		MOCK.Fire("ACTIONBAR_SLOT_CHANGED", slot)
	end
end
local function Settle()
	MOCK.Advance(2.6)
	MOCK.Flush()
end

function Run(ns)
	local UI = ns.UI
	ns.SetOwnTargeting(false)
	local Plate = UI.NewRankPrompt
	equal(ns.NewSpellOn(), true, "New Spell Prompt starts On")
	equal(Plate.Now(), nil, "nothing learned: no plate")

	-- N2: not new: a rank up, a passive, a recipe.
	Learn(HL2)
	Learn(AURA_MASTERY)
	Learn(RECIPE)
	Settle()
	equal(ns.NewSpellPending(), nil, "a rank up, a passive and a recipe: nothing to bind")

	-- N2: the trainer's window open, nothing; and nothing before the game's push has landed.
	local trainer = CreateFrame("Frame", "ClassTrainerFrame", UIParent)
	trainer:Show()
	local push = ns.CrossbarSlot("RT", "bottom")
	Learn(CONSEC, push)
	Learn(EXO)
	MOCK.Advance(1)
	MOCK.Flush()
	equal(ns.NewSpellPending(), nil, "1 s after: still waiting for the game's push")
	Settle()
	equal(Plate.Now(), nil, "the trainer's window open: no plate")
	trainer:Hide()
	MOCK.Fire("TRAINER_CLOSED")
	MOCK.Flush()

	-- N3: the game put Consecration on RT + Cross: the plate says so.
	local now = Plate.Now()
	check(now ~= nil, "the trainer closed: the plate")
	equal(now and Plate.Line(now), "{bottom} Move New Spell: |cffffd100Consecration ({rt} + {bottom})|r",
		"on a button: Move, and where the game put it")
	equal(now and now.later, "{right} Not now", "Not now on Circle")
	equal(now and now.icon, 135926, "the spell's own picture")
	Plate.Update()
	check(Plate.Frame() and Plate.Frame():IsShown(), "the plate is up")
	equal(MOCK.BindingOf("PAD1").target, ns.NEW_RANK_BUTTON, "bare Cross: the plate's button")
	equal(MOCK.BindingOf("PAD2").target, ns.NEW_RANK_BUTTON, "bare Circle: the plate's button")

	-- N2: a fight: gone, back after.
	MOCK.EnterCombat()
	MOCK.Flush()
	Plate.Update()
	equal(Plate.Now(), nil, "in a fight: no plate")
	check((MOCK.BindingOf("PAD1") or {}).target ~= ns.NEW_RANK_BUTTON, "in a fight: Cross is its own")
	MOCK.LeaveCombat()
	MOCK.Flush()
	Plate.Update()
	check(Plate.Now() ~= nil, "the fight over: back")

	-- N4: Cross: Quick Bind with RT + Cross picked, Consecration in hand.
	MOCK.Press("PAD1")
	MOCK.Press("PAD1", true)
	MOCK.Flush()
	check(UI.QuickBind.IsOpen(), "Cross: Quick Bind opens")
	local state = UI.QuickBind.State()
	local sel = state and state.sel
	equal(sel and (sel.layer .. "+" .. sel.spot), "RT+bottom", "its button picked: the spell moves from there")
	Plate.Update()
	equal(Plate.Now(), nil, "no plate over Quick Bind")
	UI.QuickBind.Leave(true)
	MOCK.Advance(0.6)
	MOCK.Flush()
	Plate.Update()

	-- N5: the next one: Exorcism, on no button: Bind.
	now = Plate.Now()
	equal(now and Plate.Line(now), "{bottom} Bind New Spell: |cffffd100Exorcism|r", "the next: on no button, Bind")
	MOCK.Press("PAD1")
	MOCK.Press("PAD1", true)
	MOCK.Flush()
	check(UI.QuickBind.IsOpen(), "Cross: Quick Bind opens")
	state = UI.QuickBind.State()
	equal(state and state.carry and state.carry.action and state.carry.action.id, EXO, "with Exorcism in hand")
	UI.QuickBind.Leave(true)
	MOCK.Advance(0.6)
	MOCK.Flush()
	Plate.Update()
	equal(Plate.Now(), nil, "both asked: no plate")
	check(not ns.NewRankHeld(), "Cross and Circle given back")

	-- N4: Circle: Not now for that one, the next shows.
	Learn(HOLY_SHOCK)
	Learn(CONSEC)
	MOCK.Fire("LEARNED_SPELL_IN_SKILL_LINE", HOLY_SHOCK, 1) -- (the same one twice: asked once)
	Settle()
	Plate.Update()
	equal(#(ns.NewSpellPending() or {}), 2, "two learned: two to ask about")
	equal(Plate.Now() and Plate.Now().name, "Holy Shock", "the first learned first")
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	MOCK.Flush()
	Plate.Update()
	equal(Plate.Now() and Plate.Now().name, "Consecration ({rt} + {bottom})", "Circle: the next one")
	check(not UI.QuickBind.IsOpen(), "Not now opens nothing")

	-- N5: 60 s with no answer: the rest go too.
	Learn(EXO)
	Settle()
	Plate.Update()
	MOCK.Advance(30)
	Plate.Update()
	check(Plate.Now() ~= nil, "30 s: still asking")
	MOCK.Advance(31)
	Plate.Update()
	equal(Plate.Now(), nil, "60 s with no answer: gone")
	equal(ns.NewSpellPending(), nil, "and the rest with it")

	-- N6: a rank waiting shows first, then the new spell.
	ns.SetBind("", "left", "combat", { kind = "spell", id = HL1 })
	MOCK.Flush()
	MOCK.known[HL2] = true
	ns.NewRankLook()
	Learn(HOLY_SHOCK)
	Settle()
	Plate.Update()
	equal(Plate.Now() and Plate.Now().label, "New Rank", "a rank first")
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	MOCK.Flush()
	Plate.Update()
	equal(Plate.Now() and Plate.Now().label, "Bind New Spell", "then the new spell")
	ns.NewSpellLater("test")

	-- N7: a talent group change teaches its spells again: not asked.
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
	Learn(EXO)
	Settle()
	Plate.Update()
	equal(ns.NewSpellPending(), nil, "a talent group change: its spells are not new")
	MOCK.Advance(8)

	-- N1: Off.
	ns.SetNewSpell(false)
	Learn(EXO)
	Settle()
	Plate.Update()
	equal(Plate.Now(), nil, "Off: no plate")
	equal(ns.NewSpellPending(), nil, "Off: nothing kept to ask later")
	ns.SetNewSpell(true)
	_G.ClassTrainerFrame = nil -- (made for this test only)
end
