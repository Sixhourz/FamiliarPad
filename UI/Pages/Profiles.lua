-- Profiles: the profile in use (this character's spec), saving it, copying a saved one in
-- (with Undo), sharing as text, importing, and Reset To Default. (Core/Profiles.lua.)

local _, ns = ...
local UI = ns.UI

local pick -- the saved profile Copy Profile points at

local function Names()
	local names = {}
	for name in pairs(ns.db.profiles) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

local function Choices()
	local list = {}
	for _, name in ipairs(Names()) do
		table.insert(list, { name, name })
	end
	if #list == 0 then
		list[1] = { "", "None Saved" }
	end
	return list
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
	section = "Profiles",
	tab = "Profiles",
	title = "Profiles",
	sub = "Binds, rings and screen setup are kept together. Each spec has its own, used automatically.",
	hints = { { "dpad", "Change" }, { "bottom", "Choose" }, { "right", "Back" }, { "left", "Delete" },
		{ "lbrb", "Section" } },
	Show = function(page)
		RefreshAll(page)
	end,
	Build = function(page, frame)
		local copy = {
			label = "Copy Profile", kind = "choice", choicesFn = Choices, choices = Choices(),
			get = function()
				local names = Names()
				if not (pick and ns.db.profiles[pick]) then
					pick = names[1] or ""
				end
				return pick
			end,
			set = function(value) pick = value end,
			open = function()
				if pick and ns.db.profiles[pick] and ns.CopyProfile(pick) then
					ns.Print("Copied %s into %s. Undo puts back what was there.", pick, ns.ProfileName())
				end
				RefreshAll(page)
			end,
			clear = function()
				if pick and ns.db.profiles[pick] then
					ns.DeleteProfile(pick)
					ns.Print("Deleted the saved profile %s.", pick)
					pick = nil
				end
				RefreshAll(page)
			end,
			about = "{dpadlr} picks a saved profile; {bottom} copies every bind, ring and screen setting from it into the profile in use. Undo puts back what was there, for 10 minutes. {left} deletes the saved profile picked.",
		}
		UI.StandardPage(page, frame, {
			{
				{ "This profile", {
					{ label = "In Use", kind = "text", get = function() return ns.ProfileName() end,
						about = "The profile in use: this character and spec. Each spec keeps its own binds, and Padline switches with the spec." },
					{ label = "Save As Profile", kind = "text", get = function() return #Names() .. " saved" end,
						open = function()
							ns.Print("Saved as %s.", ns.SaveProfile(ns.ProfileName()))
							RefreshAll(page)
						end,
						about = "Keeps a copy of the profile in use under its name, so any character can copy it." },
					copy,
					{ label = "Undo", kind = "text", get = function() return ns.CanUndo() and "Up to 10 minutes" or "Nothing to undo" end,
						open = function()
							if ns.UndoProfile() then
								ns.Print("Put back what was there before.")
							end
							RefreshAll(page)
						end,
						about = "Puts back the profile as it was before the last Copy Profile, Import or Reset To Default." },
				} },
			},
			{
				{ "Share", {
					{ label = "Copy To Clipboard", kind = "text", get = function() return "Text" end,
						open = function()
							UI.ShowText("Share: " .. ns.ProfileName(), ns.ProfileText(ns.Snapshot()))
						end,
						about = "The profile in use as text, to paste to a friend or keep somewhere safe." },
					{ label = "Import", kind = "text", get = function() return "Paste" end,
						open = function()
							UI.AskText("Import a profile", "Paste a Padline profile's text, then {bottom} (or Enter).", function(text)
								local snapshot, why = ns.ReadProfileText(text)
								if not snapshot then
									ns.Print("Not imported: %s.", why)
									return
								end
								local name = "Imported " .. date("%d %b %H:%M")
								ns.db.profiles[name] = snapshot
								pick = name
								ns.Print("Imported as %s. Copy Profile puts it into the profile in use.", name)
								RefreshAll(page)
							end)
						end,
						about = "Reads a profile someone shared. It is kept as a saved profile; Copy Profile puts it into use. Only actions Padline knows are kept." },
				} },
				{ "Defaults", {
					{ label = "Reset To Default", kind = "text", get = function() return "Game's own buttons" end,
						open = function()
							if ns.ResetProfile() then
								ns.Print("Every button is the game's own again. Undo puts your binds back.")
							end
							RefreshAll(page)
						end,
						about = "Takes every bind off this spec, so each button does what the game does without Padline. Undo puts them back for 10 minutes." },
				} },
			},
		})
	end,
})
