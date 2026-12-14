-- A ring open when the game's Gamepad mode goes off (the overseer, 14 Dec: the "ring open when the mode goes
-- off" edge). The ring's release goes to the game once the mode is off, so its snippet never closes it: Rings'
-- Disable lets the stick hold go and closes it (out of a fight; in one the keys are still FamiliarPad's until its
-- end, so the release closes it itself, and after it a ring still open is closed if the mode is still off).
-- Each time: the camera's two speeds are the game's and nobody holds them, the keys follow the mode, and at on
-- the ring is closed with nothing holding the stick.

local DEVOTION, RETRIBUTION, CONCENTRATION = 10290, 7294, 19746
local CAMERA = { "GamePadCameraYawSpeed", "GamePadCameraPitchSpeed" }

function BeforeLoad()
	MOCK.geometry = true
	MOCK.cvarValues.GamePadStickAxisButtons = "0"
	MOCK.cvarValues.GamePadCameraYawSpeed = "2"
	MOCK.cvarValues.GamePadCameraPitchSpeed = "1.5"
	MOCK.class = "PALADIN"
	MOCK.spells[DEVOTION] = { "Devotion Aura", 135893 }
	MOCK.spells[RETRIBUTION] = { "Retribution Aura", 135873 }
	MOCK.spells[CONCENTRATION] = { "Concentration Aura", 135933 }
	MOCK.spellbook = { { "Holy", 135920, { CONCENTRATION, DEVOTION } } }
end

function Run(ns)
	local auras = ns.rings.auras
	-- (StickHold's catcher: the layer's frame that takes the pad's sticks. Shown at rest = something is held.)
	local function Catcher()
		for _, frame in ipairs({ ns.Layer:GetChildren() }) do
			if frame:GetScript("OnGamePadStick") and frame:GetFrameStrata() == "TOOLTIP" then
				return frame
			end
		end
	end
	local function Held()
		local catcher = Catcher()
		return catcher ~= nil and catcher:IsShown()
	end
	local function Speeds(when)
		equal(GetCVar(CAMERA[1]), "2", when .. ": the camera's yaw speed is the game's")
		equal(GetCVar(CAMERA[2]), "1.5", when .. ": and its pitch speed")
		for _, name in ipairs(CAMERA) do
			check(not ns.Holds("camera", name) and not ns.Holds("aim", name), when .. ": nobody holds " .. name)
		end
	end
	local function Open(when)
		MOCK.Stick(0, 0)
		MOCK.Triggers(true, false)
		MOCK.Press("PAD4")
		check(auras.frame:IsShown(), when .. ": LT + Y down, the Auras ring opens")
		check(Held(), when .. ": the ring holds the aiming stick")
	end
	local function Let()
		MOCK.Press("PAD4", true)
		MOCK.Triggers(false, false)
	end
	local function Closed(when)
		check(not auras.frame:IsShown(), when .. ": the ring is closed")
		check(not Held(), when .. ": nothing holds the stick")
	end

	ns.SetBind("LT", "top", "combat", { kind = "ring", name = "auras" })

	-- 1. Out of a fight: off with the ring open closes it at once.
	Open("out of a fight")
	Speeds("a ring open")
	MOCK.GamepadMode(false)
	MOCK.Advance(1)
	Speeds("off with the ring open")
	equal(ns.BoundButtons(), 0, "off: FamiliarPad binds no button")
	Closed("off")
	Let() -- (the game's now)
	MOCK.Advance(1)
	MOCK.GamepadMode(true)
	MOCK.Advance(1)
	Speeds("on again")
	check(ns.BoundButtons() > 0, "on again: the ring's button is bound again")
	Closed("on again")

	-- 2. Off in a fight with the ring open; the fight ends while off.
	Open("in a fight")
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	MOCK.Advance(1)
	check(ns.BoundButtons() > 0, "off in a fight: the keys are FamiliarPad's until it ends")
	check(not Held(), "off in a fight: the stick is let go at once")
	Let() -- (still FamiliarPad's key: the snippet closes the ring)
	check(not auras.frame:IsShown(), "off in a fight: the release still closes the ring")
	MOCK.LeaveCombat()
	MOCK.Advance(1)
	equal(ns.BoundButtons(), 0, "the fight over, still off: no button bound")
	Closed("the fight over, still off")
	Speeds("the fight over, still off")

	-- 3. Off and on again in the same fight, the ring held open the whole time.
	MOCK.GamepadMode(true)
	MOCK.Advance(1)
	Open("in a fight again")
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	MOCK.Advance(1)
	MOCK.GamepadMode(true)
	MOCK.Advance(1)
	check(auras.frame:IsShown(), "off and on in one fight: the ring as the snippet left it, open")
	Let()
	check(not auras.frame:IsShown(), "and its release closes it")
	MOCK.LeaveCombat()
	MOCK.Advance(1)
	Closed("that fight over, on")
	Speeds("that fight over, on")
	check(ns.BoundButtons() > 0, "and the keys are FamiliarPad's")
end
