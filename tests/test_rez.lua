-- Rez Prompt (Core/Rez.lua, UI/RezPrompt.lua; board RezPrompt; the author 12 Dec 6:19-6:25 PM CT):
--  1. Off, nothing changes: no plate, no unit on any press.
--  2. The plate shows only when a press of the button on it rezzes the player it names.
--  3. The button on the plate is the one that holds the rez; the press rezzes the named player.
--  4. Order: your dead friendly target; then healers, tanks, the rest.
--  5. Nothing is set in a fight; in a fight the rez button is as it was.
--  6. One plate at a time, ranked (the author, 14 Dec 6:30 AM CT; was two at most, 12 Dec 6:25 PM): the rez
--     first, in the Interact plate's place.

local REDEMPTION, JUDGE = 7328, 20271
local far = {}

function BeforeLoad()
	MOCK.cvarValues.GamePadEmulateShift = "none"
	MOCK.spells[REDEMPTION] = { "Redemption", 135955 }
	MOCK.spells[JUDGE] = { "Judgement", 135959 }
	MOCK.class = "PALADIN"
	MOCK.known[REDEMPTION] = true
	-- (Stand-ins for the unit questions the rez asks, here until the twin has them; put back at the end.)
	MOCK.ghosts, MOCK.rezComing, MOCK.roles = {}, {}, {}
	UnitIsPlayer = function(unit) return type(MOCK.units[unit]) == "string" and MOCK.units[unit]:find("^Player") ~= nil end
	UnitIsFriend = function(_, unit) return MOCK.units[unit] ~= nil and not MOCK.hostile[unit] end
	UnitIsGhost = function(unit) return MOCK.ghosts[unit] == true end
	UnitIsDeadOrGhost = function(unit) return MOCK.dead[unit] == true or MOCK.ghosts[unit] == true end
	UnitIsVisible = function(unit) return MOCK.units[unit] ~= nil end
	UnitHasIncomingResurrection = function(unit) return MOCK.rezComing[unit] == true end
	UnitGroupRolesAssigned = function(unit) return MOCK.roles[unit] or "NONE" end
	C_Spell.IsSpellInRange = function(spell, unit)
		if spell == "Redemption" then
			return not far[unit]
		end
		return nil
	end
end

local function Fire(key)
	MOCK.fired, MOCK.firedUnit = {}, nil
	MOCK.Press(key)
	MOCK.Press(key, true)
	return MOCK.fired[1], MOCK.firedUnit
end

