-- Add-on Buttons: other add-ons' buttons round the minimap gathered into one box (the author, 13 Dec:
-- "For any add-ons on controller, can we please consolidate them? Not any native bindings or things
-- around the map, just add-ons into ... a container, and you click on that container, it shows all the
-- icons there instead").
--
-- How Controller Forever does it (3.9.69, ControllerForever_MinimapDocker.lua, its "Addon Drawer", Off at
-- first; facts only): LibDBIcon's own list of buttons, plus the named add-on buttons among the minimap's
-- children; the game's own never taken (a global the game's code made, issecurevariable), nor a protected
-- or forbidden one, nor map pins; each one moved into its drawer and put back when it is turned off; a
-- small button on the map's edge opens it; the D-pad moves, A and X are a left and a right click, B
-- closes; the drawer closes after a click once any menu that click opened is closed; out of a fight with
-- the controller. It never touches the game's own add-on button (AddonCompartmentFrame). ConsolePort has
-- nothing for the minimap (docs/facts/minimap.md). This follows that, in FamiliarPad's look.
--
-- Other add-ons' code relied on: LibDBIcon-1.0's list of its buttons (lib.objects), read through LibStub
-- when some add-on has loaded it (most minimap buttons are made by it). Read only; nothing of it is
-- called. Without it the minimap's own children are still found.
--
-- Promises:
--  1. Interface › Combat Tools › Minimap Settings › Add-on Buttons On: out of a fight, every add-on
--     button on the minimap's edge goes into the box, and the minimap shows one button in their place:
--     the game's own add-on mark (ui-hud-minimap-addon-indicator, as the game's add-on button draws it)
--     with how many are in the box. Off: each goes back where its add-on put it, as it was.
--  2. Never taken: the game's own buttons (any name the game's code made, the clock, tracking, mail,
--     zoom, the game's own add-on button), a protected or forbidden frame, an unnamed frame or a name
--     ending in a number (map pins: GatherMate2's, Questie's), anything smaller than 16 or bigger than
--     64 (unless LibDBIcon lists it), anything without a click, FamiliarPad's own.
--  3. The box opens by the minimap from that button (the mouse), from Minimap Settings by the minimap
--     (its Add-on Buttons row), from the special action Add-on Buttons and from /fpad addons. A fight
--     closes a box opened before it. In Combat (the author, 14 Dec) the special action opens it on its
--     own seven keys, bound in secure code and let go on a click or Circle; the mark and /fpad addons open
--     it for the mouse alone. Gathering waits for the fight's end.
--  4. In the box: the buttons in a grid, A-Z by their add-on's name; the D-pad moves; the one selected
--     has the game's round selected border and its add-on's own tooltip; its name under the grid.
--     {bottom} is its left click, {left} its right click, {right} closes. Every pad key is the box's
--     while it is open. The mouse clicks them as ever.
--  5. After a click the box gives the keys back at once and closes as soon as no menu is open (one the
--     click opened stays usable).
--  6. While in the box an add-on button can't be dragged (its drag is put back when it leaves), and an
--     add-on placing it again on the minimap puts it back in its cell.
--  7. The layout check at every screen.
--  8. With the game's Gamepad mode off, Add-on Buttons is off however it is set (the lifecycle, the author
--     14 Dec "Everything off"): the mark goes, the box closes, every button goes back where its add-on put
--     it. Gamepad mode on again takes them in again.
--
-- Unseen in the game (13 Dec). The check: Minimap Settings › Add-on Buttons On; the minimap's add-on
-- buttons go and the game's add-on mark shows with their number; Start › Minimap Settings › Add-on
-- Buttons opens the box; the D-pad moves, Cross clicks one (its window opens), Square right-clicks one.

local _, ns = ...
local UI = ns.UI
local Game = ns.Game
local C = UI.COLOR

local Box = {}
UI.AddonButtons = Box
-- (On when the game's Gamepad mode is on and Add-on Buttons is set On: Core/Lifecycle.lua.)
local part = ns.Part("AddonButtons", { on = function() return ns.db.addonButtons.on == true end })

ns.defaults.addonButtons = { on = false, place = "sw" }

-- Where the button sits round the minimap: LibDBIcon's own way of placing (degrees, 0 at the right, 90
-- at the top), so it sits on the ring where the add-on buttons did.
Box.PLACES = {
	{ "n", "Top", 90 }, { "ne", "Top Right", 45 }, { "e", "Right", 0 }, { "se", "Bottom Right", 315 },
	{ "s", "Bottom", 270 }, { "sw", "Bottom Left", 225 }, { "w", "Left", 180 }, { "nw", "Top Left", 135 },
}
local RING_OUT = 5 -- (LibDBIcon's radius past the minimap's edge)

local CELL, GAP, PAD, MAX_COLS, NAME_H, HINTS_H = 36, 8, 14, 6, 22, 26
local SMALLEST, BIGGEST, MIN_WIDTH = 16, 64, 372 -- (MIN_WIDTH: room for the prompt line, as Minimap Settings by the minimap)
local MARK, MARK_W, MARK_H = "ui-hud-minimap-addon-indicator", 23, 22
local PICKED, FOCUS = "gamepad-actionbar-circleslot-border-selected", "gamepad-actionbar-focus-bg-circ"

