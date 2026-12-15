-- New Rank Prompt (Core/NewRank.lua, UI/NewRankPrompt.lua, UI/PromptPlate.lua; board RankSwapPrompt;
-- the author 14 Dec 8:18-8:42 AM CT). Spec doc "New Rank Prompt":
--  1. Off, nothing changes.
--  2. After a learn, a plate when an older rank of it is on a FamiliarPad bind or a game slot; never
--     while the trainer's window is open, never in a fight.
--  3. Cross moves every older place to the newest rank: binds on every layer and the game's slots.
--  4. While it shows, bare Cross and bare Circle answer the plate only (never their own spells).
--  5. Circle (Not now), or 60 s with no answer: nothing changes, not asked again for that rank.
--  6. A rank picked on purpose (Show All Spell Ranks) is left alone.
--  7. No stale plate: a place moved by hand drops out; the press finds the places again.
--  8. One plate at a time: under the rez, over Interact and Player Options.
--  Plus: the rank on the action item (gold when older), Show All Spell Ranks in Choose Action.

local HL1, HL2, HL3, HL4 = 635, 639, 647, 1026
local DEV1, DEV2, DEV3 = 465, 643, 1032 -- (rising ids: the twin names the highest known id by name)
local BOM1, BOM2 = 19740, 19834
local JUDGE = 20271

function BeforeLoad()
	MOCK.cvarValues.GamePadEmulateShift = "none"
	MOCK.class = "PALADIN"
	MOCK.spells[HL1] = { "Holy Light", 135920, "Rank 1" }
	MOCK.spells[HL2] = { "Holy Light", 135920, "Rank 2" }
	MOCK.spells[HL3] = { "Holy Light", 135920, "Rank 3" }
	MOCK.spells[HL4] = { "Holy Light", 135920, "Rank 4" }
	MOCK.spells[DEV1] = { "Devotion Aura", 135893, "Rank 1" }
	MOCK.spells[DEV2] = { "Devotion Aura", 135893, "Rank 2" }
	MOCK.spells[DEV3] = { "Devotion Aura", 135893, "Rank 3" }
	MOCK.spells[BOM1] = { "Blessing of Might", 135906, "Rank 1" }
	MOCK.spells[BOM2] = { "Blessing of Might", 135906, "Rank 2" }
	MOCK.spells[JUDGE] = { "Judgement", 135959, "" }
	for _, id in ipairs({ HL1, HL2, HL3, DEV1, DEV2, BOM1, JUDGE }) do
		MOCK.known[id] = true
	end
	-- (The twin has no C_Spell.GetSpellSubtext yet: the rank's text from the spell's third field.)
	C_Spell.GetSpellSubtext = function(id) return MOCK.spells[id] and MOCK.spells[id][3] or "" end
	C_Spell.IsSpellDataCached = function() return true end
	C_Spell.GetSpellDescription = C_Spell.GetSpellDescription or function() return "Heals a friendly target." end
	MOCK.spellbook = { { "Holy", 135920, { HL1, HL2, HL3, DEV1, DEV2, JUDGE } } }
end

local function Learn(id)
	MOCK.known[id] = true
	MOCK.Fire("LEARNED_SPELL_IN_SKILL_LINE", id)
	MOCK.Advance(1.1)
end

