-- The saved settings' version (the restructure's step B3, project plan "FamiliarPad restructure", 12 Dec).
-- FamiliarPadDB.version and FamiliarPadCharDB.version say which numbered step a saved file has had. At
-- load, before the defaults are filled in (Core/Init.lua), each step it hasn't had runs once, in order,
-- and the number is written. A change to how a setting is kept (a renamed key, a new shape) is a new
-- step here, so a player's file from any older copy keeps its settings.
--
--   ns.SETTINGS_VERSION    the newest step this copy knows
--   ns.UPGRADES[n]         { account = fn(db), char = fn(char) }: step n, either half may be missing
--   ns.Upgrade(db, char, freshDB, freshChar)   called by Core/Init.lua with the saved tables
--
-- A new install starts at the newest step (nothing to upgrade). A file from a newer copy than this one
-- is left as it is (no step runs, its number stays) and the player is told once, at login.

local _, ns = ...

local part = ns.Part("Upgrade", { always = "saved settings: an older or newer file is read in both modes" })

ns.UPGRADES = {
	-- 1 (12 Dec): the first numbered step. It only writes the number.
	[1] = {},
	-- 2 (13 Dec): the key owner (Core/KeyOwner.lua) is On for everyone (the author, 12 Dec: "This will be
	-- default"). A file saved with it Off is put back to the default, which is On.
	[2] = { account = function(db)
		if type(db.dev) == "table" and db.dev.keyOwner == false then
			db.dev.keyOwner = nil
		end
	end },
	-- 3 (14 Dec): the game settings FamiliarPad holds go into one ledger (Core/Ledger.lua, the lifecycle's
	-- step 5): the nameplates' before-values, the ring sticks' and the camera's. Each is taken as still held
	-- (the game has FamiliarPad's value), so Gamepad mode off puts the game's back.
	[3] = { account = function(db)
		local held = type(db.held) == "table" and db.held or {}
		local function Move(cvar, before, who)
			if before ~= nil and held[cvar] == nil then
				held[cvar] = { before = before, by = { [who] = true }, out = false }
			end
		end
		local plates = type(db.nameplates) == "table" and db.nameplates
		if plates and type(plates.before) == "table" then
			if plates.started then
				for cvar, before in pairs(plates.before) do
					Move(cvar, before, "nameplates")
				end
			end
			plates.before = nil
		end
		Move("GamePadStickAxisButtons", db.stickButtonsBefore, "ring sticks")
		db.stickButtonsBefore = nil
		if type(db.ringCameraBefore) == "table" then
			for cvar, before in pairs(db.ringCameraBefore) do
				Move(cvar, before, "camera")
			end
		end
		db.ringCameraBefore = nil
		db.held = held
	end },
	-- 4 (14 Dec): Immersion Mode's game settings go into the ledger too, taken as still held (the ledger
	-- puts each in the file the game's answer chooses, at login).
	[4] = { char = function(char)
		local immersion = type(char.immersion) == "table" and char.immersion
		if immersion and type(immersion.cvars) == "table" then
			char.held = type(char.held) == "table" and char.held or {}
			for cvar, before in pairs(immersion.cvars) do
				if char.held[cvar] == nil then
					char.held[cvar] = { before = before, by = { immersion = true }, out = false }
				end
			end
			immersion.cvars = nil
		end
	end },
	-- 5 (14 Dec): the shoulders' stand-in keys (GamePadEmulateCtrl / Shift / Alt, Core/Targeting.lua) go into
	-- the ledger, taken as still held.
	[5] = { account = function(db)
		if type(db.emulateBefore) == "table" then
			db.held = type(db.held) == "table" and db.held or {}
			for cvar, before in pairs(db.emulateBefore) do
				if db.held[cvar] == nil then
					db.held[cvar] = { before = before, by = { shoulders = true }, out = false }
				end
			end
		end
		db.emulateBefore = nil
	end },
	-- 6 (16 Dec): the bar becomes a bar layout (Core/BarLayouts.lua). Cross, Row and Compact are read from
	-- bar.layout as before; Cross or Row with Show All Bars Off becomes a bar layout of the player's own that
	-- draws the same (each group only while its set is held), picked for the account.
	[6] = { account = function(db)
		local bar = type(db.bar) == "table" and db.bar
		if not (bar and bar.all == false and bar.layout ~= "compact") then
			return
		end
		local key = bar.layout == "row" and "row" or "cross"
		local layout = ns.BarLayouts.Validate(ns.BarLayouts.HeldOnly(key))
		if not layout then
			return
		end
		local name = (key == "row" and "Row" or "Cross") .. " (Custom)"
		db.barLayouts = type(db.barLayouts) == "table" and db.barLayouts or {}
		db.barLayouts[name] = db.barLayouts[name] or layout
		db.barLayoutPick = name
		bar.all = true
	end },
	-- 7 (17 Dec): Bar Frame leaves the art gallery for the Diamond Frame, and the experience bar leaves bar
	-- layouts. A saved bar layout's Bar Frame pieces become Diamond Frames (an imported code is carried over
	-- as it is read, Core/BarLayouts.lua M.ART_RENAMED); its old choice of experience bar goes. A hold of
	-- Experience Bar › Show in force is dropped with the setting left as it shows now: nothing flips.
	[7] = { account = function(db)
		for _, layout in pairs(type(db.barLayouts) == "table" and db.barLayouts or {}) do
			if type(layout) == "table" then
				layout.experience = nil
				for _, piece in ipairs(type(layout.pieces) == "table" and layout.pieces or {}) do
					if type(piece) == "table" and piece.kind == "art" and ns.BarLayouts.ART_RENAMED[piece.art] then
						piece.art = ns.BarLayouts.ART_RENAMED[piece.art]
						piece.flip = nil
					end
				end
			end
		end
		if type(db.barHolds) == "table" then
			db.barHolds.experienceBar = nil
		end
	end },
}
ns.SETTINGS_VERSION = #ns.UPGRADES

local newer -- the newer number met at load, for the line at login

local function Steps(saved, half, fresh)
	if fresh then
		saved.version = ns.SETTINGS_VERSION
		return
	end
	local at = tonumber(saved.version) or 0
	if at > ns.SETTINGS_VERSION then
		newer = math.max(newer or 0, at)
		return
	end
	for step = at + 1, ns.SETTINGS_VERSION do
		local fn = ns.UPGRADES[step][half]
		if fn then
			fn(saved)
		end
		saved.version = step
		ns.Log("state", "settings (%s) upgraded to step %d", half, step)
	end
end

function ns.Upgrade(db, char, freshDB, freshChar)
	Steps(db, "account", freshDB)
	Steps(char, "char", freshChar)
end

part.On("PLAYER_LOGIN", function()
	if newer then
		ns.Print("your saved settings come from a newer FamiliarPad (settings %d; this copy knows %d): they are kept as they are.",
			newer, ns.SETTINGS_VERSION)
	end
end)
