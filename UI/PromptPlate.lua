-- The prompts' plates other than Interact's own (Rez Prompt, Player Options Prompt; boards RezPrompt,
-- PlayerOptionsPrompt). One widget for each of them (rule 9): the Interact Prompt's look
-- (UI.InteractPrompt.DressPlate, its text size, fades, Show Name, Show Badge and size), at the
-- Interact plate's own place, since one plate shows at a time (the author, 14 Dec 6:30 AM CT;
-- ns.PROMPT_RANK). The line: the button as its picture ("{lt} + {rt} + {left}"), the words, the
-- name in the game's yellow, the badge at the right end (a spell's icon or a game atlas). A plain
-- frame, never protected; hidden under the same things as the Interact Prompt.
--
-- UI.PromptPlate.New{ kind, frameName, sample, On = fn, Wanted = fn, Left = fn } -> a plate object with
-- Line, Now, Update, Preview, Frame, Place, Tick. kind is its name in ns.PROMPT_RANK; Wanted()
-- is what it would show with nothing ranked above it. Left(), for a plate that goes by itself: the share
-- of its time still to go (1 to 0, nil for none), drawn round its edge (Plate.Timer).

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; its plates hang from ns.Layer.)
local part = ns.Part("PromptPlate")
local UI = ns.UI
local C = UI.COLOR

local Plate = {}
UI.PromptPlate = Plate

local HEIGHT, KEY = 34, 24
local PAD_LEFT, PAD_RIGHT = 20, 26
local BADGE, BADGE_GAP = 26, 6
local LATER_GAP = 12
local LINGER = 0.25
local YELLOW = "ffd100"

local function Fade(key)
	local value = ns.db.prompt[key]
	return type(value) == "number" and value or ns.defaults.prompt[key]
end

-- The line: "{lt} + {rt} + {left} Redemption: Aldric". A plate with keys of its own names them
-- (New Rank: "{bottom}"), and one that asks a question ends on its quiet way out ("{right} Not now").
local function Hex(color)
	return ("%02x%02x%02x"):format(math.floor(color[1] * 255 + 0.5), math.floor(color[2] * 255 + 0.5), math.floor(color[3] * 255 + 0.5))
end
function Plate.Line(now)
	local text = (now.keys or ns.BindKeys(now.layer, now.spot)) .. " " .. now.label
	if now.name and ns.db.prompt.name ~= false then
		text = text .. ": |cff" .. YELLOW .. now.name .. "|r"
	end
	return text
end
function Plate.Later(now)
	return now.later and ("|cff" .. Hex(C.muted) .. now.later .. "|r") or nil
end

-- What every kind of plate would show now, unranked (the rank reads it: ns.PromptShows).
local kinds = {}
function Plate.Wanting()
	local wanting = { interact = UI.InteractPrompt.Raw() ~= nil }
	for kind, plate in pairs(kinds) do
		wanting[kind] = plate.Wanted() ~= nil
	end
	return wanting
end

-- Each plate's frame hidden at once (a plate ranked above has the place now).
local function HideNow(frame)
	if frame then
		frame:SetAlpha(0)
		frame:Hide()
	end
end
Plate.HideNow = HideNow

