-- Camera and feel: the game's own controller camera settings (Forever 1.60.1,
-- blizzard_settingsdefinitions_shared/gamepad.lua), shown here so they can be changed with
-- the pad. Labels are the game's own strings where it has them. Padline keeps no copy: each
-- row reads and writes the game's setting.

local _, ns = ...
local UI = ns.UI

local function Label(global, fallback)
	local text = _G[global]
	return type(text) == "string" and text or fallback
end

local function Number(cvar)
	return function() return tonumber(GetCVar(cvar)) end, function(value) SetCVar(cvar, value) end
end
local function Bool(cvar)
	return function() return GetCVar(cvar) == "1" end, function(value) SetCVar(cvar, value and "1" or "0") end
end

local function Row(kind, global, fallback, cvar, default, about, extra)
	local get, set = (kind == "toggle" and Bool or Number)(cvar)
	local row = { label = Label(global, fallback), kind = kind, get = get, set = set, default = default, about = about }
	for key, value in pairs(extra or {}) do
		row[key] = value
	end
	return row
end

local function Decimal(value)
	return value and ("%.1f"):format(value) or ""
end

UI.AddPage({
	section = "Camera and feel",
	tab = "Camera",
	title = "Camera and feel",
	sub = "How the camera and moving feel on the sticks. These are the game's own settings.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Camera", {
					Row("slider", "GAMEPAD_YAW_SPEED", "Turn Speed", "GamePadCameraYawSpeed", 1.3,
						"How fast the right stick turns the camera left and right.", { min = 0.5, max = 5, step = 0.1, format = Decimal }),
					Row("slider", "GAMEPAD_PITCH_SPEED", "Up and Down Speed", "GamePadCameraPitchSpeed", 1,
						"How fast the right stick tilts the camera up and down.", { min = 0.5, max = 5, step = 0.1, format = Decimal }),
					Row("toggle", "INVERT_GAMEPAD_YAW", "Invert Gamepad Yaw", "gamepadInvertYaw", false,
						"Right stick left turns the camera right."),
					Row("toggle", "INVERT_GAMEPAD_PITCH", "Invert Gamepad Pitch", "gamepadInvertPitch", false,
						"Right stick up tilts the camera down, as in a flight game."),
				} },
			},
			{
				{ "Moving", {
					Row("slider", "GAMEPAD_RUN_THRESHOLD", "Run Threshold", "GamePadRunThreshold", 0.5,
						"How far the left stick goes before you run instead of walk.", { min = 0, max = 1, step = 0.1, format = Decimal }),
					Row("toggle", "FOLLOW_TERRAIN", "Follow Terrain", "cameraTerrainTilt", false,
						"The camera tilts with hills and slopes."),
				} },
			},
		})
	end,
})