function Run(ns)
	local UI = ns.UI
	ns.SetOwnTargeting(false)
	equal(ns.NewRankOn(), true, "New Rank Prompt starts On")
	equal(UI.NewRankPrompt.Now(), nil, "nothing learned: no plate")

	-- 2. Rank 3 on Square and on L2 + Square; Judgement (no rank) on Cross.
	ns.SetBind("", "left", "combat", { kind = "spell", id = HL3 })
	ns.SetBind("LT", "left", "combat", { kind = "spell", id = HL3 })
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = JUDGE })
	MOCK.Flush()
	local slot = ns.CrossbarSlot("LT", "left")
	check(slot ~= nil and MOCK.actions[slot] and MOCK.actions[slot][2] == HL3, "Rank 3 is in the game's slot under L2 + Square")

	-- (At the trainer: nothing while its window is open.)
	local trainer = CreateFrame("Frame", "ClassTrainerFrame", UIParent)
	trainer:Show()
	Learn(HL4)
	equal(UI.NewRankPrompt.Now(), nil, "the trainer's window open: no plate")
	trainer:Hide()
	MOCK.Fire("TRAINER_CLOSED")
	MOCK.Flush()
	local now = UI.NewRankPrompt.Now()
	check(now ~= nil, "the trainer closed: the plate")
	equal(now and UI.NewRankPrompt.Line(now), "{bottom} New Rank: |cffffd100Holy Light (Rank 4)|r", "the words, the spell, the new rank")
	equal(now and now.later, "{right} Not now", "Not now on Circle")
	equal(now and now.icon, 135920, "the spell's own picture")
	UI.NewRankPrompt.Update()
	local plate = UI.NewRankPrompt.Frame()
	check(plate and plate:IsShown(), "the plate is up")
	check(plate.later:IsShown(), "Not now shows on the plate")

	-- 4. Bare Cross and Circle answer the plate.
	check(ns.NewRankHeld(), "Cross and Circle taken while it shows")
	equal(MOCK.BindingOf("PAD1").target, ns.NEW_RANK_BUTTON, "bare Cross: the plate's button")
	equal(MOCK.BindingOf("PAD2").target, ns.NEW_RANK_BUTTON, "bare Circle: the plate's button")

	-- 2. A fight: gone, the buttons given back; back after.
	MOCK.EnterCombat()
	MOCK.Flush()
	UI.NewRankPrompt.Update()
	equal(UI.NewRankPrompt.Now(), nil, "in a fight: no plate")
	check(not ns.NewRankHeld(), "in a fight: Cross and Circle are their own again")
	check(MOCK.BindingOf("PAD1").target ~= ns.NEW_RANK_BUTTON, "in a fight: Cross casts its own spell")
	MOCK.LeaveCombat()
	MOCK.Flush()
	UI.NewRankPrompt.Update()
	check(UI.NewRankPrompt.Now() ~= nil, "the fight over: back")
	check(ns.NewRankHeld(), "and Cross and Circle answer it again")

	-- 8. One at a time, ranked.
	check(not ns.PromptShows("newrank", { rez = true, newrank = true }), "the rez first")
	check(ns.PromptShows("newrank", { newrank = true, interact = true, options = true }), "New Rank over Interact and Player Options")
	check(not ns.PromptShows("interact", { newrank = true, interact = true }), "Interact waits")

	-- 3. Cross: every older place moves.
	MOCK.Press("PAD1")
	MOCK.Press("PAD1", true)
	MOCK.Flush()
	equal(ns.GetBind("", "left").combat.id, HL4, "Square: Rank 4")
	equal(ns.GetBind("LT", "left").combat.id, HL4, "L2 + Square: Rank 4")
	equal(ns.GetBind("", "bottom").combat.id, JUDGE, "Judgement untouched")
	equal(MOCK.actions[slot] and MOCK.actions[slot][2], HL4, "the game's slot: Rank 4")
	check(MOCK.Printed():find("Moved to the newest rank: Holy Light %(Rank 3 to 4%)") ~= nil, "one line in chat says what moved")
	UI.NewRankPrompt.Update()
	equal(UI.NewRankPrompt.Now(), nil, "answered: no plate")
	check(not ns.NewRankHeld(), "Cross and Circle given back")

	-- 5. Circle: Not now, nothing changes, not asked again for that rank.
	ns.SetBind("", "right", "idle", { kind = "spell", id = DEV2 })
	MOCK.Flush()
	Learn(DEV3)
	UI.NewRankPrompt.Update()
	now = UI.NewRankPrompt.Now()
	equal(now and now.name, "Devotion Aura (Rank 3)", "Devotion Aura's new rank")
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	MOCK.Flush()
	equal(ns.GetBind("", "right").idle.id, DEV2, "Not now: Rank 2 stays")
	equal(UI.NewRankPrompt.Now(), nil, "Not now: no plate")
	ns.NewRankLook()
	equal(UI.NewRankPrompt.Now(), nil, "Not now: that rank is not asked again")

	-- 5. 60 s with no answer: Not now.
	ns.SetBind("RT", "left", "combat", { kind = "spell", id = BOM1 })
	MOCK.Flush()
	Learn(BOM2)
	UI.NewRankPrompt.Update()
	check(UI.NewRankPrompt.Now() ~= nil, "Blessing of Might's new rank")
	local timer = UI.NewRankPrompt.Frame().timer
	UI.NewRankPrompt.Tick(0)
	check(timer and timer.left and timer.left > 0.99, "its 60 s round the edge: full at first")
	MOCK.Advance(30)
	UI.NewRankPrompt.Update()
	check(UI.NewRankPrompt.Now() ~= nil, "30 s: still asking")
	UI.NewRankPrompt.Tick(0)
	check(timer and math.abs(timer.left - 0.5) < 0.02, "30 s: half the line left")
	check(timer and math.abs(timer.lit - timer.length / 2) < 1, "lit for half the outline")
	MOCK.Advance(31)
	UI.NewRankPrompt.Update()
	equal(UI.NewRankPrompt.Now(), nil, "60 s with no answer: gone")
	equal(ns.NewRankLeft(), nil, "and no time left to draw")
	equal(ns.GetBind("RT", "left").combat.id, BOM1, "and nothing changed")

	-- 7. No stale plate: the old rank moved by hand while the plate waits.
	ns.char.newRankDeclined = {}
	ns.SetBind("", "left", "combat", { kind = "spell", id = HL3 })
	MOCK.Flush()
	ns.NewRankLook()
	MOCK.Flush()
	check(ns.NewRankPending() ~= nil, "Rank 3 back on Square: pending")
	ns.SetBind("", "left", "combat", { kind = "spell", id = HL4 })
	MOCK.Advance(0.3)
	local left = ns.NewRankPending()
	local names = {}
	for _, entry in ipairs(left or {}) do
		names[#names + 1] = entry.name
	end
	check(not table.concat(names, ","):find("Holy Light"), "moved by hand: Holy Light dropped out")

	-- 6. A rank picked on purpose is left alone.
	ns.NewRankLater("test")
	ns.char.newRankDeclined = {}
	ns.SetBind("", "left", "combat", { kind = "spell", id = HL2, rankKept = true })
	MOCK.Flush()
	equal(ns.GetBind("", "left").combat.rankKept, true, "the bind keeps that it was picked on purpose")
	ns.NewRankLook()
	MOCK.Flush()
	local kept = true
	for _, entry in ipairs(ns.NewRankPending() or {}) do
		if entry.to == HL4 then
			kept = false
		end
	end
	check(kept, "a rank picked on purpose: no plate for it")

	-- 1. Off.
	ns.SetNewRank(false)
	ns.SetBind("", "left", "combat", { kind = "spell", id = HL3 })
	MOCK.Flush()
	Learn(HL4)
	equal(UI.NewRankPrompt.Now(), nil, "Off: no plate")
	check(not ns.NewRankHeld(), "Off: Cross and Circle are their own")
	ns.SetNewRank(true)

	-- The rank on the action item: the game's subtext, gold when a newer rank is known.
	local rank, older = UI.RankOf({ kind = "spell", id = HL3 })
	equal(rank, "Rank 3", "the rank as the game writes it")
	equal(older, true, "Rank 3 with Rank 4 known: older")
	rank, older = UI.RankOf({ kind = "spell", id = HL4 })
	equal(tostring(rank) .. "/" .. tostring(older), "Rank 4/false", "the newest: not older")
	equal(UI.RankOf({ kind = "spell", id = JUDGE }), nil, "a spell without ranks: no line")
	local about = UI.ActionAbout({ action = { kind = "spell", id = HL3 } })
	check(about:find("^Rank 4 known%.") ~= nil, "About: the newest rank known first (" .. about .. ")")
	local item = UI.ActionItem(UIParent, "test.rankitem", "compact")
	UI.ActionItemShow(item, { text = "Holy Light", icon = 135920, action = { kind = "spell", id = HL3 } }, { line = "{left}" })
	check(item.rank:IsShown(), "the item shows its rank")
	equal(item.rank:GetText(), "Rank 3", "under the name")
	local r, g = item.rank:GetTextColor()
	check(math.abs(r - UI.COLOR.gold[1]) < 0.01 and math.abs(g - UI.COLOR.gold[2]) < 0.01, "an older rank in gold")
	UI.ActionItemShow(item, { text = "Judgement", icon = 135959, action = { kind = "spell", id = JUDGE } }, {})
	check(not item.rank:IsShown(), "no rank: no line")

	-- Show All Spell Ranks in Choose Action: the game's own setting, each rank its own item, newest first.
	MOCK.spellbook = { { "Holy", 135920, { HL1, HL2, HL3, HL4, JUDGE } } }
	UI.ForgetSpells()
	local function Holy()
		for _, tab in ipairs(UI.ActionTabs()) do
			if tab.name == "Holy" then
				return tab.entries
			end
		end
		return {}
	end
	local function Ids(list)
		local ids = {}
		for _, entry in ipairs(list) do
			ids[#ids + 1] = tostring(entry.action and entry.action.id)
		end
		return table.concat(ids, ",")
	end
	equal(Ids(Holy()), HL4 .. "," .. JUDGE, "Off: one item a spell, its newest rank")
	check(UI.ShowAllRanksOffered(), "a Paladin is offered it")
	UI.SetShowAllRanks(true)
	equal(GetCVar("ShowAllSpellRanks"), "1", "the game's own setting, ShowAllSpellRanks")
	local all = Holy()
	equal(Ids(all), table.concat({ HL4, HL3, HL2, HL1, JUDGE }, ","), "On: each rank, newest first")
	check(not all[1].action.rankKept, "the newest follows new ranks")
	check(all[2].action.rankKept == true, "a lower rank is picked on purpose")
	UI.SetShowAllRanks(false)
	equal(Ids(Holy()), HL4 .. "," .. JUDGE, "Off again: one item a spell")
	MOCK.class = "WARRIOR"
	check(not UI.ShowAllRanksOffered(), "Warriors are not offered it, as in the game")
	MOCK.class = "PALADIN"
	_G.ClassTrainerFrame = nil -- (made for this test only)
end