function Run(ns)
	local UI = ns.UI
	ns.SetOwnTargeting(false)
	MOCK.units.player = "Player-1"
	MOCK.unitNames.player = "Testpal"
	ns.SetBind("LTRT", "left", "combat", { kind = "spell", id = REDEMPTION })
	ns.SetBind("", "top", "combat", { kind = "spell", id = JUDGE })
	MOCK.Flush()
	local REZ = "action:" .. ns.CrossbarSlot("LTRT", "left")
	local function Rez()
		MOCK.Triggers(true, true)
		local fired, unit = Fire("PAD3")
		MOCK.Triggers(false, false)
		return fired, unit
	end
	local function Look()
		ns.RezLook()
		return UI.RezPrompt.Now()
	end

	equal(ns.RezOn(), true, "Rez Prompt starts On")
	check(ns.RezMark({ kind = "spell", id = REDEMPTION }), "Redemption is the paladin's rez")
	check(not ns.RezMark({ kind = "spell", id = JUDGE }), "Judgement isn't")
	local layer, spot = ns.RezButton()
	equal(layer .. "/" .. tostring(spot), "LTRT/left", "the button that holds it: L2 + R2 + Square")
	local button = _G["FamiliarPadButton" .. ns.SPOT.left.index]
	equal(button:GetAttribute("lr-combat-rez"), true, "its set carries the mark")
	equal(button:GetAttribute("n-combat-rez"), nil, "no other set does")

	-- Nobody dead: no plate, the press is as it was.
	equal(Look(), nil, "nobody dead: no plate")
	-- (the author's /fpad perf, 18 Dec: Rez Prompt 0.03 to 0.19 ms a frame with nobody dead; every other
	-- plate's tick asked it again, and each ask walked every button.)
	local RezButton, walks, ticks = ns.RezButton, 0, 0
	ns.RezButton = function(...) walks = walks + 1 return RezButton(...) end
	local Send = ns.Send
	ns.Send = function(message, ...) if message == "REZ_TICK" then ticks = ticks + 1 end return Send(message, ...) end
	for _ = 1, 5 do
		ns.RezLook()
		ns.Send("PROMPT_TICK")
		ns.Send("OPTIONS_TICK")
	end
	equal(walks, 0, "nobody dead: the buttons aren't walked, by the watch or by another plate's tick")
	equal(ticks, 0, "and the plates aren't told again while nothing changes")
	ns.RezButton, ns.Send = RezButton, Send
	local fired, unit = Rez()
	equal(fired, REZ, "the press is Redemption")
	equal(unit, nil, "with no unit")

	-- A party: Borgrim (a warrior, tank) and Thrallina (a priest by role) both dead.
	MOCK.group = "party"
	MOCK.units.party1, MOCK.unitNames.party1 = "Player-2", "Borgrim"
	MOCK.units.party2, MOCK.unitNames.party2 = "Player-3", "Thrallina"
	MOCK.roles.party1, MOCK.roles.party2 = "TANK", "HEALER"
	MOCK.dead.party1, MOCK.dead.party2 = true, true
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	local now = Look()
	check(now ~= nil, "a dead friend in range: the plate shows (2)")
	equal(now and now.name, "Thrallina", "the healer first (4)")
	equal(UI.RezPrompt.Line(now), "{lt} + {rt} + {left} Redemption: |cffffd100Thrallina|r", "the button the rez is on, the spell, the name (3)")
	equal(ns.pressHeader:GetAttribute("rezunit"), "party2", "the press is aimed at her")
	fired, unit = Rez()
	equal(fired, REZ, "the press is Redemption")
	equal(unit, "party2", "on Thrallina (3)")
	fired, unit = Fire("PAD4")
	equal(unit, nil, "Judgement on another button gets no unit")

	-- She has a rez coming: the next one.
	MOCK.rezComing.party2 = true
	now = Look()
	equal(now and now.name, "Borgrim", "a rez on its way: the tank next (4)")
	fired, unit = Rez()
	equal(unit, "party1", "and the press goes to him")
	-- Out of range, a ghost: no plate (2).
	far.party1 = true
	equal(Look(), nil, "out of range: no plate")
	far.party1 = nil
	MOCK.dead.party1, MOCK.ghosts.party1 = nil, true
	equal(Look(), nil, "a ghost: no plate")
	equal(ns.pressHeader:GetAttribute("rezunit"), nil, "and nobody to aim at")
	fired, unit = Rez()
	equal(unit, nil, "the press is the plain rez again")
	MOCK.ghosts.party1, MOCK.dead.party1 = nil, true

	-- Your dead target first (4).
	MOCK.rezComing.party2 = nil
	MOCK.units.target, MOCK.unitNames.target = "Player-9", "Stranger"
	MOCK.dead.target = true
	now = Look()
	equal(now and now.name, "Stranger", "a dead friendly target goes first")
	fired, unit = Rez()
	equal(unit, "target", "and the press is on the target")
	MOCK.units.target, MOCK.dead.target = nil, nil

	-- They stood up before the press: the press is plain, never at a living one.
	Look()
	MOCK.dead.party2 = nil
	fired, unit = Rez()
	equal(unit, nil, "risen since the look: no unit")
	MOCK.dead.party2 = true

	-- 5. In a fight: nothing aimed, no plate.
	Look()
	MOCK.EnterCombat()
	equal(ns.pressHeader:GetAttribute("rezunit"), nil, "a fight starts: the aim is cleared")
	equal(UI.RezPrompt.Now(), nil, "no plate in a fight")
	fired, unit = Rez()
	equal(unit, nil, "the press is as it was")
	MOCK.LeaveCombat()

	-- 6. One plate at a time, ranked (the author, 14 Dec 6:30 AM CT): the rez first, in the Interact plate's place.
	check(ns.PromptShows("rez", { rez = true, interact = true }), "the rez and an Interact line: the rez shows")
	check(not ns.PromptShows("interact", { rez = true, interact = true }), "Interact waits")
	check(ns.PromptShows("interact", { interact = true, options = true }), "Interact over Player Options")
	check(not ns.PromptShows("options", { rez = true, options = true }), "Player Options waits for the rez")
	now = Look()
	UI.RezPrompt.Update()
	local plate = UI.RezPrompt.Frame()
	check(plate and plate:IsShown(), "the rez plate is up")
	local _, anchor, relPoint = plate:GetPoint(1)
	equal(anchor, UI.InteractPrompt.Frame(), "in the Interact plate's place")
	equal(relPoint, "CENTER", "its middle")

	-- 1. Off: no plate, no aim, the press plain.
	ns.SetRez(false)
	equal(UI.RezPrompt.Now(), nil, "Off: no plate")
	equal(ns.pressHeader:GetAttribute("rezunit"), nil, "Off: nobody aimed")
	fired, unit = Rez()
	equal(unit, nil, "Off: the press is as it was")
	ns.SetRez(true)
	UnitIsPlayer, UnitIsFriend, UnitIsGhost, UnitIsDeadOrGhost, UnitIsVisible = nil, nil, nil, nil, nil
	UnitHasIncomingResurrection, UnitGroupRolesAssigned = nil, nil
end
