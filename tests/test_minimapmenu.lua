-- Minimap Settings by the minimap (UI/MinimapMenu.lua), the game's Start wheel entry one to one:
--  1. /fpad minimap opens it out of a fight by the game's minimap; not in a fight;
--  2. rows: Uncheck All, then the game's tracking list in its order and words (a hunter's own first,
--     townsfolk next, a low-priority spell last), each with its tick box; {bottom} ticks with the game's
--     own call, and the row shows what was asked for until the game catches up; Uncheck All does as
--     the game's;
--  3. the right stick zooms the minimap a step each 0.15 s, up in, down out, within its levels;
--  4. every pad key is the menu's while it is open, {right} closes it, a fight closes it, the D-pad wraps;
--  5. the layout check at every screen.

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
	equal(Names(), "Uncheck All | Flight Master | Find Minerals | Find Herbs | " .. long .. " | Track Warboards",
		"the game's menu: Uncheck All, townsfolk, the rest by index, the low-priority spell last; always-on ones left out")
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
end
