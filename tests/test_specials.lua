-- Special actions (Keybindings › Binds, the Special actions section): Interact and Jump start on
-- the game's own X and A; A on a row puts it in hand and the next button takes it (LT held picks
-- the LT layer); Mount and Eat / Drink become macros on that button; Eat / Drink follows the
-- bags; Menu leaves; X takes an action off every button.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.cached[4599] = "Cured Ham Steak"
	MOCK.cached[117] = "Tough Jerky"
	MOCK.itemTypes[4599] = { "Consumable", "Food & Drink", "", 0, 5 }
	MOCK.itemTypes[117] = { "Consumable", "Food & Drink", "", 0, 5 }
	MOCK.itemLevels[4599] = { 45, 35 }
	MOCK.itemLevels[117] = { 5, 1 }
	MOCK.cached[8952] = "Roasted Quail"
	MOCK.itemTypes[8952] = { "Consumable", "Food & Drink", "", 0, 5 }
	MOCK.itemLevels[8952] = { 55, 45 }
	MOCK.level = 40
	-- (The game's own menu buttons and mounts.)
	QuestLogMicroButton = CreateFrame("Button", nil, UIParent)
	MainMenuBarBackpackButton = CreateFrame("Button", nil, UIParent)
	C_MountJournal = {
		GetMountIDs = function() return { 6, 7, 8 } end,
		GetMountInfoByID = function(id)
			-- name, spell, icon, active, usable, source, favourite, faction only, faction, hidden, owned
			local mounts = { [6] = { "Brown Horse", true, false }, [7] = { "Pinto", true, true }, [8] = { "Swift Zhevra", false, true } }
			local mount = mounts[id]
			return mount[1], 400 + id, 132261, false, mount[2], 1, mount[3], false, nil, false, true
		end,
	}
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	UI.Open("Keybindings", "Binds")
	local page = UI.CurrentPage()
	-- Opens Special actions and its group, and picks the row.
	local function Row(group, text)
		page.side = 2 -- (Special actions is in the right column)
		for _, name in ipairs({ "Special actions", group }) do
			for index, entry in ipairs(page.list) do
				if entry.fold and entry.text == name and not entry.open then
					page.at = index
					MOCK.Pad("PAD1")
				end
			end
		end
		for index, entry in ipairs(page.list) do
			if not entry.fold and entry.text == text then
				page.at = index
				MOCK.Pad("PADDUP")
				MOCK.Pad("PADDDOWN")
				return entry
			end
		end
		error("no row " .. text)
	end
	local interact = Row("Everyday", "Interact With Target")
	check(ns.WhereBound(interact.action, interact.game):find("%(game%)"), "Interact starts on the game's own button")
	contains(page.where:GetText(), "(game)", "and its row's panel says so")

	-- Mount: A on its row, hold LT, press A.
	Row("Everyday", "Summon Random Favorite Mount")
	MOCK.Pad("PAD1")
	check(UI.QuickBind.IsOpen(), "A: the bar lights up with it in hand")
	MOCK.Triggers(true, false)
	MOCK.Pad("PAD1")
	MOCK.Triggers(false, false)
	MOCK.Advance(0.1) -- (Quick Bind leaves once every button is up)
	MOCK.Flush()
	local bind = ns.GetBind("LT", "bottom")
	equal(bind and bind.idle and bind.idle.name, "MOUNT", "LT + A gets the mount as its Out of Combat action")
	local button = _G["FamiliarPadButton" .. ns.SPOT.bottom.index]
	-- (Never script: the game asks before running it, and it taints. the author, 9 Dec.)
	equal(button and button:GetAttribute("l-idle-macrotext"), "/cast [nomounted] Pinto\n/dismount [mounted]",
		"the button casts the favourite mount that can be used here, by name, and gets off again")
	equal(ns.PickMount(function(count) return count end).name, "Pinto", "one favourite that can be used: always that one")
	check(UI.window:IsShown() and UI.CurrentPage() == page, "the list is back")
	local mount = Row("Everyday", "Summon Random Favorite Mount")
	check(ns.WhereBound(mount.action):find("Out of Combat: {lt} + {bottom}", 1, true), "the row says where it went")

	-- Eat / Drink: on RT + B; uses the best food, and follows the bags.
	MOCK.bagLinks[0] = { MOCK.Link(117, "Tough Jerky"), MOCK.Link(4599, "Cured Ham Steak"), MOCK.Link(8952, "Roasted Quail") }
	Row("Everyday", "Eat / Drink")
	MOCK.Pad("PAD1")
	MOCK.Triggers(false, true)
	MOCK.Pad("PAD2")
	MOCK.Triggers(false, false)
	MOCK.Advance(0.1)
	MOCK.Flush()
	button = _G["FamiliarPadButton" .. ns.SPOT.right.index]
	equal(button and button:GetAttribute("r-idle-macrotext"), "/use item:4599", "Eat / Drink uses the highest-level food you can eat (not the level 45 one at 40)")
	MOCK.bagLinks[0] = { MOCK.Link(117, "Tough Jerky"), MOCK.Link(8952, "Roasted Quail") }
	MOCK.Fire("BAG_UPDATE_DELAYED")
	equal(button:GetAttribute("r-idle-macrotext"), "/use item:117", "and the next best once that's gone")

	-- Menu leaves with nothing changed; X takes the mount off every button.
	Row("Everyday", "Summon Random Favorite Mount")
	MOCK.Pad("PAD1")
	MOCK.Pad("PADFORWARD")
	equal(UI.ChoiceListAt() and UI.ChoiceListAt()[2], "Back to the List", "{menu}: Options, Back to the List first")
	MOCK.Pad("PAD1")
	check(not UI.QuickBind.IsOpen(), "Back to the List stops waiting")
	equal(ns.GetBind("LT", "bottom").idle.name, "MOUNT", "and the mount stays where it was")
	Row("Everyday", "Summon Random Favorite Mount")
	MOCK.Pad("PAD3")
	equal(ns.GetBind("LT", "bottom"), nil, "X takes the mount off LT + A")

	MOCK.Flush()
	MOCK.ResolveLayout()
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
		check(false, "special actions: " .. problem.text)
	end

	-- A game command with no slash command of its own (the author, 8 Dec: Map and Bags did nothing):
	-- a click of the game's own menu button, as Controller Forever does it. Never script
	-- (the author, 9 Dec: the game asked to allow it, then taint).
	ns.SetBind("", "dleft", "combat", { kind = "command", name = "TOGGLEWORLDMAP" })
	ns.SetBind("", "dright", "combat", { kind = "command", name = "OPENALLBAGS" })
	MOCK.fired = {}
	MOCK.Press("PADDLEFT")
	MOCK.Press("PADDLEFT", true)
	equal(MOCK.fired[1], "macro:/click QuestLogMicroButton", "Toggle World Map clicks the game's own map button (Forever's: the quest log's)")
	MOCK.fired = {}
	MOCK.Press("PADDRIGHT")
	MOCK.Press("PADDRIGHT", true)
	equal(MOCK.fired[1], "macro:/click MainMenuBarBackpackButton", "Open All Bags clicks the backpack")
	check(not ns.CanFireCommand("TOGGLEGUILDTAB"), "a command with no button to click isn't offered, never run as script")
	for _, entry in ipairs(ns.SPOTS) do
		local button = _G["FamiliarPadButton" .. entry.index]
		for attribute, value in pairs(button and button.attributes or {}) do
			check(not (type(value) == "string" and value:find("/run", 1, true)), entry.spot .. " " .. tostring(attribute) .. ": no script")
		end
	end
	check(ns.CanFireCommand("TOGGLEWORLDMAP"), "and a Hold may hold it")
	ns.SetBind("", "dleft", "combat", nil)
	ns.SetBind("", "dright", "combat", nil)
	C_MountJournal, MainMenuBarBackpackButton, QuestLogMicroButton = nil, nil, nil
end
