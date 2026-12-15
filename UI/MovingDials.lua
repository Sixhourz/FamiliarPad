-- Moving Style's dials (board MovingStyle; the author OK'd it 12 Dec 4:56 PM CT: "Looks good. Go ahead").
-- While Camera and feel › Camera is in Live Preview and a moving row is picked (Moving Style, either
-- Movement Face Angle, Backpedal Stick Threshold), two dials show in the middle of the free screen,
-- above where the character stands: Out of Combat and In Combat. Each is the game's own controller
-- targeting radial: its blue sections fanned over where {lstick} sidesteps (or backs up) still facing
-- the camera, its white ring (out of combat) or red ring (in combat), and the minimap's player arrow in
-- the middle, facing where the camera looks. The rest of the dial is where the character turns to face
-- the way you push. A chevron on each ring follows the left stick, and the line under the dials says
-- what that push does, read from the game's settings as they are now, so a change shows at once.
--
-- In the world near the character was asked first: an add-on can't draw on the ground and the game
-- doesn't say where the character stands on the screen, so the dials sit in the middle instead.
--
-- What the game does (its own words, OPTION_TOOLTIP_GAMEPAD_MOVEMENT_FACE_ANGLE and
-- OPTION_TOOLTIP_GAMEPAD_BACK_PEDAL_THRESHOLD): a stick angle past the set value makes the player
-- face the stick's way, otherwise the player strafes facing the camera; the stick must be pushed at
-- least the Backpedal Stick Threshold to face the way of movement rather than backpedal (0: off).
-- Not yet seen in the game.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. A widget maker: the scripts it sets run on frames under ns.Layer.)
ns.Part("MovingDials")
local UI = ns.UI
local C = UI.COLOR

local Dials = {}
UI.MovingDials = Dials

