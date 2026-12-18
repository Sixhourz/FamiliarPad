-- Quick Bind (UI/QuickBind.lua) and its Choose Action flyout (UI/Flyout.lua): binding on the
-- real screen, on the real bar, in the game's own Edit Action Bars flow.
-- Scope, promises and the in-game done test are at the top of UI/QuickBind.lua. Here:
--  1. it doesn't open in a fight; from Keybindings (Y) the window steps aside and the bar lights;
--  2. the frame takes every pad button and both sticks;
--  3. the layer shown follows the buttons held, the shoulders' too;
--  4. a button pressed is selected: what is on it is in hand and its slot shows empty;
--  5. another button takes it; one that had something hands that over (in hand, loose), and
--     Cancel puts it on the empty button first selected: the two have swapped;
--  6. with no layer held X is Unbind, B is Cancel; an empty button and a game's own button
--     can be selected, and with nothing in hand the next button is selected instead;
--  7. Y is Choose Action: the flyout, pointing at the button, never over the bar or the
--     banner, at every screen size; a choice lands, moves off the action's other button, and
--     Quick Bind stays; B in the flyout keeps the button selected;
--  8. a lone shoulder is selected when tapped (let go within Hold Time), not after a hold; a button the bar has no slot for can be;
--  9. nothing is lost: a fight with an action loose in hand puts it on the empty button;
-- 10. an action in hand from the list (Keybindings › All Actions) lands on the next button, moves
--     off its old one, and the list comes back;
-- 11. Menu leaves: bar and window as before; /fpad bind and the special action open it.
-- 18. the game's own action on a bare face button can be unbound (the author, 10 Dec: Back on Circle
--     couldn't be); the box is as tall as what it says, the row off the bar holds its mark.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.spells[20154] = { "Seal of Righteousness", 135960, "Rank 2" }
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spells[635] = { "Holy Light", 135920 }
	MOCK.spellbook = { { "General", 135000, { 20271 } }, { "Retribution", 135001, { 20154 } }, { "Holy", 135002, { 635 } } }
end

local SEAL, JUDGE, LIGHT = { kind = "spell", id = 20154 }, { kind = "spell", id = 20271 }, { kind = "spell", id = 635 }

