-- Ground Spells (Core/Ground.lua, UI/Pages/Ground.lua): the spec's promises (FamiliarPad spec: Ground
-- Spells, Double Tap, Healer D-pad, step 1).
--  1. With Press Twice, no button differs from a FamiliarPad without this step.
--  2. At Your Target: the cast twice in one press, on a living enemy (anyone living for a
--     helpful spell); with nobody, the With No Target choice and nothing else.
--  3. At the Crosshair: one press, [@cursor].
--  4. A spell not on the list is never rewritten.
--  5. The rank a bind holds is the rank cast; a bind that names its spell (a ring) by name.
--  6. Changing either row in a fight takes hold when the fight ends, and the row says so.
--  7. A crossbar slot's ground spell takes its button; its other sets still do what the game's
--     slots hold.
-- Plus thrown items, the 255-letter limit, rings, Hold, the page and its layout.

local ROF1, ROF3, BLIZZARD, FLARE, HEALING_RAIN, DND, SHADOW_BOLT = 5740, 11677, 10, 1543, 73920, 43265, 686
local GRENADE, BREAD = 4390, 4540
local LONG = 999001

function BeforeLoad()
	MOCK.geometry = true
	MOCK.cvarValues.GamePadEmulateShift = "none"
	MOCK.spells[ROF1] = { "Rain of Fire", 136186 }
	MOCK.spells[ROF3] = { "Rain of Fire", 136186 }
	MOCK.spells[BLIZZARD] = { "Blizzard", 135857 }
	MOCK.spells[FLARE] = { "Flare", 135815 }
	MOCK.spells[HEALING_RAIN] = { "Healing Rain", 136037 }
	MOCK.spells[DND] = { "Death and Decay", 136144 }
	MOCK.spells[SHADOW_BOLT] = { "Shadow Bolt", 136197 }
	MOCK.spells[LONG] = { ("Very Long Ground Spell Name "):rep(3), 136186 }
	MOCK.known[ROF1], MOCK.known[ROF3] = true, true
	MOCK.cached[GRENADE] = "Iron Grenade"
	local RANKS = { [ROF1] = "Rank 1", [ROF3] = "Rank 3", [BLIZZARD] = "Rank 1", [FLARE] = "", [HEALING_RAIN] = "Rank 1", [LONG] = "" }
	C_Spell.GetSpellSubtext = function(id) return RANKS[id] or "" end
	C_Spell.IsSpellDataCached = function(id) return RANKS[id] ~= nil end
	C_Spell.RequestLoadSpellData = function(id) MOCK.requested = id end
	MOCK.RANKS = RANKS
	C_Spell.IsSpellHelpful = function(id) return id == HEALING_RAIN end
	C_Spell.IsSpellHarmful = function(id) return id ~= HEALING_RAIN end
end

local function Press(key, lt, rt)
	MOCK.Triggers(lt, rt)
	MOCK.Press(key)
	MOCK.Press(key, true)
	MOCK.Triggers(false, false)
end

