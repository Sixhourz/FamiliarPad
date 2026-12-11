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
--  8. a lone shoulder is selected when let go; a button the bar has no slot for can be;
--  9. nothing is lost: a fight with an action loose in hand puts it on the empty button;
-- 10. an action in hand from the list (Keybindings › Binds) lands on the next button, moves
--     off its old one, and the list comes back;
-- 11. Menu leaves: bar and window as before; /padline bind and the special action open it.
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
	UI.Open("Keybindings")
	equal(UI.CurrentPage().tab, "Binds", "Keybindings opens on Binds")
	equal(UI.CurrentPage().list[UI.CurrentPage().at].text, "Quick Bind", "focus on its first row, Quick Bind")
	MOCK.Pad("PAD1")
	check(Quick.IsOpen(), "A on Quick Bind opens it")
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
	contains(overlay.title:GetText(), "Seal of Righteousness", "the box names it")
	equal(overlay.tag:GetText(), "Bind to Action Bar", "under the game's own title for an action in hand")
	equal(overlay.how:GetText(), "Press the button combination you want to use for:", "and the game's own words")
	contains(overlay.sub:GetText(), "From ", "and where it came from")
	check(not overlay.host:IsShown(), "no list opens by itself")
	local mark = UI.Live.MarkFrame()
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
	-- Cancel: with no layer held, B.
	Hold()
	MOCK.Pad("PAD2")
	Tick() -- (B with an action in hand: a tap, known when it is let go)
	equal(Slot("LT", "bottom"), 20271, "Cancel puts it on the empty button: the two have swapped")
	equal(Slot("LT", "left"), 20154, "and the first stays where it landed")
	equal(Quick.State().sel, nil, "nothing selected")

	-- 6. Unbind, an empty button, the game's own.
	Hold(true)
	MOCK.Pad("PAD1")
	Hold()
	MOCK.Pad("PAD3")
	Tick() -- (X with an action in hand: a tap, known when it is let go)
	equal(Slot("LT", "bottom"), nil, "X with no layer held: Unbind, the action is off the bar")
	equal(ns.GetBind("LT", "bottom"), nil, "its Hold too")
	equal(Quick.State().sel, nil, "and the hand is empty")
	-- With an action in hand there is no Choose Action, as the game's Bind box has none: Y places it
	-- like any button, and X or B held half a second places it there (the author, 11 Dec 9:24 AM).
	local padHeld = UI.PadHeld
	Hold(true)
	MOCK.Pad("PAD3")
	Hold()
	check(Quick.State().sel and Quick.State().sel.own and Quick.State().sel.own.combat.id == 20154, "LT + X: Seal in hand")
	local said = {}
	for _, text in ipairs(overlay.hints or {}) do
		if text:IsShown() then table.insert(said, text.raw or text:GetText() or "") end
	end
	said = table.concat(said, " | ")
	check(not said:find("Choose Action", 1, true), "in hand: no Choose Action on the prompt (" .. said .. ")")
	check(said:find("Hold: Put It Here", 1, true) ~= nil, "and holding X or B puts it there (" .. said .. ")")
	MOCK.Pad("PAD4")
	check(not Quick.State().choosing, "Y with Seal in hand: no list")
	check(ns.GetBind("", "top") and ns.GetBind("", "top").combat and ns.GetBind("", "top").combat.id == 20154, "Y places it, as any button")
	if Quick.State().sel then
		MOCK.Pad("PAD2")
		Tick()
	end
	-- Held: X keeps it down half a second, the action goes on X itself.
	Hold(true)
	MOCK.Pad("PAD4") -- (LT + Y: empty here; nothing in hand, so it is selected)
	Hold()
	MOCK.Pad("PAD2")
	Tick()
	Hold()
	MOCK.Pad("PAD4") -- (bare Y: Seal is on it, it comes into hand)
	check(Quick.State().sel and Quick.State().sel.own and Quick.State().sel.own.combat.id == 20154, "Y: Seal in hand again")
	UI.PadHeld = function(key) return key == "PAD3" end
	MOCK.Pad("PAD3")
	Tick()
	check(Quick.State().sel ~= nil, "X held under half a second: nothing yet")
	for _ = 1, 5 do Tick() end
	UI.PadHeld = padHeld
	check(ns.GetBind("", "left") and ns.GetBind("", "left").combat and ns.GetBind("", "left").combat.id == 20154, "X held half a second: Seal goes on X")
	if Quick.State().sel then
		MOCK.Pad("PAD2")
		Tick()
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
	MOCK.Pad("PAD2")
	equal(Quick.State().sel, nil, "B lets go")
	MOCK.Pad("PAD1")
	sel = Quick.State().sel
	check(sel and sel.layer == "" and sel.spot == "bottom" and sel.game and sel.own.combat.name == "JUMP",
		"A itself: the game's Jump is in hand (the author, 9 Dec: a bare face button wasn't picked up)")
	contains(overlay.sub:GetText(), "game's own", "the box says it is the game's own and stays")
	equal(Bar.Shows("", "bottom"), nil, "its slot is drawn empty while it is in hand, as a spell's (the author, 11 Dec)")
	MOCK.Pad("PAD1")
	check(Quick.State().sel.spot == "bottom" and ns.GetBind("", "bottom") == nil, "A again with it selected: a command with no meaning, as in the game")

	-- 7. Choose Action: the flyout, for an empty button (with Jump in hand Y would place it).
	MOCK.Pad("PAD2")
	Tick()
	Hold(true)
	MOCK.Pad("PADDDOWN")
	Hold()
	MOCK.Pad("PAD4")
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
	check(fly.strip.buttons[1].dress == "tab", "its tabs in the game's tab art")
	MOCK.Pad("PADLTRIGGER")
	wipe(MOCK.sounds)
	MOCK.Pad("PAD2")
	equal(MOCK.sounds[1], 851, "B: the back sound")
	check(not Quick.State().choosing and Quick.State().sel and Quick.State().sel.spot == "down", "B in the flyout: closed, the button still selected")
	check(not overlay.host:IsShown(), "the flyout is gone")
	MOCK.Pad("PAD2")
	-- For a button with a layer: LT + D-pad down.
	Hold(true)
	MOCK.Pad("PADDDOWN")
	Hold()
	MOCK.Pad("PAD4")
	choosing = Quick.State().choosing
	check(choosing and choosing.layer == "LT" and choosing.spot == "down", "Choose Action for LT + D-pad down")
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
		check(top <= banner:GetBottom() or bottom >= banner:GetTop(), ("nor the banner at %dx%d"):format(size[1], size[2]))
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
	-- (The spell's rank on the tooltip's name line, right, as the game's spellbook shows it. the author,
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
	contains(fly.where:GetText(), "Choosing it here moves it", "the line under the grid says it is on another button")
	equal(fly.which, "combat", "In Combat first")
	MOCK.Pad("PADRSHOULDER")
	equal(fly.which, "idle", "RB: Out of Combat")
	MOCK.Pad("PADLSHOULDER")
	equal(fly.which, "combat", "LB: back")
	MOCK.Pad("PAD1")
	equal(Slot("LT", "down"), 20154, "A puts it on the button")
	equal(Slot("LT", "left"), nil, "and it has moved off its old button")
	check(Quick.IsOpen() and not Quick.State().choosing and not overlay.host:IsShown(), "the flyout closes and Quick Bind stays")
	contains(overlay.title:GetText(), "Seal of Righteousness", "the banner says what went where")
	contains(overlay.sub:GetText(), "Moved from", "and that it moved")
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
	MOCK.Pad("PAD4")
	MOCK.Pad("PADRSHOULDER")
	equal(fly.which, "hold", "Out of Combat Buttons off: RB goes from In Combat to Hold")
	check(not fly.chips.idle:IsShown(), "and its chip is hidden")
	-- (The chips keep a gap, each as wide as its name and a gap each side: the author, 11 Dec, they touched.)
	MOCK.Flush()
	MOCK.ResolveLayout()
	local inCombat, hold = MOCK.Rect(fly.chips.combat), MOCK.Rect(fly.chips.hold)
	check(inCombat and hold and hold.left - (inCombat.left + inCombat.width) >= UI.SIZES.gap - 0.5,
		"In Combat and Hold keep a gap between them")
	for _, which in ipairs({ "combat", "hold" }) do
		local chip = fly.chips[which]
		check(chip:GetWidth() >= chip.label:GetStringWidth() + 2 * UI.SIZES.gap - 0.5, which .. "'s chip: its name and a gap each side")
	end
	ns.SetIdleButtons(true)
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD2")

	-- 8. A lone shoulder, and a button with no slot on the bar.
	Hold(false, false, true)
	MOCK.Pad("PADLSHOULDER")
	equal(Quick.State().sel, nil, "LB down: it may be held for its layer, so nothing yet")
	Hold()
	sel = Quick.State().sel
	check(sel and sel.spot == "lb" and sel.layer == "", "let go with nothing else pressed: LB itself is selected")
	MOCK.Pad("PAD2")
	local extras = {}
	for _, spot in ipairs(Quick.Extras()) do
		extras[spot] = true
	end
	check(extras.l3 and not extras.menu, "the stick clicks are in the row of buttons not on the bar; Menu isn't: it is the way out")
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
	equal(ns.GetBind("", "l3"), nil, "L3 is empty again")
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
	UI.Open("Keybindings", "Binds")
	check(Quick.Enter({ carry = { action = SEAL, text = "Seal of Righteousness" } }), "opened with an action in hand")
	contains(overlay.title:GetText(), "Seal of Righteousness", "the box names it")
	equal(overlay.tag:GetText(), "Bind to Action Bar", "under the game's own title for an action in hand")
	equal(overlay.how:GetText(), "Press the button combination you want to use for:", "and the game's own words")
	contains(overlay.sub:GetText(), "first for that set", "and how to reach the other sets")
	MOCK.Pad("PAD1")
	local jump = ns.GetBind("", "bottom")
	check(jump and jump.combat and jump.combat.id == 20154, "the next button takes it: A itself, with nothing held")
	equal(Slot("LT", "left"), nil, "it has moved off its old button")
	check(not Quick.IsOpen(), "Quick Bind closes")
	check(UI.window:IsShown() and UI.CurrentPage().tab == "Binds", "and the list is back")
	check(ns.GameFaceOff("bottom"), "it replaced the game's Jump, as the spellbook's Bind replaces")
	ns.SetBind("", "bottom", "combat", nil)
	ns.SetGameFaceOff("bottom", false)
	-- Placed with buttons still down (the author's log, 11 Dec 7:58 AM: R2 + Square from the list; the
	-- Square reached Padline's button too, and the bar stayed on R2 after he let go).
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
		check(UI.window:IsShown() and UI.CurrentPage().tab == "Binds", "and the list is back")
		Tick()
		equal(Bar.HeldLayer(), "", "the bar is back on Button, though the game's own R2 never came up")
		MOCK.Triggers(false, false)
		ns.SetBind("RT", "left", "combat", nil)
	end
	check(Quick.Enter({ carry = { action = SEAL, text = "Seal of Righteousness" } }), "in hand again")
	MOCK.Pad("PADFORWARD")
	check(not Quick.IsOpen() and ns.GetBind("", "bottom") == nil, "Menu leaves with nothing changed")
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
	equal(ns.GetBind("", "up"), nil, "and has moved off the other button")
	ns.SetIdleButtons(true)
	ns.SetBind("", "down", "combat", nil)

	-- 11. Leaving.
	UI.CurrentPage().at = 1
	MOCK.Pad("PAD1")
	check(Quick.IsOpen(), "A on Binds' Quick Bind row again")
	MOCK.Pad("PADFORWARD")
	check(not Quick.IsOpen() and not overlay:IsShown(), "Menu leaves")
	check(UI.window:IsShown() and UI.CurrentPage().tab == "Binds", "back on Keybindings, where it was opened")
	check(Bar.quick == nil and Bar.demo == nil, "the bar follows the pad again")
	check(Bar.Box():GetFrameStrata() ~= "DIALOG", "and is back in its own place among the frames")
	check(not mark:IsShown(), "the mark is gone")
	UI.window:Hide()

	SlashCmdList.PADLINE("bind")
	check(Quick.IsOpen(), "/padline bind opens it")
	MOCK.Pad("PADFORWARD")
	check(not UI.window:IsShown(), "opened without the window, it leaves without it")
	equal(ns.SpecialMacro("QUICKBIND"), "/padline bind", "the special action runs the same command")
	local listed = false
	for _, entry in ipairs(ns.SpecialActions()) do
		listed = listed or entry.action.name == "QUICKBIND"
	end
	check(listed, "and is in the shared list of special actions")

	-- 12. B with nothing selected is the game's Cancel: it leaves. Held, it is the button itself.
	UI.Open("Keybindings", "Binds")
	ns.SetBind("", "right", "combat", LIGHT)
	Quick.Enter()
	Hold()
	MOCK.Pad("PAD2")
	check(Quick.IsOpen() and Quick.State().sel == nil, "B down with nothing selected: not decided yet")
	Tick()
	check(not Quick.IsOpen(), "let go: Cancel leaves, as the game's Edit Action Bars")
	equal(ns.GetBind("", "right").combat.id, 635, "and B keeps what was on it")
	Quick.Enter()
	Hold()
	MOCK.padState.buttons[2] = true
	MOCK.Pad("PAD2")
	Tick() Tick() Tick()
	check(Quick.IsOpen() and Quick.State().sel == nil, "held 0.3 s: still waiting")
	Tick() Tick() Tick()
	sel = Quick.State().sel
	check(sel and sel.layer == "" and sel.spot == "right" and sel.own and sel.own.combat.id == 635,
		"held half a second: B itself is selected, what is on it in hand")
	MOCK.padState.buttons[2] = false
	MOCK.Pad("PAD2")
	Tick()
	equal(Quick.State().sel, nil, "B with something in hand, tapped: Cancel when it is let go")
	check(Quick.IsOpen(), "and Quick Bind stays")
	MOCK.Pad("PADFORWARD")
	-- An action from the list in hand: B is Back, and what was on B stays (the author's log, 9 Dec:
	-- B pressed to back out put Target Nearest Enemy on B, over what he had there).
	Quick.Enter({ carry = { action = SEAL, text = "Seal of Righteousness" } })
	MOCK.Pad("PAD2")
	Tick()
	check(not Quick.IsOpen(), "B with an action from the list in hand: Back")
	equal(ns.GetBind("", "right").combat.id, 635, "nothing landed on B")
	check(UI.window:IsShown() and UI.CurrentPage().tab == "Binds", "and the list is back")
	-- Held, B takes it.
	Quick.Enter({ carry = { action = SEAL, text = "Seal of Righteousness" } })
	Hold()
	MOCK.padState.buttons[2] = true
	MOCK.Pad("PAD2")
	for _ = 1, 6 do Tick() end
	MOCK.padState.buttons[2] = false
	Tick()
	equal(ns.GetBind("", "right").combat.id, 20154, "B held: the action from the list goes on B")
	check(not Quick.IsOpen(), "and Quick Bind closes, as for any other button")
	ns.SetBind("", "right", "combat", nil)
	UI.window:Hide()

	-- 13. The box: in the middle of the screen, as the game's; at the top while Choose Action
	-- is open over the bar (the author, 9 Dec: "more to the middle ... instead of the top").
	Quick.Enter()
	MOCK.Flush()
	MOCK.ResolveLayout()
	local banner = overlay.banner
	local middle = (banner:GetTop() + banner:GetBottom()) / 2
	near(middle, 1080 / 2 + 110, 2, "the box sits just above the middle of the screen")
	near((banner:GetLeft() + banner:GetRight()) / 2, 1920 / 2, 2, "and in the middle across")
	equal(overlay.tag:GetText(), "Edit Action Bars", "the game's title with nothing selected")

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
	MOCK.Pad("PAD2")
	Tick()
	equal(applied, 1, "Cancel putting the other back: once")
	equal(Slot("LT", "left"), 20271, "the two have swapped")

	-- 15. Padline's default on a shoulder (Target Nearest Friend on LB) moves like any action,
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
	MOCK.Pad("PAD3")
	Tick()
	equal(ns.DefaultAction("", "rb"), nil, "X: Unbind takes the default off RB")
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
	MOCK.Pad("PADFORWARD")
	check(not Quick.IsOpen(), "Menu leaves")

	-- 17. A layout that shows one set at a time opens to all four while binding, and goes back
	-- (the author, 9 Dec: the game's own Bind "opens up to the full gamepad, then reverts").
	ns.db.bar.layout = "compact"
	Bar.Place()
	equal(Bar.Layout(), Bar.LAYOUTS.compact, "set up: the compact layout")
	Quick.Enter()
	equal(Bar.Layout(), Bar.LAYOUTS.cross, "Quick Bind open: the cross, every set")
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		check(Bar.bars[layer]:IsShown(), "every bar shows: " .. ns.LAYER_NAME[layer])
	end
	MOCK.Flush()
	MOCK.ResolveLayout()
	local seen = {}
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		local bar = Bar.bars[layer]
		local at = ("%d,%d"):format(bar:GetLeft() or -1, bar:GetTop() or -1)
		check(not seen[at], "and each in its own place: " .. ns.LAYER_NAME[layer])
		seen[at] = true
	end
	MOCK.Pad("PADFORWARD")
	equal(Bar.Layout(), Bar.LAYOUTS.compact, "closed: the layout is back")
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
	contains(overlay.sub:GetText(), "takes it off", "the box says Unbind takes the game's own off")
	MOCK.Flush()
	MOCK.ResolveLayout()
	Inside(overlay.sub, overlay.banner, "its two lines stay in the box")
	MOCK.Pad("PAD3")
	Tick()
	check(ns.GameFaceOff("bottom"), "X: Unbind takes the game's Jump off A")
	equal(ns.ButtonAction("", "bottom"), nil, "A does nothing now")
	equal(Bar.Shows("", "bottom"), nil, "and its slot shows nothing")
	equal(Quick.State().sel, nil, "the hand is empty")
	MOCK.Pad("PADFORWARD")
	check(MOCK.BindingOf("PAD1") ~= nil, "Padline takes A, so the game's Jump doesn't run")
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
	local markFrame = UI.Live.MarkFrame()
	check(markFrame and markFrame:IsShown() and markFrame.target and markFrame.target.spot == "l3", "L3, off the bar, is marked in its row")
	Inside(markFrame, overlay.extras, "its mark stays in the row's panel")
	Inside(markFrame.tag, overlay.extras, "and so does its tag")
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(overlay))) do
		check(false, "Quick Bind, L3 selected: " .. problem.text)
	end
	MOCK.Pad("PADFORWARD")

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
	MOCK.Pad("PAD2")
	Tick()
	local onX = ns.ButtonAction("", "left")
	check(onX and onX.kind == "command" and onX.name == "INSPECT", "Cancel: Inspect goes on X, the empty button first selected")
	equal(Quick.State().sel, nil, "the hand is empty")
	MOCK.Pad("PADFORWARD")
	-- From its Binds row, on its own button: the game's Inspect again, and off every other button.
	Quick.Enter({ carry = { action = { kind = "command", name = "INSPECT" }, text = "Inspect" } })
	Hold()
	MOCK.Pad("PAD4")
	for _ = 1, 3 do Tick() end
	inspect = ns.ButtonAction("", "top")
	check(inspect and inspect.kind == "game" and inspect.name == "INSPECT", "Inspect put on Y from the list: the game's own Inspect")
	check(not ns.GameFaceOff("top") and not (ns.GetBind("", "top") and ns.GetBind("", "top").combat), "Y holds no bind of Padline's")
	equal(ns.ButtonAction("", "left"), nil, "Inspect left X: one button")
	-- A spell put on a face button from the list replaces the game's action (as the spellbook's Bind).
	if Quick.IsOpen() then MOCK.Pad("PADFORWARD") end
	ns.ResetProfile()
	Quick.Enter({ carry = { action = SEAL, text = "Seal of Righteousness" } })
	Hold()
	MOCK.Pad("PAD4")
	for _ = 1, 3 do Tick() end
	check(ns.GameFaceOff("top"), "a spell from the list on Y: the game's Inspect is off")
	ns.SetBind("", "top", "combat", nil)
	equal(ns.ButtonAction("", "top"), nil, "and it stays off once the spell leaves")
	ns.ResetProfile()
	if Quick.IsOpen() then MOCK.Pad("PADFORWARD") end
	-- Back on L2 + Square, picked up, Circle held half a second: Circle has the game's own Back
	-- again (not a copy, not off), and L2 + Square is empty (the author, 11 Dec 12:58 PM: seen working).
	ns.SetBind("LT", "left", "combat", { kind = "command", name = "BACK" })
	ns.SetGameFaceOff("right", true)
	Quick.Enter()
	Hold(true)
	MOCK.Pad("PAD3")
	Hold()
	local held = Quick.State().sel
	check(held and held.own and held.own.combat and held.own.combat.name == "BACK", "L2 + Square: Back in hand")
	MOCK.padState.buttons[2] = true
	UI.PadHeld = function(key) return key == "PAD2" end
	MOCK.Pad("PAD2")
	for _ = 1, 6 do Tick() end
	MOCK.padState.buttons[2] = false
	UI.PadHeld = padHeld
	Tick()
	local back = ns.ButtonAction("", "right")
	check(back and back.kind == "game" and back.name == "BACK", "Circle held: the game's own Back is on Circle again")
	check(not ns.GameFaceOff("right") and not (ns.GetBind("", "right") and ns.GetBind("", "right").combat), "not off, and no copy of Padline's")
	equal(ns.CombatAction("LT", "left"), nil, "L2 + Square is empty")
	ns.ResetProfile()
	if Quick.IsOpen() then MOCK.Pad("PADFORWARD") end
end
