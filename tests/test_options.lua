-- Player Options Prompt (Core/PlayerOptions.lua, UI/OptionsPrompt.lua, UI/PromptPlate.lua; board
-- PlayerOptionsPrompt; the author 14 Dec 5:33-6:46 AM CT). Spec doc "Player Options Prompt":
--  1. Off, nothing changes.
--  2. The plate shows only when a press of the button on it opens the named player's menu: out of a
--     fight, a player (any faction) or yourself targeted, Inspect on a button.
--  3. The button on the plate is the one whose out-of-fight press runs Inspect, on any live set.
--  4. Targeting yourself names you.
--  5. One plate at a time: this one is the lowest rank.
--  6. When a fight starts the plate fades out.

local JUDGE, REDEMPTION = 20271, 7328
local players = {}

function BeforeLoad()
	MOCK.cvarValues.GamePadEmulateShift = "none"
	MOCK.class = "PALADIN"
	MOCK.spells[JUDGE] = { "Judgement", 135959 }
	MOCK.spells[REDEMPTION] = { "Redemption", 135955 }
	-- (A stand-in for the one unit question the plate asks, here until the twin has it.)
	UnitIsPlayer = function(unit) return players[MOCK.units[unit] or ""] == true end
end

function Run(ns)
	local UI = ns.UI
	ns.SetOwnTargeting(false)
	MOCK.units.player, MOCK.unitNames.player = "Player-1", "Brannoc"
	players["Player-1"], players["Player-2"], players["Player-3"] = true, true, true
	local function Target(guid, name, hostile)
		MOCK.units.target, MOCK.unitNames.target = guid, name
		MOCK.hostile.target = hostile or nil
		MOCK.Fire("PLAYER_TARGET_CHANGED")
		MOCK.Flush()
		return UI.OptionsPrompt.Now()
	end

	equal(ns.OptionsOn(), true, "Player Options Prompt starts On")
	equal(Target(nil, nil), nil, "nothing targeted: no plate")

	-- 2, 3. A friendly player: the bare top face button, the game's own Inspect.
	local layer, spot = ns.InspectButton()
	equal(tostring(layer) .. "/" .. tostring(spot), "/top", "out of the box: the bare top face button")
	local now = Target("Player-2", "Aldric")
	check(now ~= nil, "a friendly player targeted: the plate")
	equal(UI.OptionsPrompt.Line(now), "{top} Player Options: |cffffd100Aldric|r", "the button, the words, the name")
	equal(now.atlas, "crosshair_inspect_32", "the game's own Inspect picture")
	UI.OptionsPrompt.Update()
	local plate = UI.OptionsPrompt.Frame()
	check(plate and plate:IsShown(), "the plate is up")
	contains(UI.PromptPlate.State(), "options shows (shown", "/fpad check names the plate that shows")
	contains(UI.PromptPlate.State(), "Player Options", "with the words it shows, its place, size and alpha on screen")
	local _, anchor, relPoint = plate:GetPoint(1)
	equal(anchor, UI.InteractPrompt.Frame(), "in the Interact plate's place")
	equal(relPoint, "CENTER", "its middle")
	-- (the author's /fpad perf, 18 Dec: with a player targeted the plates took 1.38 ms a frame; every
	-- plate's tick asked again, and each ask walked every button.)
	local InspectButton, walks = ns.InspectButton, 0
	ns.InspectButton = function(...) walks = walks + 1 return InspectButton(...) end
	for _ = 1, 10 do
		ns.Send("PROMPT_TICK")
		ns.Send("REZ_TICK")
	end
	equal(walks, 0, "the other plates' ticks don't walk the buttons again")
	check(plate:IsShown(), "and the plate stays up")
	ns.InspectButton = InspectButton

	-- (Any player, enemies too: the author's pick.)
	check(Target("Player-3", "Grom", true) ~= nil, "an enemy player: the plate too")
	equal(Target("Creature-0-1-2-3-4-5", "Kobold Miner", true), nil, "a creature: no plate")
	equal(Target("Creature-0-1-2-3-4-6", "Innkeeper Farley"), nil, "an NPC: no plate")

	-- 4. Yourself.
	now = Target("Player-1", "Brannoc")
	equal(now and now.name, "Brannoc", "targeting yourself names you")

	-- 3. Inspect moved: the whole combination; Inspect on no button: nothing.
	ns.SetBind("", "top", "combat", { kind = "spell", id = JUDGE })
	MOCK.Flush()
	equal(Target("Player-2", "Aldric"), nil, "Triangle taken, Inspect nowhere: no plate")
	ns.SetBind("LTRT", "top", "combat", { kind = "command", name = "INSPECT" })
	MOCK.Flush()
	now = Target("Player-2", "Aldric")
	equal(now and UI.OptionsPrompt.Line(now), "{lt} + {rt} + {top} Player Options: |cffffd100Aldric|r",
		"Inspect on L2 + R2 + Triangle: the plate names the combination")

	-- 6. A fight: gone at once from the rank, back after.
	MOCK.EnterCombat()
	equal(UI.OptionsPrompt.Now(), nil, "in a fight: no plate")
	MOCK.LeaveCombat()
	MOCK.Flush()
	check(UI.OptionsPrompt.Now() ~= nil, "the fight over: back")

	-- 5. One at a time: the rez outranks it (a dead friendly target, the rez known and bound).
	check(not ns.PromptShows("options", { rez = true, options = true }), "the rez first")
	check(not ns.PromptShows("options", { interact = true, options = true }), "Interact first")
	check(ns.PromptShows("options", { options = true }), "alone: it shows")
	MOCK.known[REDEMPTION] = true
	ns.SetBind("", "left", "combat", { kind = "spell", id = REDEMPTION })
	MOCK.Flush()
	MOCK.dead.target = true
	UnitIsFriend = function(_, unit) return MOCK.units[unit] ~= nil and not MOCK.hostile[unit] end
	C_Spell.IsSpellInRange = function(spell) return spell == "Redemption" or nil end
	ns.RezLook()
	check(UI.RezPrompt.Now() ~= nil, "Aldric dead: the rez plate")
	equal(UI.OptionsPrompt.Now(), nil, "Player Options waits")
	UI.OptionsPrompt.Update()
	check(not UI.OptionsPrompt.Frame():IsShown(), "its plate hidden at once, never two over each other")
	MOCK.dead.target = nil
	ns.RezLook()
	check(UI.OptionsPrompt.Now() ~= nil, "risen: Player Options again")

	-- 1. Off.
	ns.SetOptions(false)
	equal(UI.OptionsPrompt.Now(), nil, "Off: no plate")
	UI.OptionsPrompt.Update()
	check(not UI.OptionsPrompt.Frame():IsShown(), "Off: hidden")
	ns.SetOptions(true)

	-- (The Live Preview sample, with the Interact Prompt Off: it works alone.)
	Target(nil, nil)
	UI.OptionsPrompt.Preview(true)
	check(UI.OptionsPrompt.Frame():IsShown(), "the sample shows")
	UI.OptionsPrompt.Preview(false)
	check(not UI.OptionsPrompt.Frame():IsShown(), "and goes")
	UnitIsPlayer, UnitIsFriend = nil, nil
end
