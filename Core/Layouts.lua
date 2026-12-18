-- Layouts: the game's own Edit Mode layouts (C_EditMode), as FamiliarPad Edit Mode's Layout row lists
-- them, and FamiliarPad's own pieces' places kept with each one, so switching layout moves everything.
--
-- The game keeps its layouts: its presets (Modern, Classic...) first, then the saved ones, account-wide
-- or for one character. FamiliarPad only calls C_EditMode, as the game's Edit Mode does
-- (editmodemanager.lua: SelectLayout, MakeNewLayout, RenameLayout, DeleteLayout), and never its Edit Mode
-- window or mixins. The game moves its own frames when its layout changes, in its
-- EDIT_MODE_LAYOUTS_UPDATED handler; FamiliarPad follows that event to move its own pieces, so a switch
-- made by the game (its Edit Mode, a new spec) moves them too.
--
-- FamiliarPad's places by layout name: FamiliarPadDB.layoutPlaces[name][piece id] = what the piece's
-- Remember() gives. A layout FamiliarPad hasn't seen keeps the places in use.

local _, ns = ...

local part = ns.Part("Layouts")

ns.defaults.layoutPlaces = {} -- layout name -> piece id -> the piece's Remember()
ns.defaults.layoutInUse = nil -- the layout's name FamiliarPad last saw in use

local Layouts = {}
ns.Layouts = Layouts

local Game = ns.GameText

local function Presets()
	local manager = rawget(_G, "EditModePresetLayoutManager")
	return manager and manager:GetCopyOfPresetLayouts() or {}
end

-- Every layout, presets first: { index, name, preset, character, layout } and the index in use.
function Layouts.List()
	if not (C_EditMode and C_EditMode.GetLayouts) then
		return {}, nil
	end
	local saved = C_EditMode.GetLayouts()
	local list = {}
	local presets = Presets()
	for index, layout in ipairs(presets) do
		table.insert(list, { index = index, name = layout.layoutName or ("Layout " .. index), preset = true, layout = layout })
	end
	for index, layout in ipairs(saved.layouts or {}) do
		table.insert(list, { index = #presets + index, name = layout.layoutName or "?",
			character = Enum.EditModeLayoutType and layout.layoutType == Enum.EditModeLayoutType.Character, layout = layout })
	end
	return list, saved.activeLayout
end

function Layouts.InUse()
	local list, active = Layouts.List()
	for _, entry in ipairs(list) do
		if entry.index == active then
			return entry
		end
	end
end

-- FamiliarPad's own pieces' places now, and putting them back.
local function OwnPieces()
	local list = {}
	for _, piece in ipairs(ns.PIECES) do
		if piece.own and piece.Remember and piece.Restore then
			table.insert(list, piece)
		end
	end
	return list
end