-- The game's own, by name (Controller Forever's list, the camelot minimap files): never taken even if
-- issecurevariable were to say otherwise.
local GAME = {
	MinimapZoomIn = true, MinimapZoomOut = true, MinimapZoomInButton = true, MinimapZoomOutButton = true,
	MinimapBackdrop = true, GameTimeFrame = true, TimeManagerClockButton = true, MiniMapTracking = true,
	MiniMapTrackingButton = true, MiniMapMailFrame = true, MiniMapWorldMapButton = true,
	MiniMapBattlefieldFrame = true, MiniMapInstanceDifficulty = true, GuildInstanceDifficulty = true,
	MiniMapLFGFrame = true, QueueStatusMinimapButton = true, ExpansionLandingPageMinimapButton = true,
	AddonCompartmentFrame = true, MinimapCluster = true, Minimap = true,
}

local taken, order = {}, {} -- frame -> how it was; the frames, as taken
local hooked = setmetatable({}, { __mode = "k" })
local frame, grid, keyHolder, keys, mark, opener
-- The keys the box takes in a fight (key, the keys button's mouse name as UI.PadKeys clicks it).
local FIGHT_KEYS = { { "PADDUP", "up" }, { "PADDDOWN", "down" }, { "PADDLEFT", "dleft" }, { "PADDRIGHT", "dright" },
	{ "PAD1", "LeftButton" }, { "PAD3", "left" }, { "PAD2", "right" } }
local FIGHT_KEY_NAMES = {}
for _, entry in ipairs(FIGHT_KEYS) do
	table.insert(FIGHT_KEY_NAMES, entry[1])
end
local cells, shown = {}, {}
local state -- { at, after } while open
local placing = false

-- (The setting is asked too: before the login look a part counts as on, Core/Lifecycle.lua.)
local function On()
	return part.on and ns.db ~= nil and ns.db.addonButtons.on == true
end
function Box.IsOn() return On() end

-- LibDBIcon-1.0's buttons, read only: { [button] = its name }.
local function Listed()
	local list = {}
	local stub = rawget(_G, "LibStub")
	local ok, lib = false, nil
	if type(stub) == "table" and type(stub.GetLibrary) == "function" then
		ok, lib = pcall(stub.GetLibrary, stub, "LibDBIcon-1.0", true)
	end
	if ok and type(lib) == "table" and type(lib.objects) == "table" then
		for name, button in pairs(lib.objects) do
			if type(button) == "table" and type(name) == "string" then
				list[button] = name
			end
		end
	end
	return list
end

-- Nothing protected or forbidden in it, a few levels down.
local function Safe(f, depth)
	if not Game.Usable(f) or (f.IsProtected and f:IsProtected()) then
		return false
	end
	if (depth or 0) < 3 then
		for _, child in ipairs(Game.Children(f)) do
			if not Safe(child, (depth or 0) + 1) then
				return false
			end
		end
	end
	return true
end

local function Clicks(f)
	return f:GetScript("OnClick") ~= nil or f:GetScript("OnMouseUp") ~= nil
end

-- Promise 2: whether f is an add-on's button to take. listed: LibDBIcon lists it.
local function Wanted(f, listed)
	if taken[f] or not Game.Usable(f) then
		return false
	end
	local name = Game.NameOf(f)
	if not name or rawget(_G, name) ~= f or GAME[name] or name:find("^FamiliarPad") or name:find("^Blizzard")
		or name:find("^Game[Pp]ad") then
		return false
	end
	if not listed then
		if name:find("%d$") then
			return false -- (map pins: numbered)
		end
		if issecurevariable then
			local ok, secure = pcall(issecurevariable, _G, name)
			if ok and secure then
				return false -- (the game's own code made it)
			end
		end
		if f:GetObjectType() ~= "Button" then
			return false
		end
		local w, h = f:GetWidth(), f:GetHeight()
		if not (w and h) or w < SMALLEST or h < SMALLEST or w > BIGGEST or h > BIGGEST then
			return false
		end
	end
	return Clicks(f) and Safe(f)
end

-- Every add-on button there is now, not yet taken.
function Box.Find()
	local found, seen = {}, {}
	local listed = Listed()
	local function Look(f, isListed)
		if seen[f] then
			return
		end
		seen[f] = true
		if Wanted(f, isListed) then
			table.insert(found, f)
		end
	end
	for button in pairs(listed) do
		Look(button, true)
	end
	local cluster = Game.Named("MinimapCluster")
	for _, root in ipairs({ Game.Named("Minimap"), cluster, type(cluster) == "table" and cluster.MinimapContainer or nil,
		Game.Named("MinimapBackdrop") }) do
		for _, child in ipairs(Game.Children(root)) do
			if child ~= mark then
				Look(child, listed[child] ~= nil)
			end
		end
	end
	return found, listed
end

-- An add-on button's name for people: LibDBIcon's name for it, or its frame name made readable.
local names = setmetatable({}, { __mode = "k" })
local function Readable(name)
	name = name:gsub("^LibDBIcon10_", ""):gsub("^Lib_GPI_Minimap_", "")
	name = name:gsub("[Mm]ini[Mm]ap[Bb]utton$", ""):gsub("[Mm]ini[Mm]ap[Ii]con$", ""):gsub("[Bb]utton$", "")
	name = name:gsub("_", " "):gsub("(%l)(%u)", "%1 %2")
	return name ~= "" and name or "Add-on"
end
function Box.NameOf(f)
	return names[f] or Readable(Game.NameOf(f) or "")
end

local function Later()
	if not placing and Box.Place then
		part.After(0, function() Box.Place() end)
	end
end

-- The game's window list ({lt} / {rt} between windows): the box does NOT join it in play (the author,
-- 14 Dec: one way of moving, FamiliarPad's own, in and out of a fight, rather than the game's out of one
-- and ours in one). Joining was built and seen working out of a fight (main c5b6e74); the game refuses it
-- in a fight (seen 14 Dec, docs/facts/window-list-who.md). Kept for /fpad listtest alone, so the probe can
-- ask again if the game ever allows it: Box.FightTry opens the box in a fight and asks to join, the
-- manager's FrameShown / FrameHidden through Game.JoinList / Game.LeaveList, with its own close handler;
-- listed, the game's cursor drives it; closed in the fight, it leaves after it.
local listed = false
local function Said(key, yes, detail)
	if ns.ListTest and ns.ListTest.Running and ns.ListTest.Running() then
		ns.ListTest.Answer(key, yes, detail)
		ns.ListTest.Step(("add-on buttons: %s %s"):format(key, yes and "yes" or "no"))
	end
end

local function JoinBox(inFight)
	if not (frame and frame:IsShown()) or not Game.FocusManager() or Game.Listed(frame) then
		listed = frame ~= nil and Game.Listed(frame)
		return listed
	end
	listed = Game.JoinList(frame, inFight) and true or false
	ns.Log("check", "addon buttons list: %s%s", listed and "joined" or "not joined", inFight and " (In Combat)" or "")
	return listed
end

local function LeaveBox(why)
	if not (listed and frame) then
		return
	end
	local left = Game.LeaveList(frame)
	listed = not left
	ns.Log("check", "addon buttons list: %s (%s)%s", left and "left" or "still listed", why or "",
		InCombatLockdown() and " In Combat" or "")
	Said(InCombatLockdown() and "abfightleave" or "ableave", left)
	if not left and InCombatLockdown() then
		-- (Refused in the fight: still listed though hidden, so it leaves once the fight is over.)
		ns.WhenSafe("addon buttons leave the list", function()
			if listed and frame and not frame:IsShown() then
				LeaveBox("after the fight")
			end
		end)
	end
end
Box.Listed = function() return listed end

local function AfterClick()
	if listed and frame and frame:IsShown() then
		Said("abclick", true, InCombatLockdown() and "In Combat" or nil)
	end
	if frame and frame:IsShown() and state then
		state.after = true
		if keyHolder:IsShown() then
			keyHolder:Hide() -- (the keys back to the game at once: promise 5)
		end
	end
end

-- Strata and level, through any fixed flag the add-on set (Take records it, Give sets it back).
local function Layer(f, strata, level)
	if f.SetFixedFrameStrata then
		f:SetFixedFrameStrata(false)
	end
	if f.SetFixedFrameLevel then
		f:SetFixedFrameLevel(false)
	end
	f:SetFrameStrata(strata)
	f:SetFrameLevel(level)
end

local function Take(f)
	local record = { parent = f:GetParent(), points = {}, scale = f:GetScale(), alpha = f:GetAlpha(),
		drag = { OnDragStart = f:GetScript("OnDragStart"), OnDragStop = f:GetScript("OnDragStop") } }
	for index = 1, f:GetNumPoints() do
		record.points[index] = { f:GetPoint(index) }
	end
	record.w, record.h = f:GetWidth(), f:GetHeight()
	-- LibDBIcon fixes each button at strata MEDIUM, level 8 (SetFixedFrameStrata / SetFixedFrameLevel,
	-- LibDBIcon-1.0 minor 56-57, createButton). Left so, the button draws under the box's backdrop
	-- (seen in the game 13 Dec: dim icons, clicks landing on the box). Unfixed here, fixed back in Give.
	record.strata, record.level = f:GetFrameStrata(), f:GetFrameLevel()
	record.fixedStrata = f.IsFixedFrameStrata and f:IsFixedFrameStrata() or false
	record.fixedLevel = f.IsFixedFrameLevel and f:IsFixedFrameLevel() or false
	taken[f] = record
	table.insert(order, f)
	f:SetScript("OnDragStart", nil) -- (promise 6)
	f:SetScript("OnDragStop", nil)
	if not hooked[f] then
		hooked[f] = true
		-- (Read-only post-hooks on the add-on's own frame: its add-on placing it again, or a click.)
		part.Hook(f, "SetPoint", function()
			if taken[f] then
				Later()
			end
		end, "addon buttons")
		part.HookScript(f, f:GetScript("OnClick") and "OnClick" or "OnMouseUp", function()
			if taken[f] then
				AfterClick()
			end
		end, "addon buttons")
	end
	placing = true
	f:SetParent(grid)
	placing = false
end

local function Give(f)
	local record = taken[f]
	if not record then
		return
	end
	taken[f] = nil
	placing = true
	f:SetParent(record.parent)
	f:SetScale(record.scale)
	f:SetAlpha(record.alpha)
	Layer(f, record.strata, record.level)
	if record.fixedStrata and f.SetFixedFrameStrata then
		f:SetFixedFrameStrata(true)
	end
	if record.fixedLevel and f.SetFixedFrameLevel then
		f:SetFixedFrameLevel(true)
	end
	f:ClearAllPoints()
	for _, point in ipairs(record.points) do
		f:SetPoint(unpack(point))
	end
	placing = false
	for script, fn in pairs(record.drag) do
		if fn and not f:GetScript(script) then
			f:SetScript(script, fn)
		end
	end
end

-- The button on the minimap's edge (promise 1).
local function Angle()
	local place = ns.db.addonButtons.place
	for _, entry in ipairs(Box.PLACES) do
		if entry[1] == place then
			return entry[3]
		end
	end
	return 225
end

local function PlaceMark()
	local map = Game.Named("Minimap")
	if not (mark and map) then
		return
	end
	local count = #shown
	mark.Text:SetText(count)
	mark:SetShown(On() and count > 0)
	local r = math.rad(Angle())
	local out = (map:GetWidth() or 140) / 2 + RING_OUT
	mark:ClearAllPoints()
	mark:SetPoint("CENTER", map, "CENTER", math.cos(r) * out, math.sin(r) * out)
end

-- The box's grid: the buttons shown, A-Z by name, each in its cell at the cell's size.
function Box.Place()
	if not frame then
		return
	end
	wipe(shown)
	for _, f in ipairs(order) do
		if taken[f] and f:IsShown() then
			table.insert(shown, f)
		end
	end
	table.sort(shown, function(a, b)
		return Box.NameOf(a):lower() < Box.NameOf(b):lower()
	end)
	local cols = math.max(3, math.min(MAX_COLS, #shown))
	local rows = math.max(1, math.ceil(#shown / cols))
	local width = math.max(MIN_WIDTH, PAD * 2 + cols * CELL + (cols - 1) * GAP)
	grid:SetSize(cols * CELL + (cols - 1) * GAP, rows * CELL + (rows - 1) * GAP)
	placing = true
	for index, f in ipairs(shown) do
		local cell = cells[index]
		if not cell then
			cell = CreateFrame("Frame", nil, grid)
			cell:SetSize(CELL, CELL)
			cell.focus = cell:CreateTexture(nil, "BACKGROUND")
			cell.focus:SetPoint("CENTER")
			cell.focus:SetSize(CELL + 10, CELL + 10)
			cell.picked = cell:CreateTexture(nil, "OVERLAY")
			cell.picked:SetPoint("CENTER")
			cell.picked:SetSize(CELL + 10, CELL + 10)
			if UI.HasArt(FOCUS) then
				cell.focus:SetAtlas(FOCUS)
			else
				UI.Fill(cell.focus, C.edge)
			end
			if UI.HasArt(PICKED) then
				cell.picked:SetAtlas(PICKED)
			else
				UI.Fill(cell.picked, C.title)
				cell.picked:SetAlpha(0.4)
			end
			cell.padlineOverhang = true
			cells[index] = cell
		end
		local col, row = (index - 1) % cols, math.floor((index - 1) / cols)
		cell:ClearAllPoints()
		cell:SetPoint("TOPLEFT", grid, "TOPLEFT", col * (CELL + GAP), -row * (CELL + GAP))
		cell:Show()
		local record = taken[f]
		local size = math.max(record.w or CELL, record.h or CELL, 1)
		f:SetScale(CELL / size)
		f:SetAlpha(1)
		f:ClearAllPoints()
		f:SetPoint("CENTER", cell, "CENTER", 0, 0)
		Layer(f, frame:GetFrameStrata(), grid:GetFrameLevel() + 5)
	end
	placing = false
	for index = #shown + 1, #cells do
		cells[index]:Hide()
	end
	frame:SetWidth(width)
	frame.base = UI.FRAME.top + 8 + grid:GetHeight() + 6 + NAME_H + HINTS_H + UI.FRAME.bottom
	frame:SetHeight(frame.base)
	UI.Fit(frame, "addonbuttons", width, frame.base) -- (UI/Fit.lua: the one sizing rule)
	PlaceMark()
	if state then
		state.at = math.max(1, math.min(state.at, #shown))
		Box.Draw()
	end
end

-- Takes every add-on button there is now (On), or gives them all back (Off). Out of a fight only.
-- (Asks the setting first: Minimap Settings sets it, then calls this.)
local function Collect()
	if not frame then
		Box.Make()
	end
	ns.WhenSafe("addon buttons", function()
		if On() then
			local found, listed = Box.Find()
			for f, name in pairs(listed) do
				names[f] = name
			end
			for _, f in ipairs(found) do
				local ok, err = pcall(Take, f)
				if not ok then
					ns.Log("ui", "addon buttons: %s not taken: %s", tostring(Game.NameOf(f)), tostring(err))
					pcall(Give, f)
				end
			end
			if #found > 0 then
				ns.Log("ui", "addon buttons: %d taken (%d in all)", #found, #order)
			end
		else
			for _, f in ipairs(order) do
				pcall(Give, f)
			end
			if #order > 0 then
				ns.Log("ui", "addon buttons: %d given back", #order)
			end
			wipe(order)
			if Box.IsOpen() then
				Box.Close("off")
			end
		end
		opener:SetAttribute("canopen", (On() and #order > 0) or nil) -- (read by its snippet in a fight)
		Box.Place()
	end)
end
function Box.Gather()
	part.Look("Minimap Settings")
	Collect()
end
Box.Look = part.Look

-- On (Gamepad mode on, and set On): every button taken in. Off: the box closes and the mark goes at once;
-- every button goes back (after the fight, in one).
function part.Enable()
	Collect()
end
function part.Disable()
	if Box.IsOpen() then
		Box.Close("off")
	end
	if mark then
		mark:Hide()
	end
	if frame then
		Collect()
	end
end

-- The selected one's own tooltip (its add-on's OnEnter), and away again.
local function Enter(f, on)
	local fn = f and f:GetScript(on and "OnEnter" or "OnLeave")
	if fn then
		local ok, err = pcall(fn, f)
		if not ok then
			ns.Log("ui", "addon buttons: %s %s: %s", Box.NameOf(f), on and "OnEnter" or "OnLeave", tostring(err))
		end
	end
end

function Box.Selected()
	return state and shown[state.at] or nil
end

function Box.Draw()
	if not (state and frame) then
		return
	end
	for index, cell in ipairs(cells) do
		local on = index == state.at and cell:IsShown()
		cell.picked:SetShown(on)
		cell.focus:SetShown(on)
	end
	local f = Box.Selected()
	frame.nameText:SetText(f and Box.NameOf(f) or "No add-on buttons on the minimap")
	UI.PieceHints(frame.hintBar, frame.hintTexts, f and {
		{ "bottom", "Click" }, { "left", "Right Click" }, { "right", rawget(_G, "BACK") or "Back" },
	} or { { "right", rawget(_G, "BACK") or "Back" } })
end

local function Select(at)
	local before = Box.Selected()
	state.at = at
	local now = Box.Selected()
	if before ~= now then
		Enter(before, false)
		Enter(now, true)
	end
	Box.Draw()
end

-- A press as the mouse's: the add-on's own click with that mouse button (promise 4).
local function Press(which)
	local f = Box.Selected()
	if not f then
		return
	end
	Enter(f, false)
	ns.Log("ui", "addon buttons: %s %s", Box.NameOf(f), which)
	local ok, err
	if f:GetScript("OnClick") then
		ok, err = pcall(f.Click, f, which)
	else
		local down, up = f:GetScript("OnMouseDown"), f:GetScript("OnMouseUp")
		ok, err = pcall(function()
			if down then
				down(f, which)
			end
			up(f, which)
		end)
	end
	if not ok then
		ns.Log("ui", "addon buttons: %s's click failed: %s", Box.NameOf(f), tostring(err))
	end
	AfterClick()
end

local function Pad(spot)
	if not state or state.after then
		return
	end
	local cols = math.max(3, math.min(MAX_COLS, #shown))
	local at, count = state.at, #shown
	if spot == "right" then
		UI.Sound("close")
		Box.Close("Back")
	elseif count == 0 then
		return
	elseif spot == "bottom" then
		Press("LeftButton")
	elseif spot == "left" then
		Press("RightButton")
	elseif spot == "dleft" and (at - 1) % cols > 0 then
		Select(at - 1)
		UI.Sound("move")
	elseif spot == "dright" and (at - 1) % cols < cols - 1 and at < count then
		Select(at + 1)
		UI.Sound("move")
	elseif spot == "up" and at > cols then
		Select(at - cols)
		UI.Sound("move")
	elseif spot == "down" and at + cols <= count then
		Select(at + cols)
		UI.Sound("move")
	elseif spot == "down" and math.ceil(at / cols) < math.ceil(count / cols) then
		Select(count) -- (the last row is short: its last one)
		UI.Sound("move")
	end
end
Box.Pad = Pad

-- A menu of any add-on's or the game's open: the box waits for it (promise 5).
local function MenuOpen()
	local menu = rawget(_G, "Menu")
	if type(menu) == "table" and type(menu.GetManager) == "function" then
		local ok, open = pcall(function()
			local manager = menu.GetManager()
			return manager and manager.GetOpenMenu and manager:GetOpenMenu()
		end)
		if ok and open then
			return true
		end
	end
	for index = 1, 3 do
		local list = rawget(_G, "DropDownList" .. index)
		if type(list) == "table" and list.IsShown and list:IsShown() then
			return true
		end
	end
	return false
end
Box.MenuOpen = MenuOpen

local wait = 0
local function Tick(_, elapsed)
	if not (state and state.after) then
		return
	end
	wait = wait - (elapsed or 0)
	if wait > 0 then
		return
	end
	wait = 0.1
	if not MenuOpen() then
		Box.Close("after a click")
	end
end

Box.Tick = Tick

function Box.IsOpen()
	return frame ~= nil and frame:IsShown() and state ~= nil
end

-- Keys the opener's snippet bound In Combat and nothing let go (the box closed by a mouse click, by
-- Gamepad mode or its switch going off): off once out of the fight.
local function LetGoFightKeys()
	if opener and opener:GetAttribute("bound") and not Box.IsOpen() then
		ns.KeyOwner.Clear("addon buttons in a fight", opener)
		opener:SetAttribute("bound", nil)
	end
end

function Box.Close(why)
	if not Box.IsOpen() then
		return
	end
	if not state.after then
		Enter(Box.Selected(), false)
	end
	state = nil
	frame:Hide()
	LeaveBox(why)
	ns.Log("ui", "addon buttons: closed (%s)", why or "")
	if opener and opener:GetAttribute("bound") then
		ns.WhenSafe("addon buttons keys after a fight", LetGoFightKeys, { kind = "keys" })
	end
end

-- Beside the minimap, on the side with room: its top right at the button's bottom left, as Minimap
-- Settings by the minimap opens.
local function PlaceBox()
	frame:ClearAllPoints()
	local map = Game.Named("Minimap")
	if mark and mark:IsShown() and mark:GetLeft() then
		local x = mark:GetCenter()
		local wide = UIParent:GetWidth() or 1920
		if x and x < wide / 2 then
			frame:SetPoint("TOPLEFT", mark, "BOTTOMRIGHT", 0, 0)
		else
			frame:SetPoint("TOPRIGHT", mark, "BOTTOMLEFT", 0, 0)
		end
	elseif map and map.GetLeft and map:GetLeft() then
		frame:SetPoint("TOPRIGHT", map, "BOTTOMLEFT", 0, 0)
	else
		frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -220, -220)
	end
end

-- (The owner, screen.Open, refuses it while off; FamiliarPad's window goes as it opens.)
local function OpenNow()
	local fight = InCombatLockdown()
	if not frame then
		Box.Make()
	end
	if not fight and ns.ScreenIsOpen("Minimap Settings") then
		UI.MinimapMenu.Close("add-on buttons")
	end
	if #order == 0 and fight then
		return false -- (nothing taken yet, and none can be in a fight)
	end
	Box.Gather() -- (any added since; in a fight it waits)
	state = { at = 1 }
	Box.Place()
	PlaceBox()
	frame:Show()
	if not fight then
		keyHolder:Show() -- (in a fight the keys are the opener's, bound in its snippet)
	end
	Enter(Box.Selected(), true)
	Box.Draw()
	UI.Sound("open")
	ns.Log("ui", "addon buttons: open (%d)%s", #shown, fight and " In Combat" or "")
	return true
end

-- Its screen (Core/Lifecycle.lua): opens in a fight too, on its own keys; closed as a fight starts but
-- for the probe's box the game lists (listtest); its keys frame goes as a fight starts.
Box.screen = part.Screen({ name = "Add-on Buttons", Open = OpenNow, Close = function(why) Box.Close(why) end,
	IsOpen = function() return Box.IsOpen() end, fight = "opens", overWindow = "hide",
	Keep = function() return listed end,
	Off = function()
		if not ns.db.addonButtons.on then
			ns.Print("Add-on Buttons is Off: Interface › Combat Tools › Minimap Settings.")
		end
	end })
Box.Open = Box.screen.Open

function Box.Toggle()
	if Box.IsOpen() then
		Box.Close("again")
	else
		Box.Open()
	end
end

function Box.Make()
	if frame then
		return
	end
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(frame)
	UI.Name(frame, "addonbuttons")
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetSize(200, 160)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:Hide()
	UI.Background(frame, C.window)
	UI.GameFrame(frame)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		frame.glow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
		frame.glow:SetAtlas("gamepad-uiframemetal-focus")
		frame.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		frame.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
	end
	local band = CreateFrame("Frame", nil, frame)
	band:SetAllPoints()
	band:SetFrameLevel(frame:GetFrameLevel() + 25)
	frame.title = UI.BandTitle(UI.Text(band, "GameFontNormal", C.title))
	frame.title:SetPoint("LEFT", frame, "TOPLEFT", PAD + 4, -UI.FRAME.top / 2)
	frame.title:SetText("Add-on Buttons")
	grid = CreateFrame("Frame", nil, frame)
	UI.Name(grid, "addonbuttons.grid")
	grid:SetPoint("TOP", frame, "TOP", 0, -(UI.FRAME.top + 8))
	grid:SetSize(CELL, CELL)
	frame.nameText = UI.Text(frame, "GameFontHighlight", C.text)
	frame.nameText:SetPoint("TOPLEFT", grid, "BOTTOMLEFT", 0, -6)
	frame.nameText:SetPoint("RIGHT", frame, "RIGHT", -PAD, 0)
	frame.nameText:SetHeight(NAME_H)
	frame.nameText:SetJustifyH("LEFT")
	frame.nameText:SetWordWrap(false)
	frame.nameText.padlineMayCut = true
	local hints = CreateFrame("Frame", nil, frame)
	UI.Name(hints, "addonbuttons.hints")
	hints:SetPoint("BOTTOMLEFT", 6, UI.FRAME.bottom)
	hints:SetPoint("BOTTOMRIGHT", -6, UI.FRAME.bottom)
	hints:SetHeight(HINTS_H)
	hints.rowHeight, hints.leftPad = HINTS_H, 8
	hints.grow = function(extra)
		frame:SetHeight((frame.base or frame:GetHeight()) + extra)
	end
	frame.hintBar, frame.hintTexts = hints, {}
	-- The pad: every key is the box's while keyHolder shows (UI.PadKeys, as Minimap Settings); a
	-- click hides keyHolder alone, so the keys go back while the box waits on a menu.
	keyHolder = CreateFrame("Frame", nil, frame)
	keyHolder:Hide() -- (shown by Box.Open, after the box: its OnShow takes the keys)
	keys = CreateFrame("Button", "FamiliarPadAddonButtons", UIParent, "SecureActionButtonTemplate")
	keys:RegisterForClicks("AnyDown")
	keys:Hide()
	Box.screen.Keys(keyHolder, keys, "bottom", Pad)
	-- In a fight (the author, 14 Dec: the box works in one, on FamiliarPad's own keys): Lua can't bind
	-- keys then, so the special action is "/click FamiliarPadAddonButtonsOpen", and that button's secure
	-- snippet binds the box's seven keys (D-pad, {bottom}, {left}, {right}) to the keys button, the way the
	-- rings bind their keys (Core/Press.lua, menukey). The keys button's own snippet lets them go on
	-- {bottom}, {left} or {right}, or once the box is hidden. Every other button stays the player's.
	-- Out of a fight the snippet binds nothing: UI.PadKeys does it, as before.
	opener = CreateFrame("Button", "FamiliarPadAddonButtonsOpen", UIParent, "SecureActionButtonTemplate, SecureHandlerBaseTemplate")
	opener:RegisterForClicks("AnyDown")
	opener:Hide()
	opener:SetAttribute("keycount", #FIGHT_KEYS)
	for index, entry in ipairs(FIGHT_KEYS) do
		opener:SetAttribute("key" .. index, entry[1])
		opener:SetAttribute("click" .. index, entry[2])
	end
	SecureHandlerSetFrameRef(opener, "keys", keys)
	SecureHandlerSetFrameRef(opener, "box", frame)
	SecureHandlerWrapScript(opener, "OnClick", opener, [[
		if self:GetAttribute("bound") then
			self:ClearBindings()
			self:SetAttribute("bound", nil)
			return
		end
		if not PlayerInCombat() or not self:GetAttribute("canopen") then
			return
		end
		local keys = self:GetFrameRef("keys")
		for index = 1, self:GetAttribute("keycount") or 0 do
			self:SetBindingClick(true, self:GetAttribute("key" .. index), keys, self:GetAttribute("click" .. index))
		end
		self:SetAttribute("bound", true)
	]])
	SecureHandlerSetFrameRef(keys, "opener", opener)
	SecureHandlerSetFrameRef(keys, "box", frame)
	SecureHandlerWrapScript(keys, "OnClick", opener, [[
		local open = self:GetFrameRef("opener")
		if not (open and open:GetAttribute("bound")) then
			return
		end
		local box = self:GetFrameRef("box")
		if button == "LeftButton" or button == "left" or button == "right" or not (box and box:IsShown()) then
			open:ClearBindings()
			open:SetAttribute("bound", nil)
		end
	]])
	opener:SetScript("PostClick", function()
		Box.Toggle()
	end)
	ns.KeyOwner.Declare("addon buttons in a fight", "modal", FIGHT_KEY_NAMES, "Add-on Buttons, opened in a fight")
	frame:HookScript("OnHide", function()
		if state and not state.after then
			Enter(Box.Selected(), false)
		end
		state = nil
		keyHolder:Hide()
	end)
	frame:SetScript("OnUpdate", Tick)
	-- (Called by the game through securecallfunction while listed: these run as FamiliarPad's.)
	frame.SmartNavigationCloseHandler = function()
		Said(InCombatLockdown() and "abfightclose" or "abclose", true)
		Box.Close("{right}")
		return true
	end
	frame.FocusGamepad = function()
		ns.Log("check", "addon buttons list: the game gave the box the controller%s", InCombatLockdown() and " (In Combat)" or "")
		Said(InCombatLockdown() and "abfightfocus" or "abfocus", true)
	end
	frame.UnfocusGamepad = function()
		ns.Log("check", "addon buttons list: the controller left the box")
	end
	-- The button on the minimap (promise 1): the game's own add-on mark, as its add-on button
	-- (blizzard_minimap camelot addoncompartment.xml 8539476: the atlas at its size, the count in
	-- GameFontHighlightSmall at 0.9, a light ADD wash on mouse over and press).
	local map = Game.Named("Minimap")
	mark = CreateFrame("Button", nil, map or ns.Layer)
	UI.Name(mark, "addonbuttons.mark")
	mark:SetSize(MARK_W, MARK_H)
	mark:SetFrameLevel((map and map:GetFrameLevel() or 1) + 8)
	mark:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	mark.art = mark:CreateTexture(nil, "ARTWORK")
	mark.art:SetAllPoints()
	mark.wash = mark:CreateTexture(nil, "ARTWORK", nil, 1)
	mark.wash:SetAllPoints()
	if UI.HasArt(MARK) then
		mark.art:SetAtlas(MARK)
		mark.wash:SetAtlas(MARK)
		mark.wash:SetBlendMode("ADD")
	else
		UI.Fill(mark.art, C.edge)
		UI.Fill(mark.wash, C.text)
	end
	mark.wash:SetAlpha(0)
	mark.Text = mark:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	mark.Text:SetPoint("CENTER")
	mark.Text:SetScale(0.9)
	mark:SetScript("OnMouseDown", function() mark.wash:SetAlpha(0.2) end)
	mark:SetScript("OnMouseUp", function() mark.wash:SetAlpha(mark:IsMouseOver() and 0.1 or 0) end)
	mark:SetScript("OnClick", function() Box.Toggle() end)
	mark:SetScript("OnEnter", function()
		mark.wash:SetAlpha(0.1)
		if GameTooltip then
			GameTooltip:SetOwner(mark, "ANCHOR_LEFT")
			GameTooltip:SetText("Add-on Buttons")
			GameTooltip:AddLine(("%d add-on buttons. Click to see them."):format(#shown), 1, 1, 1, true)
			GameTooltip:Show()
		end
	end)
	mark:SetScript("OnLeave", function()
		mark.wash:SetAlpha(0)
		if GameTooltip and GameTooltip:IsOwned(mark) then
			GameTooltip:Hide()
		end
	end)
	mark:Hide()
end

-- The game's warning that the fight's lock is coming (it can come before PLAYER_REGEN_DISABLED): the
-- box closes through its screen, as the owner closes it at the fight's start, by the same Keep (only the
-- probe's box, listed by the game in a fight, stays), so the two can never disagree.
local function FightComing()
	if Box.IsOpen() and not Box.screen.spec.Keep() then
		Box.screen.Close("fight")
	elseif Box.IsOpen() then
		ns.Log("check", "addon buttons list: kept open and listed into a fight (listtest)")
	end
end
part.On("ADDON_RESTRICTION_STATE_CHANGED", function(_, kind, phase)
	local types, states = Enum and Enum.AddOnRestrictionType, Enum and Enum.AddOnRestrictionState
	if types and states and kind == types.Combat and phase == states.Activating then
		FightComing()
	end
end)

-- /fpad listtest's one try in a fight (the author, 14 Dec: "test if it gets added during mid-fight as
-- well and see if that taints anything"): the box opens and asks the game to list it. Its answer, the
-- reads of the game's values and any blocked action go in the probe's log. Left up if listed, so the
-- cursor, a click and {right} can be tried; it leaves as it closes, or after the fight.
function Box.FightTry()
	if not (frame and On()) or #order == 0 or Box.IsOpen() then
		return nil
	end
	state = { at = 1 }
	PlaceBox()
	frame:Show()
	Box.Draw()
	local ok = JoinBox(true)
	Said("abfightjoin", ok, ok and "the game listed it" or "the game refused it")
	if not ok then
		Box.Close("join refused in a fight")
	end
	return ok
end

-- Add-ons make their buttons at their own time: looked for at login, a little after, and each zone.
local function Soon()
	if On() then
		Box.Gather()
	end
end
part.On("PLAYER_LOGIN", function()
	if not frame then
		Box.Make()
	end
	Soon()
	part.After(2, Soon)
	part.After(10, Soon)
end)
part.On("PLAYER_ENTERING_WORLD", Soon)

-- (For the tests.)
function Box.State() return state end
function Box.Frame() return frame end
function Box.Mark() return mark end
function Box.Shown() return shown end
function Box.Taken(f) return taken[f] ~= nil end

part.Command("addons", function()
	Box.Toggle()
end, "opens Add-on Buttons: other add-ons' minimap buttons in one box (Interface › Combat Tools › Minimap Settings)")