function Run(ns)
	local UI = ns.UI
	local Quick, Bar = UI.QuickBind, UI.Bar
	ns.db.welcomed = true
	local function Tick()
		MOCK.Advance(0.1)
		MOCK.Flush()
	end
	local function Hold(lt, rt, lb, rb)
		MOCK.Triggers(lt or false, rt or false)
		MOCK.Shoulders(lb or false, rb or false)
		Tick()
	end
	-- Options ({menu}): the list, then the choice by its name (the author, 11 Dec 1:17 PM).
	local function Option(name)
		MOCK.Pad("PADFORWARD")
		check(UI.ChoiceListShown(), "{menu}: Options opens (for " .. name .. ")")
		for _ = 1, 6 do
			local at = UI.ChoiceListAt()
			if at and at[2] == name then
				break
			end
			MOCK.Pad("PADDDOWN")
		end
		equal(UI.ChoiceListAt() and UI.ChoiceListAt()[2], name, "Options has " .. name)
		MOCK.Pad("PAD1")
	end
	-- Leaving from any state: {menu} at once with nothing selected, else Options › Close.
	local function Close()
		if not Quick.IsOpen() then
			return
		end
		local state = Quick.State()
		if state.sel or state.carry then
			Option("Close")
		else
			MOCK.Pad("PADFORWARD")
		end
		check(not Quick.IsOpen(), "Quick Bind closes")
	end
	local function Slot(layer, spot)
		local action = MOCK.actions[ns.CrossbarSlot(layer, spot)]
		return action and action[2] or nil
	end
	ns.SetBind("LT", "left", "combat", SEAL)
	ns.SetBind("LT", "left", "hold", LIGHT)
	equal(Slot("LT", "left"), 20154, "set up: Seal of Righteousness on LT + X")

	-- 1. Not in a fight; from Keybindings.
	MOCK.combat = true
	check(not Quick.Enter(), "Quick Bind won't open in combat")
	MOCK.combat = false
	UI.Open("Keybindings", "All Actions")
	equal(UI.CurrentPage().tab, "All Actions", "Keybindings › All Actions")
	MOCK.Pad("PAD4")
	check(Quick.IsOpen(), "Triangle opens it")
	check(not UI.window:IsShown(), "the window steps aside")
	local overlay = Quick.Frame()
	check(overlay:IsShown() and Bar.Box():IsShown(), "the bar shows, lit")
	equal(Bar.Box():GetFrameStrata(), "DIALOG", "on top, as for the spellbook's Bind")
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		check(Bar.bars[layer]:IsShown(), "every bar shows: " .. ns.LAYER_NAME[layer])
	end
	contains(overlay.title:GetText(), "Press the button combination you want to change.", "the game's own words ask for a button")

	-- 2. The pad is Quick Bind's.
	check(overlay.gamePadButton, "it takes every pad button")
	check(overlay.gamePadStick, "and both sticks (in the game the character can still be walked: the author, 9 Dec)")
	-- The prompt line says what holding a trigger does, in plain words, and Options is Close as
	-- in every piece (group 4 review).
	local words = {}
	for _, text in ipairs(overlay.hints) do
		if text:IsShown() then
			words[#words + 1] = text:GetText() or ""
		end
	end
	words = table.concat(words, " | ")
	contains(words, "Hold: Show Its Buttons", "holding a trigger: its buttons show")
	contains(words, "Close", "Options Close")
	check(not words:find("That Set", 1, true), "no \"Hold: That Set\"")

	-- 3. The layer follows the buttons held.
	Hold(true)
	equal(Quick.State().layer, "LT", "LT held: that layer")
	equal(Bar.HeldLayer(), "LT", "and the bar shows it held")
	Hold(false, false, true)
	equal(Quick.State().layer, "LB", "LB held: its layer")
	Hold()
	equal(Quick.State().layer, "", "let go: the Button layer")

	-- 4. A button pressed is selected; what is on it is in hand.
	Hold(true)
	MOCK.Pad("PAD3")
	local sel = Quick.State().sel
	check(sel and sel.layer == "LT" and sel.spot == "left", "LT + X: selected")
	check(sel.own and sel.own.combat.id == 20154 and sel.own.hold.id == 635, "what is on it is in hand: In Combat and Hold together")
	equal(Bar.Shows("LT", "left"), nil, "its slot shows empty, as in the game")
	equal(Slot("LT", "left"), 20154, "but nothing is written until it lands")
	-- (Two actions: a row each, only the ones set, Now on what a press does now. Held list item 11.)
	check(not overlay.title:IsShown() and not overlay.hand:IsShown(), "two actions: no single name and picture")
	local rows = overlay.parts
	check(rows[1] and rows[1]:IsShown() and rows[2] and rows[2]:IsShown(), "a row each")
	check(not rows[3] or not rows[3]:IsShown(), "and no Empty row for Out of Combat")
	equal(rows[1].which:GetText(), "In Combat", "first In Combat")
	equal(rows[1].name:GetText(), "Seal of Righteousness", "named")
	equal(rows[1].icon:GetTexture(), 135960, "with its picture")
	equal(rows[2].which:GetText(), "Hold", "then Hold")
	equal(rows[2].name:GetText(), "Holy Light", "named")
	check(rows[1].now:IsShown() and not rows[2].now:IsShown(), "Now on In Combat: a press does it (no Out of Combat action)")
	MOCK.ResolveLayout()
	check(overlay.sub:GetTop() <= rows[2]:GetBottom() + 0.01, "the words under the rows")
	check(overlay.sub:GetBottom() >= overlay.banner:GetBottom(), "inside the box")
	equal(overlay.tag:GetText(), "Bind to Action Bar", "under the game's own title for an action in hand")
	equal(overlay.how:GetText(), "Press the button combination you want to use for:", "and the game's own words")
	contains(overlay.sub:GetText(), "From ", "and where it came from")
	check(not overlay.host:IsShown(), "no list opens by itself")
	local mark = UI.QuickMark.Frame()
	check(mark and mark:IsShown() and mark.target == Bar.SlotOf("LT", "left"), "that slot is marked on the bar")
	equal(mark.text:GetText(), "In Hand", "and says so")

	-- 5. Another button takes it.
	MOCK.Pad("PAD1")
	equal(Slot("LT", "bottom"), 20154, "LT + A: it lands there")
	equal(Slot("LT", "left"), nil, "and has left LT + X")
	local moved = ns.GetBind("LT", "bottom")
	check(moved and moved.hold and moved.hold.id == 635, "its Hold action moved with it")
	equal(ns.GetBind("LT", "left"), nil, "nothing stays behind")
	equal(Quick.State().sel, nil, "the hand is empty: back at the first step")
	equal(mark.text:GetText(), "Changed", "the button it went to is marked Changed")
	-- Landing on a button that had something: that comes into hand.
	ns.SetBind("LT", "left", "combat", JUDGE)
	MOCK.Pad("PAD1")
	check(Quick.State().sel and Quick.State().sel.own.combat.id == 20154, "LT + A selected again: Seal in hand")
	MOCK.Pad("PAD3")
	equal(Slot("LT", "left"), 20154, "LT + X takes Seal")
	sel = Quick.State().sel
	check(sel and sel.loose and sel.own.combat.id == 20271, "and Judgement, which was there, is in hand")
	check(sel.layer == "LT" and sel.spot == "bottom", "with the empty button it would go back to")
	equal(Slot("LT", "bottom"), nil, "that button is empty meanwhile")
	contains(overlay.title:GetText(), "Judgement", "the box says what is in hand now")
	contains(overlay.sub:GetText(), "Seal of Righteousness is on", "and what happened")
	-- Put Back, from Options.
	Hold()
	Option("Put Back")
	equal(Slot("LT", "bottom"), 20271, "Put Back puts it on the empty button: the two have swapped")
	equal(Slot("LT", "left"), 20154, "and the first stays where it landed")
	equal(Quick.State().sel, nil, "nothing selected")

	-- 6. Unbind, an empty button, the game's own.
	Hold(true)
	MOCK.Pad("PAD1")
	Hold()
	Option(UI.UNBIND)
	equal(Slot("LT", "bottom"), nil, "Options › Unbind: the action is off the bar")
	equal(ns.GetBind("LT", "bottom"), nil, "its Hold too")
	equal(Quick.State().sel, nil, "and the hand is empty")
	-- Every button places, bare Square, Circle and Triangle too, with a tap; no holds (the author, 11 Dec
	-- 1:17 PM: "I can't bind anything to the X default set").
	Hold(true)
	MOCK.Pad("PAD3")
	Hold()
	check(Quick.State().sel and Quick.State().sel.own and Quick.State().sel.own.combat.id == 20154, "LT + X: Seal in hand")
	local said = {}
	for _, text in ipairs(overlay.hints or {}) do
		if text:IsShown() then table.insert(said, text.raw or text:GetText() or "") end
	end
	said = table.concat(said, " | ")
	contains(said, "Press a Button: Put It Here", "the prompt: any button puts it there")
	contains(said, "{menu} Options", "and {menu} is Options")
	check(not said:find("Hold: Put", 1, true) and not said:find("Cancel", 1, true) and not said:find(UI.UNBIND, 1, true),
		"no hold to place, no button for Cancel or Unbind (" .. said .. ")")
	MOCK.Pad("PAD4")
	check(not Quick.State().choosing, "Y with Seal in hand: no list")
	check(ns.GetBind("", "top") and ns.GetBind("", "top").combat and ns.GetBind("", "top").combat.id == 20154, "Y places it, as any button")
	local pushed = Quick.State().sel
	check(pushed and pushed.loose and pushed.own.combat.name == "INSPECT", "the game's Inspect, which was on Y, comes into hand")
	Option(UI.UNBIND)
	equal(Quick.State().sel, nil, "Options › Unbind: Inspect is off the bar")
	MOCK.Pad("PAD4")
	check(Quick.State().sel and Quick.State().sel.own.combat.id == 20154, "bare Y: Seal in hand again")
	MOCK.Pad("PAD3")
	local onX = ns.GetBind("", "left")
	check(onX and onX.combat and onX.combat.id == 20154, "X tapped: Seal goes on X")
	Option(UI.UNBIND) -- (the game's Interact, pushed out)
	MOCK.Pad("PAD3")
	MOCK.Pad("PAD2")
	local onB = ns.GetBind("", "right")
	check(onB and onB.combat and onB.combat.id == 20154, "B tapped: Seal goes on B")
	check(ns.GameFaceOff("right"), "the game's Back is off B")
	Option(UI.UNBIND) -- (the game's Back, pushed out)
	MOCK.Pad("PAD2")
	check(Quick.State().sel and Quick.State().sel.spot == "right", "B: Seal in hand from B")
	MOCK.Pad("PAD2")
	equal(Quick.State().sel, nil, "B again, the button it came from: put back")
	check(ns.GetBind("", "right") and ns.GetBind("", "right").combat.id == 20154, "it is still on B")
	-- Options when an empty button is selected, and when nothing is.
	Hold(true)
	MOCK.Pad("PADDDOWN")
	Hold()
	MOCK.Pad("PADFORWARD")
	local optionNames = {}
	for _ = 1, 4 do
		local at = UI.ChoiceListAt()
		if not at or optionNames[1] == at[2] then break end
		table.insert(optionNames, at[2])
		MOCK.Pad("PADDDOWN")
	end
	equal(table.concat(optionNames, ", "), "Choose Action, Close", "an empty button selected: Options has Choose Action and Close")
	MOCK.Pad("PAD2")
	check(not UI.ChoiceListShown() and Quick.IsOpen(), "B in Options: shut, Quick Bind stays")
	MOCK.Pad("PAD2") -- (bare B on an empty button selected: back to nothing selected, the author 3:01 PM)
	equal(Quick.State().sel, nil, "B with an empty button selected: nothing selected")
	MOCK.Pad("PAD2") -- (bare B again: Seal in hand)
	MOCK.Pad("PADFORWARD")
	optionNames = {}
	for _ = 1, 6 do
		local at = UI.ChoiceListAt()
		if not at or optionNames[1] == at[2] then break end
		table.insert(optionNames, at[2])
		MOCK.Pad("PADDDOWN")
	end
	equal(table.concat(optionNames, ", "), UI.UNBIND .. ", Put Back, Choose Action, Close", "in hand: Unbind, Put Back, Choose Action, Close")
	MOCK.Pad("PADFORWARD")
	check(not UI.ChoiceListShown() and Quick.IsOpen(), "{menu} again: Options shuts")
	MOCK.Pad("PAD2")
	equal(Quick.State().sel, nil, "B, the button it came from: put back")
	ns.SetBind("", "left", "combat", nil)
	ns.SetBind("", "top", "combat", nil)
	ns.SetBind("", "right", "combat", nil)
	for _, spot in ipairs({ "left", "top", "right" }) do
		ns.SetGameFaceOff(spot, false)
	end
	-- Put it back where it was for what follows.
	ns.SetBind("", "left", "combat", nil)
	ns.SetBind("", "top", "combat", nil)
	ns.SetBind("LT", "left", "combat", SEAL)
	ns.SetBind("LT", "left", "hold", LIGHT)
	Tick()
	Hold(true)
	MOCK.Pad("PADDDOWN")
	sel = Quick.State().sel
	check(sel and sel.spot == "down" and sel.own == nil, "an empty button is selected the same way, with nothing in hand")
	equal(mark.text:GetText(), "Selected", "marked Selected")
	contains(overlay.title:GetText(), "Not Bound", "the banner says it has nothing")
	MOCK.Pad("PADDUP")
	check(Quick.State().sel.spot == "up", "nothing in hand: the next button is selected instead")
	equal(ns.GetBind("LT", "up"), nil, "and nothing was written")
	Hold()
	MOCK.Pad("PAD1")
	sel = Quick.State().sel
	check(sel and sel.layer == "" and sel.spot == "bottom" and sel.game and sel.own.combat.name == "JUMP",
		"A itself: the game's Jump is in hand (the author, 9 Dec: a bare face button wasn't picked up)")
	contains(overlay.sub:GetText(), "game's own", "the box says it is the game's own and stays")
	equal(Bar.Shows("", "bottom"), nil, "its slot is drawn empty while it is in hand, as a spell's (the author, 11 Dec)")
	MOCK.Pad("PAD1")
	equal(Quick.State().sel, nil, "A again, the button it came from: put back")
	local jumpBack = ns.ButtonAction("", "bottom")
	check(jumpBack and jumpBack.kind == "game" and not ns.GameFaceOff("bottom"), "the game's Jump is on A as before")

	-- 7. Choose Action: the flyout, for an empty button, from Options.
	Hold(true)
	MOCK.Pad("PADDDOWN")
	Hold()
	Option("Choose Action")
	local choosing = Quick.State().choosing
	check(choosing and choosing.layer == "LT" and choosing.spot == "down", "Y: Choose Action for the button selected")
	local fly = overlay.flyout
	check(overlay.host:IsShown() and fly.frame:IsVisible(), "the flyout shows")
	equal(fly.layer .. "/" .. fly.spot, "LT/down", "aimed at that button")
	equal(mark.text:GetText(), "Choosing", "the button is marked")
	contains(overlay.title:GetText(), "Choose Action for", "the banner says what is being chosen")
	-- (The look pass: the game's sounds in the flyout as in the window, and its tabs in the game's art.)
	wipe(MOCK.sounds)
	MOCK.Pad("PADRTRIGGER")
	equal(MOCK.sounds[1], 841, "RT: the tab sound")
	check(fly.strip.buttons[2].wash and fly.strip.buttons[2].wash:IsShown(), "its tabs a column, the one showing on the game's list highlight")
	check(fly.glow ~= nil and fly.dressed, "the flyout in the window's frame and glow, its cells in the bar's slot art")
	check(overlay.flyTab:IsShown() and not overlay.tab:IsShown(), "Choose Action open: the box and its tab hidden, its prompts on its own tab")
	local flyWords = {}
	for _, text in ipairs(overlay.flyTab.texts) do
		if text:IsShown() then table.insert(flyWords, text.spot) end
	end
	equal(flyWords[1], "bottom", "Choose first, as the game's row")
	equal(flyWords[#flyWords], "right", "Back last")
	MOCK.Pad("PADLTRIGGER")
	wipe(MOCK.sounds)
	MOCK.Pad("PAD2")
	equal(MOCK.sounds[1], 851, "B: the back sound")
	check(not Quick.State().choosing and Quick.State().sel and Quick.State().sel.spot == "down", "B in the flyout: closed, the button still selected")
	check(not overlay.host:IsShown(), "the flyout is gone")
	local hinted = {}
	for _, text in ipairs(overlay.hints) do
		if text:IsShown() then table.insert(hinted, text.raw or text:GetText() or "") end
	end
	contains(table.concat(hinted, " | "), "{right} Back", "an empty button selected: the prompt line says {right} Back")
	contains(hinted[#hinted], "Back", "Back last, as in the game's row")
	MOCK.Pad("PAD2") -- (the author, 11 Dec 3:01 PM: B backs out of an empty button selected)
	check(Quick.IsOpen() and not Quick.State().sel and not Quick.State().carry, "B: nothing selected, Quick Bind stays")
	MOCK.Pad("PAD2")
	check(Quick.State().sel and Quick.State().sel.spot == "right", "B again: B's own button selected")
	MOCK.Pad("PAD2")
	check(not Quick.State().sel, "and B once more puts it back")
	-- For a button with a layer: LT + D-pad down.
	Hold(true)
	MOCK.Pad("PADDDOWN")
	Hold()
	contains(overlay.sub:GetText(), "Choose Action to put something on it", "an empty button: the box names Y for Choose Action")
	MOCK.Pad("PAD4") -- (the author, 11 Dec 1:59 PM: bare Y on an empty button selected)
	choosing = Quick.State().choosing
	check(choosing and choosing.layer == "LT" and choosing.spot == "down", "Y: Choose Action for LT + D-pad down")
	equal(Bar.HeldLayer(), "LT", "the bar keeps showing that layer with nothing held")
	local names = {}
	for _, tab in ipairs(fly.tabList) do
		table.insert(names, tab.name)
	end
	equal(table.concat(names, ", "), "General, Retribution, Holy, Items, Macros, Special actions, Rings", "the tabs are the one list's")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		Bar.Place()
		MOCK.Flush()
		MOCK.ResolveLayout()
		Quick.PlaceFlyout() -- (a screen doesn't change size while it is open: asked here)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, root in ipairs({ overlay, overlay.host }) do
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(root))) do
				check(false, ("Quick Bind at %dx%d: %s"):format(size[1], size[2], problem.text))
			end
		end
		local host, box, banner = overlay.host, Bar.Box(), overlay.banner
		local scale = host:GetScale()
		check(scale <= 1 and scale >= 0.5, ("the flyout keeps a size that can be read at %dx%d (%.2f)"):format(size[1], size[2], scale))
		local top, bottom = host:GetTop() * scale, host:GetBottom() * scale
		check(bottom >= box:GetTop() or top <= box:GetBottom(), ("the flyout doesn't cover the bar at %dx%d"):format(size[1], size[2]))
		-- (Its prompts on a tab hung under it, board QuickBindTab step 4: the tab clear of the bar too.)
		local tab = overlay.flyTab
		check(tab:IsShown(), ("Choose Action's prompts on its tab at %dx%d"):format(size[1], size[2]))
		near(tab:GetTop(), host:GetBottom(), 0.5, ("the tab right under the flyout at %dx%d"):format(size[1], size[2]))
		near(tab:GetWidth(), host:GetWidth(), 0.5, ("as wide as it at %dx%d"):format(size[1], size[2]))
		local tabBottom = tab:GetBottom() * tab:GetEffectiveScale()
		check(tabBottom >= box:GetTop() or top <= box:GetBottom(), ("the tab doesn't cover the bar at %dx%d"):format(size[1], size[2]))
		check(not banner:IsShown(), ("the box is hidden while Choose Action is open at %dx%d (the author, 11 Dec)"):format(size[1], size[2]))
		check(host:GetLeft() * scale >= 0 and host:GetRight() * scale <= size[1], ("and is on the screen at %dx%d"):format(size[1], size[2]))
		local slot = Bar.SlotOf("LT", "down")
		local aim = (slot:GetLeft() + slot:GetRight()) / 2
		near(host:GetLeft() * scale + fly.pointerAt * scale, aim, 24, ("its pointer is over the button at %dx%d"):format(size[1], size[2]))
	end
	MOCK.uiParentSize = { 1920, 1080 }
	Bar.Place()
	MOCK.Flush()
	MOCK.ResolveLayout()
	Quick.PlaceFlyout()
	-- The tabs on LT / RT, the three actions on LB / RB.
	equal(fly.tabIndex, 1, "an empty button: the first tab")
	MOCK.Pad("PADRTRIGGER")
	equal(fly.tabList[fly.tabIndex].name, "Retribution", "RT: the next tab")
	equal(fly.list[fly.at].text, "Seal of Righteousness", "its first action picked")
	-- (The spell's rank on the tooltip's name line, right, as the game's spellbook shows it. The author,
	-- 11 Dec: "the rank on a spell tooltip ... I can't see this".)
	equal(GameTooltip.spellID, 20154, "the game's own tooltip for the spell")
	equal(GameTooltipTextRight1:IsShown() and GameTooltipTextRight1:GetText(), "Rank 2", "with its rank on the name line")
	-- The tooltip beside it never compares gear (the author, 9 Dec: with LT, the pad's Shift, used
	-- for the tabs, the worn weapon stayed beside every spell).
	local shopping = GameTooltip.shoppingTooltips[1]
	equal(GameTooltip:GetOwner(), fly.frame, "the game's tooltip is the flyout's")
	GameTooltip_ShowCompareItem(GameTooltip) -- (as the game does for an item with Shift down)
	check(not shopping:IsShown(), "the game's compare tooltip is hidden as soon as the game shows it")
	shopping.shown = true
	MOCK.Pad("PADRTRIGGER")
	check(not shopping:IsShown(), "and one left over is gone when the tab changes")
	MOCK.Pad("PADLTRIGGER")
	contains(fly.where:GetText(), "It stays there too", "the line under the grid says it is on another button, and stays there")
	equal(fly.which, "combat", "In Combat first")
	MOCK.Pad("PADRSHOULDER")
	equal(fly.which, "idle", "RB: Out of Combat")
	MOCK.Pad("PADLSHOULDER")
	equal(fly.which, "combat", "LB: back")
	MOCK.Pad("PAD1")
	-- (As the game lets a spell sit in several slots, the author, 18 Dec: on another button of the
	-- player's, it is copied, not moved, so one A, no notice.)
	equal(Slot("LT", "down"), 20154, "one A puts it on the button")
	equal(Slot("LT", "left"), 20154, "and it stays on its other button too")
	check(Quick.IsOpen() and not Quick.State().choosing and not overlay.host:IsShown(), "the flyout closes and Quick Bind stays")
	contains(overlay.title:GetText(), "Seal of Righteousness", "the banner says what went where")
	check(overlay.banner:IsShown(), "the box shows again as the flyout closes")
	contains(overlay.sub:GetText(), "Applied", "and that it was put on")
	equal(mark.text:GetText(), "Changed", "the button is marked Changed")
	-- X in the flyout takes the action off this button and stays. (A button with an action is put
	-- in hand when selected, and Y then places it: its Choose Action comes from Keybindings' list.)
	Quick.Leave()
	check(Quick.Enter({ choose = { layer = "LT", spot = "down" } }), "Choose Action for LT + D-pad down, from the list")
	MOCK.Pad("PAD3")
	equal(Slot("LT", "down"), nil, "X in the flyout: Unbind")
	check(Quick.State() and Quick.State().choosing ~= nil, "and the flyout stays")
	MOCK.Pad("PAD2")
	if not Quick.IsOpen() then
		check(Quick.Enter(), "Quick Bind again")
	end
	-- Out of Combat Buttons off: that action isn't offered.
	ns.SetIdleButtons(false)
	Hold(true)
	MOCK.Pad("PADDUP")
	Hold()
	Option("Choose Action")
	MOCK.Pad("PADRSHOULDER")
	equal(fly.which, "hold", "Out of Combat Buttons off: RB goes from In Combat to Hold")
	check(not fly.chips.idle:IsShown(), "and its chip is hidden")
	-- (The chips keep a gap, each as wide as its name and a gap each side: the author, 11 Dec, they touched.)
	MOCK.Flush()
	MOCK.ResolveLayout()
	local inCombat, hold = MOCK.Rect(fly.chips.combat), MOCK.Rect(fly.chips.hold)
	check(inCombat and hold and hold.left - (inCombat.left + inCombat.width) >= UI.SIZES.gap / 2 - 0.5,
		"In Combat and Hold keep a gap between them")
	for _, which in ipairs({ "combat", "hold" }) do
		local chip = fly.chips[which]
		check(chip:GetWidth() >= chip.label:GetStringWidth() + UI.SIZES.gap - 0.5, which .. "'s chip: its name and room each side")
	end
	-- (Each tab has a small picture of what is on it now, none when nothing is: held list item 11.)
	ns.SetBind("LT", "up", "hold", { kind = "spell", id = 635 })
	fly:ShowWhich()
	check(fly.chips.hold.icon:IsShown(), "Hold has Holy Light: its tab shows its picture")
	equal(fly.chips.hold.icon:GetTexture(), 135920, "Holy Light's")
	equal(fly.chips.combat.icon:IsShown(), fly:Current("combat") ~= nil, "In Combat's tab: a picture only with something on it")
	MOCK.Flush()
	MOCK.ResolveLayout()
	check(fly.chips.hold:GetWidth() >= fly.chips.hold.label:GetStringWidth() + UI.SIZES.gap + 22 - 0.5, "the tab has room for its picture")
	-- (the author, 12 Dec: In Combat and Hold set and no picture on either. The row is too wide with the
	-- full room round each name, so the room halves first and the pictures stay.)
	ns.SetBind("LT", "up", "combat", { kind = "spell", id = 635 })
	ns.SetBind("LT", "up", "idle", { kind = "spell", id = 19750 })
	local idleWas = ns.db.idleButtons
	ns.SetIdleButtons(true)
	fly:ShowWhich()
	for _, which in ipairs({ "combat", "idle", "hold" }) do
		check(fly.chips[which].icon:IsShown(), "all three set: " .. which .. "'s tab shows its picture")
	end
	MOCK.Flush()
	MOCK.ResolveLayout()
	check(fly.chipRow:GetWidth() <= fly.grid:GetWidth() + 0.5, "L1, the three tabs with pictures and R1 fit over the grid")
	ns.SetBind("LT", "up", "combat", nil)
	ns.SetBind("LT", "up", "idle", nil)
	ns.SetIdleButtons(idleWas)
	fly:ShowWhich()
	ns.SetBind("LT", "up", "hold", nil)
	fly:ShowWhich()
	check(not fly.chips.hold.icon:IsShown(), "nothing on Hold: no picture")
	ns.SetIdleButtons(true)
	MOCK.Pad("PAD2") -- (Back, in the flyout: closed, LT + D-pad up still selected)

	-- 8. A lone shoulder, and a button with no slot on the bar.
	Hold(false, false, true)
	local before = Quick.State().sel
	MOCK.Pad("PADLSHOULDER")
	equal(Quick.State().sel, before, "LB down: it may be held for its layer, so nothing yet")
	Hold()
	sel = Quick.State().sel
	check(sel and sel.spot == "lb" and sel.layer == "", "let go with nothing else pressed: LB itself is selected")
	Option("Put Back")
	-- (A hold past Hold Time shows LB's set; let go with nothing pressed, it chooses nothing. The
	-- author, 15 Dec 11:12 PM CT: "if I release r1/l1 and didn't bind it, upon release it binds to r1/l1".)
	Hold(false, false, true)
	MOCK.Pad("PADLSHOULDER")
	for _ = 1, 8 do Tick() end
	equal(Quick.State().layer, "LB", "LB held past Hold Time: its set shows")
	Hold()
	equal(Quick.State().sel, nil, "LB let go after a hold: nothing selected")
	equal(Quick.State().layer, "", "and the Button layer is back")
	local extras = {}
	for _, spot in ipairs(Quick.Extras()) do
		extras[spot] = true
	end
	check(extras.l3 and not extras.menu, "the stick clicks are in the row of buttons not on the bar; Menu isn't: it is the way out")
	-- (L3 has the game's own Auto Run, R3 its ping, as A has Jump: held list items 7 and 17.)
	equal(ns.ButtonAction("", "l3") and ns.ButtonAction("", "l3").name, "TOGGLEAUTORUN", "L3: the game's own Auto Run")
	equal(ns.ButtonAction("", "r3") and ns.ButtonAction("", "r3").name, "PING", "R3: the game's own ping")
	ns.SetGameFaceOff("l3", true) -- (L3 empty for the steps below)
	ns.SetBind("LT", "left", "combat", SEAL)
	Hold(true)
	MOCK.Pad("PAD3")
	Hold()
	MOCK.Pad("PADLSTICK")
	local l3 = ns.GetBind("", "l3")
	check(l3 and l3.combat and l3.combat.id == 20154, "an action in hand lands on L3, off the bar")
	equal(Slot("LT", "left"), nil, "and has left its slot")
	MOCK.Pad("PADLSTICK")
	check(mark:IsShown() and mark.target ~= nil and mark.target.spot == "l3", "L3 selected: marked in that row")
	Hold(false, true)
	MOCK.Pad("PAD4")
	equal(Slot("RT", "top"), 20154, "and it moves from L3 to a shoulder-free layer: RT + Y")
	equal((ns.GetBind("", "l3") or {}).combat, nil, "L3 is empty again")
	ns.SetGameFaceOff("l3", false) -- (the game's own Auto Run back)
	Hold()

	-- 9. Nothing is lost when a fight starts with an action loose in hand.
	ns.SetBind("LT", "left", "combat", JUDGE)
	Hold(false, true)
	MOCK.Pad("PAD4")
	Hold(true)
	MOCK.Pad("PAD3")
	check(Quick.State().sel.loose and Quick.State().sel.own.combat.id == 20271, "Seal landed on LT + X; Judgement is loose in hand")
	MOCK.Fire("PLAYER_REGEN_DISABLED")
	check(not Quick.IsOpen() and not overlay:IsShown(), "a fight closes it")
	check(not UI.window:IsShown(), "and doesn't put the window up in the fight")
	equal(Slot("RT", "top"), 20271, "what was in hand went to the empty button first selected")
	equal(Slot("LT", "left"), 20154, "and the other stays where it landed")
	equal(Bar.lifted, nil, "no slot is left showing empty")
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	Hold()

	-- 10. An action in hand from the list.
	UI.Open("Keybindings", "All Actions")
	check(Quick.Enter({ carry = { action = SEAL, text = "Seal of Righteousness" } }), "opened with an action in hand")
	contains(overlay.title:GetText(), "Seal of Righteousness", "the box names it")
	equal(overlay.tag:GetText(), "Bind to Action Bar", "under the game's own title for an action in hand")
	equal(overlay.how:GetText(), "Press the button combination you want to use for:", "and the game's own words")
	contains(overlay.sub:GetText(), "first for that set", "and how to reach the other sets")
	MOCK.Pad("PAD1")
	local jump = ns.GetBind("", "bottom")
	check(jump and jump.combat and jump.combat.id == 20154, "the next button takes it: A itself, with nothing held")
	equal(Slot("LT", "left"), 20154, "and it stays on its other button too")
	check(not Quick.IsOpen(), "Quick Bind closes")
	check(UI.window:IsShown() and UI.CurrentPage().tab == "All Actions", "and the list is back")
	check(ns.GameFaceOff("bottom"), "it replaced the game's Jump, as the spellbook's Bind replaces")
	ns.SetBind("", "bottom", "combat", nil)
	ns.SetGameFaceOff("bottom", false)
	-- Placed with buttons still down (the author's log, 11 Dec 7:58 AM: R2 + Square from the list; the
	-- Square reached FamiliarPad's button too, and the bar stayed on R2 after he let go).
	for _, order in ipairs({ "R2 first", "Square first" }) do
		check(Quick.Enter({ carry = { action = SEAL, text = "Seal of Righteousness" } }), "in hand, " .. order)
		Hold(false, true)
		equal(Bar.HeldLayer(), "RT", "R2 held: the bar shows its set")
		MOCK.padState.buttons[3] = true
		MOCK.Pad("PAD3")
		check(overlay:IsShown() and not overlay.propagate, "R2 + Square: Quick Bind keeps the press (it reaches no button)")
		local placed = ns.GetBind("RT", "left")
		check(placed and placed.combat and placed.combat.id == 20154, "it lands on R2 + Square")
		check(Quick.IsOpen() and overlay:IsShown(), "and Quick Bind stays while buttons are down")
		MOCK.Pad("PAD3")
		check(overlay:IsShown() and not overlay.propagate, "a press meanwhile is kept too")
		Tick()
		-- (The window that comes back takes the pad: the game never hears R2 go up.)
		if order == "R2 first" then
			MOCK.PadTriggers(false, false)
			Tick()
			check(Quick.IsOpen(), "R2 up, Square still down: still waiting")
			MOCK.padState.buttons[3] = false
		else
			MOCK.padState.buttons[3] = false
			Tick()
			check(Quick.IsOpen(), "Square up, R2 still down: still waiting")
			MOCK.PadTriggers(false, false)
		end
		Tick()
		check(not Quick.IsOpen(), "both up: Quick Bind closes")
		check(UI.window:IsShown() and UI.CurrentPage().tab == "All Actions", "and the list is back")
		Tick()
		equal(Bar.HeldLayer(), "", "the bar is back on Button, though the game's own R2 never came up")
		MOCK.Triggers(false, false)
		ns.SetBind("RT", "left", "combat", nil)
	end
	check(Quick.Enter({ carry = { action = SEAL, text = "Seal of Righteousness" } }), "in hand again")
	Option("Close")
	check(not Quick.IsOpen() and ns.GetBind("", "bottom") == nil, "Options › Close leaves with nothing changed")
	check(not UI.window:IsShown(), "and the window stays shut, as Close does")
	UI.Open("Keybindings", "All Actions")
	-- An action that belongs out of a fight goes on as Out of Combat; In Combat if those are off.
	local MOUNT = { kind = "special", name = "MOUNT" }
	Quick.Enter({ carry = { action = MOUNT, text = "Mount", which = "idle" } })
	MOCK.Pad("PADDUP")
	check(ns.GetBind("", "up") and ns.GetBind("", "up").idle and not ns.GetBind("", "up").combat, "Mount from the list: Out of Combat")
	ns.SetIdleButtons(false)
	Quick.Enter({ carry = { action = MOUNT, text = "Mount", which = "idle" } })
	MOCK.Pad("PADDDOWN")
	check(ns.GetBind("", "down") and ns.GetBind("", "down").combat and ns.GetBind("", "down").combat.name == "MOUNT",
		"with Out of Combat Buttons off it goes on as In Combat, so it does something")
	check(ns.GetBind("", "up") and ns.GetBind("", "up").idle, "and stays on the other button too")
	ns.SetIdleButtons(true)
	ns.SetBind("", "down", "combat", nil)
	ns.SetBind("", "up", "idle", nil)

	-- 11. Leaving.
	MOCK.Pad("PAD4")
	check(Quick.IsOpen(), "Triangle on All Actions again")
	MOCK.Pad("PADFORWARD")
	check(not Quick.IsOpen() and not overlay:IsShown(), "Menu leaves")
	check(UI.window:IsShown() and UI.CurrentPage().tab == "All Actions", "back on Keybindings, where it was opened")
	check(Bar.quick == nil and Bar.demo == nil, "the bar follows the pad again")
	check(Bar.Box():GetFrameStrata() ~= "DIALOG", "and is back in its own place among the frames")
	check(not mark:IsShown(), "the mark is gone")
	UI.window:Hide()

	SlashCmdList.FAMILIARPAD("bind")
	check(Quick.IsOpen(), "/fpad bind opens it")
	MOCK.Pad("PADFORWARD")
	check(not UI.window:IsShown(), "opened without the window, it leaves without it")
	equal(ns.SpecialMacro("QUICKBIND"), "/fpad bind", "the special action runs the same command")
	local listed = false
	for _, entry in ipairs(ns.SpecialActions()) do
		listed = listed or entry.action.name == "QUICKBIND"
	end
	check(listed, "and is in the shared list of special actions")

	-- 12. B is a button like any other (the author, 11 Dec 1:17 PM): tapped with nothing selected it is
	-- selected; tapped again, put back; with an action from the list, it takes it. No holds.
	UI.Open("Keybindings", "All Actions")
	ns.SetBind("", "right", "combat", LIGHT)
	Quick.Enter()
	Hold()
	MOCK.Pad("PAD2")
	sel = Quick.State().sel
	check(sel and sel.layer == "" and sel.spot == "right" and sel.own and sel.own.combat.id == 635,
		"B tapped: B itself is selected, what is on it in hand")
	MOCK.Pad("PAD2")
	equal(Quick.State().sel, nil, "B again, the button it came from: put back")
	check(Quick.IsOpen(), "and Quick Bind stays")
	equal(ns.GetBind("", "right").combat.id, 635, "B keeps what was on it")
	MOCK.Pad("PADFORWARD")
	check(not Quick.IsOpen(), "{menu} with nothing selected: Quick Bind closes at once")
	-- An action from the list: Options › Back to the List leaves it as it was.
	Quick.Enter({ carry = { action = SEAL, text = "Seal of Righteousness" } })
	Option("Back to the List")
	check(not Quick.IsOpen(), "Options › Back to the List")
	equal(ns.GetBind("", "right").combat.id, 635, "nothing landed on B")
	check(UI.window:IsShown() and UI.CurrentPage().tab == "All Actions", "and the list is back")
	-- B tapped takes it.
	Quick.Enter({ carry = { action = SEAL, text = "Seal of Righteousness" } })
	Hold()
	MOCK.Pad("PAD2")
	for _ = 1, 3 do Tick() end
	equal(ns.GetBind("", "right").combat.id, 20154, "B tapped: the action from the list goes on B")
	check(not Quick.IsOpen(), "and Quick Bind closes, as for any other button")
	ns.SetBind("", "right", "combat", nil)
	ns.SetGameFaceOff("right", false)
	UI.window:Hide()

	-- 13. The box: in the middle of the screen, as the game's; at the top while Choose Action
	-- is open over the bar (the author, 9 Dec: "more to the middle ... instead of the top").
	Quick.Enter()
	MOCK.Flush()
	MOCK.ResolveLayout()
	local banner, tab = overlay.banner, overlay.tab
	local middle = (banner:GetTop() + banner:GetBottom()) / 2
	-- (Board QuickBindTab: the box moves up by its tab's height, so the two end where the box did.)
	near(middle, 1080 / 2 + 110 + tab:GetHeight(), 2, "the box sits above the middle of the screen, up by its tab")
	near((banner:GetLeft() + banner:GetRight()) / 2, 1920 / 2, 2, "and in the middle across")
	equal(overlay.tag:GetText(), "Edit Action Bars", "the game's title with nothing selected")
	-- Its prompts on a tab hung under it, as the game's bind window (promptedbindingfooter.lua):
	-- the legend's top left on the box's bottom left, as wide as the box, the game's hint row art.
	check(tab:IsShown() and not overlay.flyTab:IsShown(), "the prompts on the box's tab, no line at the screen's foot")
	near(tab:GetLeft(), banner:GetLeft(), 0.5, "the tab starts at the box's left")
	near(tab:GetTop(), banner:GetBottom(), 0.5, "right under the box")
	near(tab:GetWidth(), banner:GetWidth(), 0.5, "as wide as the box")
	equal(tab.bg.atlas or tab.bg:GetAtlas(), "gamepad-footer-slot-bg", "the game's hint row ground")
	equal(tab.edge.atlas or tab.edge:GetAtlas(), "gamepad-footer-slot-frameneutral", "and its edge")
	local order = {}
	for _, text in ipairs(tab.texts) do
		if text:IsShown() then
			table.insert(order, text.spot)
		end
	end
	equal(table.concat(order, " "), "press menu holds", "the game's order: any button, Options, then the shoulders and triggers")
	local holds = 0
	for _, text in ipairs(tab.texts) do
		if text:IsShown() and (text.raw or text:GetText() or ""):find("Hold: Show Its Buttons", 1, true) then
			holds = holds + 1
			contains(text.raw or text:GetText(), "{lb}{rb}{lt}{rt}", "one Hold prompt with the shoulders and the triggers")
		end
	end
	equal(holds, 1, "one Hold prompt, not two")
	for _, text in ipairs(tab.texts) do
		if text:IsShown() then
			check(text:GetLeft() >= tab:GetLeft() + 9.5 and text:GetRight() <= tab:GetRight() - 9.5
				and text:GetBottom() >= tab:GetBottom() and text:GetTop() <= tab:GetTop(), "each prompt inside its tab, 10 in")
		end
	end
	check(tab:GetBottom() > Bar.Box():GetTop(), "the tab is clear of the bar")

	-- 14. The game's own action on a face button: it is in hand, and moves to another button,
	-- the game's button left with nothing (the author, 11 Dec: Back stayed on Circle after it moved).
	local applied = 0
	ns.Listen("BINDS_APPLIED", function() applied = applied + 1 end)
	MOCK.Pad("PAD1")
	check(Quick.State().sel.game, "A itself: the game's Jump in hand")
	contains(overlay.sub:GetText(), "moves there", "the box says it moves")
	Hold(false, true)
	applied = 0
	MOCK.Pad("PADDRIGHT")
	local landed = ns.GetBind("RT", "dright")
	check(landed and landed.combat and landed.combat.kind == "command" and landed.combat.name == "JUMP", "it lands on RT + D-pad right")
	check(ns.GameFaceOff("bottom"), "it moved: the game's Jump is off A")
	equal(ns.ButtonAction("", "bottom"), nil, "and A shows nothing now")
	equal(Quick.State().sel, nil, "the hand is empty")
	equal(applied, 1, "the buttons were re-made once for the move")
	ns.SetBind("RT", "dright", "combat", nil)
	ns.SetGameFaceOff("bottom", false)

	-- A move and a swap re-make the buttons once each (the author, 9 Dec: lag between picking up
	-- and putting down, worse on a swap: each was six re-makes).
	ns.SetBind("LT", "left", "combat", SEAL)
	ns.SetBind("LT", "left", "hold", LIGHT)
	ns.SetBind("LT", "bottom", "combat", JUDGE)
	Hold(true)
	MOCK.Pad("PAD3")
	applied = 0
	MOCK.Pad("PAD1")
	equal(applied, 1, "a swap: once")
	equal(Slot("LT", "bottom"), 20154, "and it landed")
	Hold()
	applied = 0
	Option("Put Back")
	equal(applied, 1, "Put Back putting the other back: once")
	equal(Slot("LT", "left"), 20271, "the two have swapped")

	-- 15. FamiliarPad's default on a shoulder (Target Nearest Friend on LB) moves like any action,
	-- and Unbind takes it off (the author, 9 Dec: "is there no way to unbind the default L1/R1").
	Hold(false, false, true)
	MOCK.Pad("PADLSHOULDER")
	Hold()
	sel = Quick.State().sel
	check(sel and sel.spot == "lb" and sel.default and sel.own.combat.name == "TARGETNEARESTFRIEND", "LB itself: its default is in hand")
	Hold(false, true)
	MOCK.Pad("PADDLEFT")
	landed = ns.GetBind("RT", "dleft")
	check(landed and landed.combat and landed.combat.name == "TARGETNEARESTFRIEND", "it lands on RT + D-pad left")
	equal(ns.DefaultAction("", "lb"), nil, "and LB no longer has it")
	equal(Bar.Shows("", "lb"), nil, "LB shows nothing")
	Hold(false, false, false, true)
	MOCK.Pad("PADRSHOULDER")
	Hold()
	sel = Quick.State().sel
	check(sel and sel.spot == "rb" and sel.default, "RB itself: Target Nearest Enemy in hand")
	Option(UI.UNBIND)
	equal(ns.DefaultAction("", "rb"), nil, "Options › Unbind takes the default off RB")
	equal(Quick.State().sel, nil, "the hand is empty")
	-- Put back by hand, as Reset To Default does.
	ns.SetBind("RT", "dleft", "combat", nil)
	ns.DefaultOff("", "lb", false)
	ns.DefaultOff("", "rb", false)
	check(ns.DefaultAction("", "lb") ~= nil and ns.DefaultAction("", "rb") ~= nil, "the defaults can be put back")

	-- 16. A flyout in a slot (a paladin's Auras) moves slot to slot, as the game moves it.
	local from, to = ns.CrossbarSlot("LTRT", "up"), ns.CrossbarSlot("RT", "dleft")
	MOCK.actions[from] = { "flyout", 82 }
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", from)
	Hold(true, true)
	MOCK.Pad("PADDUP")
	sel = Quick.State().sel
	check(sel and sel.raw and sel.own.slot == from, "LT + RT + D-pad up: the flyout is in hand (the author, 9 Dec: it wasn't picked up)")
	equal(overlay.tag:GetText(), "Bind to Action Bar", "under the game's title")
	Hold()
	MOCK.Pad("PADLSTICK")
	check(Quick.State().sel and Quick.State().sel.raw, "L3 has no slot of the game's: it stays in hand")
	contains(overlay.sub:GetText(), "only goes on a button of the bar", "and the box says why")
	Hold(false, true)
	MOCK.Pad("PADDLEFT")
	check(MOCK.actions[to] and MOCK.actions[to][1] == "flyout" and MOCK.actions[from] == nil, "RT + D-pad left takes it: the game's slots swapped")
	equal(Quick.State().sel, nil, "the hand is empty")
	equal(GetCursorInfo(), nil, "and nothing is left on the cursor")
	MOCK.actions[to] = nil
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", to)
	Hold()
	Close()

	-- 17. Quick Bind keeps the bar layout in use (Bar Builder: Quick Bind in the picked layout): Compact stays
	-- Compact, and the set held is the one its group shows; a set with no group of its own is lent to the group
	-- that follows what is held, while binding only.
	ns.db.bar.layout = "compact"
	Bar.Place()
	equal(Bar.Layout(), Bar.LAYOUTS.compact, "set up: the compact layout")
	Quick.Enter()
	equal(Bar.Layout(), Bar.LAYOUTS.compact, "Quick Bind open: still Compact")
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		check(Bar.bars[layer] ~= nil, "Compact has a face for every set: " .. ns.LAYER_NAME[layer])
	end
	check(Bar.bars[""]:IsShown(), "nothing held: its face shows")
	Bar.Quick("LT")
	check(Bar.bars.LT:IsShown() and not Bar.bars[""]:IsShown(), "{lt} held in Quick Bind: the group shows {lt}")
	equal(Bar.SlotOf("LT", "top"), Bar.bars.LT.slots.top, "and Quick Bind's slot for {lt} + {top} is on it")
	Bar.Quick("")
	Close()
	equal(Bar.Layout(), Bar.LAYOUTS.compact, "closed: the layout is the same")
	-- (A bar layout of the player's with no group for {lt} + {rt}: lent to its held group while binding.)
	Bar.testing = { version = 1, pieces = {
		{ kind = "group", id = 1, shows = "held", follows = { LT = true }, shown = "always", x = 0, y = 0 },
		{ kind = "group", id = 2, shows = "RT", shown = "always", x = 200, y = 0 },
	} }
	Bar.Place()
	equal(Bar.bars.LTRT, nil, "a bar layout without {lt} + {rt}: no face for it in play")
	Quick.Enter()
	check(Bar.bars.LTRT ~= nil and Bar.bars.LTRT.group.id == 1, "while binding, {lt} + {rt} is on the held group")
	check(Bar.SlotOf("LTRT", "top") ~= nil, "so Quick Bind reaches its buttons")
	check(Bar.bars.RT and Bar.bars.RT.group.id == 2, "{rt} keeps its own group")
	Close()
	equal(Bar.bars.LTRT, nil, "closed: gone again")
	Bar.testing = nil
	ns.db.bar.layout = "cross"
	Bar.Place()

	-- 18. The game's own action taken off its face button; the box and the row fit what they hold.
	local function Inside(inner, outer, what)
		check(inner:GetLeft() >= outer:GetLeft() - 0.5 and inner:GetRight() <= outer:GetRight() + 0.5
			and inner:GetBottom() >= outer:GetBottom() - 0.5 and inner:GetTop() <= outer:GetTop() + 0.5, what)
	end
	Quick.Enter()
	MOCK.Pad("PAD1")
	check(Quick.State().sel and Quick.State().sel.game, "A: the game's Jump in hand")
	contains(overlay.sub:GetText(), "moves there", "the box says the game's own moves like any action")
	MOCK.Flush()
	MOCK.ResolveLayout()
	Inside(overlay.sub, overlay.banner, "its two lines stay in the box")
	Option(UI.UNBIND)
	check(ns.GameFaceOff("bottom"), "Options › Unbind takes the game's Jump off A")
	equal(ns.ButtonAction("", "bottom"), nil, "A does nothing now")
	equal(Bar.Shows("", "bottom"), nil, "and its slot shows nothing")
	equal(Quick.State().sel, nil, "the hand is empty")
	MOCK.Pad("PADFORWARD")
	check(MOCK.BindingOf("PAD1") ~= nil, "FamiliarPad takes A, so the game's Jump doesn't run")
	ns.SetGameFaceOff("bottom", false)
	local back = ns.ButtonAction("", "bottom")
	check(back and back.kind == "game" and back.name == "JUMP", "put back: A is the game's Jump again")
	Quick.Enter()
	Hold(true)
	MOCK.Pad("PADDUP")
	Hold()
	contains(overlay.title:GetText(), "Not Bound", "an empty button: its picture in the title")
	MOCK.Flush()
	MOCK.ResolveLayout()
	Inside(overlay.sub, overlay.banner, "the line under it stays in the box")
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(overlay))) do
		check(false, "Quick Bind, an empty button: " .. problem.text)
	end
	MOCK.Pad("PADLSTICK")
	MOCK.Flush()
	MOCK.ResolveLayout()
	local markFrame = UI.QuickMark.Frame()
	check(markFrame and markFrame:IsShown() and markFrame.target and markFrame.target.spot == "l3", "L3, off the bar, is marked in its row")
	Inside(markFrame, overlay.extras, "its mark stays in the row's panel")
	Inside(markFrame.tag, overlay.extras, "and so does its tag")
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(overlay))) do
		check(false, "Quick Bind, L3 selected: " .. problem.text)
	end
	Close()

	-- 19. The game's own face actions are actions like any other, one per button (the author, 11 Dec:
	-- "the full gamepad should be rebindable"; log 12:54 PM: Holy Strike on Y moved to LT + Y,
	-- and Inspect came back on Y).
	ns.ResetProfile()
	ns.SetBind("", "top", "combat", SEAL)
	ns.Binds()[""].top.off = nil -- (a save from before: the spell only covered Inspect)
	Quick.Enter()
	Hold()
	MOCK.Pad("PAD4")
	check(Quick.State().sel and Quick.State().sel.own and Quick.State().sel.own.combat.id == 20154, "Y: the spell over Inspect in hand")
	Hold(true)
	MOCK.Pad("PAD4")
	Hold()
	equal(ns.GetBind("LT", "top") and ns.GetBind("LT", "top").combat.id, 20154, "it lands on LT + Y")
	equal(ns.ButtonAction("", "top"), nil, "Y stays empty: Inspect does not come back by itself")
	check(ns.GameFaceOff("top"), "the game's Inspect is off Y")
	ns.ResetProfile()
	local inspect = ns.ButtonAction("", "top")
	check(inspect and inspect.kind == "game" and inspect.name == "INSPECT", "Reset To Default: Inspect is back on Y")
	-- Picked up, it leaves its button, drawn empty as a spell is.
	Hold()
	MOCK.Pad("PAD3")
	check(Quick.State().sel and Quick.State().sel.game, "X: the game's Interact in hand")
	equal(Bar.Shows("", "left"), nil, "X is drawn empty while it is in hand")
	-- Landing on a face button with the game's action: that comes into hand, its button set off.
	MOCK.Pad("PAD4")
	local onY = ns.GetBind("", "top")
	local put = onY and (onY.combat or onY.idle)
	check(put and put.kind == "command" and put.name == "INTERACTTARGET", "Interact lands on Y")
	check(ns.GameFaceOff("top"), "the game's Inspect is off Y")
	local hand = Quick.State().sel
	check(hand and hand.loose and hand.own and hand.own.combat and hand.own.combat.name == "INSPECT", "and Inspect is in hand, as any action pushed out")
	Option("Put Back")
	Tick()
	local onX = ns.ButtonAction("", "left")
	check(onX and onX.kind == "command" and onX.name == "INSPECT", "Put Back: Inspect goes on X, the empty button first selected")
	equal(Quick.State().sel, nil, "the hand is empty")
	Close()
	-- From its Binds row, on its own button: the game's Inspect again, and off every other button.
	Quick.Enter({ carry = { action = { kind = "command", name = "INSPECT" }, text = "Inspect" } })
	Hold()
	MOCK.Pad("PAD4")
	for _ = 1, 3 do Tick() end
	inspect = ns.ButtonAction("", "top")
	check(inspect and inspect.kind == "game" and inspect.name == "INSPECT", "Inspect put on Y from the list: the game's own Inspect")
	check(not ns.GameFaceOff("top") and not (ns.GetBind("", "top") and ns.GetBind("", "top").combat), "Y holds no bind of FamiliarPad's")
	local stays = ns.ButtonAction("", "left")
	check(stays and stays.name == "INSPECT", "Inspect stays on X too, as any action put on from the list")
	-- A spell put on a face button from the list replaces the game's action (as the spellbook's Bind).
	Close()
	ns.ResetProfile()
	Quick.Enter({ carry = { action = SEAL, text = "Seal of Righteousness" } })
	Hold()
	MOCK.Pad("PAD4")
	for _ = 1, 3 do Tick() end
	check(ns.GameFaceOff("top"), "a spell from the list on Y: the game's Inspect is off")
	ns.SetBind("", "top", "combat", nil)
	equal(ns.ButtonAction("", "top"), nil, "and it stays off once the spell leaves")
	ns.ResetProfile()
	Close()
	-- Back on L2 + Square, picked up, put on Circle with one press: Circle has the game's own Back
	-- again (not a copy, not off), and L2 + Square is empty (the author, 11 Dec 1:16 PM: no holds).
	ns.SetBind("LT", "left", "combat", { kind = "command", name = "BACK" })
	ns.SetGameFaceOff("right", true)
	Quick.Enter()
	Hold(true)
	MOCK.Pad("PAD3")
	Hold()
	local held = Quick.State().sel
	check(held and held.own and held.own.combat and held.own.combat.name == "BACK", "L2 + Square: Back in hand")
	MOCK.Pad("PAD2")
	Tick()
	local back = ns.ButtonAction("", "right")
	check(back and back.kind == "game" and back.name == "BACK", "B pressed: the game's own Back is on Circle again")
	check(not ns.GameFaceOff("right") and not (ns.GetBind("", "right") and ns.GetBind("", "right").combat), "not off, and no copy of FamiliarPad's")
	equal(ns.CombatAction("LT", "left"), nil, "L2 + Square is empty")
	ns.ResetProfile()
	Close()

	-- 20. The mark (UI/QuickMark.lua, board QuickBindLook; the author, 11 Dec 1:38 PM: the hand drawn
	-- over Triangle read as on Triangle). The game's art in the slot's shape, gold only where you
	-- are; the action in hand rests beside its slot and covers no other button, nor the box; the
	-- tag covers no button, the action in hand, the box or the row off the bar.
	local function Screen(frame)
		local left, bottom = frame:GetLeft(), frame:GetBottom()
		if not (left and bottom) then
			return nil
		end
		local k = frame:GetEffectiveScale() or 1
		return { left = left * k, bottom = bottom * k, right = (left + frame:GetWidth()) * k, top = (bottom + frame:GetHeight()) * k }
	end
	local function Touch(a, b)
		return a.left < b.right and a.right > b.left and a.bottom < b.top and a.top > b.bottom
	end
	local function Slots(except)
		local list = {}
		for layer in pairs(ns.LAYER_NAME) do
			for _, entry in ipairs(ns.SPOTS) do
				local frame = Bar.SlotOf(layer, entry.spot)
				if frame and frame ~= except and frame:IsVisible() then
					table.insert(list, frame)
				end
			end
		end
		for _, extra in ipairs(overlay.extraList) do
			if extra.socket ~= except and extra:IsShown() then
				table.insert(list, extra.socket)
			end
		end
		return list
	end
	ns.ResetProfile()
	ns.SetBind("", "top", "combat", SEAL)
	ns.SetBind("", "up", "combat", LIGHT)
	ns.SetBind("", "l3", "combat", LIGHT)
	local Mark = UI.QuickMark
	local liftedSeen = 0
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		Bar.Place()
		Quick.Enter()
		Hold()
		for _, case in ipairs({ { "PAD4", "top", "circle" }, { "PADDUP", "up", "square" }, { "PADLSTICK", "l3", "circle" } }) do
			MOCK.Pad(case[1])
			MOCK.Flush()
			MOCK.ResolveLayout()
			local mark = Mark.Frame()
			local where = ("%s at %dx%d"):format(case[2], size[1], size[2])
			local slot = ns.IN_BAR[case[2]] and Bar.SlotOf("", case[2]) or mark.target
			check(mark:IsShown() and mark.target == slot, "the mark on " .. where)
			equal(mark.shape, case[3], "in the slot's shape, " .. where)
			check(mark.ring:IsShown() and mark.ring.atlas == Mark.ART[case[3]].ring, "the game's selected border, " .. where)
			local rx, ry = mark.ring:GetCenter()
			local sx, sy = slot:GetCenter()
			check(rx and sx and math.abs(rx - sx) < 0.5 and math.abs(ry - sy) < 0.5,
				("the border centred on the slot's picture, %s (%s,%s vs %s,%s)"):format(where, tostring(rx), tostring(ry), tostring(sx), tostring(sy)))
			equal(mark.text:GetText(), "In Hand", "the tag, " .. where)
			local r, g, b = mark.text:GetTextColor()
			check(r == UI.COLOR.title[1] and g == UI.COLOR.title[2] and b == UI.COLOR.title[3], "in the game's yellow, " .. where)
			local blocks = Slots(slot)
			table.insert(blocks, overlay.banner)
			table.insert(blocks, overlay.tab)
			check(overlay.tab:IsShown() and Screen(overlay.tab).bottom > Screen(Bar.Box()).top + 24,
				"the box's tab keeps clear of the bar, " .. where)
			check(not Touch(Screen(overlay.tab), Screen(overlay.extras)), "and of Not on the Bar, " .. where)
			local tabBox, screenTop = Screen(overlay.tab), (UIParent:GetHeight() or 768) * (UIParent:GetEffectiveScale() or 1)
			check(Screen(overlay.banner).top <= screenTop and tabBox.left >= 0, "the box and its tab on the screen, " .. where)
			local tagBlocks = { unpack(blocks) }
			if ns.IN_BAR[case[2]] then
				table.insert(tagBlocks, overlay.extras)
			end
			local own = Screen(slot)
			if mark.lifted:IsShown() then
				liftedSeen = liftedSeen + 1
				local box = Screen(mark.lifted)
				check(not Touch(box, own), "the action in hand rests beside its slot, " .. where)
				for _, block in ipairs(blocks) do
					local other = Screen(block)
					check(not (other and Touch(box, other)), "and covers no other button nor the box, " .. where)
				end
				table.insert(tagBlocks, mark.lifted)
			end
			local tag = Screen(mark.tag)
			for _, block in ipairs(tagBlocks) do
				local other = Screen(block)
				check(not (other and Touch(tag, other)), "the tag covers nothing, " .. where)
			end
			if not ns.IN_BAR[case[2]] then
				Inside(mark.tag, overlay.extras, "the tag stays in its row's panel, " .. where)
				if mark.lifted:IsShown() then
					local box, panel = Screen(mark.lifted), Screen(overlay.extras)
					check(box.bottom >= panel.top and box.left < own.right and box.right > own.left,
						"the action in hand rests just above the panel, over its button, " .. where)
				end
			end
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(overlay))) do
				check(false, ("Quick Bind, %s in hand: %s"):format(where, problem.text))
			end
			MOCK.Pad(case[1]) -- (put back)
			equal(Quick.State().sel, nil, "pressed again: put back, " .. where)
		end
		Close()
	end
	check(liftedSeen >= #MOCK.SCREENS * 3, ("the action in hand shows beside its slot on most screens (%d)"):format(liftedSeen))
	-- Not on the Bar fits small screens (the author's first Legion Go S run, 14 Dec: 1920 x 1200 on an
	-- 8-inch screen, "too large for smaller screens"): full size on a big screen, smaller where the
	-- screen has fewer units, and never more than 22% of the width, with the back buttons too. It keeps
	-- clear of the bar.
	local function Fits(size, paddles, what)
		MOCK.uiParentSize = { size[1], size[2] }
		ns.db.paddlesSeen = paddles and { p1 = true, p2 = true, p3 = true, p4 = true } or nil
		Bar.Place()
		Quick.Enter()
		MOCK.Flush()
		MOCK.ResolveLayout()
		local box = Screen(overlay.extras)
		local shown = 0
		for _, extra in ipairs(overlay.extraList) do
			if extra:IsShown() then
				shown = shown + 1
				Inside(extra, overlay.extras, "each button inside the box, " .. what)
			end
		end
		equal(shown, paddles and 9 or 5, "the buttons off the bar, " .. what)
		check(box.right - box.left <= size[1] * 0.22 + 0.5,
			("Not on the Bar at most 22%% of the width, %s (%d of %d)"):format(what, box.right - box.left, size[1]))
		check(not Touch(box, Screen(Bar.Box())), "and clear of the bar, " .. what)
		for _, key in ipairs(paddles and { "PADLSTICK", "PADPADDLE1" } or { "PADLSTICK" }) do
			MOCK.Pad(key)
			MOCK.Flush()
			MOCK.ResolveLayout()
			local mark = UI.QuickMark.Frame()
			check(mark:IsShown() and mark.target and mark.target.spot, "the mark on a button off the bar, " .. key .. ", " .. what)
			Inside(mark.tag, overlay.extras, "its tag inside the box, " .. key .. ", " .. what)
			local tag = Screen(mark.tag)
			for _, extra in ipairs(overlay.extraList) do
				if extra:IsShown() and extra.socket ~= mark.target then
					check(not Touch(tag, Screen(extra.socket)), "the tag covers no other button, " .. key .. ", " .. what)
				end
			end
			MOCK.Pad(key) -- (put back)
		end
		local fit = overlay.extras.fit
		Close()
		ns.db.paddlesSeen = nil
		return fit
	end
	local legion = { 1229, 768 } -- (1920 x 1200 at UI scale 1)
	local small = Fits(legion, false, "1920x1200 at scale 1")
	Fits(legion, true, "1920x1200 at scale 1, with back buttons")
	Fits(MOCK.SCREENS[1], true, "Steam Deck at the largest UI scale, with back buttons")
	local big = Fits({ 2865, 1200 }, false, "3440x1440 at 0.64")
	equal(big, 1, "full size on the author's 3440 x 1440 at 0.64")
	check(small < 1 and small >= UI.FIT_LEAST, ("a little smaller on 1920 x 1200 at scale 1, never under the rule's least (%.2f)"):format(small))
	MOCK.uiParentSize = { 1920, 1080 }
	Bar.Place()
	-- Changed: plain, no gold ring.
	Quick.Enter()
	Hold()
	MOCK.Pad("PAD4")
	MOCK.Pad("PADDRIGHT")
	MOCK.Flush()
	local mark = Mark.Frame()
	equal(mark.kind, "changed", "landed: the button is marked Changed")
	check(not mark.ring:IsShown(), "with no gold ring")
	local r = mark.text:GetTextColor()
	equal(r, UI.COLOR.text[1], "and a plain tag")
	-- Motion and Sound Off: the same picture, standing still.
	ns.db.motion = false
	MOCK.Pad("PADDRIGHT")
	MOCK.Flush()
	check(mark.lifted:IsShown() or mark.liftBox == nil, "Motion off: the action in hand still shows beside its slot")
	check(not mark.lifted.glide:IsPlaying(), "and doesn't glide")
	ns.db.motion = nil
	MOCK.Pad("PADDRIGHT")
	ns.ResetProfile()
	Close()
end