-- mine: false when the layout in use was last set by another character (this one's login): its places and
-- look are kept, but not the Button Layout, which is this character's own pick (Core/ScreenLayouts.lua).
function Layouts.Keep(name, mine)
	if not name then
		return
	end
	local places = {}
	for _, piece in ipairs(OwnPieces()) do
		places[piece.id] = ns.CopyTable(piece.Remember())
	end
	ns.db.layoutPlaces[name] = places
	ns.ScreenLayouts.Keep(name, mine ~= false) -- (and its Button Layout and look: a Screen Layout)
end

local function PutBack(name, mine)
	local places = name and ns.db.layoutPlaces[name]
	if InCombatLockdown() then
		return false
	end
	-- (Its look and Button Layout first: a Button Layout's spot is where a piece's place may say to sit.)
	local screen = ns.ScreenLayouts.PutBack(name, mine ~= false)
	if not places then
		return screen
	end
	for _, piece in ipairs(OwnPieces()) do
		if places[piece.id] ~= nil then
			piece.Restore(ns.CopyTable(places[piece.id]))
		end
	end
	return true
end

-- The layout in use changed (here or by the game): FamiliarPad's places for the old one are kept, the
-- new one's put back. Out of a fight only (its pieces include secure frames): a change in a fight
-- waits for its end (ns.WhenSafe).
function Layouts.Follow()
	if InCombatLockdown() then
		ns.WhenSafe("layouts.follow", Layouts.Follow)
		return
	end
	local now = Layouts.InUse()
	local name = now and now.name
	local before = ns.db.layoutInUse
	if not name or name == before then
		ns.db.layoutInUseBy = ns.CharacterKey()
		return
	end
	-- (Account-wide, but a Button Layout is each character's: a layout left by another character, seen at this
	-- one's login, keeps and puts back places and look only, never this character's pick.)
	local mine = ns.db.layoutInUseBy == nil or ns.db.layoutInUseBy == ns.CharacterKey()
	if before then
		Layouts.Keep(before, mine)
	end
	local moved = PutBack(name, mine)
	ns.db.layoutInUse = name
	ns.db.layoutInUseBy = ns.CharacterKey()
	ns.Log("ui", "layouts: %s in use (was %s)%s", name, tostring(before), moved and ", FamiliarPad's places put back" or "")
	ns.Send("LAYOUT_CHANGED", name)
end

part.On("EDIT_MODE_LAYOUTS_UPDATED", function()
	Layouts.Follow()
	ns.Send("EDIT_LAYOUTS_UPDATED") -- (the game's frames have moved: Edit Mode's boxes follow, UI/EditPanel.lua)
end)
function part.Enable()
	Layouts.Follow()
end

-- Switching: the game's own call. Out of a fight only; returns true or nil and why not.
function Layouts.Use(index)
	if InCombatLockdown() then
		return nil, "in combat"
	end
	if not (C_EditMode and C_EditMode.SetActiveLayout) then
		return nil, "no C_EditMode"
	end
	local _, active = Layouts.List()
	if index == active then
		return true
	end
	if ns.db.layoutInUse then
		Layouts.Keep(ns.db.layoutInUse)
	end
	C_EditMode.SetActiveLayout(index)
	ns.Log("ui", "layouts: switch to %d", index)
	Layouts.Follow() -- (the game says so again with EDIT_MODE_LAYOUTS_UPDATED: then nothing changes)
	return true
end

-- Writing the layouts back, presets first, as the game's Edit Mode saves them (its SaveLayouts).
local function Write(saved, active)
	local all = { activeLayout = active, layouts = ns.CopyTable(Presets()) }
	for _, layout in ipairs(saved.layouts or {}) do
		table.insert(all.layouts, layout)
	end
	C_EditMode.SaveLayouts(all)
end

local function Taken(name)
	for _, entry in ipairs((Layouts.List())) do
		if entry.name == name then
			return true
		end
	end
	return false
end

-- Why a name can't be used, in the game's words, or nil.
function Layouts.NameProblem(name)
	if type(name) ~= "string" or not name:match("%S") or (C_EditMode.IsValidLayoutName and not C_EditMode.IsValidLayoutName(name)) then
		return Game("HUD_EDIT_MODE_ERROR_ENTER_NAME", "Enter a name for this layout")
	end
	if Taken(name) then
		return Game("HUD_EDIT_MODE_ERROR_DUPLICATE_NAME", "A layout with that name already exists")
	end
end

local function Most()
	return Constants and Constants.EditModeConsts and Constants.EditModeConsts.EditModeMaxLayoutsPerType or 5
end

-- Where a new layout goes: the kind (account, else this character's once the account's are full: the limit is
-- per kind) and its place in the saved list (the game keeps account layouts before character ones). Or nil and
-- why not, in the game's words, when both are full. The game drops a sixth account layout without a word
-- (the author's game, 18 Dec: New Layout did nothing with five), so a new one is never sent past the limit.
function Layouts.Slot(saved)
	saved = saved or (C_EditMode and C_EditMode.GetLayouts and C_EditMode.GetLayouts()) or {}
	local account, character = Enum.EditModeLayoutType.Account, Enum.EditModeLayoutType.Character
	local counts, at = { [account] = 0, [character] = 0 }, 1
	for index, layout in ipairs(saved.layouts or {}) do
		counts[layout.layoutType] = (counts[layout.layoutType] or 0) + 1
		if layout.layoutType == account then
			at = index + 1
		end
	end
	if counts[account] < Most() then
		return account, at
	elseif character and counts[character] < Most() then
		return character, #(saved.layouts or {}) + 1
	end
	local text = Game("HUD_EDIT_MODE_ERROR_MAX_ACCOUNT_LAYOUTS", "You can only have %d account layouts.")
	return nil, (text:gsub("%%d", tostring(Most()), 1))
end

-- Whether a new layout fits: true, or nil and why not, in the game's words.
function Layouts.Room()
	local kind, full = Layouts.Slot()
	if not kind then
		return nil, full
	end
	return true
end

-- Edit Mode's Save put the game's pieces into a layout and switched to it (Core/Pieces.lua
-- SaveGameLayout): FamiliarPad's own places, as saved, are that layout's, never the ones it kept for
-- it before.
--
-- And the one the game really has in use too, if the switch didn't land (yet): at the next login the
-- game names that one, and the places put back for it must be these, not the ones from before the
-- save (the author's game, 18 Dec: the bar went back after a /reload). If the switch lands later, the
-- event's Follow puts the same places back.
function Layouts.Adopt(name)
	if not name then
		return
	end
	ns.db.layoutInUse = name
	ns.db.layoutInUseBy = ns.CharacterKey()
	Layouts.Keep(name)
	local now = Layouts.InUse()
	if now and now.name ~= name then
		ns.db.layoutInUse = now.name
		Layouts.Keep(now.name)
		ns.Log("ui", "layouts: saved into %s, but %s is in use: its places are these too", name, now.name)
	end
end

-- A new saved layout, account-wide (this character's once the account's five are full): a copy of the one in use (copy), else of the first preset. Named
-- "<name> Copy" or "Layout n", made unique. Switches to it. Returns its name, or nil and why not.
function Layouts.New(copy)
	if InCombatLockdown() then
		return nil, "in combat"
	end
	if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts) then
		return nil, "no C_EditMode"
	end
	local saved = C_EditMode.GetLayouts()
	local presets = Presets()
	local kind, at = Layouts.Slot(saved)
	if not kind then
		return nil, at
	end
	local from = copy and Layouts.InUse() or { layout = presets[1], name = "Layout" }
	if not (from and from.layout) then
		return nil, "nothing to copy"
	end
	local name
	if copy then
		name = from.name .. " Copy"
		local n = 2
		while Taken(name) do
			name, n = ("%s Copy %d"):format(from.name, n), n + 1
		end
	else
		local n = #saved.layouts + 1
		name = "Layout " .. n
		while Taken(name) do
			n = n + 1
			name = "Layout " .. n
		end
	end
	local layout = ns.CopyTable(from.layout)
	layout.layoutType = kind
	layout.layoutName = name
	saved.layouts = saved.layouts or {}
	table.insert(saved.layouts, at, layout)
	if ns.db.layoutInUse then
		Layouts.Keep(ns.db.layoutInUse)
	end
	Layouts.Keep(name) -- (FamiliarPad's places come along as they are now)
	Write(saved, saved.activeLayout)
	local index = #presets + at
	if C_EditMode.OnLayoutAdded then
		C_EditMode.OnLayoutAdded(index, true, false)
	end
	-- (And used: in the game, New Layout left the old one in use, seen 17 Dec, though the game's MakeNewLayout
	-- asks OnLayoutAdded to activate it. SetActiveLayout is what the game's own SelectLayout calls.)
	if C_EditMode.SetActiveLayout then
		C_EditMode.SetActiveLayout(index)
	end
	ns.Log("ui", "layouts: new %s (%s)", name, copy and "copy" or "new")
	Layouts.Follow()
	return name
end

-- An imported Screen Layout (Core/ScreenLayouts.lua): a new layout named name (account, else this character's), the first preset with
-- the given pieces in place of its own, kept after the last account one. Not switched to. True, or nil and why.
function Layouts.Add(name, systems)
	if InCombatLockdown() then
		return nil, "in combat"
	end
	if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts) then
		return nil, "no C_EditMode"
	end
	local room, full = Layouts.Room()
	if not room then
		return nil, full
	end
	local problem = Layouts.NameProblem(name)
	if problem then
		return nil, problem
	end
	local saved = C_EditMode.GetLayouts()
	local presets = Presets()
	local layout = ns.CopyTable(presets[1] or { systems = {} })
	layout.systems = layout.systems or {}
	for _, system in ipairs(systems or {}) do
		local found = false
		for index, own in ipairs(layout.systems) do
			if own.system == system.system and own.systemIndex == system.systemIndex then
				layout.systems[index], found = ns.CopyTable(system), true
			end
		end
		if not found then
			table.insert(layout.systems, ns.CopyTable(system))
		end
	end
	local kind, at = Layouts.Slot(saved)
	layout.layoutType = kind
	layout.layoutName = name
	saved.layouts = saved.layouts or {}
	table.insert(saved.layouts, at, layout)
	-- (The one in use keeps its index: it moves down one if it was a saved one after this.)
	local active = saved.activeLayout
	if active and active >= #presets + at then
		active = active + 1
	end
	Write(saved, active)
	if C_EditMode.OnLayoutAdded then
		C_EditMode.OnLayoutAdded(#presets + at, false, false)
	end
	ns.Log("ui", "layouts: added %s", name)
	return true
end

local function Saved(index)
	local saved = C_EditMode.GetLayouts()
	local layout = saved.layouts and saved.layouts[index - #Presets()]
	return saved, layout
end

function Layouts.Rename(index, name)
	if InCombatLockdown() then
		return nil, "in combat"
	end
	local saved, layout = Saved(index)
	if not layout then
		return nil, "a preset can't be renamed"
	end
	if layout.layoutName == name then
		return name
	end
	local problem = Layouts.NameProblem(name)
	if problem then
		return nil, problem
	end
	local old = layout.layoutName
	layout.layoutName = name
	Write(saved, saved.activeLayout)
	ns.db.layoutPlaces[name], ns.db.layoutPlaces[old] = ns.db.layoutPlaces[old], nil
	ns.ScreenLayouts.Renamed(old, name)
	if ns.db.layoutInUse == old then
		ns.db.layoutInUse = name
	end
	ns.Log("ui", "layouts: rename %s to %s", tostring(old), name)
	return name
end

function Layouts.Delete(index)
	if InCombatLockdown() then
		return nil, "in combat"
	end
	local saved, layout = Saved(index)
	if not layout then
		return nil, "a preset can't be deleted"
	end
	table.remove(saved.layouts, index - #Presets())
	Write(saved, saved.activeLayout)
	if C_EditMode.OnLayoutDeleted then
		C_EditMode.OnLayoutDeleted(index)
	end
	ns.db.layoutPlaces[layout.layoutName] = nil
	ns.ScreenLayouts.Deleted(layout.layoutName)
	if ns.db.layoutInUse == layout.layoutName then
		ns.db.layoutInUse = nil -- (gone: the next one in use keeps the places as they are)
	end
	ns.Log("ui", "layouts: delete %s", tostring(layout.layoutName))
	Layouts.Follow()
	return true
end
