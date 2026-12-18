-- Binds become presses without changing anything of the game's first: LT and RT stay Forever's
-- own, an untouched button keeps the game's binding, and only a button changed in FamiliarPad is
-- taken. Its snippet picks the layer from the triggers held and the fight, on the press; a
-- Hold acts on the release; a layer FamiliarPad has nothing for does what the game would.

local MS, OP, EAT, HEAL, SEAL = 12294, 7384, 5512, 635, 20154

-- The game's own bare-layer face buttons (mainactionbarframe.lua): each acts on the down press
-- and some on the release too (Jump: JUMP down, then up), so a click must bring both.
local gameClicks = {}
local function GameFaceButton(name)
	local button = CreateFrame("Button", name, UIParent)
	button:SetScript("OnClick", function(_, mouse, down)
		table.insert(gameClicks, name .. (down and " down" or " up"))
	end)
	return button
end

-- (Written for the Interact Prompt Off, as it was out of the box before 18 Dec: tests/test_prompt.lua
-- has it On.)
function AfterFiles(ns)
	ns.defaults.prompt.on = false
end

function BeforeLoad()
	MOCK.cvarValues.GamePadEmulateShift = "none"
	local right = { [5] = GameFaceButton("GameInteract"), [6] = GameFaceButton("GameInspect"),
		[7] = GameFaceButton("GameBack"), [8] = GameFaceButton("GameJump") }
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	GamepadMainActionBarFrame.PageUnit = { actionBars = { topBar = {
		GetActionButtonByIndex = function(_, index) return right[index] end,
	} } }
end

local function Press(key, lt, rt)
	MOCK.Triggers(lt, rt)
	MOCK.Press(key)
	MOCK.Press(key, true)
	MOCK.Triggers(false, false)
end

