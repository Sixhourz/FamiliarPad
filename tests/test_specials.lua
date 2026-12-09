-- Special actions: Interact and Jump start on the game's own X and A; A on a row waits for a
-- button (LT held picks the LT layer); Mount and Eat / Drink become macros on that button;
-- Eat / Drink follows the bags; Menu cancels; X takes an action off every button.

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

local function RowOf(page, text)
	for index, row in ipairs(page.rows) do
		if row.label == text then
			return index, row
		end
	end
end

function Run(ns)
	local UI = ns.UI
	UI.Open("Special actions")
	local page = UI.CurrentPage()
	equal(page.section, "Special actions", "the Special actions page opens")
	local _, interact = RowOf(page, "Interact With Target")
	check(interact and interact.get():find("%(game%)"), "Interact starts on the game's own button")

	-- Mount: A on its row, hold LT, press A.
	local index = RowOf(page, "Summon Random Favorite Mount")
	UI.Select(page, index)
	MOCK.Pad("PAD1")
	check(page.waiting ~= nil, "A waits for a button")
	MOCK.Triggers(true, false)
	MOCK.Pad("PAD1")
	MOCK.Triggers(false, false)
	local bind = ns.GetBind("LT", "bottom")
	equal(bind and bind.idle and bind.idle.name, "MOUNT", "LT + A gets the mount as its Out of Combat action")
	local button = _G["PadlineButton" .. ns.SPOT.bottom.index]
	-- (Never script: the game asks before running it, and it taints. the author, 9 Dec.)
	equal(button and button:GetAttribute("l-idle-macrotext"), "/cast [nomounted] Pinto\n/dismount [mounted]",
		"the button casts the favourite mount that can be used here, by name, and gets off again")
	equal(ns.PickMount(function(count) return count end).name, "Pinto", "one favourite that can be used: always that one")
	check(page.rows[index].get():find("Out of Combat: {lt} + {bottom}", 1, true), "the row says where it went")

	-- Eat / Drink: on RT + B; uses the best food, and follows the bags.
	MOCK.bagLinks[0] = { MOCK.Link(117, "Tough Jerky"), MOCK.Link(4599, "Cured Ham Steak"), MOCK.Link(8952, "Roasted Quail") }
	index = RowOf(page, "Eat / Drink")
	UI.Select(page, index)
	MOCK.Pad("PAD1")
	MOCK.Triggers(false, true)
	MOCK.Pad("PAD2")
	MOCK.Triggers(false, false)
	button = _G["PadlineButton" .. ns.SPOT.right.index]
	equal(button and button:GetAttribute("r-idle-macrotext"), "/use item:4599", "Eat / Drink uses the highest-level food you can eat (not the level 45 one at 40)")
	MOCK.bagLinks[0] = { MOCK.Link(117, "Tough Jerky"), MOCK.Link(8952, "Roasted Quail") }
	MOCK.Fire("BAG_UPDATE_DELAYED")
	equal(button:GetAttribute("r-idle-macrotext"), "/use item:117", "and the next best once that's gone")

	-- Menu cancels waiting; X takes the mount off every button.
	UI.Select(page, RowOf(page, "Summon Random Favorite Mount"))
	MOCK.Pad("PAD1")
	MOCK.Pad("PADFORWARD")
	check(page.waiting == nil, "Menu stops waiting")
	MOCK.Pad("PAD3")
	equal(ns.GetBind("LT", "bottom"), nil, "X takes the mount off LT + A")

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
		local button = _G["PadlineButton" .. entry.index]
		for attribute, value in pairs(button and button.attributes or {}) do
			check(not (type(value) == "string" and value:find("/run", 1, true)), entry.spot .. " " .. tostring(attribute) .. ": no script")
		end
	end
	check(ns.CanFireCommand("TOGGLEWORLDMAP"), "and a Hold may hold it")
	ns.SetBind("", "dleft", "combat", nil)
	ns.SetBind("", "dright", "combat", nil)
	C_MountJournal, MainMenuBarBackpackButton, QuestLogMicroButton = nil, nil, nil
end
