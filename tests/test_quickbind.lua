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

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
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
	MOCK.Pad("PAD4")
	check(Quick.IsOpen(), "Y on Keybindings opens Quick Bind")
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
	check(overlay.gamePadStick, "and both sticks, so the character stays")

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
	contains(overlay.title:GetText(), "Seal of Righteousness in hand", "the banner names it")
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
	contains(overlay.title:GetText(), "Judgement in hand", "the banner says what is in hand now")
	contains(overlay.sub:GetText(), "Judgement was there", "and what happened")
	-- Cancel: with no layer held, B.
	Hold()
	MOCK.Pad("PAD2")
	equal(Slot("LT", "bottom"), 20271, "Cancel puts it on the empty button: the two have swapped")
	equal(Slot("LT", "left"), 20154, "and the first stays where it landed")
	equal(Quick.State().sel, nil, "nothing selected")

	-- 6. Unbind, an empty button, the game's own.
	Hold(true)
	MOCK.Pad("PAD1")
	Hold()
	MOCK.Pad("PAD3")
	equal(Slot("LT", "bottom"), nil, "X with no layer held: Unbind, the action is off the bar")
	equal(ns.GetBind("LT", "bottom"), nil, "its Hold too")
	equal(Quick.State().sel, nil, "and the hand is empty")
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
	check(sel and sel.layer == "" and sel.spot == "bottom" and sel.own == nil, "A itself: selected, the game's Jump isn't in hand")
	contains(overlay.sub:GetText(), "game's own", "the banner says it is the game's own")
	MOCK.Pad("PAD1")
	check(Quick.State().sel.spot == "bottom" and ns.GetBind("", "bottom") == nil, "A again with it selected: a command with no meaning, as in the game")

	-- 7. Choose Action: the flyout.
	MOCK.Pad("PAD4")
	local choosing = Quick.State().choosing
	check(choosing and choosing.layer == "" and choosing.spot == "bottom", "Y: Choose Action for the button selected")
	local fly = overlay.flyout
	check(overlay.host:IsShown() and fly.frame:IsVisible(), "the flyout shows")
	equal(fly.layer .. "/" .. fly.spot, "/bottom", "aimed at that button")
	equal(mark.text:GetText(), "Choosing", "the button is marked")
	contains(overlay.title:GetText(), "Choose Action for", "the banner says what is being chosen")
	MOCK.Pad("PAD2")
	check(not Quick.State().choosing and Quick.State().sel and Quick.State().sel.spot == "bottom", "B in the flyout: closed, the button still selected")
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
	-- X in the flyout takes the action off this button and stays.
	Hold(true)
	MOCK.Pad("PADDDOWN")
	Hold()
	MOCK.Pad("PAD4")
	MOCK.Pad("PAD3")
	equal(Slot("LT", "down"), nil, "X in the flyout: Unbind")
	check(Quick.State().choosing ~= nil, "and the flyout stays")
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD2")
	-- Out of Combat Buttons off: that action isn't offered.
	ns.SetIdleButtons(false)
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD4")
	MOCK.Pad("PADRSHOULDER")
	equal(fly.which, "hold", "Out of Combat Buttons off: RB goes from In Combat to Hold")
	check(not fly.chips.idle:IsShown(), "and its chip is hidden")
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
	contains(overlay.title:GetText(), "Seal of Righteousness in hand", "the banner names it")
	MOCK.Pad("PAD1")
	local jump = ns.GetBind("", "bottom")
	check(jump and jump.combat and jump.combat.id == 20154, "the next button takes it: A itself, with nothing held")
	equal(Slot("LT", "left"), nil, "it has moved off its old button")
	check(not Quick.IsOpen(), "Quick Bind closes")
	check(UI.window:IsShown() and UI.CurrentPage().tab == "Binds", "and the list is back")
	ns.SetBind("", "bottom", "combat", nil)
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
	MOCK.Pad("PAD4")
	check(Quick.IsOpen(), "Y on Binds again")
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
end
