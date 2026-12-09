-- Camera and feel: WoW Forever's own controller camera and movement settings, in the game's
-- order, with its names, descriptions and defaults (blizzard_settingsdefinitions_shared/
-- gamepad.lua, RegisterGamepadCameraSettings; the English text below is Forever's own
-- GlobalStrings, only used if the game's are missing). Padline keeps no copy: each row reads
-- and writes the game's setting.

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

-- The preview (the author, 8 Dec: it showed nothing): the stick, and what the camera or the character
-- does when it is pushed, drawn from the settings as they are now. Speed sets the arrow's length,
-- Invert flips it, Follow Camera's offset tilts the view, the face angles show as a wedge.
local function Arrow(part, key)
	local arrow = part[key]
	if not arrow then
		arrow = { line = part:CreateLine(nil, "ARTWORK"), head1 = part:CreateLine(nil, "ARTWORK"), head2 = part:CreateLine(nil, "ARTWORK") }
		for _, line in pairs(arrow) do
			line:SetThickness(3)
			line:SetColorTexture(UI.COLOR.gold[1], UI.COLOR.gold[2], UI.COLOR.gold[3], 1)
		end
		part[key] = arrow
	end
	return arrow
end
local function DrawArrow(arrow, part, x, y, dx, dy)
	local len = math.sqrt(dx * dx + dy * dy)
	for _, line in pairs(arrow) do
		line:SetShown(len > 1)
	end
	if len <= 1 then
		return
	end
	local ux, uy = dx / len, dy / len
	arrow.line:SetStartPoint("CENTER", part, x, y)
	arrow.line:SetEndPoint("CENTER", part, x + dx, y + dy)
	for index, side in ipairs({ 1, -1 }) do
		local head = index == 1 and arrow.head1 or arrow.head2
		head:SetStartPoint("CENTER", part, x + dx, y + dy)
		head:SetEndPoint("CENTER", part, x + dx - 9 * ux + 6 * side * uy, y + dy - 9 * uy - 6 * side * ux)
	end
end
local function CameraPreview(part, row)
	if not part.stick then
		part.stick = UI.Text(part, "GameFontHighlightLarge", UI.COLOR.text)
		part.stick.keySize = 34
		part.stick:SetPoint("CENTER", part, "CENTER", -70, 0)
		part.view = UI.Fill(part:CreateTexture(nil, "BACKGROUND", nil, 1), UI.COLOR.selected)
		part.view:SetSize(110, 80)
		part.view:SetPoint("CENTER", part, "CENTER", 50, 0)
		part.horizon = part:CreateLine(nil, "ARTWORK")
		part.horizon:SetThickness(1)
		part.horizon:SetColorTexture(UI.COLOR.muted[1], UI.COLOR.muted[2], UI.COLOR.muted[3], 1)
		part.me = UI.Fill(part:CreateTexture(nil, "ARTWORK", nil, 2), UI.COLOR.text)
		part.me:SetSize(8, 14)
		part.note = UI.Text(part, "GameFontHighlightSmall", UI.COLOR.muted)
		part.note:SetPoint("BOTTOMLEFT", 8, 8)
		part.note:SetPoint("BOTTOMRIGHT", -8, 8)
		part.note:SetWordWrap(false)
	end
	local moving = row and row.cvar and row.cvar:find("Face") or (row and row.cvar and row.cvar:find("Threshold"))
	part.stick:SetText(moving and "{lstick}" or "{rstick}")
	local yaw = tonumber(GetCVar("GamePadCameraYawSpeed")) or 1.3
	local pitch = tonumber(GetCVar("GamePadCameraPitchSpeed")) or 1
	local invertYaw = GetCVar("gamepadInvertYaw") == "1"
	local invertPitch = GetCVar("gamepadInvertPitch") == "1"
	local offset = tonumber(GetCVar("GamepadCameraFollowPitchOffset")) or 15
	local follow = GetCVar("GamepadCameraFollowOnStick") == "1"
	local horizon = follow and (offset - 15) * 0.8 or 0
	part.horizon:SetStartPoint("CENTER", part.view, -55, horizon)
	part.horizon:SetEndPoint("CENTER", part.view, 55, horizon)
	part.me:ClearAllPoints()
	part.me:SetPoint("BOTTOM", part.view, "BOTTOM", 0, 10)
	-- Stick pushed right and up: where the view turns.
	DrawArrow(Arrow(part, "yawArrow"), part, 50, 0, (invertYaw and -1 or 1) * yaw * 9, 0)
	DrawArrow(Arrow(part, "pitchArrow"), part, 50, 0, 0, (invertPitch and -1 or 1) * pitch * 7)
	if moving then
		part.note:SetText("Push the stick: you move and face it")
	else
		part.note:SetText(("Right: turns %s · Up: looks %s"):format(invertYaw and "left" or "right",
			invertPitch and "down" or "up"))
	end
end

UI.AddPage({
	section = "Camera and feel",
	tab = "Camera",
	title = "Camera and feel",
	Preview = CameraPreview,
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
					}),
				} },
			},
			{
				{ "Moving", {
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
				} },
			},
		})
	end,
})
