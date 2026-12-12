-- Reset (spec "Home, Your Buttons, All Actions, Reset", part F; mockup section 4, OK'd by the author
-- 11 Dec 4:51 PM CT) and the from-to box of part E (Copy From Another Spec, Profiles' Copy).
--  1. Every settings tab ends with a Reset <Tab> row that says how many of its settings differ
--     from their default. A setting that differs has a small gold dot before its name.
--  2. The Reset row opens a box listing each changed setting, from your value to the default.
--     Cross resets them, Circle cancels. Nothing else changes. Triangle's Reset To Default on a
--     single row stays.
--  3. Profiles has Reset Everything, done by holding Cross until the hold ring fills. It first
--     saves the setup as the profile Before Reset (its settings, this character's binds in every
--     spec, rings and layout), then resets every setting, this character's binds in every spec,
--     its rings and the layout. Copying Before Reset in brings it all back.
--  4. Copy From Another Spec and Profiles' Copy list the buttons that change, from and to, in
--     the same box, before anything changes.
-- Done when seen in the game: change two settings on Interface › Bar; Reset Bar says 2 changed,
-- both rows have a gold dot; the box lists both; Cross: both back, nothing else moved. Reset
-- Everything: hold Cross, the ring fills; Profiles lists Before Reset; copying it brings
-- everything back.

local _, ns = ...
local UI = ns.UI

-- (Two values the same: numbers to a millionth, as a slider's steps.)
local function Same(a, b)
	if type(a) == "number" and type(b) == "number" then
		return math.abs(a - b) < 1e-6
	end
	return a == b
end

-- A setting that differs from its default (a Reset row itself never does).
function UI.RowChanged(row)
	if row.reset or row.default == nil or not (row.get and row.set) then
		return false
	end
	return not Same(row.get(), row.default)
end

-- The default in words, as the row would say it.
local function DefaultText(row)
	local saved = row.get
	row.get = function() return row.default end
	local text = UI.RowValue(row)
	row.get = saved
	return text
end

local function Resettable(page)
	local list = {}
	for _, row in ipairs(page.rows or {}) do
		if not row.reset and row.default ~= nil and row.get and row.set then
			table.insert(list, row)
		end
	end
	return list
end

local function Changed(page)
	local list = {}
	for _, row in ipairs(Resettable(page)) do
		if UI.RowChanged(row) then
			table.insert(list, row)
		end
	end
	return list
end
UI.ChangedRows = Changed

-- Puts rows back to their defaults; returns how many.
local function PutBack(rows)
	for _, row in ipairs(rows) do
		row.set(row.default)
		if row.frame then
			UI.RefreshRow(row)
		end
		ns.Log("ui", "%s: back to default (reset)", row.label)
	end
	return #rows
end

local function TabName(page)
	return page.tab and page.tab ~= "" and page.tab or page.section
end

-- The box for a tab's Reset row: the changes listed, Cross resets them.
function UI.ResetTab(page)
	local changed = Changed(page)
	if #changed == 0 then
		UI.ShowResult(page, "Every setting here is at its default.")
		return
	end
	local changes = {}
	for _, row in ipairs(changed) do
		table.insert(changes, { row.label, UI.RowValue(row), DefaultText(row) })
	end
	local name = TabName(page)
	UI.Confirm(("Reset %s?"):format(name), "These settings go back to their defaults:", "Reset", function()
		local count = PutBack(changed)
		UI.ShowResult(page, count == 1 and "1 setting is back to its default." or ("%d settings are back to their defaults."):format(count))
	end, { changes = changes, after = "Nothing else changes.", yesFirst = true })
end

-- The Reset row a tab ends with, or nil when nothing on it has a default.
function UI.ResetRow(page)
	if #Resettable(page) == 0 or page.noReset then
		return nil
	end
	local name = TabName(page)
	return {
		label = "Reset " .. name, kind = "text", reset = true, openLabel = "Reset",
		get = function()
			local count = #Changed(page)
			return count == 0 and "Nothing changed" or (count .. " changed \226\128\186")
		end,
		open = function() UI.ResetTab(page) end,
		about = "Puts every setting on this tab back to how FamiliarPad came. The gold dots mark the settings you have changed; the box lists them before anything changes. Your binds, and other tabs, stay as they are.",
	}
end

-- Every page's rows, built if not yet, each with its place: "Section › Tab › Label".
local function EveryRow()
	local list = {}
	for _, page in ipairs(UI.pages) do
		if (not page.hidden or page.settings) and page.Build then -- (settings: a tab opened from a row, Chat Rules)
			if UI.BuildPage then
				UI.BuildPage(page)
			end
			for _, row in ipairs(Resettable(page)) do
				table.insert(list, { key = page.section .. " › " .. TabName(page) .. " › " .. row.label, row = row, page = page })
			end
		end
	end
	return list
end

-- The settings that differ from their defaults, by place, for a profile (Before Reset).
function UI.SettingsSnapshot()
	local values = {}
	for _, each in ipairs(EveryRow()) do
		if UI.RowChanged(each.row) then
			values[each.key] = each.row.get()
		end
	end
	return values
end

-- Puts saved settings back (a profile with settings: Before Reset). Each by its place; one that
-- isn't there any more is left.
function UI.ApplySettings(values)
	if type(values) ~= "table" then
		return 0
	end
	local count = 0
	for _, each in ipairs(EveryRow()) do
		local value = values[each.key]
		if value ~= nil then
			each.row.set(value)
			if each.row.frame then
				UI.RefreshRow(each.row)
			end
			count = count + 1
		end
	end
	return count
end
ns.ApplySettings = UI.ApplySettings

-- Reset Everything (Profiles): saves Before Reset, then every setting, this character's binds in
-- every spec, its rings and the layout back to how FamiliarPad came.
function UI.ResetEverything()
	if InCombatLockdown() then
		return false, "Reset Everything waits for the fight to end."
	end
	local snapshot = ns.Snapshot()
	snapshot.settings = UI.SettingsSnapshot()
	snapshot.allBinds = ns.CopyTable(ns.char.binds)
	snapshot.owner = ns.CharacterKey and ns.CharacterKey() or nil
	ns.db.profiles[ns.BEFORE_RESET] = snapshot
	local rows = {}
	for _, each in ipairs(EveryRow()) do
		if UI.RowChanged(each.row) then
			table.insert(rows, each.row)
		end
	end
	local settings = PutBack(rows)
	ns.ResetSetup()
	ns.Log("ui", "reset everything: %d settings, binds in every spec, rings, layout (saved as %s first)", settings, ns.BEFORE_RESET)
	return true
end

-- The buttons a copy changes, as the box lists them: { keys (and which), from, to }.
function UI.BindChanges(binds)
	local changes = {}
	local now = ns.Binds()
	local function Text(action)
		return action and ns.ActionText(action) or "Not Bound"
	end
	for _, layer in ipairs(ns.BIND_LAYERS) do
		local spots = {}
		for spot in pairs(now[layer] or {}) do spots[spot] = true end
		for spot in pairs(type(binds) == "table" and type(binds[layer]) == "table" and binds[layer] or {}) do spots[spot] = true end
		local ordered = {}
		for spot in pairs(spots) do table.insert(ordered, spot) end
		table.sort(ordered, function(a, b) return (ns.SPOT[a] and ns.SPOT[a].index or 99) < (ns.SPOT[b] and ns.SPOT[b].index or 99) end)
		for _, spot in ipairs(ordered) do
			local old = now[layer][spot] or {}
			local new = type(binds) == "table" and type(binds[layer]) == "table" and binds[layer][spot] or {}
			for _, which in ipairs(ns.WHICH) do
				if type(new) == "table" and ns.ActionKey(old[which]) ~= ns.ActionKey(new[which]) then
					local label = ns.BindKeys(layer, spot) .. (which ~= "combat" and (" · " .. ns.WHICH_SAID[which]) or "")
					table.insert(changes, { label, Text(old[which]), Text(new[which]) })
				end
			end
		end
	end
	return changes
end
