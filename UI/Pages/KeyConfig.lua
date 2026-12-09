-- Keybindings › Config: how the buttons behave, and this spec's buttons as a whole (the author,
-- 9 Dec: "they're 2 tabs. Config + Binds"). Board D3. What is on each button is the Binds tab.
--   Hold Time: how long a press is before it is a Hold (it was under Your Controller).
--   Out of Combat Buttons: off, no button uses its Out of Combat action; they stay saved.
--   Copy From Another Spec: this spec gets the other spec's buttons, as Padline saved them.
--   Reset To Default: every bind off this spec (it was under Profiles).
-- The last two change every button at once. There is no question first: Profiles › Undo puts
-- back what was there, for 10 minutes, and the row says so.

local _, ns = ...
local UI = ns.UI

local pick -- the spec Copy From Another Spec points at

-- The other specs that have a button saved: { group, name }.
local function Others()
	local list = {}
	for group, binds in pairs(ns.char.binds or {}) do
		if group ~= ns.TalentGroup() and type(binds) == "table" then
			local some = false
			for _, spots in pairs(binds) do
				some = some or (type(spots) == "table" and next(spots) ~= nil)
			end
			if some then
				table.insert(list, { group, ns.SpecName(group) })
			end
		end
	end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	return list
end
local function Choices()
	local list = Others()
	if #list == 0 then
		list[1] = { 0, "No Other Spec Yet" }
	end
	return list
end

-- This spec's buttons become the other spec's. Returns true if they did.
function ns.CopySpec(group)
	local binds = group ~= ns.TalentGroup() and ns.char.binds and ns.char.binds[group]
	if type(binds) ~= "table" then
		return false
	end
	return ns.ApplyProfile({ binds = ns.CopyTable(binds) }, "copied spec " .. tostring(group))
end

local function RefreshAll(page)
	for _, row in ipairs(page.rows) do
		if row.choicesFn then
			row.choices = row.choicesFn()
		end
		if row.frame then
			UI.RefreshRow(row)
		end
	end
end

UI.AddPage({
	section = "Keybindings",
	tab = "Config",
	title = "Keybindings",
	sub = "How the buttons behave. What is on them is the Binds tab.",
	hints = { { "dpad", "Change" }, { "bottom", "Choose" }, { "right", "Back" }, { "top", "Reset To Default" },
		{ "ltrt", "Tab" }, { "lbrb", "Section" }, { "view", "Search" } },
	Show = function(page)
		RefreshAll(page)
	end,
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "How buttons behave", {
					{ label = "Hold Time", kind = "choice", default = 3,
						choices = { { 2, "0.4 s" }, { 3, "0.6 s" }, { 4, "0.8 s" } },
						get = function() return ns.db.holdTicks end,
						set = function(value) ns.SetHoldTicks(value) end,
						about = "How long a button is held before its Hold action fires in place of its press. Shorter: Hold actions come sooner. Longer: fewer by mistake. Changed in a fight, it takes effect once the fight ends." },
					{ label = "Out of Combat Buttons", kind = "toggle", default = true,
						get = function() return ns.db.idleButtons end,
						set = function(value) ns.SetIdleButtons(value) end,
						about = "On: a button can do something else out of a fight (a mount, food), its Out of Combat action. Off: every button does its In Combat action all the time; the Out of Combat actions stay saved." },
				} },
			},
			{
				{ "This spec's buttons", {
					{ label = "Copy From Another Spec", kind = "choice", choicesFn = Choices, choices = Choices(),
						get = function()
							local list = Others()
							local found = false
							for _, choice in ipairs(list) do
								found = found or choice[1] == pick
							end
							if not found then
								pick = list[1] and list[1][1] or 0
							end
							return pick
						end,
						set = function(value) pick = value end,
						open = function()
							if pick and pick ~= 0 and ns.CopySpec(pick) then
								ns.Print("This spec has the buttons of %s now. Profiles, Undo puts back what was there.", ns.SpecName(pick))
							end
							RefreshAll(page)
						end,
						about = "Each spec keeps its own buttons. {dpadlr} picks another spec; {bottom} puts its buttons on this one, in place of what is here. It happens at once: Profiles › Undo puts back what was there, for 10 minutes. Only what Padline saved is copied: a spell put on a button there with the spellbook's own Bind isn't known here." },
					{ label = "Reset To Default", kind = "text", get = function() return "Game's own buttons" end,
						open = function()
							if ns.ResetProfile() then
								ns.Print("Every button is the game's own again. Profiles, Undo puts your binds back.")
							end
							RefreshAll(page)
						end,
						about = "Takes every bind off this spec, so each button does what the game does without Padline. It happens at once: Profiles › Undo puts them back, for 10 minutes." },
				} },
			},
		})
	end,
})