---------------------------------------------------------------------------
-- The time left, round the plate's edge (the author, 15 Dec, on the Nameplates hint: "a progress bar that
-- goes around the border, following the edges"; board SetupFirstRun). One timer for every plate that goes
-- by itself (rule 9): a plate turns it on with UI.PromptPlate.Timer(plate, height), then each frame
-- timer.Set(left), left the share of its time still to go (1 full, 0 gone), or nil to hide it.
-- A bright gold line starts at the top centre and runs clockwise round the plate's outline; it
-- shortens back toward its start as the time goes. Behind it the plate's own gold edge is dimmed to
-- about 55%, so the line reads as the time. The plate is pointed (tools/draw_plate.py: the point
-- reaches 26 of the picture's 64 rows in from each end), so the line is drawn as seven straight lines,
-- one for each part of the outline, each lit for its share of the time left, in order.
local TIMER_GOLD = { 1, 0.827, 0.302 }
local TIMER_DIM = { 0.043, 0.039, 0.035, 0.45 } -- (the plate's dark gap colour, over its edge)
local TIMER_THICK, TIMER_GLOW, TIMER_GLOW_ALPHA = 3, 7, 0.22
local POINT_SHARE = 26 / 64 -- (how far the point reaches in, per unit of the plate's height)
local TIMER_INSET = 1 -- (from the outline to the line's middle: on the plate's gold edge)

-- The outline's corners, clockwise from the top centre, in the plate's own units from its top left
-- (y down), for a plate this wide and high.
local function Outline(width, height)
	local p, i = POINT_SHARE * height + TIMER_INSET * 0.6, TIMER_INSET
	local tip = TIMER_INSET * 1.6
	return {
		{ width / 2, i }, { width - p, i }, { width - tip, height / 2 }, { width - p, height - i },
		{ p, height - i }, { tip, height / 2 }, { p, i }, { width / 2, i },
	}
end
Plate.Outline = Outline

function Plate.Timer(plate, height)
	local timer = { lit = 0, length = 0 }
	local dim, glow, line = {}, {}, {}
	local function Line(color, alpha, thick, layer, sub)
		local each = plate:CreateLine(nil, layer, nil, sub)
		each:SetColorTexture(color[1], color[2], color[3], alpha)
		each:SetThickness(thick)
		each:Hide()
		return each
	end
	for index = 1, 7 do
		dim[index] = Line(TIMER_DIM, TIMER_DIM[4], TIMER_THICK - 1, "BORDER", 1)
		glow[index] = Line(TIMER_GOLD, TIMER_GLOW_ALPHA, TIMER_GLOW, "BORDER", 2)
		glow[index]:SetBlendMode("ADD")
		line[index] = Line(TIMER_GOLD, 1, TIMER_THICK, "BORDER", 3)
	end
	local function Hide()
		for index = 1, 7 do
			dim[index]:Hide()
			glow[index]:Hide()
			line[index]:Hide()
		end
		timer.left, timer.lit = nil, 0
	end
	local function Put(each, from, to)
		each:SetStartPoint("TOPLEFT", plate, from[1], -from[2])
		each:SetEndPoint("TOPLEFT", plate, to[1], -to[2])
		each:Show()
	end
	-- left: 0 to 1 (nil hides it).
	function timer.Set(left)
		if type(left) ~= "number" then
			Hide()
			return
		end
		left = math.max(0, math.min(1, left))
		local corners = Outline(plate:GetWidth() or 0, height)
		local lengths, total = {}, 0
		for index = 1, 7 do
			local a, b = corners[index], corners[index + 1]
			lengths[index] = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
			total = total + lengths[index]
		end
		local rest = total * left
		timer.left, timer.length, timer.lit = left, total, 0
		for index = 1, 7 do
			local a, b = corners[index], corners[index + 1]
			Put(dim[index], a, b)
			local share = lengths[index] > 0 and math.min(1, rest / lengths[index]) or 0
			if share > 0 then
				local to = { a[1] + (b[1] - a[1]) * share, a[2] + (b[2] - a[2]) * share }
				Put(glow[index], a, to)
				Put(line[index], a, to)
				timer.lit = timer.lit + lengths[index] * share
				rest = rest - lengths[index] * share
			else
				glow[index]:Hide()
				line[index]:Hide()
			end
		end
	end
	timer.Hide = Hide
	-- (The tests read the lines.)
	timer.lines = line
	return timer
end

function Plate.New(spec)
	local self = { kind = spec.kind }
	local frame, want, wanted
	local gone = 0

	local function Place()
		local prompt = UI.InteractPrompt.Ensure()
		frame:SetScale(ns.db.prompt.scale or 1)
		frame:ClearAllPoints()
		frame:SetPoint("CENTER", prompt, "CENTER", 0, 0)
	end
	self.Place = Place

	local function Fit()
		local width = math.ceil(frame.text:GetStringWidth() or 0)
		if frame.badge:IsShown() then
			width = width + BADGE_GAP + BADGE
		end
		if frame.later:IsShown() then
			width = width + LATER_GAP + math.ceil(frame.later:GetStringWidth() or 0)
		end
		frame:SetWidth(PAD_LEFT + width + PAD_RIGHT)
	end

	local function Tick(elapsed)
		local alpha = frame:GetAlpha() or 0
		if want then
			local time = Fade("fadeIn")
			alpha = time > 0 and math.min(1, alpha + elapsed / time) or 1
		else
			gone = gone + elapsed
			if gone >= LINGER then
				local time = Fade("fadeOut")
				alpha = time > 0 and math.max(0, alpha - elapsed / time) or 0
			end
		end
		frame:SetAlpha(alpha)
		if alpha <= 0 and not want then
			frame:Hide()
		end
		-- (Its time left, round the edge: a plate that goes by itself, spec.Left. Held as it was while it
		-- fades out; none on the Live Preview's sample.)
		if frame.timer and want then
			frame.timer.Set(not want.sample and spec.Left() or nil)
		end
	end
	self.Tick = function(elapsed)
		if frame then
			Tick(elapsed)
		end
	end

	local function Make()
		frame = CreateFrame("Frame", nil, ns.Layer)
		UI.Name(frame, spec.frameName)
		frame:SetHeight(HEIGHT)
		frame:SetFrameStrata("MEDIUM")
		frame:EnableMouse(false)
		UI.InteractPrompt.DressPlate(frame, HEIGHT)
		frame.text = UI.Text(frame, "GameFontHighlight", C.text)
		frame.text.keySize = KEY
		local file, _, flags = frame.text:GetFont()
		if file then
			frame.text:SetFont(file, 16, flags)
		end
		frame.text:SetPoint("LEFT", PAD_LEFT, 0)
		frame.text:SetWordWrap(false)
		frame.badge = frame:CreateTexture(nil, "ARTWORK")
		frame.badge:SetSize(BADGE, BADGE)
		frame.badge:SetPoint("LEFT", frame.text, "RIGHT", BADGE_GAP, 0)
		frame.badge:Hide()
		frame.later = UI.Text(frame, "GameFontHighlight", C.muted)
		frame.later.keySize = 20
		frame.later:SetWordWrap(false)
		frame.later:Hide()
		frame:SetAlpha(0)
		frame:Hide()
		if spec.Left then
			frame.timer = Plate.Timer(frame, HEIGHT)
		end
		frame:SetScript("OnUpdate", ns.Metered("PromptPlate", function(_, elapsed) Tick(elapsed) end))
		UI.AddRoot(frame, true)
	end

	self.Line = Plate.Line
	self.Wanted = function()
		if UI.InteractPrompt.Covered() then
			return nil
		end
		return spec.Wanted()
	end

	-- What the plate shows now, or nil (the tests read it): its line, when nothing ranked above
	-- it has one (ns.PromptShows).
	function self.Now()
		if wanted and spec.On() then
			return type(wanted) == "table" and wanted or spec.sample
		end
		local now = self.Wanted()
		if now and not ns.PromptShows(spec.kind, Plate.Wanting()) then
			return nil
		end
		return now
	end

	function self.Update()
		local now = self.Now()
		if now then
			if not frame then
				Make()
			end
			want, gone = now, 0
			frame.text:SetText(Plate.Line(now))
			if ns.db.prompt.badge ~= false and (now.icon or now.atlas) then
				if now.atlas then
					frame.badge:SetTexCoord(0, 1, 0, 1)
					frame.badge:SetAtlas(now.atlas)
				else
					frame.badge:SetTexture(now.icon)
					frame.badge:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				end
				frame.badge:Show()
			else
				frame.badge:Hide()
			end
			local later = Plate.Later(now)
			frame.later:SetShown(later ~= nil)
			if later then
				frame.later:SetText(later)
				frame.later:ClearAllPoints()
				frame.later:SetPoint("LEFT", frame.badge:IsShown() and frame.badge or frame.text, "RIGHT", LATER_GAP, 0)
			end
			Fit()
			if not frame:IsShown() then
				Place()
				frame:Show()
			end
			if now.sample then
				frame:SetAlpha(1)
			end
		elseif frame then
			want = nil
			-- (Covered, Off, or a plate ranked above wants the place: gone at once, never two
			-- plates over each other. Else it lingers and fades: the thing went out of reach.)
			if UI.InteractPrompt.Covered() or not spec.On() or self.Wanted() then
				HideNow(frame)
			end
		end
		-- (A plate that takes keys while it shows: told each time, New Rank's bare Cross and Circle.)
		if spec.Showing then
			spec.Showing(now ~= nil and not now.sample)
		end
	end

	-- The Interact page's Live Preview, while this plate's row is the one in view. sample: another of
	-- its lines to show instead of spec.sample (New Spell Prompt on New Rank's plate).
	function self.Preview(on, sample)
		wanted = on and (sample or true) or nil
		self.Update()
		if frame and not self.Now() then
			HideNow(frame)
		end
		return wanted and frame or nil
	end
	function self.Previewing()
		return wanted ~= nil
	end

	function self.Frame()
		return frame
	end

	kinds[spec.kind] = self
	part.Listen(spec.tick, self.Update)
	-- (Any plate's change may hand the place to another: each looks again.)
	for _, tick in ipairs({ "PROMPT_TICK", "PROMPT_MARK", "INTERACT_CHANGED", "REZ_TICK", "OPTIONS_TICK", "NEWRANK_TICK" }) do
		if tick ~= spec.tick then
			part.Listen(tick, function()
				if frame and frame:IsShown() then
					Place()
				end
				self.Update()
			end)
		end
	end
	part.Listen("DEVICE_CHANGED", function()
		if frame and frame:IsShown() then
			self.Update()
		end
	end)
	return self
end

-- Each plate other than Interact's, in one line for /fpad check and the recorder: what it would show,
-- whether it shows, and its frame (the Player Options plate missing on a friendly player, 17 Dec).
function Plate.State()
	local words = {}
	local list = {}
	for kind in pairs(kinds) do
		table.insert(list, kind)
	end
	table.sort(list)
	for _, kind in ipairs(list) do
		local plate = kinds[kind]
		local wants = plate.Wanted() ~= nil
		local now = plate.Now() ~= nil
		local frame = plate.Frame()
		local look = frame and ("%s, seen %s, alpha %.2f"):format(frame:IsShown() and "shown" or "hidden",
			frame:IsVisible() and "y" or "n", frame:GetAlpha() or 0) or "not made"
		-- (Where it is and what it says: the author's log, 18 Dec, had the options plate shown, seen and at
		-- alpha 1 while none was on his screen.)
		if frame and frame:IsShown() then
			local left, bottom = frame:GetLeft(), frame:GetBottom()
			local width, height = frame:GetWidth(), frame:GetHeight()
			local text = frame.text and frame.text:GetText()
			look = look .. (", on screen alpha %.2f, at %s, size %s, scale %.2f, text %s"):format(
				frame.GetEffectiveAlpha and frame:GetEffectiveAlpha() or 0,
				left and ("%.0f,%.0f"):format(left, bottom) or "nowhere",
				width and ("%.0fx%.0f"):format(width, height) or "none", frame:GetEffectiveScale() or 0,
				(type(text) == "string" and not ns.Secret(text) and text ~= "") and ("\"" .. text .. "\"") or "none")
		end
		table.insert(words, ("%s %s (%s)"):format(kind, now and "shows" or (wants and "held back" or "nothing"), look))
	end
	return table.concat(words, " · ")
end

-- Whether a plate other than Interact's is in the page's Live Preview (the Interact sample steps
-- aside for it, one plate at a time).
function Plate.AnyPreviewing()
	for _, plate in pairs(kinds) do
		if plate.Previewing() then
			return true
		end
	end
	return false
end

-- (Off: each plate looks again, and as every prompt's source is off by now, each hides.)
function part.Disable()
	for _, plate in pairs(kinds) do
		plate.Update()
	end
end
