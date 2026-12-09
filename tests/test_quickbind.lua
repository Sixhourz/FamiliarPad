-- Quick Bind (UI/QuickBind.lua): binding on the real screen, on the real bar.
-- Scope, promises and the in-game done test are at the top of UI/QuickBind.lua. Here:
--  1. it doesn't open in a fight; from Keybindings (Y), the window steps aside and the bar lights;
--  2. the frame takes every pad button and both sticks;
--  3. the layer shown follows the buttons held, the shoulders' too;
--  4. a button pressed opens the one shared editor for it, the slot marked, the bar not covered,
--     at every screen size;
--  5. a choice applies, closes the editor and stays in Quick Bind; the next button can be picked;
--  6. a lone shoulder is picked when let go; a button the bar has no slot for can be picked;
--  7. Menu leaves: bar and window as before; a fight closes it; /padline bind and the special
--     action open it.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spellbook = { { "General", 135000, { 20271 } }, { "Retribution", 135001, { 20154 } } }
end

local function Find(list, text)
	for index, entry in ipairs(list) do
		if entry.text == text then
			return index
		end
	end
end

function Run(ns)
	local UI = ns.UI
	local Quick, Bar = UI.QuickBind, UI.Bar
	ns.db.welcomed = true
	local function Tick()
		MOCK.Advance(0.1)
		MOCK.Flush()
	end

	-- 1. Not in a fight; from Keybindings.
	MOCK.combat = true
	check(not Quick.Enter(), "Quick Bind won't open in combat")
	MOCK.combat = false
	UI.Open("Keybindings")
	local hinted = false
	for _, hint in ipairs(UI.CurrentPage().hints) do
		hinted = hinted or (hint[1] == "top" and hint[2] == "Quick Bind")
	end
	check(hinted, "Keybindings says Quick Bind is on its hint bar")
	MOCK.Pad("PAD4")
	check(Quick.IsOpen(), "Y on Keybindings opens Quick Bind")
	check(not UI.window:IsShown(), "the window steps aside")
	local overlay = Quick.Frame()
	check(overlay:IsShown() and Bar.Box():IsShown(), "the bar shows, lit")
	equal(Bar.Box():GetFrameStrata(), "DIALOG", "on top, as for the spellbook's Bind")
	for _, layer in ipairs(ns.LAYERS_ORDER) do
		check(Bar.bars[layer]:IsShown(), "every bar shows: " .. ns.LAYER_NAME[layer])
		check(Bar.bars[layer].slots.down:IsShown(), "and its empty slots")
	end

	-- 2. The pad is Quick Bind's.
	check(overlay.gamePadButton, "it takes every pad button")
	check(overlay.gamePadStick, "and both sticks, so the character stays")
	local before = ns.BoundButtons()

	-- 3. The layer follows the buttons held.
	MOCK.Triggers(true, false)
	Tick()
	equal(Quick.State().layer, "LT", "LT held: that layer")
	equal(Bar.HeldLayer(), "LT", "and the bar shows it held")
	MOCK.Triggers(false, false)
	MOCK.Shoulders(true, false)
	Tick()
	equal(Quick.State().layer, "LB", "LB held: its layer")
	equal(Bar.HeldLayer(), "", "which shows on the Button bar")
	MOCK.Shoulders(false, false)
	Tick()
	equal(Quick.State().layer, "", "let go: the Button layer")

	-- 4. A button pressed: the editor for that button.
	MOCK.Triggers(true, false)
	Tick()
	MOCK.Pad("PAD3")
	local state = Quick.State()
	check(state.editing and state.editing.layer == "LT" and state.editing.spot == "left", "LT + X: the editor for LT + X")
	local editor = overlay.editor
	check(overlay.host:IsShown() and editor.frame:IsVisible(), "the editor shows")
	equal(getmetatable(editor).__index, UI.EditorPage, "the Keybindings page's own editor, not a copy")
	equal(editor.layer .. " " .. editor.spot, "LT left", "pointed at the button pressed")
	local mark = UI.Live.MarkFrame()
	check(mark and mark:IsShown() and mark.target == Bar.SlotOf("LT", "left"), "that slot is marked on the bar")
	equal(mark.text:GetText(), "Changing", "and says so")
	equal(Bar.HeldLayer(), "LT", "the bar keeps showing the layer edited")
	MOCK.Triggers(false, false)
	Tick()
	equal(Bar.HeldLayer(), "LT", "whatever is held while the editor is open")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		Bar.Place()
		MOCK.Flush()
		MOCK.ResolveLayout()
		Quick.PlaceEditor() -- (a screen doesn't change size while it is open: asked here)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, root in ipairs({ overlay, overlay.host }) do
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(root))) do
				check(false, ("Quick Bind at %dx%d: %s"):format(size[1], size[2], problem.text))
			end
		end
		local host, box = overlay.host, Bar.Box()
		local scale = host:GetScale()
		check(scale <= 1 and scale >= 0.6, ("the editor keeps a size that can be read at %dx%d"):format(size[1], size[2]))
		check(host:GetBottom() * scale >= box:GetTop() or host:GetTop() * scale <= box:GetBottom(),
			("the editor doesn't cover the bar at %dx%d"):format(size[1], size[2]))
		check(host:GetWidth() * scale <= size[1], "and fits the screen's width")
	end
	MOCK.uiParentSize = { 1920, 1080 }
	Bar.Place()

	-- 5. A choice applies, closes the editor, stays in Quick Bind.
	for index, tab in ipairs(editor.tabList) do
		if tab.name == "Retribution" then editor.tabIndex = index end
	end
	editor.at, editor.topRow = 1, 1
	editor:Show()
	editor.at = Find(editor.list, "Seal of Righteousness")
	MOCK.Pad("PAD1")
	local slot = ns.CrossbarSlot("LT", "left")
	equal(MOCK.actions[slot] and MOCK.actions[slot][2], 20154, "A sets it, in the crossbar slot")
	check(Quick.IsOpen() and not Quick.State().editing, "the editor closes and Quick Bind stays")
	check(not overlay.host:IsShown() and overlay.banner:IsShown(), "back to picking a button")
	contains(overlay.title:GetText(), "Seal of Righteousness", "it says what went where")
	equal(mark.text:GetText(), "Changed", "the slot is marked Changed")
	Tick()

	-- Back in the editor leaves the bind alone.
	MOCK.Pad("PAD1")
	check(Quick.State().editing and Quick.State().editing.spot == "bottom", "the next button: A")
	MOCK.Pad("PAD2")
	check(Quick.IsOpen() and not Quick.State().editing, "B in the editor: back to picking")
	equal(ns.GetBind("", "bottom"), nil, "and nothing changed there")

	-- 6. A lone shoulder, and a button with no slot on the bar.
	MOCK.Shoulders(true, false)
	Tick()
	MOCK.Pad("PADLSHOULDER")
	check(not Quick.State().editing, "LB down: it may be held for its layer, so nothing yet")
	MOCK.Shoulders(false, false)
	Tick()
	check(Quick.State().editing and Quick.State().editing.spot == "lb" and Quick.State().editing.layer == "",
		"let go with nothing else pressed: LB itself")
	MOCK.Pad("PAD2")
	local extras = Quick.Extras()
	check(Find((function()
		local list = {}
		for _, spot in ipairs(extras) do table.insert(list, { text = spot }) end
		return list
	end)(), "l3") ~= nil, "the stick clicks are in the row of buttons not on the bar")
	check(not Find((function()
		local list = {}
		for _, spot in ipairs(extras) do table.insert(list, { text = spot }) end
		return list
	end)(), "menu"), "Menu isn't: it is the way out")
	MOCK.Pad("PADLSTICK")
	check(Quick.State().editing and Quick.State().editing.spot == "l3", "L3 pressed: its editor")
	check(mark:IsShown() and mark.target ~= nil and mark.target.spot == "l3", "marked in that row")
	MOCK.Pad("PAD2")

	-- 7. Leaving.
	MOCK.Pad("PADFORWARD")
	check(not Quick.IsOpen() and not overlay:IsShown(), "Menu leaves")
	check(UI.window:IsShown() and UI.CurrentPage().tab == "Controller", "back on Keybindings, where it was opened")
	check(Bar.quick == nil and Bar.demo == nil, "the bar follows the pad again")
	check(Bar.Box():GetFrameStrata() ~= "DIALOG", "and is back in its own place among the frames")
	check(not mark:IsShown(), "the mark is gone")
	equal(ns.BoundButtons(), before, "no other button was taken")
	UI.window:Hide()

	SlashCmdList.PADLINE("bind")
	check(Quick.IsOpen(), "/padline bind opens it")
	MOCK.Pad("PAD1")
	check(Quick.State().editing ~= nil, "a button picked")
	MOCK.combat = true
	MOCK.Fire("PLAYER_REGEN_DISABLED")
	check(not Quick.IsOpen() and not overlay:IsShown(), "a fight closes it, editor and all")
	check(not UI.window:IsShown(), "and doesn't put the window up in the fight")
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")

	equal(ns.SpecialMacro("QUICKBIND"), "/padline bind", "the special action runs the same command")
	local listed = false
	for _, entry in ipairs(ns.SpecialActions()) do
		listed = listed or entry.action.name == "QUICKBIND"
	end
	check(listed, "and is in the shared list of special actions")
end
