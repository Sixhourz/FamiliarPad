-- Targeting by direction (Core/Aim.lua): the promises at its top.

local calls = {}

function BeforeLoad()
	MOCK.geometry = true
	C_GamepadTargeting = {
		SetFilter = function(filter) table.insert(calls, "filter:" .. tostring(filter)) end,
		Enable = function() table.insert(calls, "enable") end,
		Disable = function() table.insert(calls, "disable") return true end,
	}
	Enum = Enum or {}
	Enum.GamepadTargetingFilters = { Friendly = 1, Hostile = 0 }
end

local function Step()
	MOCK.Advance(0.06)
end
-- The shoulder goes down by itself.
local function Hold(key)
	local lb = key == "PADLSHOULDER"
	MOCK.fired = {}
	MOCK.Triggers(false, false)
	MOCK.Shoulders(lb, not lb)
	MOCK.Press(key)
	Step()
end
local function LetGo(key)
	MOCK.Shoulders(false, false)
	MOCK.Press(key, true)
	Step()
end
local function Speeds()
	return GetCVar("GamePadCameraYawSpeed"), GetCVar("GamePadCameraPitchSpeed")
end

function Run(ns)
	SetCVar("GamePadCameraYawSpeed", "1.5")
	SetCVar("GamePadCameraPitchSpeed", "1.2")
	MOCK.Stick(0, 0)
	check(ns.AimTargeting(), "on to start, with FamiliarPad's Targeting")

	-- 1. A shoulder held shows the ring at once (the game's way, the author 10 Dec); a release with
	-- the stick never pushed is its tap.
	Hold("PADRSHOULDER")
	equal(table.concat(calls, ","), "filter:0,enable", "RB held: the game's targeting starts at once, on enemies")
	equal(ns.AimState(), "rb", "and it runs")
	local yaw, pitch = Speeds()
	equal(yaw, "1.5", "the camera is free until the stick picks")
	LetGo("PADRSHOULDER")
	equal(MOCK.fired[1], "macro:/targetenemy", "letting go with the stick still is the tap: the nearest enemy")
	equal(calls[3], "disable", "and the game's targeting ends")
	equal(ns.AimState(), nil, "nothing runs")

	-- 4, 5. The stick pushed with RB held: it picks, the camera rests, the release is no tap.
	calls = {}
	Hold("PADRSHOULDER")
	MOCK.Stick(0.8, 0.1)
	Step()
	equal(#calls, 2, "started once, not on every look")
	yaw, pitch = Speeds()
	check(tonumber(yaw) <= 0.1 and tonumber(pitch) <= 0.1, "the camera rests while the stick picks")
	MOCK.Stick(0, 0)
	LetGo("PADRSHOULDER")
	equal(calls[3], "disable", "RB let go: the game's targeting ends")
	equal(#MOCK.fired, 0, "and the release is no tap: the pick stays")
	yaw, pitch = Speeds()
	equal(yaw, "1.5", "the camera's speed is back")
	equal(pitch, "1.2", "both of them")

	-- LB: friends.
	calls = {}
	Hold("PADLSHOULDER")
	equal(calls[1], "filter:1", "LB held: friends")
	MOCK.Stick(-0.7, 0)
	Step()
	MOCK.Stick(0, 0)
	LetGo("PADLSHOULDER")
	equal(#MOCK.fired, 0, "no tap after a pick")

	-- 1. The stick held for the camera before the press: a tap is still a tap.
	calls = {}
	MOCK.Stick(0.9, 0)
	Hold("PADRSHOULDER")
	Step()
	LetGo("PADRSHOULDER")
	equal(MOCK.fired[1], "macro:/targetenemy", "the stick already out at the press: the tap targets the nearest enemy")
	MOCK.Stick(0, 0)

	-- 3. Another button pressed with the shoulder held: the picking ends, the stick is that button's.
	calls = {}
	Hold("PADLSHOULDER")
	MOCK.Press("PAD1")
	MOCK.Press("PAD1", true)
	equal(calls[3], "disable", "LB + A: the picking ends")
	MOCK.Stick(0.8, 0)
	Step()
	equal(#calls, 3, "and the stick starts nothing again")
	MOCK.Stick(0, 0)
	LetGo("PADLSHOULDER")

	-- 2. It follows the binds (the author, 10 Dec): Target Nearest Enemy moved to LB, World Map on RB.
	calls = {}
	ns.SetBind("", "lb", "combat", { kind = "command", name = "TARGETNEARESTENEMY" })
	ns.SetBind("", "rb", "combat", { kind = "command", name = "TOGGLEWORLDMAP" })
	equal(ns.AimPicks("lb"), "enemies", "LB picks enemies now")
	equal(ns.AimPicks("rb"), nil, "RB picks nothing")
	Hold("PADRSHOULDER")
	equal(#calls, 0, "RB held: no ring, it isn't a targeting button now")
	LetGo("PADRSHOULDER")
	Hold("PADLSHOULDER")
	equal(calls[1], "filter:0", "LB held: enemies")
	LetGo("PADLSHOULDER")
	local about = ns.UI.AimAbout()
	check(about:find("Enemies: hold {lb}", 1, true), "the About names LB for enemies: " .. about)
	check(about:find("Friends: not available", 1, true), "and says friends can't be picked")
	ns.SetBind("", "lb", "combat", nil)
	ns.SetBind("", "rb", "combat", nil)
	check(ns.UI.AimAbout():find("Enemies: hold {rb}", 1, true), "back: RB for enemies")

	-- 5. A trigger held: over.
	calls = {}
	Hold("PADRSHOULDER")
	MOCK.Stick(0.8, 0)
	Step()
	equal(#calls, 2, "running")
	MOCK.Triggers(true, false)
	Step()
	equal(calls[3], "disable", "a trigger held with it: it ends")
	local yawNow = Speeds()
	equal(yawNow, "1.5", "and the camera is free")
	MOCK.Stick(0, 0)
	MOCK.Triggers(false, false)
	LetGo("PADRSHOULDER")

	-- In a fight nothing can be told to the header: the release reads the stick.
	calls = {}
	MOCK.combat = true
	Hold("PADRSHOULDER")
	equal(calls[2], "enable", "in a fight it starts the same")
	MOCK.Stick(0.8, 0)
	Step()
	MOCK.Shoulders(false, false)
	MOCK.Press("PADRSHOULDER", true)
	Step()
	equal(#MOCK.fired, 0, "let go with the stick still out: no tap")
	MOCK.Stick(0, 0)
	Hold("PADRSHOULDER")
	LetGo("PADRSHOULDER")
	equal(MOCK.fired[1], "macro:/targetenemy", "a plain tap in a fight is still a tap")
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")

	-- 6. Off: nothing runs, and the release doesn't look at the stick.
	calls = {}
	ns.SetAimTargeting(false)
	check(not ns.AimTargeting(), "off")
	Hold("PADRSHOULDER")
	MOCK.Stick(0.8, 0)
	Step()
	equal(#calls, 0, "off: nothing starts")
	LetGo("PADRSHOULDER")
	equal(MOCK.fired[1], "macro:/targetenemy", "and the tap is a tap whatever the stick does")
	MOCK.Stick(0, 0)
	ns.SetAimTargeting(true)
	ns.SetOwnTargeting(false)
	check(not ns.AimTargeting(), "FamiliarPad's Targeting off: this is off too")
	ns.SetOwnTargeting(true)

	-- 7. A call the game refuses breaks nothing.
	calls = {}
	C_GamepadTargeting.Enable = function() error("blocked") end
	Hold("PADRSHOULDER")
	MOCK.Stick(0.8, 0)
	local ok = pcall(Step)
	check(ok, "a refused call is no error")
	equal(ns.AimState(), nil, "and nothing runs")
	yawNow = Speeds()
	equal(yawNow, "1.5", "the camera untouched")
	MOCK.Stick(0, 0)
	LetGo("PADRSHOULDER")

	-- The setting is on the Targeting page.
	local UI = ns.UI
	UI.Open("Targeting", "Targeting Options")
	local found
	for _, row in ipairs(UI.CurrentPage().rows or {}) do
		if row.label == "Target In Direction" then
			found = row
		end
	end
	check(found and found.get() == true, "Targeting has Target In Direction, On")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Targeting at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	UI.window:Hide()
	C_GamepadTargeting = nil
	Enum.GamepadTargetingFilters = nil
end
