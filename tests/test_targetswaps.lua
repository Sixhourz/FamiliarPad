-- The game's three Swap switches on Targeting › Targeting Options show only while FamiliarPad's
-- Targeting is Off (overseer, 11 Dec): with it On the shoulders are FamiliarPad's, so they would do
-- nothing. Hidden only: the game's settings are never changed.

function BeforeLoad()
	MOCK.geometry = true
end

local SWAPS = {
	["Swap Target Modifier Sides"] = "GamepadSwapTargetModifiers",
	["Swap Friendly Targeting Action Sides"] = "GamepadSwapFriendlyTargetActions",
	["Swap Hostile Targeting Action Sides"] = "GamepadSwapHostileTargetActions",
}

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	MOCK.uiParentSize = { 1920, 1080 }
	SetCVar("GamepadSwapTargetModifiers", "1")
	UI.Open("Targeting", "Targeting Options")
	local page = UI.CurrentPage()
	local rows, own = {}, nil
	for _, row in ipairs(page.rows) do
		if SWAPS[row.label] then
			rows[row.label] = row
		elseif row.label == "FamiliarPad's Targeting" then
			own = row
		end
	end
	local function Frame(row)
		for _, item in ipairs(page.items or {}) do
			if item.row == row then
				return item.frame
			end
		end
	end
	local function Seen(row)
		local frame = Frame(row)
		return UI.RowShown(row) and frame ~= nil and frame:IsShown() and true or false
	end
	check(own ~= nil, "the page has FamiliarPad's Targeting")
	for label in pairs(SWAPS) do
		check(rows[label] ~= nil, "the page has " .. label)
	end

	-- 1. On (the start): the three are not there.
	check(ns.OwnTargeting(), "FamiliarPad's Targeting is on from the start")
	for label, row in pairs(rows) do
		check(not Seen(row), "On: " .. label .. " is hidden")
	end

	-- 2. Turned Off on the page: they show at once, in the Targeting group.
	own.set(false)
	for label, row in pairs(rows) do
		check(Seen(row), "Off: " .. label .. " shows")
	end
	equal(GetCVar("GamepadSwapTargetModifiers"), "1", "the game's setting is as it was")

	-- 3. On again: hidden, and the game's settings untouched.
	own.set(true)
	for label, row in pairs(rows) do
		check(not Seen(row), "On again: " .. label .. " is hidden")
	end
	equal(GetCVar("GamepadSwapTargetModifiers"), "1", "hiding never changes the game's setting")

	-- 4. Turned Off elsewhere: the page is right the next time it opens.
	ns.SetOwnTargeting(false)
	UI.Open("Keybindings", "Config")
	UI.Open("Targeting", "Targeting Options")
	for label, row in pairs(rows) do
		check(Seen(row), "opened with it Off: " .. label .. " shows")
	end
	ns.SetOwnTargeting(true)
end
