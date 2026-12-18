-- Edit Mode's Save, then a /reload: the bar stays where it was put. In the author's game (18 Dec) the
-- game's layouts were full (five account layouts) and a preset was in use: Save's "FamiliarPad" copy was
-- a sixth, which the game never kept, so at the next login the game named the preset again and
-- FamiliarPad put back the places it had for the preset, from before the move.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
end

function Run(ns)
	local EM, Layouts = ns.UI.EditMode, ns.Layouts
	local account, character = Enum.EditModeLayoutType.Account, Enum.EditModeLayoutType.Character

	-- The game keeps at most five layouts of a kind: a sixth account one is dropped, and the layout in
	-- use stays as it was if it was that one (seen: the game's edit-mode cache held five, no FamiliarPad).
	local save, stays = C_EditMode.SaveLayouts, false
	C_EditMode.SaveLayouts = function(info)
		local kept, counts, dropped = {}, {}, {}
		for index, layout in ipairs(info.layouts) do
			if index > 2 then
				counts[layout.layoutType] = (counts[layout.layoutType] or 0) + 1
				if counts[layout.layoutType] > 5 then
					dropped[index] = true
				end
			end
			if not dropped[index] then
				table.insert(kept, layout)
			end
		end
		local active = info.activeLayout
		if dropped[active] or stays then
			active = MOCK.editModeLayouts.activeLayout
		end
		return save({ activeLayout = active, layouts = kept })
	end
	local set = C_EditMode.SetActiveLayout
	C_EditMode.SetActiveLayout = function(index)
		if index > 2 + #MOCK.editModeLayouts.layouts then
			return -- (no such layout: nothing changes)
		end
		return set(index)
	end
	local add = C_EditMode.OnLayoutAdded
	C_EditMode.OnLayoutAdded = function(index, activate, ...)
		return add(index, activate and index <= 2 + #MOCK.editModeLayouts.layouts, ...)
	end

	-- (The game's pad bar is an Edit Mode piece, system 30: Save sends its place with the bar's.)
	local standIn = not ns.Game.Bar()
	local gameBar = ns.Game.Bar() or CreateFrame("Frame", "GamepadMainActionBarFrame", UIParent)
	gameBar.system = 30

	local function Full()
		local layouts = {}
		for _, name in ipairs({ "Wide Screen", "Mine", "Raid", "Solo", "Gamepad PC" }) do
			table.insert(layouts, { layoutName = name, layoutType = account, systems = {} })
		end
		return { activeLayout = 2, layouts = layouts } -- (the second preset in use)
	end
	local function Bar()
		for _, piece in ipairs(EM.State().pieces) do
			if piece.id == "bar" then return piece end
		end
	end
	-- The game's layout in use after a login: what it kept.
	local function Reload()
		MOCK.Flush()
		Layouts.Follow()
		MOCK.Flush()
	end
	-- Edit Mode: pick the bar up, move it right by dx, Save.
	local function MoveBar(dx)
		EM.Enter()
		local state = EM.State()
		state.at = Bar()
		MOCK.Pad("PAD1")
		EM.MoveBy(dx, 0, true)
		MOCK.Pad("PAD1")
		EM.Save()
		MOCK.Flush()
	end

	MOCK.editModeLayouts = Full()
	ns.db.layoutInUse = nil
	ns.db.layoutPlaces = {}
	ns.db.bar.at = { x = 0, y = 22 }
	Reload()
	equal(ns.db.layoutInUse, "Classic", "set up: the preset in use is followed")
	Layouts.Keep("Classic") -- (the places FamiliarPad has for it: the bar at 0)

	MoveBar(200)
	local x = ns.db.bar.at and ns.db.bar.at.x
	check(x and x > 150, "set up: the bar moved right")
	local accounts, copy = 0, nil
	for _, layout in ipairs(MOCK.editModeLayouts.layouts) do
		if layout.layoutType == account then accounts = accounts + 1 end
		if layout.layoutName == "FamiliarPad" then copy = layout end
	end
	equal(accounts, 5, "no sixth account layout")
	equal(copy and copy.layoutType, character, "the FamiliarPad copy is this character's, where there is room")
	equal(Layouts.InUse() and Layouts.InUse().name, "FamiliarPad", "and the game has it in use")
	Reload()
	equal(ns.db.bar.at and ns.db.bar.at.x, x, "after a /reload the bar is where it was put")

	-- If the game doesn't switch at all, the places FamiliarPad keeps for the layout it does have in use
	-- are the saved ones, so the next login puts nothing old back.
	MOCK.editModeLayouts = Full()
	ns.db.layoutInUse = nil
	ns.db.layoutPlaces = {}
	ns.db.bar.at = { x = 0, y = 22 }
	Reload()
	Layouts.Keep("Classic")
	C_EditMode.SetActiveLayout, stays = function() end, true
	local added = C_EditMode.OnLayoutAdded
	C_EditMode.OnLayoutAdded = function(index) return added(index, false) end
	MoveBar(200)
	x = ns.db.bar.at and ns.db.bar.at.x
	check(x and x > 150, "the switch didn't land: the bar stays where it was put")
	equal(ns.db.layoutInUse, "Classic", "the switch didn't land: FamiliarPad follows the one in use")
	Reload()
	equal(ns.db.bar.at and ns.db.bar.at.x, x, "after a /reload the bar is still where it was put")

	-- Both kinds full: nothing is added, and the player is told in the game's words.
	C_EditMode.SetActiveLayout, C_EditMode.OnLayoutAdded, stays = set, added, false
	local all = Full()
	for _, name in ipairs({ "C1", "C2", "C3", "C4", "C5" }) do
		table.insert(all.layouts, { layoutName = name, layoutType = character, systems = {} })
	end
	MOCK.editModeLayouts = all
	local name, why = ns.SaveGameLayout({ { TargetFrame, 10, 10 } })
	equal(name, nil, "both kinds full: not saved")
	contains(why, "5", "and why, with the game's limit")
	equal(#MOCK.editModeLayouts.layouts, 10, "nothing added")

	C_EditMode.SaveLayouts, C_EditMode.SetActiveLayout, C_EditMode.OnLayoutAdded = save, set, add
	MOCK.editModeLayouts = { activeLayout = 1, layouts = {} }
	if standIn then
		_G.GamepadMainActionBarFrame = nil
	end
end