-- Every attribute FamiliarPad writes on its buttons and rings out of a fight, and every key it binds,
-- as one text. (Not what the press snippet copies on each press, the last press's state: type,
-- macrotext and the like without a layer's prefix.)
local PRESS_STATE = { type = true, typerelease = true, macrotext = true, macro = true, spell = true, item = true,
	action = true, unit = true, upmacro = true, useOnKeyDown = true, pressAndHoldAction = true,
	["padline-now"] = true, ["padline-last"] = true, ["padline-pending"] = true, ["padline-tap"] = true }
local function Snapshot(ns)
	local lines = {}
	local rings = {}
	-- (A button made once stays, unbound and hidden, when it is no longer taken: only bound ones.)
	local bound = {}
	for _, list in pairs(MOCK.bindings) do
		for _, binding in ipairs(list) do
			bound[tostring(binding.target)] = true
		end
	end
	for _, ring in pairs(ns.rings) do
		if ring.button then
			rings[ring.button:GetName()] = true
		end
	end
	for name, frame in pairs(_G) do
		if type(name) == "string" and ((name:match("^FamiliarPadButton%d+$") and bound[name]) or rings[name]) and type(frame) == "table" then
			for key, value in pairs(frame.attributes or {}) do
				if not PRESS_STATE[key] then
				local shown = type(value) == "table" and (value.GetName and value:GetName() or "frame") or tostring(value)
				table.insert(lines, name .. "." .. key .. "=" .. shown)
				end
			end
		end
	end
	for key, list in pairs(MOCK.bindings) do
		for _, binding in ipairs(list) do
			table.insert(lines, "bind " .. key .. "=" .. tostring(binding.kind) .. ":" .. tostring(binding.target))
		end
	end
	table.sort(lines)
	return table.concat(lines, "\n")
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	ns.SetOwnTargeting(false)
	table.insert(ns.GROUND_SPELLS, { LONG, "Very Long Ground Spell Name" })

	-- 1. Off by default; Press Twice changes nothing.
	equal(ns.GroundMode(), "twice", "Ground Spells starts on Press Twice")
	equal(ns.GroundNoTarget(), "cursor", "With No Target starts on At the Crosshair")
	ns.SetBind("LT", "bottom", "combat", { kind = "spell", id = ROF3 })
	ns.SetBind("RT", "bottom", "combat", { kind = "spell", id = SHADOW_BOLT })
	local ltSlot, rtSlot = ns.CrossbarSlot("LT", "bottom"), ns.CrossbarSlot("RT", "bottom")
	equal(MOCK.actions[ltSlot] and MOCK.actions[ltSlot][2], ROF3, "Rain of Fire in LT + A's crossbar slot")
	equal(MOCK.BindingOf("PAD1"), nil, "Press Twice: A stays the game's, Rain of Fire in its slot or not")
	ns.SetBind("", "l3", "combat", { kind = "spell", id = ROF3 })
	local twice = Snapshot(ns)
	equal(ns.GroundMacro({ kind = "spell", id = ROF3 }), nil, "Press Twice: no press made")

	-- 2 and 5. The macro text for each choice.
	-- (The highest rank known is cast by name, as Controller Forever: no rank written.)
	local R3 = "Rain of Fire"
	equal(ns.GroundMacro({ kind = "spell", id = ROF3 }, "target", "cursor"),
		"/cast [@target,harm,nodead] " .. R3 .. "; [@cursor] " .. R3 .. "\n/cast [@target,harm,nodead] " .. R3,
		"At Your Target, no target at the crosshair")
	equal(ns.GroundMacro({ kind = "spell", id = ROF3 }, "target", "none"),
		"/cast [@target,harm,nodead] " .. R3 .. "\n/cast [@target,harm,nodead] " .. R3, "Do Not Cast: no fallback")
	equal(ns.GroundMacro({ kind = "spell", id = ROF3 }, "target", "circle"),
		"/cast [@target,harm,nodead] " .. R3 .. "; " .. R3 .. "\n/cast [@target,harm,nodead] " .. R3, "Show the Circle: the bare spell")
	equal(ns.GroundMacro({ kind = "spell", id = ROF3 }, "cursor"), "/cast [@cursor] " .. R3, "At the Crosshair")
	equal(ns.GroundMacro({ kind = "spell", id = ROF1 }, "cursor"), "/cast [@cursor] Rain of Fire(Rank 1)", "a lower rank is the rank cast")
	equal(ns.GroundMacro({ kind = "spell", id = FLARE }, "cursor"), "/cast [@cursor] Flare", "a spell with no rank by name")
	equal(ns.GroundMacro({ kind = "spell", id = ROF1, name = "Rain of Fire" }, "cursor"), "/cast [@cursor] Rain of Fire",
		"a bind that names its spell (a ring's slice) by name")
	contains(ns.GroundMacro({ kind = "spell", id = HEALING_RAIN }, "target", "none"), "[@target,exists,nodead]", "a helpful one goes on anyone living")
	equal(ns.GroundMacro({ kind = "action", slot = ltSlot, shows = { kind = "spell", id = ROF3 } }, "cursor"), "/cast [@cursor] " .. R3,
		"a crossbar slot's spell")
	-- 4. Not on the list.
	equal(ns.GroundMacro({ kind = "spell", id = SHADOW_BOLT }, "cursor"), nil, "Shadow Bolt isn't rewritten")
	equal(ns.GroundMacro({ kind = "macro", name = "Mine" }, "cursor"), nil, "a player's own macro decides for itself")
	equal(ns.GroundMacro({ kind = "command", name = "JUMP" }, "cursor"), nil, "a command isn't")
	-- Thrown items.
	equal(ns.GroundMacro({ kind = "item", id = GRENADE }, "cursor"), "/use [@cursor] Iron Grenade", "a grenade at the crosshair")
	equal(ns.GroundMacro({ kind = "item", id = GRENADE }, "target", "cursor"),
		"/use [@target,harm,nodead] Iron Grenade; [@cursor] Iron Grenade\n/use [@target,harm,nodead] Iron Grenade",
		"a grenade at the target: the line twice (Controller Forever, 6 Nov)")
	equal(ns.GroundMacro({ kind = "item", id = 4378 }, "cursor"), "/use [@cursor] item:4378", "an item not loaded yet by its id")
	equal(ns.GroundMacro({ kind = "item", id = BREAD }, "cursor"), nil, "bread isn't thrown")
	-- The 255-letter limit.
	equal(ns.GroundMacro({ kind = "spell", id = LONG }, "target", "cursor"), nil, "over 255 letters: the game's own press")
	check(ns.GroundMacro({ kind = "spell", id = LONG }, "cursor") ~= nil, "the same name once fits")

	-- 7. At Your Target: A is taken for its LT set; its RT set still does the game's slot.
	check(ns.SetGroundMode("target"), "set At Your Target")
	equal((MOCK.BindingOf("PAD1") or {}).target, "FamiliarPadButton" .. ns.SPOT.bottom.index, "A is FamiliarPad's now")
	MOCK.fired = {}
	Press("PAD1", true, false)
	equal(MOCK.fired[1], "macro:/cast [@target,harm,nodead] " .. R3 .. "; [@cursor] " .. R3 .. "\n/cast [@target,harm,nodead] " .. R3,
		"LT + A: Rain of Fire in one press")
	MOCK.fired = {}
	Press("PAD1", false, true)
	equal(MOCK.fired[1], "action:" .. rtSlot, "RT + A: the game's slot, Shadow Bolt, as before")
	MOCK.fired = {}
	Press("PADLSTICK")
	contains(MOCK.fired[1], "macro:/cast [@target,harm,nodead] " .. R3, "a FamiliarPad bind on L3 too")
	ns.SetGroundNoTarget("none")
	MOCK.fired = {}
	Press("PAD1", true, false)
	equal(MOCK.fired[1], "macro:/cast [@target,harm,nodead] " .. R3 .. "\n/cast [@target,harm,nodead] " .. R3, "Do Not Cast")
	ns.SetGroundNoTarget("cursor")

	-- 6. In a fight: saved at once, takes hold after.
	MOCK.EnterCombat()
	check(ns.SetGroundMode("cursor"), "changed in a fight")
	equal(ns.db.ground.mode, "cursor", "saved at once")
	MOCK.fired = {}
	Press("PAD1", true, false)
	contains(MOCK.fired[1], "[@target,harm,nodead]", "nothing bound again in the fight: At Your Target still")
	UI.Open("Targeting", "Ground Spells")
	MOCK.LeaveCombat()
	MOCK.fired = {}
	Press("PAD1", true, false)
	equal(MOCK.fired[1], "macro:/cast [@cursor] " .. R3, "after the fight: At the Crosshair")

	-- A Hold and an Out of Combat action with a ground spell.
	ns.SetBind("", "dleft", "combat", { kind = "spell", id = SHADOW_BOLT })
	ns.SetBind("", "dleft", "hold", { kind = "spell", id = BLIZZARD })
	local dleft = _G["FamiliarPadButton" .. ns.SPOT.dleft.index]
	equal(dleft:GetAttribute("n-hold-macrotext"), "/cast [@cursor] Blizzard", "a Hold of Blizzard: one press")
	equal(dleft:GetAttribute("n-combat-macrotext"), nil, "its press, Shadow Bolt, untouched")

	-- Rings: a slice drops it in one press too.
	local ring = ns.NewRing("Fire")
	ns.SetRingSlice(ring, 1, { kind = "spell", id = BLIZZARD })
	ns.SetRingSlice(ring, 2, { kind = "spell", id = SHADOW_BOLT })
	local button = ns.rings[ring].button
	equal(button:GetAttribute("*typerelease-s1"), "macro", "a ring's Blizzard is a macro")
	equal(button:GetAttribute("*macrotext-s1"), "/cast [@cursor] Blizzard", "cast by name, as the ring casts it")
	equal(button:GetAttribute("*typerelease-s2"), "spell", "Shadow Bolt as before")

	-- The rank's text not loaded yet: the game's own two presses (which cast the bind's rank), never
	-- the highest by name; written again out of a fight once the text arrives.
	MOCK.RANKS[ROF1] = nil
	equal(ns.GroundMacro({ kind = "spell", id = ROF1 }, "cursor"), nil, "no subtext yet: no one-press macro")
	equal(MOCK.requested, ROF1, "the game asked to load the spell's text")
	ns.SetBind("", "r3", "combat", { kind = "spell", id = ROF1 })
	local r3 = _G["FamiliarPadButton" .. ns.SPOT.r3.index]
	equal(r3:GetAttribute("n-combat-macrotext"), nil, "R3 with Rain of Fire Rank 1: not a macro yet")
	equal(r3:GetAttribute("n-combat-spell"), ROF1, "its own spell, by its rank's id")
	MOCK.RANKS[ROF1] = "Rank 1"
	MOCK.EnterCombat()
	MOCK.Fire("SPELL_TEXT_UPDATE", ROF1)
	MOCK.Advance(1)
	equal(r3:GetAttribute("n-combat-macrotext"), nil, "the text arrives in a fight: nothing written in it")
	MOCK.LeaveCombat()
	MOCK.Advance(1)
	equal(r3:GetAttribute("n-combat-macrotext"), "/cast [@cursor] Rain of Fire(Rank 1)", "after the fight: one press, Rank 1")
	MOCK.Fire("SPELL_TEXT_UPDATE", BLIZZARD)
	ns.SetBind("", "r3", "combat", nil)
	ns.SetGameFaceOff("r3", false) -- (the game's own ping back, as its Binds row does)

	-- 1 again: back to Press Twice, every attribute and binding as it was.
	ns.SetBind("", "dleft", "combat", nil)
	ns.SetBind("", "dleft", "hold", nil)
	ns.DeleteRing(ring)
	ns.SetGroundMode("twice")
	equal(Snapshot(ns), twice, "Press Twice again: every button, attribute and binding as before")
	equal(MOCK.BindingOf("PAD1"), nil, "A is the game's again")

	-- The page: its own tab after Targeting Buttons; With No Target only with At Your Target.
	UI.Open("Targeting", "Ground Spells")
	local page = UI.CurrentPage()
	equal(page.tab, "Ground Spells", "Targeting › Ground Spells")
	local tabs = {}
	for _, each in ipairs(UI.pages) do
		if each.section == "Targeting" and not each.hidden then
			table.insert(tabs, each.tab)
		end
	end
	equal(table.concat(tabs, ","), "Targeting Options,Target Tooltip,Interact,Targeting Buttons,Ground Spells,Healer {dpad}", "a tab after Targeting Buttons")
	equal(UI.RowShown(page.rows[2]), false, "Press Twice: With No Target hidden")
	check(page.box:IsShown(), "the box names a ground spell")
	equal(page.box.name:GetText(), "Rain of Fire", "Rain of Fire, on a button")
	equal(page.box.now:GetText(), "Now: two presses, the game's way.", "what a press does now")
	UI.Select(page, 1)
	MOCK.Pad("PADDRIGHT")
	equal(ns.GroundMode(), "target", "Right: At Your Target")
	equal(UI.RowShown(page.rows[2]), true, "With No Target shows")
	check(page.rows[2].frame:IsShown(), "and is laid out")
	equal(page.box.now:GetText(), "Now: one press, on the target.", "the box follows")
	equal(page.box.other:GetText(), "No target: at the crosshair.", "and says what no target does")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDRIGHT")
	equal(ns.GroundNoTarget(), "none", "With No Target: Do Not Cast")
	equal(page.box.other:GetText(), "No target: nothing.", "the box says so")
	MOCK.Pad("PAD4")
	equal(ns.GroundNoTarget(), "cursor", "Triangle: back to its default")
	MOCK.EnterCombat()
	contains(UI.RowAbout(page.rows[1]), "In Combat: changes after the fight.", "in a fight the About says so")
	MOCK.LeaveCombat()
	lacks(UI.RowAbout(page.rows[1]), "In Combat", "and not out of one")

	-- Layout at every size, with the longest spell name in the box.
	ns.SetBind("LT", "bottom", "combat", nil)
	ns.SetBind("", "l3", "combat", nil)
	MOCK.known[ROF1], MOCK.known[ROF3] = nil, nil
	UI.ShowPage(page)
	check(not page.box:IsShown(), "no ground spell known: no box")
	MOCK.known[DND] = true
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Ground Spells at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	UI.FitToScreen()
	equal(page.box.name:GetText(), "Death and Decay", "the box: the first known from the list")

	-- /fpad check names the setting and the buttons.
	ns.SetBind("RT", "dleft", "combat", { kind = "spell", id = BLIZZARD })
	local said = {}
	for _, line in ipairs(ns.CheckGame()) do
		table.insert(said, line.text)
	end
	contains(table.concat(said, "\n"), "Ground Spells: At Your Target, With No Target At the Crosshair; 1 button with one:", "the check's line")
end
