-- A part's own switch has one off path (the lifecycle's second build, promise 2): switched Off by its
-- setting, nothing of the part is left once the setter returns: no plate drawn, no ticker of its running,
-- no key bound that wasn't bound with it Off, nothing aimed. The same with the switch flipped in a fight
-- (its keys then wait for the fight's end, as every key does), and On again brings it back. Each of the
-- prompts' switches in turn, everything else On: Rez Prompt, Player Options Prompt, Interact Prompt.

local JUDGE, REDEMPTION = 20271, 7328
local players = {}
local STANDINS = { "UnitIsPlayer", "UnitIsFriend", "UnitIsGhost", "UnitIsDeadOrGhost", "UnitIsVisible",
	"UnitHasIncomingResurrection", "UnitGroupRolesAssigned" }
local kept = {}

function BeforeLoad()
	MOCK.cvarValues.GamePadEmulateShift = "none"
	MOCK.class = "PALADIN"
	MOCK.spells[JUDGE] = { "Judgement", 135959 }
	MOCK.spells[REDEMPTION] = { "Redemption", 135955 }
	MOCK.known[REDEMPTION] = true
	for _, name in ipairs(STANDINS) do
		kept[name] = rawget(_G, name)
	end
	kept.IsSpellInRange = C_Spell.IsSpellInRange
	-- (Stand-ins for the unit questions the prompts ask, as tests/test_rez.lua and test_options.lua have them.)
	UnitIsPlayer = function(unit) return players[MOCK.units[unit] or ""] == true end
	UnitIsFriend = function(_, unit) return MOCK.units[unit] ~= nil and not MOCK.hostile[unit] end
	UnitIsGhost = function() return false end
	UnitIsDeadOrGhost = function(unit) return MOCK.dead[unit] == true end
	UnitIsVisible = function(unit) return MOCK.units[unit] ~= nil end
	UnitHasIncomingResurrection = function() return false end
	UnitGroupRolesAssigned = function() return "NONE" end
	C_Spell.IsSpellInRange = function(spell) return spell == "Redemption" or nil end
end

local function Wait(seconds)
	for _ = 1, math.floor(seconds * 10 + 0.5) do
		MOCK.Advance(0.1)
	end
	MOCK.Flush()
end

-- The keys bound now, as one line.
local function Keys()
	local list = {}
	for key, bound in pairs(MOCK.bindings) do
		if #bound > 0 then
			local names = {}
			for _, entry in ipairs(bound) do
				names[#names + 1] = ("%s %s %s"):format(tostring(entry.kind), tostring(entry.target), tostring(entry.mouse))
			end
			list[#list + 1] = key .. "=" .. table.concat(names, "/")
		end
	end
	table.sort(list)
	return table.concat(list, " ")
end

-- A part's tickers still running.
local function Ticking(part)
	local count = 0
	for _, ticker in ipairs(part.tickers) do
		if ticker.handle then
			count = count + 1
		end
	end
	return count
end

local function Drawn(frame)
	return frame ~= nil and frame:IsVisible() and frame:GetAlpha() > 0
end

function Run(ns)
	local UI = ns.UI
	ns.SetOwnTargeting(false)
	ns.SetBind("LTRT", "left", "combat", { kind = "spell", id = REDEMPTION })
	MOCK.units.player, MOCK.unitNames.player = "Player-1", "Testpal"
	players["Player-1"], players["Player-2"] = true, true
	-- A dead friend in the party (the rez plate) and a player targeted (the Player Options plate).
	MOCK.group = "party"
	MOCK.units.party1, MOCK.unitNames.party1 = "Player-3", "Thrallina"
	players["Player-3"] = true
	MOCK.dead.party1 = true
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	MOCK.units.target, MOCK.unitNames.target = "Player-2", "Aldric"
	MOCK.Fire("PLAYER_TARGET_CHANGED")
	ns.SetPrompt(true)
	Wait(1)

	local switches = {
		{ name = "Rez Prompt", part = "RezPrompt", set = ns.SetRez, plate = UI.RezPrompt,
			shows = function() return UI.RezPrompt.Now() ~= nil end,
			left = function() return ns.pressHeader:GetAttribute("rezunit") end },
		{ name = "Player Options Prompt", part = "PlayerOptions", set = ns.SetOptions, plate = UI.OptionsPrompt,
			shows = function() return ns.OptionsNow() ~= nil end },
		{ name = "Interact Prompt", part = "InteractPrompt", set = ns.SetPrompt, plate = UI.InteractPrompt },
	}
	-- Each with the others On: the keys with this one Off are what Off must come back to.
	for _, switch in ipairs(switches) do
		local part = ns.PartNamed(switch.part)
		local what = switch.name
		switch.set(false)
		Wait(1)
		local offKeys = Keys()
		switch.set(true)
		Wait(1)
		check(part.on, what .. " On: its part is on")
		check(Ticking(part) > 0 or switch.part == "PlayerOptions", what .. " On: its ticker runs")
		if switch.shows then
			check(switch.shows(), what .. " On: its plate is wanted")
		end
		if switch.left then
			check(switch.left() ~= nil, what .. " On: the press is aimed")
		end

		-- Off, out of a fight: nothing of it left as the setter returns.
		switch.set(false)
		check(not part.on, what .. " Off: its part is off")
		equal(Ticking(part), 0, what .. " Off: no ticker of its runs")
		if switch.shows then
			check(not switch.shows(), what .. " Off: no plate wanted")
		end
		if switch.left then
			equal(switch.left(), nil, what .. " Off: nothing aimed")
		end
		MOCK.Flush()
		equal(Keys(), offKeys, what .. " Off: no key left but what Off binds")
		Wait(1)
		check(not Drawn(switch.plate.Frame()), what .. " Off: its plate is not drawn")
		equal(Ticking(part), 0, what .. " Off: still no ticker")

		-- On again, then Off in a fight: off at once; its keys after the fight.
		switch.set(true)
		Wait(1)
		check(part.on, what .. " On again: on")
		MOCK.EnterCombat()
		switch.set(false)
		check(not part.on, what .. " Off in a fight: off as the setter returns")
		equal(Ticking(part), 0, what .. " Off in a fight: no ticker of its runs")
		if switch.shows then
			check(not switch.shows(), what .. " Off in a fight: no plate wanted")
		end
		Wait(1)
		check(not Drawn(switch.plate.Frame()), what .. " Off in a fight: its plate is not drawn")
		MOCK.LeaveCombat()
		Wait(1)
		check(not part.on, what .. " Off in a fight: still off after it")
		equal(Ticking(part), 0, what .. " after the fight: no ticker of its runs")
		equal(Keys(), offKeys, what .. " after the fight: no key left but what Off binds")
		if switch.left then
			equal(switch.left(), nil, what .. " after the fight: nothing aimed")
		end
		switch.set(true)
		Wait(1)
		check(part.on, what .. " On again after the fight: back")
	end
	for _, name in ipairs(STANDINS) do
		_G[name] = kept[name]
	end
	C_Spell.IsSpellInRange = kept.IsSpellInRange
end