-- The game's art (atlas tables 1.60.1.71346, KNOWN_ATLASES). The wedge, 170 x 153: its two edges
-- meet 60 below its box, 44.4 degrees apart, 189 out from where they meet.
Dials.WEDGE = "gamepad-targetingradial-section-focused"
Dials.DISC = "gamepad-targetingradial-radial-circle"
Dials.RING = { travel = "gamepad-targetingradial-active", combat = "gamepad-targetingradial-incombat" }
Dials.ARROW = "UI-HUD-Minimap-Arrow-Player"
Dials.CHEVRON = "gamepad-targetingradial-softindicator"
local WEDGE_W, WEDGE_H, WEDGE_SPAN, WEDGE_OUT = 170, 153, 44.4, 189
local WEDGE_MIDDLE = 212.7 - WEDGE_H / 2 -- (from where the edges meet to the box's middle)
local WEDGES = 9 -- (180 degrees each way: 360 / 44.4, rounded up)

local RADIUS = 92
local GAP = 76 -- (between the dials)
local STICK_LEAST = 0.2 -- (a stick closer to the middle than this is at rest)

local FACE = { travel = "GamePadFaceMovementMaxAngle", combat = "GamePadFaceMovementMaxAngleCombat" }
local BACKPEDAL = "GamePadBackPedalThreshold"
-- The rows that show the dials.
Dials.ROWS = { ["Moving Style"] = true, ["Movement Face Angle"] = true, ["Movement Face Angle Combat"] = true,
	["Backpedal Stick Threshold"] = true }

local frame

local function Angle(which)
	return math.max(0, math.min(180, tonumber(GetCVar(FACE[which])) or 0))
end

-- The left stick: its turn from straight ahead in degrees (clockwise, 0 to 360) and how far out
-- (0 to 1), or nil at rest.
function Dials.Stick()
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local stick = state and state.sticks and state.sticks[ns.RingStick("Left")]
	local x, y = stick and stick.x or 0, stick and stick.y or 0
	local len = stick and stick.len or math.sqrt(x * x + y * y)
	if len < STICK_LEAST then
		return nil
	end
	return math.deg(math.atan2(x, y)) % 360, math.min(1, len)
end

-- What a push does with the face angle given (0 to 180): "Runs forward", "Sidesteps", "Backs up" or
-- "Turns". off: degrees from straight ahead, either side (0 to 180); far: how far out (0 to 1).
function Dials.Does(angle, off, far)
	local threshold = tonumber(GetCVar(BACKPEDAL)) or 0
	if off > angle then
		-- (Past the angle the character faces the way of the push, unless a light pull back backpedals.)
		if off > 90 and threshold > 0 and far < threshold then
			return "Backs up"
		end
		return "Turns"
	end
	if off <= 20 then
		return "Runs forward"
	elseif off <= 90 then
		return "Sidesteps"
	end
	return "Backs up"
end

local WORDS = { ["Runs forward"] = "runs forward", ["Sidesteps"] = "sidesteps, facing the camera",
	["Backs up"] = "backs up, facing the camera", ["Turns"] = "turns to face the way you push" }

-- The line under the dials.
function Dials.Verdict()
	local turn, far = Dials.Stick()
	if not turn then
		return "Push {lstick} to see what it does."
	end
	local off = turn > 180 and 360 - turn or turn
	local travel, combat = Dials.Does(Angle("travel"), off, far), Dials.Does(Angle("combat"), off, far)
	if travel == combat then
		return "{lstick} " .. WORDS[travel]:gsub("^%l", string.upper) .. "."
	end
	return ("{lstick} Out of Combat: %s. In Combat: %s."):format(WORDS[travel], WORDS[combat])
end

-- One dial: the disc, the fan of wedges, the ring, the arrow, its words and the chevron.
local function MakeDial(parent, which)
	local dial = CreateFrame("Frame", nil, parent)
	UI.Name(dial, "moving.dial")
	dial:SetSize(2 * RADIUS + 16, 2 * RADIUS + 16)
	dial.which = which
	local art = UI.HasArt(Dials.WEDGE, Dials.DISC, Dials.RING[which], Dials.ARROW, Dials.CHEVRON)
	dial.art = art
	dial.disc = dial:CreateTexture(nil, "BACKGROUND")
	dial.disc:SetSize(2 * RADIUS, 2 * RADIUS)
	dial.disc:SetPoint("CENTER")
	if art then
		dial.disc:SetAtlas(Dials.DISC)
		dial.disc:SetVertexColor(0.1, 0.1, 0.12)
		dial.disc:SetAlpha(0.6)
	else
		UI.Fill(dial.disc, { 0, 0, 0, 0.5 })
	end
	dial.wedges = {}
	for index = 1, WEDGES do
		local wedge = dial:CreateTexture(nil, "ARTWORK")
		if art then
			wedge:SetAtlas(Dials.WEDGE)
		end
		wedge:Hide()
		dial.wedges[index] = wedge
	end
	dial.ring = dial:CreateTexture(nil, "OVERLAY")
	dial.ring:SetSize(2 * RADIUS + 16, 2 * RADIUS + 16)
	dial.ring:SetPoint("CENTER")
	if art then
		dial.ring:SetAtlas(Dials.RING[which])
	end
	dial.arrow = dial:CreateTexture(nil, "OVERLAY", nil, 2)
	dial.arrow:SetSize(30, 30)
	dial.arrow:SetPoint("CENTER")
	if art then
		dial.arrow:SetAtlas(Dials.ARROW)
	end
	dial.chevron = dial:CreateTexture(nil, "OVERLAY", nil, 3)
	dial.chevron:SetSize(26, 26)
	if art then
		dial.chevron:SetAtlas(Dials.CHEVRON)
	end
	dial.chevron:Hide()
	dial.words = {}
	for index = 1, 3 do
		local text = UI.Text(dial, "GameFontHighlight", C.text)
		text:SetJustifyH("CENTER")
		text:Hide()
		dial.words[index] = text
	end
	-- (Under the dial, on the panel: the dial's own box is only its ring.)
	dial.caption = UI.Text(parent, "GameFontHighlight", C.text)
	dial.caption:SetPoint("TOP", dial, "BOTTOM", 0, -6)
	return dial
end

-- Words on a dial, at a turn from straight ahead and a share of its radius.
local function Word(dial, index, text, turn, out, colour)
	local word = dial.words[index]
	word:ClearAllPoints()
	word:SetPoint("CENTER", dial, "CENTER", math.sin(math.rad(turn)) * RADIUS * out, math.cos(math.rad(turn)) * RADIUS * out)
	word:SetText(text)
	word:SetTextColor(colour[1], colour[2], colour[3])
	word:Show()
end

-- A dial drawn for its face angle: the fan over -angle to +angle, the words, the caption.
local function Draw(dial, angle)
	if dial.drawn == angle then
		return -- (only a change redraws the fan)
	end
	dial.drawn = angle
	local count = angle > 0 and math.ceil(2 * angle / WEDGE_SPAN) or 0
	local step = count > 0 and 2 * angle / count or 0
	local scale = (RADIUS - 4) / WEDGE_OUT
	for index, wedge in ipairs(dial.wedges) do
		if index <= count and dial.art then
			local turn = -angle + step * (index - 0.5)
			wedge:SetSize(WEDGE_W * scale * step / WEDGE_SPAN, WEDGE_H * scale)
			wedge:ClearAllPoints()
			wedge:SetPoint("CENTER", dial, "CENTER", math.sin(math.rad(turn)) * WEDGE_MIDDLE * scale,
				math.cos(math.rad(turn)) * WEDGE_MIDDLE * scale)
			wedge:SetRotation(-math.rad(turn)) -- (clockwise; SetRotation turns the other way)
			wedge:Show()
		else
			wedge:Hide()
		end
	end
	for _, word in ipairs(dial.words) do
		word:Hide()
	end
	if angle >= 180 then
		Word(dial, 1, "Sidesteps", -90, 0.6, C.text)
		Word(dial, 2, "Sidesteps", 90, 0.6, C.text)
		Word(dial, 3, "Backs up", 180, 0.45, C.text)
	elseif angle > 0 then
		Word(dial, 1, "Sidesteps", 0, 0.55, C.text)
		Word(dial, 2, "Turns", 180, 0.55, C.gold)
	else
		Word(dial, 1, "Turns", -90, 0.6, C.gold)
		Word(dial, 2, "Turns", 90, 0.6, C.gold)
		Word(dial, 3, "Turns", 180, 0.55, C.gold)
	end
	dial.caption:SetText(("%s: %d°"):format(dial.which == "combat" and "In Combat" or "Out of Combat", angle))
end

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(frame, "moving.dials")
	frame:SetFrameStrata("HIGH")
	frame:SetSize(4 * RADIUS + GAP + 32, 34 + 2 * RADIUS + 16 + 36 + 72) -- (title, dials, captions, two lines of verdict)
	frame.title = UI.Text(frame, "GameFontNormalLarge", C.title)
	frame.title:SetPoint("TOP", 0, 0)
	frame.travel = MakeDial(frame, "travel")
	frame.travel:SetPoint("TOP", frame, "TOP", -(RADIUS + GAP / 2 + 8), -34)
	frame.combat = MakeDial(frame, "combat")
	frame.combat:SetPoint("TOP", frame, "TOP", RADIUS + GAP / 2 + 8, -34)
	frame.verdict = UI.Text(frame, "GameFontHighlight", C.text)
	frame.verdict.keySize = 24
	frame.verdict:SetPoint("TOP", frame, "TOP", 0, -(34 + 2 * RADIUS + 16 + 36))
	frame.verdict:SetWidth(4 * RADIUS + GAP + 32)
	frame:Hide()
	-- (The stick is read 20 times a second, not every frame.)
	local wait = 0
	frame:SetScript("OnUpdate", function(_, elapsed)
		wait = wait - (elapsed or 0)
		if wait <= 0 then
			wait = 0.05
			Dials.Update()
		end
	end)
end

-- The middle of the screen the docked window leaves free, near the top, scaled down to fit it.
local function Place()
	local dock = UI.DockBox and UI.DockBox()
	local wide, tall = UIParent:GetWidth(), UIParent:GetHeight()
	local left, right = 0, wide
	if dock then
		if dock.left <= 0 then
			left = dock.right
		else
			right = dock.left
		end
	end
	-- (UI/Fit.lua: the one sizing rule, in the width the docked window leaves free.)
	local scale = UI.Fit(frame, "moving.dials", frame:GetWidth(), frame:GetHeight(), { room = { right - left, tall } })
	if not frame.fitWatched then
		frame.fitWatched = true
		UI.FitWatch(frame, Place)
	end
	frame:ClearAllPoints()
	frame:SetPoint("TOP", UIParent, "TOPLEFT", ((left + right) / 2) / scale, -(tall * 0.06) / scale)
end

-- Draws the dials as the settings and the stick are now.
function Dials.Update()
	if not (frame and frame:IsShown()) then
		return
	end
	local style = UI.MovingStyleName and UI.MovingStyleName() or ""
	frame.title:SetText("Moving Style: " .. style)
	Draw(frame.travel, Angle("travel"))
	Draw(frame.combat, Angle("combat"))
	local turn = Dials.Stick()
	for _, dial in ipairs({ frame.travel, frame.combat }) do
		if turn and dial.art then
			dial.chevron:ClearAllPoints()
			dial.chevron:SetPoint("CENTER", dial, "CENTER", math.sin(math.rad(turn)) * (RADIUS - 12),
				math.cos(math.rad(turn)) * (RADIUS - 12))
			dial.chevron:SetRotation(-math.rad(turn + 180)) -- (its point outward, the way of the push)
			dial.chevron:Show()
		else
			dial.chevron:Hide()
		end
	end
	frame.verdict:SetText(Dials.Verdict())
end

-- Shown for a moving row of a live Camera page, hidden for any other (nil: none).
function Dials.Show(row)
	local want = row and Dials.ROWS[row.label] and true or false
	if not want then
		if frame then
			frame:Hide()
		end
		return
	end
	if not frame then
		Make()
	end
	frame:Show()
	Place()
	Dials.Update()
end

function Dials.Frame()
	return frame
end
