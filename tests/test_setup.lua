-- The setup guide (reworked 10 Dec; spec doc "Setup guide rework"): it opens the first time
-- FamiliarPad does, on Welcome. Default is one press: FamiliarPad's targeting on L1 / R1 and FamiliarPad's
-- screens, every other button exactly as it was. Custom is three docked pages where the card with
-- focus is put on for trying: Cross keeps it, Circle goes back and puts it back, closing puts back
-- what wasn't kept, a fight closes it and puts back. It ends on the real bar, lit as Quick Bind
-- lights it, with First Steps 1 and 2 (Core/FirstSteps.lua). Custom has a fourth page, Moving. Options closes; Help › Run Setup Again opens Welcome; it fits every
-- screen size.

function BeforeLoad()
	MOCK.geometry = true
end

-- Every pad button the game has, alone and with the modifiers FamiliarPad's sets use.
local PAD_KEYS = { "PAD1", "PAD2", "PAD3", "PAD4", "PAD5", "PAD6", "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT",
	"PADLSHOULDER", "PADRSHOULDER", "PADLTRIGGER", "PADRTRIGGER", "PADLSTICK", "PADRSTICK", "PADBACK", "PADFORWARD",
	"PADSYSTEM", "PADSOCIAL", "PADPADDLE1", "PADPADDLE2", "PADPADDLE3", "PADPADDLE4" }
local SHOULDERS = { PADLSHOULDER = true, PADRSHOULDER = true }

local function Serial(value)
	if type(value) ~= "table" then
		return tostring(value)
	end
	local keys = {}
	for key in pairs(value) do table.insert(keys, tostring(key)) end
	table.sort(keys)
	local parts = {}
	for _, key in ipairs(keys) do
		local item = value[key]
		if item == nil then item = value[tonumber(key)] end
		table.insert(parts, key .. "=" .. Serial(item))
	end
	return "{" .. table.concat(parts, ",") .. "}"
end

