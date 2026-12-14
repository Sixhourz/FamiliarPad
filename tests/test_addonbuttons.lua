-- Add-on Buttons (UI/AddonButtons.lua): other add-ons' minimap buttons in one box.
--  1. Off (the default) nothing is taken; On, out of a fight, every add-on button on the minimap goes into
--     the box and the minimap shows the game's add-on mark with their number; Off gives each back as it was.
--  2. Never taken: the game's own (a global its code made, a name on the game's list), a map pin (a
--     name ending in a number), an unnamed frame, one too small or too big, one with no click, a protected
--     one; LibDBIcon's own list is taken whatever its size.
--  3. /fpad addons, the mark's click, Minimap Settings' row and the special action open it. A fight closes a
--     box opened before it; In Combat the special action opens it on its own keys (seven, bound in secure code,
--     let go on a click or Circle), and /fpad addons or the mark for the mouse alone.
--  4. A-Z by name; the D-pad moves on the grid; the selected one's own tooltip; {bottom} its left click,
--     {left} its right click; every pad key is the box's; {right} closes.
--  5. After a click the keys go back at once and the box closes once no menu is open.
--  6. Its drag is off while in the box and back after; its add-on placing it again puts it back in its cell.
--  7. The layout check at every screen.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	Minimap:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -40)
end