function Run(ns)
	-- (These are the game's own shoulders: FamiliarPad's Targeting off. On: tests/test_targeting.lua.)
	ns.SetOwnTargeting(false)
	-- (the author's one exception, 11 Dec: Start opens FamiliarPad's Main Menu, on by default. tests/test_mainmenu.lua.)
	equal(ns.BoundButtons(), 1, "first start: one button taken from the game, Start, for the Main Menu")
	equal((MOCK.BindingOf("PADFORWARD") or {}).target, "FamiliarPadButton" .. ns.SPOT.menu.index, "Start opens FamiliarPad's Main Menu")
	equal(MOCK.BindingOf("PAD1"), nil, "A keeps the game's own binding")
	equal(GetCVar("GamePadEmulateShift"), "none", "LT stays the game's: not made the pad's Shift")

	-- A spell put on LT + X from the spellbook's Bind is the game's own: still nothing taken.
	ns.SetBind("LT", "left", "combat", { kind = "spell", id = OP })
	local slot = ns.CrossbarSlot("LT", "left")
	equal(MOCK.actions[slot] and MOCK.actions[slot][2], OP, "LT + X: Overpower in the game's crossbar slot")
	equal(MOCK.BindingOf("PAD3"), nil, "X still the game's: its crossbar does it")

	-- A gets Mortal Strike in a fight and Interact out of one: now FamiliarPad takes A.
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = MS })
	ns.SetBind("", "bottom", "idle", { kind = "command", name = "TARGETNEARESTENEMY" })
	check(MOCK.BindingOf("PAD1") ~= nil, "A is taken once it has an Out of Combat action")
	equal(MOCK.BindingOf("PAD3"), nil, "X still isn't")
	MOCK.fired = {}
	Press("PAD1")
	equal(MOCK.fired[1], "macro:/targetenemy", "out of a fight A does its Out of Combat action")
	MOCK.EnterCombat()
	MOCK.fired = {}
	Press("PAD1")
	equal(MOCK.fired[1], "spell:" .. MS, "in a fight, In Combat, chosen at the press: nothing bound again")
	MOCK.LeaveCombat()

	-- The same button on another layer: the game's crossbar slot when FamiliarPad has nothing.
	ns.SetBind("RT", "bottom", "combat", { kind = "spell", id = EAT })
	MOCK.fired = {}
	Press("PAD1", false, true)
	local rtSlot = ns.CrossbarSlot("RT", "bottom")
	equal(MOCK.fired[1], "action:" .. rtSlot, "RT held: RT + A's crossbar slot")
	MOCK.Press("PAD1", true)
	equal(#MOCK.fired, 1, "nothing fires on the way up")

	-- Hold: B gets a spell and a Hold. A tap fires on the release, a long hold the Hold.
	ns.SetBind("", "right", "combat", { kind = "spell", id = SEAL })
	ns.SetBind("", "right", "hold", { kind = "spell", id = HEAL })
	MOCK.fired = {}
	MOCK.Triggers(false, false)
	MOCK.Press("PAD2")
	equal(#MOCK.fired, 0, "a layer with a Hold waits: nothing on the press")
	MOCK.Press("PAD2", true)
	equal(MOCK.fired[1], "spell:" .. SEAL, "a quick release: the tap")
	MOCK.fired = {}
	MOCK.Press("PAD2")
	MOCK.UpdateDrivers()
	MOCK.Press("PAD2", true)
	equal(MOCK.fired[1], "spell:" .. SEAL, "one count, before the hold timer shows: still the tap")
	-- Let go early (the author, 12 Dec): once the hold timer's ring shows (Hold Timer Delay, two counts),
	-- letting go before the Hold casts nothing, not the tap.
	equal(ns.pressClock:GetAttribute("earlyticks"), 2, "the clock knows when the ring shows")
	MOCK.fired = {}
	MOCK.Press("PAD2")
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	MOCK.Press("PAD2", true)
	equal(#MOCK.fired, 0, "two counts, the ring up, let go early: nothing casts")
	-- (Hold Timer Off: no ring ever shows, so a short press stays the tap.)
	ns.db.holdTimer = "off"
	ns.SyncHoldClock()
	equal(ns.pressClock:GetAttribute("earlyticks"), nil, "Hold Timer Off: no early window")
	MOCK.Press("PAD2")
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	MOCK.Press("PAD2", true)
	equal(MOCK.fired[1], "spell:" .. SEAL, "Hold Timer Off: two counts is still a tap")
	ns.db.holdTimer = nil
	-- (Hold Timer Delay as long as the Hold: the ring shows only once full, so no early window.)
	ns.db.holdTimerDelay = 3
	ns.SyncHoldClock()
	MOCK.fired = {}
	MOCK.Press("PAD2")
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	MOCK.Press("PAD2", true)
	equal(MOCK.fired[1], "spell:" .. SEAL, "Delay as long as the Hold: two counts is a tap")
	ns.db.holdTimerDelay = nil
	ns.SyncHoldClock()
	-- (In a fight too: the release decides in secure code.)
	MOCK.EnterCombat()
	MOCK.fired = {}
	MOCK.Press("PAD2")
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	MOCK.Press("PAD2", true)
	equal(#MOCK.fired, 0, "in a fight, let go early: nothing casts")
	MOCK.LeaveCombat()
	MOCK.fired = {}
	MOCK.Press("PAD2")
	for _ = 1, 3 do
		MOCK.UpdateDrivers()
	end
	MOCK.Press("PAD2", true)
	equal(MOCK.fired[1], "spell:" .. HEAL, "held three counts: the Hold")
	local ltB = ns.CrossbarSlot("LT", "right")
	MOCK.actions[ltB] = { "spell", OP }
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", ltB)
	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Press("PAD2")
	equal(MOCK.fired[1], "action:" .. ltB, "LT + B has no Hold: it acts on the press, with the game's slot")
	MOCK.Press("PAD2", true)
	MOCK.Triggers(false, false)

	-- X gets only an Out of Combat action: in a fight bare X still does the game's Interact,
	-- with both its down and its up (the game's "click" action alone would send only the up).
	ns.SetBind("", "left", "idle", { kind = "command", name = "TARGETNEARESTFRIEND" })
	check(MOCK.BindingOf("PAD3") ~= nil, "X taken once it has an Out of Combat action")
	MOCK.EnterCombat()
	wipe(gameClicks)
	MOCK.Triggers(false, false)
	MOCK.Press("PAD3")
	equal(gameClicks[1], "GameInteract down", "in a fight X presses the game's Interact down")
	equal(gameClicks[2], nil, "and holds it")
	MOCK.Press("PAD3", true)
	equal(gameClicks[2], "GameInteract up", "and lets go of it on the release")
	MOCK.LeaveCombat()
	MOCK.fired = {}
	Press("PAD3")
	equal(MOCK.fired[1], "macro:/targetfriend", "out of a fight X does its Out of Combat action")
	-- Jump as an action of FamiliarPad's own, on a Hold's tap: down and up together on the release.
	ns.SetBind("", "dleft", "combat", { kind = "command", name = "JUMP" })
	ns.SetBind("", "dleft", "hold", { kind = "spell", id = HEAL })
	wipe(gameClicks)
	MOCK.Press("PADDLEFT")
	equal(gameClicks[1], nil, "a Hold's button waits")
	MOCK.Press("PADDLEFT", true)
	equal(table.concat(gameClicks, ", "), "GameJump down, GameJump up", "the tap jumps on the release")
	ns.SetBind("", "dleft", "hold", nil)
	ns.SetBind("", "dleft", "combat", nil)
	ns.SetBind("", "left", "idle", nil)

	-- The game's Inspect (it opens the target's menu on the UP click, mainactionbarframe.lua)
	-- moved to other buttons (the author, 9 Dec: "It worked on some slots, but not others"): every
	-- kind of slot sends the down and then the up, in a fight and out of one.
	local INSPECT = { kind = "command", name = "INSPECT" }
	local function Inspects(why, down, up)
		wipe(gameClicks)
		down()
		check(gameClicks[2] == nil, why .. ": nothing lets go before the release")
		up()
		equal(table.concat(gameClicks, ", "), "GameInspect down, GameInspect up", why)
	end
	for _, fight in ipairs({ false, true }) do
		local when = fight and " (in a fight)" or " (out of a fight)"
		ns.SetBind("", "up", "combat", INSPECT)
		ns.SetBind("LT", "top", "combat", INSPECT)
		ns.SetBind("RT", "dright", "combat", INSPECT)
		ns.SetBind("LTRT", "down", "combat", INSPECT)
		if fight then
			MOCK.EnterCombat()
		end
		Inspects("a bare button" .. when, function() MOCK.Press("PADDUP") end, function() MOCK.Press("PADDUP", true) end)
		Inspects("a left trigger button" .. when, function()
			MOCK.Triggers(true, false)
			MOCK.Press("PAD4")
		end, function()
			MOCK.Press("PAD4", true)
			MOCK.Triggers(false, false)
		end)
		Inspects("a left trigger button, the trigger let go first" .. when, function()
			MOCK.Triggers(true, false)
			MOCK.Press("PAD4")
			MOCK.Triggers(false, false)
		end, function() MOCK.Press("PAD4", true) end)
		Inspects("a right trigger button" .. when, function()
			MOCK.Triggers(false, true)
			MOCK.Press("PADDRIGHT")
		end, function()
			MOCK.Press("PADDRIGHT", true)
			MOCK.Triggers(false, false)
		end)
		Inspects("a both triggers button" .. when, function()
			MOCK.Triggers(true, true)
			MOCK.Press("PADDDOWN")
		end, function()
			MOCK.Press("PADDDOWN", true)
			MOCK.Triggers(false, false)
		end)
		if fight then
			MOCK.LeaveCombat()
		end
		ns.SetBind("", "up", "combat", nil)
		ns.SetBind("LT", "top", "combat", nil)
		ns.SetBind("RT", "dright", "combat", nil)
		ns.SetBind("LTRT", "down", "combat", nil)
	end

	-- Clearing a bare face button leaves it empty: the game's own action comes back only from its
	-- Binds row or Reset To Default (the author, 11 Dec: "the full gamepad should be rebindable").
	ns.SetBind("", "right", "hold", nil)
	ns.SetBind("", "right", "combat", nil)
	check(MOCK.BindingOf("PAD2") ~= nil, "B cleared: FamiliarPad keeps it, empty, the game's Back stays off")
	ns.SetGameFaceOff("right", false)
	equal(MOCK.BindingOf("PAD2"), nil, "B given back to the game")

	-- The other talent group has its own binds. (With Character Specific Keybindings On: shared binds, the
	-- targeting on A's Out of Combat here, are every spec's otherwise, tests/test_shared.lua.)
	ns.SetOwnBinds(true)
	MOCK.talentGroup = 2
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED")
	equal(MOCK.BindingOf("PAD1"), nil, "talent group 2: A is the game's")
	MOCK.talentGroup = 1
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED")
	check(MOCK.BindingOf("PAD1") ~= nil, "back to group 1: A taken again")

	SlashCmdList.FAMILIARPAD("debug")
	MOCK.EnterCombat()
	Press("PAD1")
	MOCK.Fire("UNIT_SPELLCAST_SENT", "player", "", "", MS)
	MOCK.LeaveCombat()
	contains(ns.LogText(), "press   A · spell " .. MS, "debug: the press is logged")
	contains(ns.LogText(), "cast    sent " .. MS .. " +", "and the time to the cast")
	contains(ns.LogText(), "cast sent " .. MS .. " · on nobody · target=none", "the game's line says who the cast went to")
	-- (A rez with no target: the game's hand cursor waits for a pick, then the cast goes to someone else.)
	local spellWas = SpellIsTargeting
	SpellIsTargeting = function() return true end
	MOCK.Fire("CURRENT_SPELL_CAST_CHANGED")
	contains(ns.LogText(), "spell waits for a pick (the game's hand cursor)", "the hand cursor is logged")
	MOCK.Fire("UNIT_SPELLCAST_SENT", "player", "Ally", "", 7328)
	contains(ns.LogText(), "cast sent 7328 · on someone else", "a cast not on the target says so")
	SpellIsTargeting = spellWas
	MOCK.Fire("CURRENT_SPELL_CAST_CHANGED")
	equal(ns.BindName("LT", "bottom", "ps"), "L2 + Cross", "names follow the controller")
	equal(ns.BindName("LTRT", "p1", "deck"), "L2 + R2 + L4", "the Deck's back buttons")
	-- The game blocks its own Back (another add-on's taint, the author's log of 10 Dec): Circle does
	-- FamiliarPad's own stand-in until a reload, nothing of the game's button.
	ns.SetOwnTargeting(false)
	equal(MOCK.BindingOf("PAD2"), nil, "B is the game's own Back")
	MOCK.Fire("ADDON_ACTION_FORBIDDEN", "TradeSkillMaster", "SpellStopCasting()")
	check(MOCK.BindingOf("PAD2") ~= nil, "blocked: FamiliarPad takes B")
	local clicksWas, firedWas = #gameClicks, #MOCK.fired
	Press("PAD2")
	equal(MOCK.fired[firedWas + 1], "macro:" .. ns.OWN_BACK, "B runs FamiliarPad's own Back")
	equal(#gameClicks, clicksWas, "and never clicks the game's Back button")
	contains(ns.LogText(), "blamed on TradeSkillMaster", "the log says who the game blamed")
	MOCK.Fire("ADDON_ACTION_FORBIDDEN", "TradeSkillMaster", "ClearTarget()")
	equal(#MOCK.fired, firedWas + 1, "told once, nothing more")
	ns.backBlocked = nil
	ns.ApplyBinds("test")
	equal(MOCK.BindingOf("PAD2"), nil, "a new session: the game's Back again")
	GamepadMainActionBarFrame, GameInteract, GameInspect, GameJump, GameBack = nil, nil, nil, nil, nil
end