function Run(ns)
	ns.SetOwnTargeting(false)
	local UI = ns.UI
	local Setup = UI.Setup
	local state = Setup.State()
	local function Pad(key, lt, rt)
		MOCK.Triggers(lt, rt)
		MOCK.Pad(key)
		MOCK.Triggers(false, false)
	end
	-- What every button does: FamiliarPad's binds; what each button of the four sets does (the
	-- game's crossbar slot, or FamiliarPad's bind); and the binding of every pad key, alone and with
	-- the modifiers, but L1 / R1 and the buttons of their sets. (FamiliarPad's targeting takes those
	-- as Controller Forever does, so L1 + Cross can be Target Self; with no shoulder held each
	-- still does the game's action, which the sets' line checks.)
	local function Buttons()
		local keys, sets = {}, {}
		for _, key in ipairs(PAD_KEYS) do
			local spot = UI.KeySpot(key)
			if not SHOULDERS[key] and not ns.IN_BAR[spot] then
				for _, mod in ipairs({ "", "SHIFT-", "CTRL-", "ALT-", "CTRL-SHIFT-" }) do
					keys[mod .. key] = GetBindingAction(mod .. key) or ""
				end
			end
		end
		for _, layer in ipairs(ns.LAYERS_ORDER) do
			for spot in pairs(ns.SPOT) do
				if spot ~= "lb" and spot ~= "rb" then
					sets[layer .. "+" .. spot] = Serial(ns.CombatAction(layer, spot))
				end
			end
		end
		return Serial(ns.Binds()) .. Serial(sets) .. Serial(keys)
	end

	-- First login with FamiliarPad: the guide opens by itself a few seconds in, on Welcome.
	check(not (Setup.Frame() and Setup.Frame():IsShown()), "not straight away at login")
	MOCK.Advance(UI.WELCOME_DELAY)
	local frame = Setup.Frame()
	check(frame and frame:IsShown(), "the first login opens the setup guide by itself")
	check(ns.db.welcomed, "only once")
	equal(state.page, "welcome", "on Welcome")
	Setup.Finish()
	ns.db.welcomed = false

	-- First open: the guide, not the window.
	UI.Toggle()
	check(frame:IsShown(), "the first open shows the setup guide")
	check(not (UI.window and UI.window:IsShown()), "not the settings window")
	equal(state.page, "welcome", "on Welcome")
	check(frame.cards[1]:IsShown() and frame.cards[2]:IsShown() and not frame.cards[3]:IsShown(), "two cards: Default, Custom")
	check(frame.cards[1].tag:IsShown() and not frame.cards[2].tag:IsShown(), "Default is Recommended")

	-- Closing Welcome changes nothing.
	local plates, buttons = GetCVar("nameplateShowAll"), Buttons()
	Pad("PADFORWARD")
	check(not frame:IsShown(), "Options closes it")
	equal(GetCVar("nameplateShowAll"), plates, "and changes nothing")
	equal(Buttons(), buttons, "no button changed")
	check(not ns.OwnTargeting(), "targeting as it was")
	UI.Toggle()
	check(UI.window:IsShown(), "the next open is the settings window")
	UI.Toggle()

	-- Default: one press. FamiliarPad's targeting on L1 / R1 and FamiliarPad's screens; no other button.
	ns.db.bags.look, ns.db.questMarks.show = false, false
	if ns.db.nameplates.started then
		ns.PutBackNameplates()
		ns.db.nameplates.started = false
	end
	local view = ns.GetBind("", "view")
	local viewBefore = Serial(view)
	buttons = Buttons()
	SetCVar("GamePadFaceMovementMaxAngle", "0")
	SetCVar("GamePadFaceMovementMaxAngleCombat", "105")
	check(not ns.FirstSteps.Current(), "First Steps don't run before the guide's end (promise 6)")
	Setup.Open()
	Pad("PAD1")
	equal(state.page, "bar", "Default goes straight to the bar")
	equal(GetCVar("GamePadFaceMovementMaxAngle") .. "/" .. GetCVar("GamePadFaceMovementMaxAngleCombat"), "0/105",
		"Default leaves the two Moving settings alone")
	equal(ns.FirstSteps.Current(), "sets", "the end starts First Steps on Sets")
	equal(frame.heading:GetText(), "First Steps", "the strip is titled First Steps")
	check(frame.chips:IsShown(), "with the row of six")
	equal(frame.count:GetText(), "1 of 6", "1 of 6")
	equal(frame.stepName:GetText(), "Sets", "step 1: Sets")
	equal(Buttons(), buttons, "Default changes no other button: every bind, every button of the four sets and every other pad key is as it was")
	equal(Serial(ns.GetBind("", "view")), viewBefore, "the chat keyboard isn't put on View: View keeps the game's pop-up focus (the author, 9 Dec)")
	check(ns.OwnTargeting(), "FamiliarPad's targeting on")
	check(ns.db.bags.look and ns.db.nameplates.started and ns.db.questMarks.show, "bags, nameplates and quest marks on")
	check(frame.result:IsShown(), "the result line says what Default set")
	check(frame.result.text:GetText():find("Every other button is the game's", 1, true) ~= nil, "and that every other button is the game's")
	MOCK.ResolveLayout()
	check(frame.result:GetHeight() >= frame.result.text:GetStringHeight() + 16 - 0.5, "the result line grows round its words")

	-- The end: the real bar, lit as Quick Bind lights it, showing the set held.
	equal(UI.Bar.quick, "", "the bar is lit (nothing held: the set without a trigger)")
	check(frame.dim:IsShown(), "on the real bar the world behind goes dark: the guide has the controller")
	contains(frame.holds:GetText(), "Only the buttons below work now", "and the strip says so")
	check(frame.glow == nil or frame.glow:IsShown(), "the frame glows")
	Pad("PADLTRIGGER", true, false)
	check(ns.db.setsTried, "holding a trigger counts as tried")
	MOCK.Triggers(true, false)
	Setup.Refresh()
	equal(UI.Bar.quick, "LT", "L2 held: the bar shows L2's set")
	MOCK.Triggers(false, false)
	Setup.Refresh()
	check(frame.how:IsShown(), "(the how line stays)")
	check(frame.held[1].tick:IsShown() and not frame.held[2].tick:IsShown(), "L2 held ticked, R2 not yet")
	equal(ns.FirstSteps.Current(), "sets", "one trigger: Sets not done yet")
	Pad("PADRTRIGGER", true, false)
	check(ns.FirstSteps.Saved().done.sets, "both triggers held: Sets ticks")
	-- Interact (the author, 12 Dec 4:02 PM CT, board InteractStep): shown on the strip, Next ticks it, no NPC to find.
	equal(Setup.StripStep(), "interact", "then Interact, on the strip")
	equal(frame.stepName:GetText(), "Interact", "the strip shows Interact")
	equal(frame.count:GetText(), "2 of 6", "2 of 6")
	local spot = ns.FirstSteps.InteractSpot()
	contains(frame.face:GetText(), "Near an NPC, a mailbox or loot", "what Interact does")
	check(UI.Bar.SlotOf("", spot).walkRing:IsShown(), "Interact's button lit on the bar")
	for _, other in ipairs(UI.BindWalk.FACES) do
		if other ~= spot then
			equal(UI.Bar.SlotOf("", other):GetAlpha(), UI.BindWalk.DIM, "the other face buttons dimmed: " .. other)
			check(not UI.Bar.SlotOf("", other).walkRing:IsShown(), "and not lit: " .. other)
		end
	end
	equal(UI.Bar.SlotOf("", "up"):GetAlpha(), UI.BindWalk.DIM, "the D-pad dimmed too")
	check(not UI.InteractPrompt.Previewing(), "the Interact Prompt Off: no plate shown")
	-- With the Interact Prompt On: its plate fades in, in its real place, with the gold glow.
	ns.db.prompt.on = true
	state.prompt = nil
	Setup.Refresh()
	check(UI.InteractPrompt.Previewing(), "the Interact Prompt On: its plate is shown")
	local plate = UI.InteractPrompt.Frame()
	check(plate:IsShown() and plate.guideGlow and plate.guideGlow:IsShown(), "lit with the gold glow")
	contains(frame.face:GetText(), "this fades in above your bar", "and the words point at it")
	-- The strip never covers the plate it shows, nor the bar, at any screen size (the author's screenshot,
	-- 12 Dec 4:48 PM CT, 3440x1440: the strip sat on the plate).
	local sizeBefore = MOCK.uiParentSize
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = size
		MOCK.ResolveLayout()
		Setup.Refresh()
		MOCK.ResolveLayout()
		local at = ("%dx%d"):format(size[1], size[2])
		check(frame:GetBottom() * frame:GetEffectiveScale() >= plate:GetTop() * plate:GetEffectiveScale() - 0.5, "the strip clear above the Interact Prompt at " .. at)
		check(frame:GetBottom() * frame:GetEffectiveScale() >= UI.Bar.Box():GetTop() * UI.Bar.Box():GetEffectiveScale() - 0.5, "and above the bar at " .. at)
		check(frame:GetTop() * frame:GetEffectiveScale() <= UIParent:GetTop() * UIParent:GetEffectiveScale() + 0.5, "and on the screen at " .. at)
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
			check(false, ("Interact on the strip at %s: %s"):format(at, problem.text))
		end
	end
	MOCK.uiParentSize = sizeBefore
	MOCK.ResolveLayout()
	Setup.Refresh()
	check(not ns.FirstSteps.Saved().done.interact, "nothing ticks by itself")
	Pad("PAD1")
	check(ns.FirstSteps.Saved().done.interact, "Next ticks Interact")
	check(not UI.InteractPrompt.Previewing() and not plate.guideGlow:IsShown(), "the plate goes with the step")
	ns.db.prompt.on = false
	contains(frame.stepName:GetText(), "Change Any Button, Even These", "and the strip shows Bind, led by its point")
	equal(frame.count:GetText(), "3 of 6", "3 of 6")
	contains(ns.FirstSteps.Step("bind").tip(), "spellbook", "the spellbook's way is on Home's tip line")
	check(not frame.holds:IsShown() and not frame.result:IsShown(), "Bind has no extra lines: the dark world says the guide has the pad")
	-- (The author, 12 Dec 9:27 AM CT, board BindFaceButtons: the face buttons on their own pointed out and lit.)
	check(frame.face:IsShown(), "Bind points out the face buttons on their own")
	contains(frame.face:GetText(), "In the game these four are fixed", "which the game never lets a player change")
	for _, spot in ipairs(UI.BindWalk.FACES) do
		local slot = UI.Bar.SlotOf("", spot)
		check(slot and slot.walkRing and slot.walkRing:IsShown(), "lit on the real bar: " .. spot)
		equal(slot:GetAlpha(), 1, "and not dimmed: " .. spot)
	end
	equal(UI.Bar.SlotOf("", "up"):GetAlpha(), UI.BindWalk.DIM, "the D-pad is dimmed")
	equal(UI.Bar.SlotOf("LT", "bottom"):GetAlpha(), UI.BindWalk.DIM, "and the other sets")
	MOCK.ResolveLayout()
	check(frame:GetBottom() * frame:GetEffectiveScale() >= UI.Bar.Box():GetTop() * UI.Bar.Box():GetEffectiveScale() - 0.5, "the strip is clear of the bar")
	check(frame.chips.chips[1].icon:IsShown(), "the Sets chip has its tick")
	local function HintLine()
		local hints = {}
		for _, text in ipairs(frame.hintTexts) do
			if text:IsShown() then table.insert(hints, text:GetText() or "") end
		end
		return table.concat(hints, " ")
	end
	-- Each page leads to the next, and Circle goes back one page (the author, 12 Dec 4:25 PM CT:
	-- "there's no flow to continue"): Bind, Interact, Sets, then Welcome.
	contains(HintLine(), "Pick One Up", "Bind: the four face buttons pick one up")
	Pad("PADDLEFT")
	equal(Setup.StripStep(), "interact", "D-pad left on Bind: back to Interact")
	check(frame:IsShown(), "(the guide stays open)")
	Pad("PAD2")
	equal(Setup.StripStep(), "sets", "Circle on Interact: back to Sets")
	contains(HintLine(), "Next", "Sets done: Cross says Next")
	Pad("PAD2")
	equal(state.page, "welcome", "Circle on Sets: back to Welcome")
	equal(UI.Bar.quick, nil, "the bar is the game's again")
	Pad("PADFORWARD")
	check(not frame:IsShown(), "Options closes the guide")
	check(ns.OwnTargeting() and ns.db.bags.look, "what Default set stays after closing")

	-- Running the guide again walks it from Sets, done steps too ("it took me straight to bind").
	Setup.Open()
	Pad("PAD1")
	equal(state.page, "bar", "Default again: the strip")
	equal(Setup.StripStep(), "sets", "on Sets, not on the first step not done")
	equal(ns.FirstSteps.Current(), "sets", "Sets is the step now")
	Pad("PAD1")
	equal(Setup.StripStep(), "interact", "Cross: on to Interact")
	Pad("PAD1")
	equal(Setup.StripStep(), "bind", "Cross: on to Bind")
	contains(HintLine(), "Skip", "Bind has Skip")
	-- Skip skips that one step ("Skip also skips the entire tutorial"): the end page comes.
	Pad("PADDRIGHT")
	check(frame:IsShown(), "Skip on Bind: the guide stays open")
	equal(Setup.StripStep(), "end", "on the end page")
	equal(frame.stepName:GetText(), Setup.END_HEAD, "titled " .. Setup.END_HEAD)
	contains(frame.face:GetText(), "Target, Main Menu and FamiliarPad come while you play", "it says what comes while playing")
	check(not ns.FirstSteps.Saved().done.bind and ns.FirstSteps.Saved().skipped.bind, "Bind skipped, unticked")
	contains(HintLine(), "Done", "Cross: Done")
	check(not UI.Bar.SlotOf("", "top").walkRing:IsShown() and UI.Bar.SlotOf("", "up"):GetAlpha() == 1, "the end page lights and dims nothing")
	MOCK.ResolveLayout()
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = size
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
			check(false, ("the end page at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = MOCK.SCREENS[1]
	MOCK.ResolveLayout()
	Pad("PAD2")
	equal(Setup.StripStep(), "bind", "Circle on the end page: back to Bind")
	equal(ns.FirstSteps.Current(), "bind", "Bind the step again")

	-- A face button: Quick Bind with it in hand; left with it still in hand, it goes back and the guide
	-- comes back on Bind.
	Pad("PAD1")
	check(not frame:IsShown(), "Quick Bind closes the guide")
	check(UI.QuickBind.IsOpen(), "and opens Quick Bind on the bar")
	equal(ns.FirstSteps.Current(), "bind", "Bind is the step while Quick Bind is open")
	UI.QuickBind.Leave()
	check(not UI.QuickBind.IsOpen(), "Quick Bind left with it in hand")
	check(frame:IsShown(), "the guide comes back")
	equal(Setup.StripStep(), "bind", "on Bind, nothing bound")
	equal(ns.FirstSteps.Current(), "bind", "Bind still the step")
	-- A fight (Quick Bind closed quietly): no guide; Bind unticked, Target is next.
	Pad("PAD1")
	UI.QuickBind.Leave(true)
	check(not frame:IsShown(), "closed by a fight: the guide doesn't come back")
	equal(ns.FirstSteps.Current(), "target", "closed with nothing bound: Target is next")
	check(not ns.FirstSteps.Saved().done.bind, "and Bind stays unticked")
	check(not UI.Bar.SlotOf("", "top").walkRing:IsShown(), "the lit face buttons go with the strip")
	equal(UI.Bar.SlotOf("", "up"):GetAlpha(), 1, "and the bar is no longer dimmed")

	-- Bind's walk (board BindFaceButtons): a face button on the strip opens Quick Bind with it in hand
	-- and one line at the box's foot; put it back: nothing changes and Bind ticks.
	ns.FirstSteps.Start("bind")
	Setup.OpenStrip()
	equal(Setup.StripStep(), "bind", "(on Bind again)")
	local walk = UI.BindWalk
	local before = Buttons()
	Pad("PAD4")
	check(UI.QuickBind.IsOpen() and walk.on, "{top} on Bind: Quick Bind with the walk")
	local overlay = UI.QuickBind.Frame()
	check(walk.line:IsShown(), "the walk's line at the foot of Quick Bind's box")
	check(overlay.banner:GetHeight() >= overlay.bannerBase + walk.H, "the box grows round it")
	local sizeWas = MOCK.uiParentSize
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = size
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(overlay))) do
			check(false, ("Quick Bind with the walk at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = sizeWas
	MOCK.ResolveLayout()
	contains(walk.line.count:GetText(), "2 of 3", "in hand at once: 2 of 3")
	contains(walk.line.text:GetText(), "again: it goes back", "press it again to put it back")
	check(not UI.Bar.SlotOf("", "top").walkRing:IsShown(), "the lit set goes once something is in hand")
	equal(UI.Bar.SlotOf("", "up"):GetAlpha(), 1, "and the bar is back to full")
	check(not ns.FirstSteps.Saved().done.bind, "nothing ticks on the pick-up")
	MOCK.Pad("PAD4")
	contains(walk.line.count:GetText(), "3 of 3", "put back: 3 of 3")
	check(walk.line.tick:IsShown(), "with its tick")
	check(ns.FirstSteps.Saved().done.bind, "Bind ticks")
	equal(Buttons(), before, "picked up and put back: no button changed")
	contains(walk.line.text:GetText(), "Back to Setup", "3 of 3 says how to go on")
	MOCK.Pad("PADFORWARD")
	check(not UI.QuickBind.IsOpen(), "{menu}: Back to Setup")
	check(not walk.on and not walk.line:IsShown(), "the walk ends with Quick Bind")
	check(frame:IsShown(), "the guide comes back")
	equal(Setup.StripStep(), "end", "Bind done: on the end page")
	equal(frame.count:GetText(), ("%d of 6 done"):format(ns.FirstSteps.Count()), "with the count done")
	Pad("PAD1")
	check(not frame:IsShown(), "Cross Done: the guide ends")
	equal(ns.FirstSteps.Current(), "target", "First Steps go on to Target on the plate")
	-- Home's Try It on a strip step opens on that step; Options there ends the guide, on to the plate.
	ns.FirstSteps.Try("interact")
	Setup.OpenStrip()
	equal(Setup.StripStep(), "interact", "Home's Try It on Interact: the strip opens on Interact")
	Pad("PADFORWARD")
	check(not frame:IsShown(), "Options closes it")
	equal(ns.FirstSteps.Current(), "target", "and First Steps go on to the plate")
	-- Circle in Quick Bind is Quick Bind's (the author, 12 Dec 4:49 PM CT: it "reaches through and goes
	-- back in the setup"): picked up and put back there, the guide neither moves nor shows.
	ns.FirstSteps.Try("bind")
	Setup.OpenStrip()
	Pad("PAD2")
	check(UI.QuickBind.IsOpen(), "Circle on Bind is a face button like the rest: Quick Bind")
	contains(walk.line.count:GetText(), "2 of 3", "with Circle's action in hand")
	check(not frame:IsShown(), "the guide stays hidden")
	equal(Setup.StripStep(), "bind", "and didn't go back a page")
	MOCK.Pad("PAD2")
	contains(walk.line.count:GetText(), "3 of 3", "Circle again puts it back")
	check(not frame:IsShown() and UI.QuickBind.IsOpen(), "Quick Bind still has the pad")
	equal(Setup.StripStep(), "bind", "the guide didn't go back a page")
	MOCK.Pad("PADFORWARD")
	equal(Setup.StripStep(), "end", "Back to Setup: the end page")
	Pad("PAD1")
	UI.QuickBind.Enter()
	check(not walk.line:IsShown() and not UI.Bar.SlotOf("", "top").walkRing:IsShown(), "Quick Bind from anywhere else: no walk")
	UI.QuickBind.Leave(true)

	-- Custom: three docked pages; the card with focus is put on, for trying.
	ns.SetOwnTargeting(false)
	ns.db.bags.look, ns.db.questMarks.show = false, false
	ns.PutBackNameplates()
	ns.db.nameplates.started = false
	ns.db.device = "auto"
	Setup.Open()
	Pad("PADDDOWN")
	Pad("PAD1")
	equal(state.page, "controller", "Custom: Your controller")
	check(frame.progress:IsShown(), "with Custom's progress")
	equal(frame.progress.step:GetText(), "Step 1 of 4", "Step 1 of 4")
	MOCK.ResolveLayout()
	check(math.abs(frame:GetLeft() * frame:GetEffectiveScale() - UI.SCREEN_MARGIN) < 1 and frame:GetBottom() * frame:GetEffectiveScale() >= UI.SCREEN_MARGIN - 1, "docked to the left of the game, 16 clear of the screen's edges")
	check(Setup.Side():IsShown(), "the Live tag on the game beside it")
	Pad("PADDDOWN")
	equal(ns.db.device, ns.DEVICE_TYPES[1], "highlighting Another controller puts it on")
	Pad("PADDRIGHT")
	equal(ns.db.device, ns.DEVICE_TYPES[2], "D-pad right: the next one, on now")
	Pad("PADDUP")
	equal(ns.db.device, "auto", "back on the found one")
	Pad("PAD1")
	equal(state.page, "targeting", "Cross keeps it: Targeting")
	equal(state.kept.controller, "auto", "kept")

	-- Targeting: FamiliarPad's is tried at once; L1 and R1 go through to the game.
	check(ns.OwnTargeting(), "FamiliarPad's targeting on, for trying")
	local hints = {}
	for _, text in ipairs(frame.hintTexts) do
		if text:IsShown() then table.insert(hints, text:GetText() or "") end
	end
	check(table.concat(hints, " "):find("Try", 1, true) ~= nil, "the prompt line says L1 / R1 Try")
	frame:GetScript("OnGamePadButtonDown")(frame, "PADLSHOULDER")
	check(frame.propagate, "L1 goes through to the game on Targeting")
	frame:GetScript("OnGamePadButtonDown")(frame, "PAD1")
	-- (Cross went to the guide, not the game: FamiliarPad's kept.)
	equal(state.page, "screens", "Cross keeps it: FamiliarPad's screens")
	check(not frame.propagate, "Cross is the guide's")
	check(state.kept.targeting == true and ns.OwnTargeting(), "FamiliarPad's targeting kept")

	-- Screens: All is tried; Circle goes back and puts back what was there.
	check(ns.db.bags.look and ns.db.nameplates.started, "All is on for trying")
	local view2 = Serial(ns.GetBind("", "view"))
	equal(view2, viewBefore, "All leaves View alone")
	Pad("PAD2")
	equal(state.page, "targeting", "Circle: back to Targeting")
	check(not ns.db.bags.look and not ns.db.nameplates.started, "and the screens are put back")
	check(ns.OwnTargeting(), "the kept targeting stays")
	Pad("PADDDOWN")
	check(not ns.OwnTargeting(), "highlighting The game's puts the game's targeting on")
	Pad("PAD1")
	equal(state.kept.targeting, false, "kept: the game's")
	-- Pick each: rows On / Off, each put on as it changes, Keep These ends on the bar.
	Pad("PADDDOWN")
	equal(state.at, 2, "Pick each")
	Pad("PAD1")
	equal(state.page, "pick", "Pick each: a row for each screen")
	equal(frame.progress.step:GetText(), "Step 3 of 4", "still Step 3 of 4")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PAD1")
	check(state.pick.chat, "the chat keyboard can be picked")
	equal(ns.GetBind("", "view").hold.name, "CHAT", "and is on View for trying")
	Pad("PAD1")
	check(not state.pick.chat, "and off again")
	equal(Serial(ns.GetBind("", "view")), viewBefore, "View as it was")
	Pad("PADDUP")
	Pad("PADDUP")
	Pad("PADDUP")
	Pad("PAD1")
	check(state.pick.bags and ns.db.bags.look, "bags On, on now")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PAD1")
	equal(state.page, "moving", "Keep These: Moving")
	equal(frame.progress.step:GetText(), "Step 4 of 4", "Step 4 of 4")
	-- Moving: four cards, The game's in focus; the card with focus is put on; the left stick goes
	-- through to the game; Circle puts the game's values back; Cross keeps.
	local function Angles()
		return GetCVar("GamePadFaceMovementMaxAngle") .. "/" .. GetCVar("GamePadFaceMovementMaxAngleCombat")
	end
	check(frame.cards[4]:IsShown(), "four cards")
	equal(frame.cards[1].title:GetText(), "The game's", "The game's first")
	equal(state.at, 1, "in focus")
	check(frame.cards[1].dial:IsShown() and frame.key:IsShown(), "each card has its picture, the key above them")
	equal(frame.cards[1].dial.outer.degrees, 105, "The game's picture: In Combat 105")
	equal(Angles(), "0/105", "The game's: nothing changed")
	Pad("PADDDOWN")
	equal(Angles(), "0/180", "Tank highlighted: Tank is on, for trying")
	equal(frame.cards[2].dial.outer.degrees, 180, "Tank's picture: the whole outer ring")
	check(not frame.cards[2].dial.inner:IsShown(), "and no inner arc")
	Pad("PADDDOWN")
	equal(Angles(), "115/115", "Balanced: 115 and 115")
	Pad("PADDDOWN")
	equal(Angles(), "0/0", "Follow: 0 and 0")
	frame:GetScript("OnGamePadButtonDown")(frame, "PADLSTICKDOWN")
	check(frame.propagate, "the left stick goes through to the game on Moving")
	frame:GetScript("OnGamePadButtonDown")(frame, "PADDUP")
	check(not frame.propagate, "the D-pad is the guide's")
	equal(Angles(), "115/115", "Up: Balanced on")
	Pad("PAD2")
	equal(state.page, "screens", "Circle: back")
	equal(Angles(), "0/105", "and the game's values are back")
	equal(state.at, 2, "focus on what was kept: Pick each")
	Pad("PAD1")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PADDDOWN")
	Pad("PAD1")
	equal(state.page, "moving", "Pick each again, Keep These: Moving")
	Pad("PADDDOWN")
	Pad("PAD1")
	equal(state.page, "bar", "Cross keeps Tank: the bar")
	equal(Angles(), "0/180", "Tank kept")
	check(ns.db.bags.look and not ns.db.nameplates.started, "what was picked stays")
	check(frame.result:IsShown(), "the result line says what was set")
	contains(frame.result.text:GetText(), "moving: Tank", "the result line names it")
	Pad("PADFORWARD")
	check(ns.db.bags.look and not ns.OwnTargeting(), "kept after closing")
	equal(Angles(), "0/180", "Tank stays after closing")
	SetCVar("GamePadFaceMovementMaxAngleCombat", "105")

	-- Closing in the middle puts back what was only being tried.
	ns.db.bags.look = false
	Setup.Open()
	Pad("PADDDOWN")
	Pad("PAD1")
	Pad("PAD1")
	check(ns.OwnTargeting(), "FamiliarPad's targeting on for trying")
	Pad("PADFORWARD")
	check(not frame:IsShown(), "Options closes")
	check(not ns.OwnTargeting(), "and the game's targeting is back: it was only tried")
	equal(ns.db.device, "auto", "the kept controller stays")

	-- A fight closes it and puts back what was being tried.
	Setup.Open()
	Pad("PADDDOWN")
	Pad("PAD1")
	Pad("PAD1")
	Pad("PAD1")
	check(ns.db.bags.look, "All on for trying")
	MOCK.EnterCombat()
	check(not frame:IsShown(), "a fight closes the guide")
	check(not ns.db.bags.look, "and puts back what was only being tried")
	Setup.Open()
	check(not frame:IsShown(), "it doesn't open in one")
	MOCK.LeaveCombat()
	check(ns.OwnTargeting(), "the kept targeting stays")

	-- Help › Run Setup Again: Welcome, in place of the window.
	UI.Open("Help", "Help")
	local page = UI.CurrentPage()
	for index, row in ipairs(page.rows) do
		if row.label == "Run Setup Again" then
			UI.Select(page, index)
		end
	end
	MOCK.Pad("PAD1")
	check(frame:IsShown(), "Help › Run Setup Again opens it")
	equal(state.page, "welcome", "on Welcome")
	check(not UI.window:IsShown(), "in place of the window")
	Setup.Finish()

	-- Layout: every page at every screen size, with the longest controller name.
	local pages = {
		{ "welcome" }, { "controller" }, { "controller", 2 }, { "targeting" }, { "screens" }, { "pick" },
		{ "moving" }, { "moving", 4 }, { "bar", 1, "sets" }, { "bar", 1, "interact" }, { "bar", 1, "bind" },
	}
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = size
		for _, entry in ipairs(pages) do
			Setup.Open()
			state.other = "steam"
			state.page = entry[1]
			state.at = entry[2] or 1
			if entry[3] then
				ns.FirstSteps.Start(entry[3])
				ns.FirstSteps.Saved().at = entry[3]
			end
			state.showResult = entry[1] == "bar"
			state.result = entry[1] == "bar" and "Default set: FamiliarPad's targeting on {lb} {rb}, and the bags' look, nameplates and quest marks. Every other button is the game's." or nil
			Setup.Refresh()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
				check(false, ("%dx%d %s: %s"):format(size[1], size[2], entry[1], problem.text))
			end
			if entry[1] ~= "welcome" and entry[1] ~= "bar" then
				for _, problem in ipairs(LayoutFailures(UI.CheckLayout(Setup.Side()))) do
					check(false, ("%dx%d %s beside: %s"):format(size[1], size[2], entry[1], problem.text))
				end
			end
			Setup.Finish()
		end
	end
end
