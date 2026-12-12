-- Profiles: the profile in use (this character's spec), saving it, copying a saved one in
-- (with Undo), sharing as text and importing. (Core/Profiles.lua.) Reset Keybindings and Copy
-- From Another Spec are under Keybindings › Config; their Undo is here.

local _, ns = ...
local UI = ns.UI

local pick -- the saved profile the Saved Profile row points at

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
	Show = function(page)
		RefreshAll(page)
	end,
	Build = function(page, frame)
		local copy = {
			-- (Named for the thing, the saved profile picked; Cross copies it in, Square deletes it:
			-- a delete under a row called Copy was hard to find; group 6 review.)
			label = "Saved Profile", kind = "choice", choicesFn = Choices, choices = Choices(), openLabel = "Copy",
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
					RefreshAll(page)
					UI.ShowResult(page, ("Copied %s into %s. Undo puts back what was there."):format(pick, ns.ProfileName()))
					return
				end
				RefreshAll(page)
			end,
			-- (Deleting a saved profile can't be undone, so it asks first in FamiliarPad's one dialog,
			-- Cancel first; redesign group 6. What happened shows in the result line.)
			clearLabel = "Delete",
			clear = function()
				local name = pick
				if not (name and ns.db.profiles[name]) then
					return
				end
				UI.Confirm("Delete Profile", ("Delete the saved profile %s? This can't be undone."):format(name), "Delete", function()
					ns.DeleteProfile(name)
					pick = nil
					RefreshAll(page)
					UI.ShowResult(page, ("Deleted the saved profile %s."):format(name))
				end)
			end,
			about = "{dpadlr} picks a saved profile; {bottom} Copy puts every bind, ring and screen setting from it into the profile in use. Undo puts back what was there, for 10 minutes. {left} deletes the saved profile picked, after asking.",
		}
		UI.StandardPage(page, frame, {
			{
				{ "This profile", {
					{ label = "In Use", kind = "text", get = function() return ns.ProfileName() end,
						about = "The profile in use: this character and spec. Each spec keeps its own binds, and FamiliarPad switches with the spec." },
					{ label = "Save As Profile", kind = "text", get = function() return #Names() .. " saved" end,
						open = function()
							local saved = ns.SaveProfile(ns.ProfileName())
							RefreshAll(page)
							UI.ShowResult(page, ("Saved as %s."):format(saved))
						end,
						about = "Keeps a copy of the profile in use under its name, so any character can copy it." },
					copy,
					{ label = "Undo", kind = "text", get = function() return ns.CanUndo() and "Up to 10 minutes" or "Nothing to undo" end,
						open = function()
							local undone = ns.UndoProfile()
							RefreshAll(page)
							if undone then
								UI.ShowResult(page, "Put back what was there before.")
							end
						end,
						about = "Puts back the profile as it was before the last Copy (Saved Profile), or the last Copy From Another Spec or Reset Keybindings under Keybindings › Config." },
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
							UI.AskText("Import a profile", "Paste a FamiliarPad profile's text, then {bottom} (or Enter).", function(text)
								local snapshot, why = ns.ReadProfileText(text)
								if not snapshot then
									UI.ShowResult(page, ("Not imported: %s."):format(why))
									return
								end
								local name = "Imported " .. date("%d %b %H:%M")
								ns.db.profiles[name] = snapshot
								pick = name
								RefreshAll(page)
								UI.ShowResult(page, ("Imported as %s. Saved Profile, then Copy, puts it into the profile in use."):format(name))
							end)
						end,
						about = "Reads a profile someone shared. It is kept as a saved profile; Saved Profile, then Copy, puts it into use. Only actions FamiliarPad knows are kept." },
				} },
			},
		})
	end,
})