function Run(ns)
	local UI = ns.UI
	local Box = UI.AddonButtons
	ns.db.welcomed = true
	SlashCmdList.FAMILIARPAD("debug")
	local function On(key) return GetBindingAction(key) end

	-- Other add-ons' buttons, made as they make them (after FamiliarPad has loaded).
	local clicks = {}
	local function Button(name, parent, size, owner)
		local b = CreateFrame("Button", name, parent or Minimap)
		b:SetSize(size or 31, size or 31)
		b:SetPoint("CENTER", Minimap, "CENTER", 60, -60)
		b:SetScript("OnClick", function(self, which) table.insert(clicks, (name or "?") .. " " .. tostring(which)) end)
		if name then
			MOCK.globalOwners[name] = owner or "SomeAddon"
		end
		return b
	end
	local questie = Button("LibDBIcon10_Questie")
	local entered = {}
	questie:SetScript("OnEnter", function() table.insert(entered, "Questie in") end)
	questie:SetScript("OnLeave", function() table.insert(entered, "Questie out") end)
	-- LibDBIcon's createButton (minor 56-57): strata MEDIUM and level 8, both fixed.
	local fixed = {}
	questie.SetFixedFrameStrata = function(self, on) fixed.strata = on end
	questie.SetFixedFrameLevel = function(self, on) fixed.level = on end
	questie.IsFixedFrameStrata = function() return fixed.strata or false end
	questie.IsFixedFrameLevel = function() return fixed.level or false end
	questie:SetFrameStrata("MEDIUM")
	questie:SetFrameLevel(8)
	questie:SetFixedFrameStrata(true)
	questie:SetFixedFrameLevel(true)
	local drag = function() end
	questie:SetScript("OnDragStart", drag)
	questie:RegisterForDrag("LeftButton")
	local hitlist = Button("HitlistMinimapButton")
	local atlas = Button("LibDBIcon10_AtlasLoot", Minimap, 80) -- (big, but LibDBIcon lists it)
	local pin = Button("GatherMatePin12")
	local unnamed = Button(nil)
	local tiny = Button("TinyMinimapButton", Minimap, 8)
	local game = Button("GameTimeFrame", Minimap, 31)
	local gameMade = Button("SomeGameMinimapThing")
	MOCK.globalOwners.SomeGameMinimapThing = nil -- (the game's own code made it)
	local noClick = Button("NoClickMinimapButton")
	noClick:SetScript("OnClick", nil)
	local guarded = Button("GuardedMinimapButton")
	guarded.protected = true
	LibStub = { GetLibrary = function(_, name)
		if name == "LibDBIcon-1.0" then
			return { objects = { Questie = questie, AtlasLoot = atlas } }
		end
	end }

	-- 1.
	Box.Gather()
	check(not Box.Taken(questie) and questie:GetParent() == Minimap, "Off (the default): nothing taken")
	check(not Box.Mark():IsShown(), "and no mark on the minimap")
	ns.db.addonButtons.on = true
	Box.Gather()
	check(Box.Taken(questie) and Box.Taken(hitlist) and Box.Taken(atlas), "On: LibDBIcon's and the minimap's add-on buttons taken")
	check(questie:GetParent() ~= Minimap and not questie:IsVisible(), "gone from the minimap")
	check(Box.Mark():IsShown(), "the game's add-on mark on the minimap")
	equal(Box.Mark().Text:GetText(), 3, "with how many")
	-- 2.
	for _, f in ipairs({ pin, unnamed, tiny, game, gameMade, noClick, guarded }) do
		check(not Box.Taken(f) and f:GetParent() == Minimap, "left alone: " .. tostring(f:GetName()))
	end
	-- 6.
	equal(questie:GetScript("OnDragStart"), nil, "its drag is off in the box")

	-- 3.
	SlashCmdList.FAMILIARPAD("addons")
	check(Box.IsOpen(), "/fpad addons opens the box")
	check(questie:IsVisible(), "the buttons show in it")
	equal(questie:GetFrameStrata(), Box.Frame():GetFrameStrata(), "LibDBIcon's fixed MEDIUM button drawn on the box, not under it (seen 13 Dec: dim icons)")
	check(questie:GetFrameLevel() > Box.Frame():GetFrameLevel(), "and above the box's backdrop")
	local frame = Box.Frame()
	-- 4.
	local names = {}
	for _, f in ipairs(Box.Shown()) do
		table.insert(names, Box.NameOf(f))
	end
	equal(table.concat(names, " | "), "AtlasLoot | Hitlist | Questie", "A-Z by name; LibDBIcon's name, the frame's made readable")
	equal(frame.nameText:GetText(), "AtlasLoot", "the selected one's name under the grid")
	equal(On("PAD1"), "CLICK FamiliarPadAddonButtons:LeftButton", "Cross is the box's")
	equal(On("PADDRIGHT"), "CLICK FamiliarPadAddonButtons:dright", "and the D-pad")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADDRIGHT")
	equal(Box.Selected(), questie, "D-pad Right twice: Questie")
	equal(entered[#entered], "Questie in", "its own tooltip shows")
	MOCK.Pad("PADDRIGHT")
	equal(Box.Selected(), questie, "no further than the row's end")
	MOCK.Pad("PADDLEFT")
	equal(entered[#entered], "Questie out", "moving off: its tooltip goes")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PAD3")
	equal(clicks[#clicks], "LibDBIcon10_Questie RightButton", "Square: its right click")
	-- 5.
	check(On("PAD1") ~= "CLICK FamiliarPadAddonButtons:LeftButton", "after a click the keys go back at once")
	DropDownList1 = CreateFrame("Frame", "DropDownList1", UIParent)
	DropDownList1:Show()
	Box.Tick(nil, 0.3)
	check(frame:IsShown(), "the box waits while a menu is open")
	DropDownList1:Hide()
	Box.Tick(nil, 0.3)
	check(not Box.IsOpen() and not frame:IsShown(), "and closes once it is closed")
	Box.Mark():Click("LeftButton")
	check(Box.IsOpen(), "the mark's click opens it")
	MOCK.Pad("PAD1")
	equal(clicks[#clicks], "LibDBIcon10_AtlasLoot LeftButton", "Cross: its left click")
	Box.Tick(nil, 0.3)
	check(not Box.IsOpen(), "closed after the click")
	-- Minimap Settings' row and the special action.
	SlashCmdList.FAMILIARPAD("minimap")
	local menu = UI.MinimapMenu
	local rows = menu.State().rows
	equal(rows[#rows].text, "Add-on Buttons", "Minimap Settings by the minimap has an Add-on Buttons row")
	menu.State().at = #rows
	MOCK.Pad("PAD1")
	check(Box.IsOpen() and not menu.IsOpen(), "its row opens the box in its place")
	MOCK.Pad("PAD2")
	check(not Box.IsOpen(), "Circle closes it")
	check(On("PAD2") ~= "CLICK FamiliarPadAddonButtons:right", "and gives the keys back")
	equal(ns.SpecialMacro("ADDONBUTTONS"), "/click FamiliarPadAddonButtonsOpen", "the special action clicks its secure opener")
	SlashCmdList.FAMILIARPAD("addons")
	MOCK.EnterCombat()
	check(not Box.IsOpen(), "a fight closes it (its keys were bound from Lua)")
	-- In a fight (the author, 14 Dec): the special action opens it on its own keys, bound in secure code.
	local opener = _G.FamiliarPadAddonButtonsOpen
	local padTop = On("PAD4")
	opener:Click("LeftButton")
	MOCK.Flush()
	check(Box.IsOpen(), "the special action opens it In Combat")
	equal(On("PAD1"), "CLICK FamiliarPadAddonButtons:LeftButton", "Cross is the box's, bound in the opener's snippet")
	equal(On("PADDRIGHT"), "CLICK FamiliarPadAddonButtons:dright", "and the D-pad")
	equal(On("PAD4"), padTop, "the other buttons stay the player's")
	MOCK.Pad("PADDRIGHT")
	check(Box.Selected() ~= Box.Shown()[1], "D-pad moves In Combat")
	local before = #clicks
	MOCK.Pad("PAD1")
	equal(#clicks, before + 1, "Cross clicks the add-on's button In Combat")
	check(On("PAD1") ~= "CLICK FamiliarPadAddonButtons:LeftButton", "and its keys go back at once")
	Box.Tick(nil, 1)
	check(not Box.IsOpen(), "and it closes")
	opener:Click("LeftButton")
	MOCK.Flush()
	MOCK.Pad("PAD2")
	check(not Box.IsOpen() and On("PAD2") ~= "CLICK FamiliarPadAddonButtons:right", "Circle closes it In Combat and lets its keys go")
	opener:Click("LeftButton")
	MOCK.Flush()
	Box.Close("a mouse click")
	MOCK.Pad("PADDUP")
	check(On("PADDUP") ~= "CLICK FamiliarPadAddonButtons:up", "closed another way In Combat: the next press lets its keys go")
	SlashCmdList.FAMILIARPAD("addons")
	check(Box.IsOpen() and On("PAD1") ~= "CLICK FamiliarPadAddonButtons:LeftButton", "/fpad addons In Combat opens it for the mouse, no keys taken")
	Box.Close("test")
	MOCK.LeaveCombat()

	-- 6. Its add-on places it on the minimap again (LibDBIcon's Refresh): back in its cell.
	SlashCmdList.FAMILIARPAD("addons")
	questie:ClearAllPoints()
	questie:SetPoint("CENTER", Minimap, "CENTER", 50, 50)
	MOCK.Advance(0.1)
	local _, anchor = questie:GetPoint(1)
	check(anchor ~= Minimap, "an add-on placing its button again: put back in its cell")

	-- 7.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
			check(false, ("Add-on Buttons at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	Box.Close("test")

	-- 1. Off: each back as it was.
	ns.db.addonButtons.on = false
	Box.Gather()
	check(questie:GetParent() == Minimap and not Box.Taken(questie), "Off: given back to the minimap")
	check(questie:GetFrameStrata() == "MEDIUM" and questie:GetFrameLevel() == 8 and fixed.strata and fixed.level,
		"its strata and level given back, fixed again")
	local point, rel, _, x, y = questie:GetPoint(1)
	equal(point .. tostring(rel == Minimap) .. x .. "," .. y, "CENTERtrue60,-60", "where its add-on put it")
	equal(questie:GetScale(), 1, "at its own scale")
	equal(questie:GetScript("OnDragStart"), drag, "its drag back")
	check(questie:IsVisible(), "shown on the minimap again")
	check(not Box.Mark():IsShown(), "the mark gone")

	-- 8. The game's Gamepad mode off: off however it is set; on again, all taken in again.
	ns.db.addonButtons.on = true
	Box.Gather()
	Box.Open()
	check(Box.Taken(questie) and Box.Mark():IsShown() and Box.IsOpen(), "(On, the box open)")
	MOCK.GamepadMode(false)
	check(not Box.IsOpen() and not Box.Mark():IsShown(), "Gamepad mode off: the box closes, the mark goes")
	check(questie:GetParent() == Minimap and not Box.Taken(questie) and questie:IsVisible(), "each button back on the minimap")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("addons")
	check(not Box.IsOpen(), "/fpad addons doesn't open it")
	contains(MOCK.Printed(), "off while the game's Gamepad mode is off", "and says why")
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	Box.Gather()
	check(not Box.Taken(questie), "a new zone or Minimap Settings takes nothing")
	MOCK.GamepadMode(true)
	check(Box.Taken(questie) and Box.Mark():IsShown(), "Gamepad mode on again: taken in again, the mark back")
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	check(not Box.Mark():IsShown(), "off in a fight: the mark goes at once")
	MOCK.LeaveCombat()
	check(questie:GetParent() == Minimap and not Box.Taken(questie), "the buttons go back when the fight ends")
	MOCK.GamepadMode(true)

	-- 9. Opened In Combat on the opener's keys, then Gamepad mode off, or its own switch Off, in that
	-- fight: the box goes at once, nothing protected is written in the fight (the write guard), and
	-- after it no key of the box is bound and the opener's "bound" is let go; none comes back at on.
	local trouble = ns.Trouble()
	local errorsBefore, refusedBefore = trouble.errors, trouble.refused.FamiliarPad or 0
	local function BoxKeys()
		for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PADDUP", "PADDDOWN", "PADDLEFT", "PADDRIGHT" }) do
			if tostring(On(key)):find("FamiliarPadAddonButtons", 1, true) then
				return key
			end
		end
	end
	for _, way in ipairs({ "Gamepad mode off", "its switch Off" }) do
		check(Box.Taken(questie), way .. ": (taken in)")
		MOCK.EnterCombat()
		opener:Click("LeftButton")
		MOCK.Flush()
		check(Box.IsOpen() and BoxKeys() ~= nil, way .. ": (open In Combat on the opener's keys)")
		if way == "Gamepad mode off" then
			MOCK.GamepadMode(false)
		else
			ns.db.addonButtons.on = false
			Box.Gather()
		end
		check(not Box.IsOpen(), way .. " in the fight: the box goes at once")
		MOCK.LeaveCombat()
		equal(BoxKeys(), nil, way .. ": after the fight no key of the box is bound")
		check(not opener:GetAttribute("bound"), way .. ": the opener's keys let go")
		MOCK.GamepadMode(true)
		ns.db.addonButtons.on = true
		Box.Gather()
		equal(BoxKeys(), nil, way .. ": on again, none of its keys comes back")
	end
	equal(trouble.errors, errorsBefore, "no Lua error on either way")
	equal(trouble.refused.FamiliarPad or 0, refusedBefore, "and nothing blocked (the write guard)")
	ns.db.addonButtons.on = false
	Box.Gather()
	LibStub, DropDownList1 = nil, nil
	for _, name in ipairs({ "LibDBIcon10_Questie", "HitlistMinimapButton", "LibDBIcon10_AtlasLoot", "GatherMatePin12",
		"TinyMinimapButton", "GameTimeFrame", "SomeGameMinimapThing", "NoClickMinimapButton", "GuardedMinimapButton" }) do
		_G[name] = nil -- (the other add-ons', made for this test only)
	end
end
