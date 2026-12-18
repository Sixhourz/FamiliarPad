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
			-- (The box lists the buttons that change, from and to, before anything does: spec part F.)
			open = function()
				local name = pick
				local snapshot = name and ns.db.profiles[name]
				if not snapshot then
					RefreshAll(page)
					return
				end
				local changes = UI.BindChanges(snapshot.binds or {})
				UI.Confirm(("Copy %s?"):format(name),
					#changes > 0 and "These buttons change:" or "No button changes.", "Copy", function()
						if ns.CopyProfile(name) then
							RefreshAll(page)
							UI.ShowResult(page, ("Copied %s into %s. Undo puts back what was there."):format(name, ns.ProfileName()))
							return
						end
						RefreshAll(page)
					end, { changes = changes, yesFirst = true,
						after = name == ns.BEFORE_RESET and "Its settings, rings, bar and layout come back too, and the binds of every spec."
							or "Its rings, bar and layout come in too. Undo puts back what was there, for 10 minutes." })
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
		local starter = {
			label = "Starter Set", kind = "text", openLabel = "Save", clearLabel = "Clear",
			get = function()
				local saved = ns.Starter()
				return saved and saved.from or "None"
			end,
			open = function()
				local snapshot, kept, left = ns.StarterOf(ns.Snapshot())
				local bar = type(snapshot.barLayout) == "table" and snapshot.barLayout.name
				UI.Confirm("Save Starter Set?",
					("New characters start with this spec's setup at their first login:\n\226\128\162 Button Layout: %s\n\226\128\162 Binds: %d\n\226\128\162 Left out: %d (spells, class rings, this character's macros)"):format(
						bar or "Cross", kept, left),
					"Save", function()
						ns.SaveStarter()
						RefreshAll(page)
						UI.ShowResult(page, ("Starter Set saved from %s."):format(ns.ProfileName()))
					end, { yesFirst = true,
						after = ns.Starter() and "It replaces the Starter Set saved from " .. ns.Starter().from .. "."
							or "Characters you already have keep their own." })
			end,
			clear = function()
				if not ns.Starter() then
					return
				end
				UI.Confirm("Clear Starter Set?", "New characters will start on Cross with no binds.", "Clear", function()
					ns.ClearStarter()
					RefreshAll(page)
					UI.ShowResult(page, "Starter Set cleared.")
				end)
			end,
			about = "New characters start with it at their first login: this spec's Button Layout and its binds that aren't spells (commands, special actions, items, quick chat, account macros, rings every character has). Their own spells stay where the game puts them. {bottom} saves it from the profile in use; {left} clears it, after asking. Characters you already have keep their own.",
		}
		UI.StandardPage(page, frame, {
			{
				{ "This Profile", {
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
				{ "Start Over", {
					-- (Spec part F: held, not pressed, since it changes everything; saved first as
					-- Before Reset, so it can be brought back.)
					{ label = "Reset Everything", kind = "text", get = function() return "Every setting, bind and ring \226\128\186" end,
						openLabel = "Reset",
						open = function()
							UI.Confirm("Reset Everything?",
								"FamiliarPad goes back to how it came, as on the day you installed it:\n\226\128\162 every setting, on every tab\n\226\128\162 every bind, in every spec, on this character\n\226\128\162 your rings, and where your bar, rings and Main Menu sit\n\nFirst, your setup is saved as the profile " .. ns.BEFORE_RESET .. ", so Profiles can put it all back.",
								"Reset Everything", function()
									local done, why = UI.ResetEverything()
									if not done then
										UI.ShowResult(page, why or "Nothing changed.")
										return
									end
									pick = ns.BEFORE_RESET
									RefreshAll(page)
									UI.ShowResult(page, "Everything is as FamiliarPad came. Saved Profile " .. ns.BEFORE_RESET .. ", then Copy, brings it back.")
								end, { hold = true, short = "Reset", after = "My Account rings stay: every character shares them." })
						end,
						about = "Puts every setting, this character's binds in every spec, its rings and the layout back to how FamiliarPad came. Hold {bottom} until the ring fills. It saves the profile " .. ns.BEFORE_RESET .. " first, so nothing is lost. My Account rings stay." },
				} },
			},
			{
				{ "Share", {
					{ label = "Copy To Clipboard", kind = "text", get = function() return "Show Text ›" end,
						open = function()
							UI.ShowText("Share: " .. ns.ProfileName(), ns.ProfileText(ns.Snapshot()))
						end,
						about = "The profile in use as text, to paste to a friend or keep somewhere safe.\nNeeds a keyboard: Ctrl + C copies it. On a handheld, the saved file has it: WTF\\Account\\...\\SavedVariables\\FamiliarPad.lua." },
					{ label = "Import", kind = "text", get = function() return "Paste Text ›" end,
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
						about = "Reads a profile someone shared, kept as a saved profile; Saved Profile, then Copy, puts it into use.\nNeeds a keyboard: Ctrl + V pastes it." },
				} },
				-- (Core/Starter.lua; spec "Starter Set for new characters".)
				{ "New Characters", { starter } },
			},
		})
	end,
})
