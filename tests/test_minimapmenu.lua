-- Minimap Settings by the minimap (UI/MinimapMenu.lua), the game's Start wheel entry one to one:
--  1. /fpad minimap opens it out of a fight by the game's minimap; not in a fight;
--  2. rows: Uncheck All, then the game's tracking list in its order and words (a hunter's own first,
--     townsfolk next, a low-priority spell last), each with its tick box; {bottom} ticks with the game's
--     own call, and the row shows what was asked for until the game catches up; Uncheck All does as
--     the game's;
--  3. the right stick zooms the minimap a step each 0.15 s, up in, down out, within its levels;
--  4. every pad key is the menu's while it is open, {right} closes it, a fight closes it, the D-pad wraps;
--  5. the layout check at every screen;
--  6. Point at Minimap (Test), UI/MinimapPoint.lua: the last row starts it out of a fight with the crosshair
--     at the minimap's middle and the real pointer put there; each D-pad press steps it and puts the pointer
--     there again, never past the round edge; the held left stick does the same while the game allows
--     it, and not when it doesn't; the camera mode is off while it runs and put back after; Circle goes back
--     to the list; a fight ends it; the log says what happened.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	Minimap:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -40)
	-- The game's tracking button, at the minimap's top left (camelot minimap.xml), nameless.
	MOCK.trackingButton = CreateFrame("Button", nil, Minimap)
	MOCK.trackingButton:SetSize(23, 23)
	MOCK.trackingButton:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -6, 6)
	local zoom = 2
	function Minimap:GetZoom() return zoom end
	function Minimap:SetZoom(value) zoom = value end
	function Minimap:GetZoomLevels() return 6 end
	MOCK.tracking = {
		{ name = "Find Minerals", spellID = 2580, active = false },
		{ name = "Track Warboards", spellID = 261764, active = false },
		{ name = "Find Herbs", spellID = 2383, active = false },
		{ name = "Flight Master", filterID = 3, subType = 2, active = false },
		{ name = "Quest POIs", filterID = 9, active = true }, -- (always on: not in the game's menu)
		{ name = ("Track Something With A Very Long Name "):rep(2), spellID = 5225, active = false },
	}
	MinimapConstants = { OPTIONAL_FILTERS = { [3] = true }, ALWAYS_ON_FILTERS = { [9] = true }, CONDITIONAL_FILTERS = {} }
	function C_Minimap.GetTrackingInfo(index)
		local t = MOCK.tracking[index]
		return t and { name = t.name, texture = 136456, active = t.active, type = t.spellID and "spell" or "other",
			subType = t.subType or -1, spellID = t.spellID } or nil
	end
	function C_Minimap.GetTrackingFilter(index)
		local t = MOCK.tracking[index]
		return t and { filterID = t.filterID or 0, spellID = t.spellID } or nil
	end
	function C_Minimap.SetTracking(index, on)
		MOCK.trackingSet = MOCK.trackingSet or {}
		table.insert(MOCK.trackingSet, ("%d=%s"):format(index, tostring(on)))
		if MOCK.trackingLags then
			return -- (a spell's tracking turns on only once its cast is done)
		end
		MOCK.tracking[index].active = on
	end
	-- (The game's pointer calls, for Point at Minimap.)
	MOCK.freeLook, MOCK.pointerMoves, MOCK.pointerAllowed = true, {}, true
	function IsGamePadFreelookEnabled() return MOCK.freeLook end
	function SetGamePadFreeLook(value) MOCK.freeLook = value end
	function CanGamePadControlCursor() return true end
	C_LimitedInput = { LimitedInputAllowed = function() return MOCK.pointerAllowed end }
	function SetCursorPosition(px, py)
		if not MOCK.pointerAllowed then
			error("refused")
		end
		table.insert(MOCK.pointerMoves, { px, py })
		MOCK.cursorX, MOCK.cursorY = px, py
	end
	function C_Minimap.ClearAllTracking()
		for _, t in ipairs(MOCK.tracking) do
			t.active = false
		end
	end
end

function Run(ns)
	local UI = ns.UI
	local Menu = UI.MinimapMenu
	ns.db.welcomed = true
	SlashCmdList.FAMILIARPAD("debug")
	local function Names()
		local list = {}
		for _, row in ipairs(Menu.State().rows) do
			table.insert(list, row.text)
		end
		return table.concat(list, " | ")
	end
	local function On(key) return GetBindingAction(key) end

	-- 1.
	SlashCmdList.FAMILIARPAD("minimap")
	check(Menu.IsOpen(), "/fpad minimap opens Minimap Settings by the minimap")
	check(not (UI.window and UI.window:IsShown()), "not FamiliarPad's window")
	local frame = Menu.Frame()
	local point, anchor = frame:GetPoint(1)
	equal(point, "TOPRIGHT", "placed as the game's menu: its top right")
	equal(anchor, Minimap, "with no tracking button: beside the minimap")
	Menu.Close("test")
	MinimapCluster = { Tracking = { Button = MOCK.trackingButton } }
	SlashCmdList.FAMILIARPAD("minimap")
	point, anchor = frame:GetPoint(1)
	equal(anchor, MOCK.trackingButton, "with one: at the game's tracking button, as its menu")
	equal(frame.title:GetText(), "Minimap Settings", "titled as the game's wheel entry")

	-- 2.
	local long = MOCK.tracking[6].name
	equal(Names(), "Uncheck All | Flight Master | Find Minerals | Find Herbs | " .. long .. " | Track Warboards | Point at Minimap (Test)",
		"the game's menu: Uncheck All, townsfolk, the rest by index, the low-priority spell last; always-on ones left out; then the pointer test")
	equal(On("PADDDOWN"), "CLICK FamiliarPadMinimapMenu:down", "the D-pad is the menu's")
	equal(On("PAD1"), "CLICK FamiliarPadMinimapMenu:LeftButton", "and Cross")
	MOCK.Pad("PADDUP")
	equal(Menu.State().at, #Menu.State().rows, "Up from the top wraps to the bottom")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	equal(Menu.State().rows[Menu.State().at].text, "Find Minerals", "Down: Find Minerals")
	check(not frame.rows[3].tick:IsShown(), "unticked")
	MOCK.Pad("PAD1")
	check(MOCK.tracking[1].active, "Cross ticks it with the game's own call")
	check(frame.rows[3].tick:IsShown() and frame.rows[3].box:IsShown(), "its tick box ticked")
	check(Menu.IsOpen(), "the menu stays open, as the game's")
	MOCK.Pad("PAD1")
	check(not MOCK.tracking[1].active and not frame.rows[3].tick:IsShown(), "Cross again: off")
	MOCK.trackingLags = true
	MOCK.Pad("PAD1")
	check(frame.rows[3].tick:IsShown(), "a spell not on yet: the row shows what was asked for")
	MOCK.trackingLags = nil
	MOCK.tracking[1].active = true
	MOCK.Fire("MINIMAP_UPDATE_TRACKING")
	check(frame.rows[3].tick:IsShown(), "and the game catching up keeps it")
	MOCK.tracking[3].active = true
	Menu.State().at = 1
	MOCK.Pad("PAD1")
	check(not MOCK.tracking[1].active and not MOCK.tracking[3].active, "Uncheck All: the game's tracking off")
	check(MOCK.tracking[5].active, "but the always-on ones back on, as the game's")
	check(not frame.rows[3].tick:IsShown(), "the rows unticked")

	-- 3.
	MOCK.Stick(0, 0.9)
	Menu.Stick(nil, 0.016)
	equal(Minimap:GetZoom(), 3, "right stick up: a step in")
	Menu.Stick(nil, 0.05)
	equal(Minimap:GetZoom(), 3, "held: no second step before 0.15 s")
	Menu.Stick(nil, 0.11)
	equal(Minimap:GetZoom(), 4, "then the next")
	MOCK.Stick(0, -0.9)
	Menu.Stick(nil, 0.2)
	equal(Minimap:GetZoom(), 3, "down: a step out")
	MOCK.Stick(0, 0.9)
	for _ = 1, 10 do
		Menu.Stick(nil, 0.2)
	end
	equal(Minimap:GetZoom(), 5, "never past the closest level")
	MOCK.Stick(0, 0.2)
	Menu.Stick(nil, 0.2)
	equal(Minimap:GetZoom(), 5, "a stick barely pushed: nothing")
	MOCK.Stick(0, 0)

	-- 5.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
			check(false, ("Minimap Settings at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }

	-- 6. At the author's UI scale (0.64 in his 12 Dec log): the pointer's units are a frame's point times
	-- its effective scale, so a build that sends UIParent's units puts the pointer off the minimap.
	local Point = UI.MinimapPoint
	local oldScale = MOCK.uiScale
	MOCK.uiScale = 0.64
	Menu.State().at = #Menu.State().rows
	MOCK.Pad("PAD1")
	check(Point.IsOn(), "Point at Minimap (Test): Cross on the last row starts it")
	check(Point.Mark():IsShown(), "the game's map crosshair on the minimap")
	local cx, cy = Minimap:GetCenter()
	cx, cy = cx * Minimap:GetEffectiveScale(), cy * Minimap:GetEffectiveScale()
	equal(#MOCK.pointerMoves, 1, "the real pointer put under it at once")
	near(MOCK.pointerMoves[1][1], cx, 0.5, "at the minimap's middle (across)")
	near(MOCK.pointerMoves[1][2], cy, 0.5, "and (up)")
	equal(MOCK.freeLook, false, "the game's camera mode off while pointing")
	check(Menu.IsOpen(), "the menu stays open")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADDUP")
	local px, py = Point.Where()
	check(px > 0 and py > 0, "D-pad Right then Up: a step each way")
	equal(#MOCK.pointerMoves, 3, "each press puts the real pointer there")
	near(MOCK.pointerMoves[3][1], cx + px * Minimap:GetEffectiveScale(), 0.5, "under the crosshair")
	equal(Menu.State().at, #Menu.State().rows, "the D-pad moves the pointer, not the list")
	for _ = 1, 60 do
		MOCK.Pad("PADDRIGHT")
	end
	px, py = Point.Where()
	check(math.sqrt(px * px + py * py) <= Minimap:GetWidth() / 2, "never past the minimap's round edge")
	MOCK.Pad("PAD1")
	equal(#MOCK.pointerMoves, 64, "Cross puts it there again")
	MOCK.Advance(0.2)
	local logged = table.concat(ns.db.debug.lines, "\n")
	check(logged:find("minimap point: again moved", 1, true) ~= nil, "the log says the pointer moved, for the test's answer")
	-- The held left stick.
	local before = #MOCK.pointerMoves
	MOCK.StickFrame({ -0.9, 0 }, nil)
	check(#MOCK.pointerMoves == before + 1, "the held left stick moves it too, while the game allows")
	equal(MOCK.stickGame.Movement, 0, "and the character doesn't walk")
	MOCK.pointerAllowed = false
	MOCK.Advance(0.1)
	MOCK.StickFrame({ -0.9, 0 }, nil)
	equal(#MOCK.pointerMoves, before + 1, "the game refusing: no move")
	equal(Point.Tally().stickRefused, 1, "counted as refused")
	MOCK.pointerAllowed = true
	MOCK.StickFrame(nil, nil)
	-- The right stick moves it too, and sticks on a dot the game names (the author, 12 Dec 5:35 PM CT).
	MOCK.Advance(0.1)
	before = #MOCK.pointerMoves
	MOCK.StickFrame(nil, { 0.7, 0 })
	check(#MOCK.pointerMoves == before + 1, "the right stick moves the pointer while pointing")
	MOCK.StickFrame(nil, nil)
	GameTooltip:SetOwner(UIParent, "ANCHOR_CURSOR")
	GameTooltip:SetText("Copper Vein")
	GameTooltip:Show()
	MOCK.Advance(0.1)
	MOCK.StickFrame(nil, { 0.7, 0 })
	equal(#MOCK.pointerMoves, before + 1, "a dot named: a part push leaves the pointer on it")
	MOCK.StickFrame(nil, nil)
	MOCK.Advance(0.1)
	MOCK.StickFrame(nil, { 1, 0 })
	equal(#MOCK.pointerMoves, before + 2, "pushed nearly all the way: it moves on")
	MOCK.StickFrame(nil, nil)
	GameTooltip:Hide()
	MOCK.Pad("PAD2")
	check(not Point.IsOn() and Menu.IsOpen(), "Circle: back to the list")
	check(not Point.Mark():IsShown(), "the crosshair gone")
	MOCK.uiScale = oldScale
	equal(MOCK.freeLook, true, "the camera mode back as it was")
	MOCK.Pad("PAD1")
	check(Point.IsOn(), "on again")
	MOCK.EnterCombat()
	check(not Point.IsOn() and MOCK.freeLook == true, "a fight ends it and puts the camera mode back")
	MOCK.LeaveCombat()
	-- The bound special action (the author, 12 Dec 5:26 PM CT): one press, already pointing; Circle ends all.
	Menu.Close("test")
	equal(ns.SpecialMacro("MINIMAPPOINT"), "/fpad minimap point", "Point at Minimap's press runs its command")
	local listed = false
	for _, entry in ipairs(ns.SPECIAL_ACTIONS) do
		listed = listed or entry.action.name == "MINIMAPPOINT"
	end
	check(listed, "Point at Minimap is in Special actions, so Choose Action offers it")
	SlashCmdList.FAMILIARPAD("minimap point")
	check(Menu.IsOpen() and Point.IsOn(), "/fpad minimap point: the menu open and pointing at once")
	equal(Menu.State().rows[Menu.State().at].kind, "point", "on its row")
	MOCK.Pad("PAD2")
	check(not Point.IsOn() and not Menu.IsOpen(), "Circle from the bound action: all closed")
	SlashCmdList.FAMILIARPAD("minimap")

	-- 4.
	MOCK.Pad("PAD2")
	check(not Menu.IsOpen(), "Circle closes it")
	check(On("PAD1") ~= "CLICK FamiliarPadMinimapMenu:LeftButton", "and gives the keys back")
	SlashCmdList.FAMILIARPAD("minimap")
	check(Menu.IsOpen(), "open again")
	MOCK.EnterCombat()
	check(not Menu.IsOpen(), "a fight closes it")
	SlashCmdList.FAMILIARPAD("minimap")
	check(not Menu.IsOpen(), "and it doesn't open in one")
	MOCK.LeaveCombat()
	MinimapConstants, MinimapCluster = nil, nil -- (the game's, made for this test only)
	C_LimitedInput, CanGamePadControlCursor, IsGamePadFreelookEnabled, SetCursorPosition, SetGamePadFreeLook = nil, nil, nil, nil, nil
end
