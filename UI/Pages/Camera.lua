-- Camera and feel: WoW Forever's own controller camera and movement settings, in the game's
-- order, with its names, descriptions and defaults (blizzard_settingsdefinitions_shared/
-- gamepad.lua, RegisterGamepadCameraSettings; the English text below is Forever's own
-- GlobalStrings, only used if the game's are missing). FamiliarPad keeps no copy: each row reads
-- and writes the game's setting.

local _, ns = ...
local UI = ns.UI

local Label = ns.GameText

local function Number(cvar)
	-- (Written as text, as the game's own settings write it: C_CVar.SetCVar(name, tostring(value)).)
	return function() return tonumber(GetCVar(cvar)) end, function(value) SetCVar(cvar, tostring(value)) end
end
local function Bool(cvar)
	return function() return GetCVar(cvar) == "1" end, function(value) SetCVar(cvar, value and "1" or "0") end
end

-- The game's own default for a setting it gives none for in the panel (the checkboxes).
local function GameDefault(cvar, kind)
	local value = C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(cvar)
	if kind == "toggle" then
		return value == "1"
	end
	return tonumber(value)
end

local function Row(kind, global, fallback, cvar, default, tip, tipFallback, extra)
	local get, set = (kind == "toggle" and Bool or Number)(cvar)
	if kind == "choice" then
		get, set = Number(cvar)
	end
	local row = { label = Label(global, fallback), kind = kind, get = get, set = set, about = Label(tip, tipFallback), cvar = cvar }
	if default == nil then
		row.default = GameDefault(cvar, kind)
	else
		row.default = default
	end
	for key, value in pairs(extra or {}) do
		row[key] = value
	end
	return row
end

local function Decimal(value)
	return value and ("%.1f"):format(value) or ""
end
local function Hundredths(value)
	return value and ("%.2f"):format(value) or ""
end
local function Degrees(value)
	return value and ("%d°"):format(value) or ""
end

-- Moving Style: the two face angles as one choice (the author, 12 Dec: the setup guide's Moving page had
-- no setting in the window). ConsolePort's Movement cards' numbers (facts only): { travel, combat }.
-- The setup guide's Moving page uses this one list (rule 9).
ns.MOVING_STYLES = {
	{ "Tank", "Turns. In Combat: sidesteps, backs up.", { 0, 180 } },
	{ "Balanced", "Sidesteps. Turns when pulled back.", { 115, 115 } },
	{ "Follow", "Always turns, never backs up.", { 0, 0 } },
}
local GAME_MOVING = { 0, 105 } -- (the game's own defaults)
local FACE = { "GamePadFaceMovementMaxAngle", "GamePadFaceMovementMaxAngleCombat" }
local function MovingStyle()
	local travel, combat = tonumber(GetCVar(FACE[1])) or 0, tonumber(GetCVar(FACE[2])) or 105
	if travel == GAME_MOVING[1] and combat == GAME_MOVING[2] then
		return "game"
	end
	for _, entry in ipairs(ns.MOVING_STYLES) do
		if entry[3][1] == travel and entry[3][2] == combat then
			return entry[1]
		end
	end
	return "own"
end
local function SetMovingStyle(value)
	local angles = value == "game" and GAME_MOVING
	for _, entry in ipairs(ns.MOVING_STYLES) do
		if entry[1] == value then
			angles = entry[3]
		end
	end
	if angles then
		SetCVar(FACE[1], tostring(angles[1]))
		SetCVar(FACE[2], tostring(angles[2]))
	end
end
local MOVING_CHOICES = { { "game", "The Game's" } }
for _, entry in ipairs(ns.MOVING_STYLES) do
	table.insert(MOVING_CHOICES, { entry[1], entry[1] })
end

-- The style's name as the row shows it (UI/MovingDials.lua's title).
function UI.MovingStyleName(value)
	value = value or MovingStyle()
	for _, choice in ipairs(MOVING_CHOICES) do
		if choice[1] == value then return choice[2] end
	end
	return "Your Own"
end

local Dials = UI.MovingDials
local picked -- (the row the live view is on: the moving rows draw the dials, the rest are felt)
local function Moving(row)
	return row and Dials.ROWS[row.label]
end

UI.AddPage({
	section = "Camera and feel",
	tab = "Camera",
	live = {
		noPreview = function(row)
			if Moving(row) then
				return nil
			end
			return "camera settings are felt, not drawn. Turn the camera and walk about while you change a row."
		end,
		beforeAfter = false, -- (you feel the camera: two values taking turns would fight your hands; board LiveBeforeAfter)
		side = "left",
		note = function()
			if Moving(picked) then
				return "Live: the dials in the middle of the screen show where {lstick} sidesteps and where it turns."
			end
			return "Live: nothing to draw, you feel it. Turn the camera and walk about while you change a row."
		end,
		-- (Moving Style and the rows under it: the dials, board MovingStyle; the author OK'd 12 Dec.)
		Focus = function(row)
			picked = row
			Dials.Show(row)
		end,
		Stop = function()
			picked = nil
			Dials.Show(nil)
		end,
		Watch = function(row)
			if Moving(row) then
				return Dials.Frame(), "the Moving Style dials"
			end
		end,
	},
	title = "Camera",
	sub = "WoW Forever's own controller camera and movement settings, the same as in its Options.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ Label("CAMERA_LABEL", "Camera"), {
					Row("slider", "GAMEPAD_YAW_SPEED", "Horizontal Speed", "GamePadCameraYawSpeed", 1.3,
						"GAMEPAD_YAW_SPEED_TOOLTIP", "Adjust the speed at which you turn the camera horizontally with the analog stick.",
						{ min = 0.5, max = 5, step = 0.1, format = Decimal }),
					Row("slider", "GAMEPAD_PITCH_SPEED", "Vertical Speed", "GamePadCameraPitchSpeed", 1,
						"GAMEPAD_PITCH_SPEED_TOOLTIP", "Adjust the speed at which you turn the camera vertically with the analog stick.",
						{ min = 0.5, max = 5, step = 0.1, format = Decimal }),
					Row("toggle", "INVERT_GAMEPAD_YAW", "Invert Gamepad Yaw", "gamepadInvertYaw", nil,
						"OPTION_TOOLTIP_INVERT_GAMEPAD_YAW", "Invert the direction the gamepad's right stick rotates the camera horizontally."),
					Row("toggle", "INVERT_GAMEPAD_PITCH", "Invert Gamepad Pitch", "gamepadInvertPitch", nil,
						"OPTION_TOOLTIP_INVERT_GAMEPAD_PITCH", "Invert the direction the gamepad's right stick rotates the camera vertically."),
					Row("toggle", "GAMEPAD_FOLLOW_CAMERA", "Follow Camera", "GamepadCameraFollowOnStick", false,
						"OPTION_TOOLTIP_GAMEPAD_FOLLOW_CAMERA", "Camera follows the player while remaining centered behind them."),
					Row("slider", "GAMEPAD_FOLLOW_CAMERA_PITCH_OFFSET", "Follow Camera Pitch Offset", "GamepadCameraFollowPitchOffset", 15,
						"OPTION_TOOLTIP_GAMEPAD_FOLLOW_CAMERA_PITCH_OFFSET", "Offset in degrees from character center that the follower camera will maintain.",
						{ min = 0, max = 45, step = 1, format = Degrees }),
					Row("choice", "GAMEPAD_TURN_WITH_CAMERA", "Turn Player with Camera", "GamePadTurnWithCamera", 3, nil, nil, {
						choices = {
							{ 0, Label("GAMEPAD_TURN_WITH_CAMERA_OPTION_MOVING", "Player turns with camera when moving") },
							{ 1, Label("GAMEPAD_TURN_WITH_CAMERA_OPTION_MOVING_COMBAT", "Player turns with camera when moving or in combat") },
							{ 3, Label("GAMEPAD_TURN_WITH_CAMERA_OPTION_MOVING_COMBAT_CASTING", "Player turns with camera when moving, in combat or casting") },
							{ 2, Label("GAMEPAD_TURN_WITH_CAMERA_OPTION_ALWAYS", "Player always turns with camera") },
						},
						about = "When your character turns to face where the camera looks.",
						width = 220,
						-- (The game's long wording took four lines in the narrow Live Preview and ran over
						-- the rows above and below: the author's screenshot, 12 Dec. The box says it short.)
						format = function(value)
							return ({ [0] = "Moving", [1] = "Moving, Combat", [3] = "Moving, Combat, Casting", [2] = "Always" })[value]
								or tostring(value)
						end,
					}),
				}, game = true },
			},
			{
				{ "Moving", {
					{ label = "Moving Style", kind = "choice", choices = MOVING_CHOICES, default = "game",
						get = MovingStyle, set = SetMovingStyle,
						format = function(value) return UI.MovingStyleName(value) end,
						about = function()
							-- (Short, one style a line: the docked About is 230 tall at most, and the long
							-- version ran under the window's prompts. The author's screenshot, 12 Dec.)
							local lines = { "Turning as you walk with {lstick}: sets both angles below.",
								"The Game's: Turns. In Combat: sidesteps." }
							for _, entry in ipairs(ns.MOVING_STYLES) do
								table.insert(lines, entry[1] .. ": " .. entry[2])
							end
							table.insert(lines, "Your Own: the angles below, set by hand.")
							return table.concat(lines, "\n")
						end },
					Row("slider", "GAMEPAD_MOVEMENT_FACE_ANGLE", "Movement Face Angle", "GamePadFaceMovementMaxAngle", 0,
						"OPTION_TOOLTIP_GAMEPAD_MOVEMENT_FACE_ANGLE", "Stick angle past the set value will make the player face the stick movement; otherwise, the player strafes while facing the camera direction. Only applies when not in combat.",
						{ min = 0, max = 180, step = 1, format = Degrees }),
					Row("slider", "GAMEPAD_MOVEMENT_FACE_ANGLE_COMBAT", "Movement Face Angle Combat", "GamePadFaceMovementMaxAngleCombat", 105,
						"OPTION_TOOLTIP_GAMEPAD_MOVEMENT_FACE_ANGLE_COMBAT", "Stick angle past the set value will make the player face the stick movement; otherwise, the player strafes while facing the camera direction. Only applies when in combat.",
						{ min = 0, max = 180, step = 1, format = Degrees }),
					Row("slider", "GAMEPAD_BACK_PEDAL_THRESHOLD", "Backpedal Stick Threshold", "GamePadBackPedalThreshold", 0.6,
						"OPTION_TOOLTIP_GAMEPAD_BACK_PEDAL_THRESHOLD", "The stick magnitude must be greater than or equal to this value to face the direction of movement rather than backpedaling. A value of 0 is disabled.",
						{ min = 0, max = 1, step = 0.05, format = Hundredths }),
					Row("slider", "GAMEPAD_RUN_THRESHOLD", "Stick Run Threshold", "GamePadRunThreshold", 0.5,
						"OPTION_TOOLTIP_GAMEPAD_RUN_THRESHOLD", "The stick magnitude must be greater than this value to run.",
						{ min = 0, max = 1, step = 0.1, format = Decimal }),
					Row("toggle", "GAMEPAD_FACE_MOVEMENT_MOUNTED", "Face Movement while Mounted", "GamePadFaceMovementMount", nil,
						"OPTION_TOOLTIP_GAMEPAD_FACE_MOVEMENT_MOUNTED", "Always face the stick movement direction while on a mount, not in combat, and not gliding."),
					Row("toggle", "GAMEPAD_FACE_MOVEMENT_SWIMMING", "Face Movement while Swimming", "GamePadFaceMovementSwimming", nil,
						"OPTION_TOOLTIP_GAMEPAD_FACE_MOVEMENT_SWIMMING", "Always face the stick movement direction while swimming and not in combat."),
					Row("toggle", "GAMEPAD_FACE_MOVEMENT_GLIDING", "Face Movement while Gliding", "GamePadFaceMovementFreeFlying", nil,
						"OPTION_TOOLTIP_GAMEPAD_FACE_MOVEMENT_GLIDING", "Always face the stick movement direction while gliding and not in combat."),
				}, game = true },
			},
		})
	end,
})
