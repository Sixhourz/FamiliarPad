-- Interact Prompt's plate (Core/Interact.lua has the press; spec doc "Interact Prompt"; board
-- InteractPrompt, the author picked the plate 11 Dec 10:44 PM: "it may look a bit nicer but not
-- exaggerated ... The prompt is the only thing that would show"). One line on a dark plate with
-- pointed ends, a thin gold edge and a soft inner line (Media/Prompt/Plate.tga, FamiliarPad's own
-- art): the button's picture, Interact or Loot, the name in the game's yellow.
--
-- A plain frame, never protected: it only shows what the next press does (ns.PromptNow, the same
-- reading the press is made from). It fades in over Fade In, and out over Fade Out once the thing
-- has been gone 0.25 s, so walking past doesn't flicker. Hidden while FamiliarPad's window, a ring
-- or the Main Menu, Quick Bind or Edit Mode is open, in a vehicle and in a cinematic. A piece in
-- Edit Mode ("Interact Prompt"), above the bar by default; the page's Live Preview shows it.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; the Interact Prompt's own switch is Core/Interact.lua's part.)
local part = ns.Part("InteractPlate")
local UI = ns.UI
local C = UI.COLOR

local Prompt = {}
UI.InteractPrompt = Prompt

local PLATE = "Interface\\AddOns\\FamiliarPad\\Media\\Prompt\\Plate"
local PLATE_W, PLATE_H, PLATE_CAP = 256, 64, 32 -- (tools/draw_plate.py)
local HEIGHT = 34 -- (text 16, the button's picture 24)
local PAD_LEFT, PAD_RIGHT = 20, 26 -- (the words sit a little left of the middle, as the board)
local KEY = 24
local LINGER = 0.25
local YELLOW = "ffd100" -- (the game's own yellow, NORMAL_FONT_COLOR)
local BELOW_BAR = 24 -- (above the bar by default: this far over its top)
-- The badge: what the thing is, at the plate's right end (the author, 11:35 PM 12 Dec; "Yes, at the
-- right end" 11:38 PM; board InteractPrompt section 2). The game's own cursor picture for the unit
-- the next press uses (a vendor's bag, a trainer's book, a quest mark, the cog), drawn as its
-- Interact button draws it (UI.Slot.DrawCursor); a corpse with loot gets the loot cursor.
local BADGE, BADGE_GAP = 26, 6
local LOOT_CURSOR = "Interface\\Cursor\\LootAll"
local SAMPLE_CURSOR = "Interface\\Cursor\\Buy" -- (the sample is a vendor: the game's bag)

local frame
local want -- the words to show, or nil
local gone = 0 -- how long nothing has been there
local preview -- a sample shown for the layout check: { label, name }
local wanted -- the page's Live Preview or Edit Mode wants the sample, whenever the prompt is On
local playing -- "out": Live Preview plays Fade Out (the plate goes and stays gone till the next play)
local SAMPLE_NAME = "Tithris"

local function Sample()
	if preview then
		return preview
	end
	if wanted and ns.PromptOn() and not (UI.PromptPlate and UI.PromptPlate.AnyPreviewing()) then
		return { label = ns.GameText("INTERACT", "Interact"), name = SAMPLE_NAME, sample = true }
	end
	return nil
end

-- Live Preview slows a fade under half a second four times (UI/Live.lua), only while it shows one.
local function Stretch()
	return wanted and UI.Live and UI.Live.Stretch and UI.Live.Stretch() or 1
end

local function Fade(key)
	local value = ns.db.prompt[key]
	return type(value) == "number" and value or ns.defaults.prompt[key]
end

-- The line: "{left} Interact: Tithris" with the name in yellow; no name, the label alone.
function Prompt.Line(now, spot)
	if now.blocked then
		-- (Can't loot with an enemy targeted: the game's Back's button, or the words alone.)
		spot = now.spot
	else
		spot = spot or ns.db.prompt.spot
	end
	local text = spot and ("{" .. spot .. "} " .. now.label) or now.label
	if now.name and ns.db.prompt.name ~= false then
		text = text .. ": |cff" .. YELLOW .. now.name .. "|r"
	end
	return text
end

local function Place()
	if not frame then
		return
	end
	local at = ns.db.prompt.at
	frame:SetScale(ns.db.prompt.scale or 1)
	frame:ClearAllPoints()
	if at then
		local scale = frame:GetScale() or 1
		frame:SetPoint("CENTER", UIParent, "CENTER", at.x / scale, at.y / scale)
	else
		local bar = UI.Bar and UI.Bar.root
		if bar and bar:IsShown() then
			frame:SetPoint("BOTTOM", bar, "TOP", 0, BELOW_BAR)
		else
			frame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 220)
		end
	end
end
Prompt.Place = Place

local swap -- while the words change on a plate that shows: { t, fromW, toW }
local function Fit()
	local width = math.ceil(frame.text:GetStringWidth() or 0)
	if frame.badge:IsShown() then
		width = width + BADGE_GAP + BADGE
	end
	width = PAD_LEFT + width + PAD_RIGHT
	if swap then
		swap.toW = width -- (the plate grows or shrinks to it as the words change: Prompt.Tick)
		return
	end
	frame:SetWidth(width)
end

-- The words are about to change on a plate that shows: what shows now stays on as the old words,
-- to fade out over Fade Out while the new fade in over Fade In.
local function StartSwap(line)
	if not (frame and frame:IsShown() and (frame:GetAlpha() or 0) > 0 and frame.line and frame.line ~= line) then
		return
	end
	local old = frame.oldText
	old:SetText(frame.line)
	local r, g, b = frame.text:GetTextColor()
	old:SetTextColor(r, g, b, 1)
	old:SetAlpha(1)
	old:Show()
	local badge = frame.oldBadge
	if frame.badge:IsShown() then
		badge:SetTexture(frame.badge:GetTexture())
		badge:SetTexCoord(0, 1, 0, 1)
		badge:SetDesaturated(frame.badgeBlocked and true or false)
		badge:SetAlpha(frame.badgeBlocked and 0.6 or 1)
		badge:Show()
	else
		badge:Hide()
	end
	swap = { t = 0, fromW = frame:GetWidth(), oldBadge = frame.badgeBlocked and 0.6 or 1 }
	frame.text:SetAlpha(0)
	frame.badge.fade = 0
end
Prompt.Swapping = function() return swap ~= nil end

-- The badge for what shows: the game's picture, the loot cursor or the sample's. Returns where
-- the picture came from ("game", "cog", "loot", "sample"), or nil with Show Badge Off.
function Prompt.Badge(now)
	local badge = frame.badge
	if ns.db.prompt.badge == false then
		badge:Hide()
		Prompt.badgeFrom = nil
		return nil
	end
	local from
	badge:SetTexCoord(0, 1, 0, 1)
	badge:SetDesaturated(now.blocked and true or false)
	frame.badgeBlocked = now.blocked and true or false
	badge:SetAlpha((now.blocked and 0.6 or 1) * (badge.fade or 1))
	if now.blocked then
		badge:SetTexture(LOOT_CURSOR)
		from = "loot"
	elseif now.sample then
		badge:SetTexture(SAMPLE_CURSOR)
		from = "sample"
	elseif now.label == ns.GameText("LOOT", "Loot") then
		badge:SetTexture(LOOT_CURSOR)
		from = "loot"
	else
		from = UI.Slot.DrawCursor(badge, now.unit) and "game" or "cog"
	end
	badge:Show()
	Prompt.badgeFrom = from
	return from
end

-- The plate's art on any frame (First Steps' plate uses it too, rule 9): the pointed ends, the
-- middle stretched between them, for a plate this tall.
function Prompt.DressPlate(plate, height)
	local cap = math.floor(PLATE_CAP * height / PLATE_H + 0.5)
	local function Part(left, right, u1, u2)
		local texture = plate:CreateTexture(nil, "BACKGROUND")
		texture:SetTexture(PLATE)
		texture:SetTexCoord(u1 / PLATE_W, u2 / PLATE_W, 0, 1)
		texture:SetPoint("TOP")
		texture:SetPoint("BOTTOM")
		if left then
			texture:SetPoint("LEFT", left[1], left[2], left[3], 0)
		end
		if right then
			texture:SetPoint("RIGHT", right[1], right[2], right[3], 0)
		end
		return texture
	end
	plate.left = Part({ plate, "LEFT", 0 }, nil, 0, PLATE_CAP)
	plate.left:SetWidth(cap)
	plate.right = Part(nil, { plate, "RIGHT", 0 }, PLATE_W - PLATE_CAP, PLATE_W)
	plate.right:SetWidth(cap)
	plate.middle = Part({ plate.left, "RIGHT", 0 }, { plate.right, "LEFT", 0 }, PLATE_CAP, PLATE_W - PLATE_CAP)
	-- (A small shadow under it: one soft dark band, nothing more.)
	plate.shadow = plate:CreateTexture(nil, "BACKGROUND", nil, -1)
	UI.Fill(plate.shadow, { 0, 0, 0, 0.35 })
	plate.shadow:SetPoint("TOPLEFT", cap, -3)
	plate.shadow:SetPoint("BOTTOMRIGHT", -cap, -3)
	return cap
end

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(frame, "prompt")
	frame:SetHeight(HEIGHT)
	frame:SetFrameStrata("MEDIUM")
	frame:EnableMouse(false)
	Prompt.DressPlate(frame, HEIGHT)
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
	-- (What showed before a change of words, fading out while the new fades in: the author, 12 Dec
	-- 6:03 PM CT, "it just snaps ... We need consistent transition".)
	frame.oldText = UI.Text(frame, "GameFontHighlight", C.text)
	frame.oldText.keySize = KEY
	if file then
		frame.oldText:SetFont(file, 16, flags)
	end
	frame.oldText:SetPoint("LEFT", PAD_LEFT, 0)
	frame.oldText:SetWordWrap(false)
	frame.oldText:Hide()
	frame.oldBadge = frame:CreateTexture(nil, "ARTWORK")
	frame.oldBadge:SetSize(BADGE, BADGE)
	frame.oldBadge:SetPoint("LEFT", frame.oldText, "RIGHT", BADGE_GAP, 0)
	frame.oldBadge:Hide()
	frame:SetAlpha(0)
	frame:Hide()
	frame:SetScript("OnUpdate", function(_, elapsed) Prompt.Tick(elapsed) end)
	UI.AddRoot(frame, true)
	Place()
end

-- Whether something of FamiliarPad's covers the screen, or the game's own does (promise 10).
local function Covered()
	if ns.ScreenIsOpen("Window") or (ns.RingOpen and ns.RingOpen()) then
		return true
	end
	if ns.ScreenIsOpen("Quick Bind") or ns.ScreenIsOpen("Edit Mode") or ns.ScreenIsOpen("Customize Bar") then
		return true
	end
	local vehicle = _G.UnitHasVehicleUI
	if type(vehicle) == "function" then
		local ok, inside = pcall(vehicle, "player")
		if ok and inside == true then
			return true
		end
	end
	for _, name in ipairs({ "CinematicFrame", "MovieFrame" }) do
		local cinematic = rawget(_G, name)
		if type(cinematic) == "table" and cinematic.IsShown and cinematic:IsShown() then
			return true
		end
	end
	return false
end

Prompt.Covered = Covered -- (First Steps' plate hides under the same things)

-- What covers the screen now, in words, or nil (the diagnostics' Why).
local function CoveredBy()
	if ns.ScreenIsOpen("Window") then
		return "FamiliarPad's window"
	end
	if ns.RingOpen and ns.RingOpen() then
		return "a ring"
	end
	for _, name in ipairs({ "Quick Bind", "Edit Mode", "Customize Bar" }) do
		if ns.ScreenIsOpen(name) then
			return name
		end
	end
	if Covered() then
		return "a vehicle or a cinematic"
	end
	return nil
end

-- What the plate would show with nothing ranked above it: ns.PromptNow, unless covered or off.
function Prompt.Raw()
	if not ns.PromptOn() or not part.on or Covered() then
		return nil
	end
	return ns.PromptNow()
end

-- What the plate shows now, or nil (the tests read it): its line, unless a plate ranked above
-- it has one (one plate at a time, the author 14 Dec 6:30 AM CT; ns.PROMPT_RANK). The press
-- is unchanged either way: only the plate waits.
function Prompt.Now()
	local now = Prompt.Raw()
	if now and UI.PromptPlate and not ns.PromptShows("interact", UI.PromptPlate.Wanting()) then
		return nil
	end
	return now
end

-- Each frame while shown: fade toward the words wanted, or away once they've been gone LINGER.
function Prompt.Tick(elapsed)
	if not frame then
		return
	end
	local alpha = frame:GetAlpha() or 0
	if want and playing ~= "out" then
		local time = Fade("fadeIn") * Stretch()
		alpha = time > 0 and math.min(1, alpha + elapsed / time) or 1
	else
		gone = gone + elapsed
		if gone >= LINGER then
			local time = Fade("fadeOut") * Stretch()
			alpha = time > 0 and math.max(0, alpha - elapsed / time) or 0
		end
	end
	frame:SetAlpha(alpha)
	if swap then
		swap.t = swap.t + elapsed
		local into, outof = Fade("fadeIn") * Stretch(), Fade("fadeOut") * Stretch()
		local shareIn = into > 0 and math.min(1, swap.t / into) or 1
		local shareOut = outof > 0 and math.min(1, swap.t / outof) or 1
		frame.text:SetAlpha(shareIn)
		frame.badge.fade = shareIn
		frame.badge:SetAlpha((frame.badgeBlocked and 0.6 or 1) * shareIn)
		frame.oldText:SetAlpha(1 - shareOut)
		frame.oldBadge:SetAlpha((1 - shareOut) * (swap.oldBadge or 1))
		if swap.toW and swap.fromW then
			frame:SetWidth(swap.fromW + (swap.toW - swap.fromW) * shareIn)
		end
		if shareIn >= 1 and shareOut >= 1 then
			swap = nil
			frame.oldText:Hide()
			frame.oldBadge:Hide()
			frame.badge.fade = nil
			Fit()
		end
	end
	if alpha <= 0 and not want then
		frame:Hide()
		if swap then
			swap = nil
			frame.oldText:Hide()
			frame.oldBadge:Hide()
			frame.text:SetAlpha(1)
			frame.badge.fade = nil
			Fit()
		end
	end
end

-- The recorder (overseer, 12 Dec): a line each time the plate shows, changes or goes, with the
-- name, whether the thing is a unit or an object, and fight y/n, so a run proves the mailbox and
-- in-fight cases from the log. Samples are not logged.
local said
local function Ask(name, unit)
	local fn = _G[name]
	if type(fn) ~= "function" then
		return nil
	end
	local ok, value = pcall(fn, unit)
	return ok and value or nil
end
local function Record(now)
	local text = "gone"
	if now then
		local kind = not now.unit and "pet" or (Ask("UnitIsGameObject", now.unit) and "object") or "unit"
		text = ("shows: %s%s · %s%s · badge %s"):format(now.label or "?", now.name and (": " .. now.name) or " (no name)", kind,
			now.unit and (" " .. now.unit) or "", Prompt.badgeFrom or "off")
	end
	if text == said then
		return
	end
	said = text
	local fight = InCombatLockdown() or Ask("UnitAffectingCombat", "player")
	ns.Log("press", "prompt %s · fight %s", text, fight and "y" or "n")
end

-- Why the plate shows or not, in one line, for /fpad check and the recorder: each thing it waits on,
-- the first that holds it back named (the plate missing after Gamepad mode came on, 17 Dec).
function Prompt.Why()
	if not ns.PromptOn() then
		return "switch Off"
	end
	local words = {}
	local watch = ns.PartNamed and ns.PartNamed("InteractPrompt")
	table.insert(words, ("parts: watch %s, plate %s"):format(watch and (watch.on and "on" or "off") or "?",
		part.on and "on" or "off"))
	local ticking, ago = false, nil
	if ns.PromptTicking then
		ticking, ago = ns.PromptTicking()
	end
	-- (The ticker runs each 0.1 s: a last tick over a second ago means it stopped. No number, so the
	-- recorder's line only changes when something does.)
	table.insert(words, not ticking and "ticker OFF" or ((ago or 99) > 1 and "ticker STALE" or "ticker on"))
	local by = CoveredBy()
	if by then
		table.insert(words, "covered by " .. by)
	end
	local now = ns.PromptNow()
	if not now then
		table.insert(words, ("nothing to show (next press %s, game line %s)"):format(tostring(ns.PromptNext()),
			tostring(ns.GameInteractLine())))
	elseif UI.PromptPlate and not ns.PromptShows("interact", UI.PromptPlate.Wanting()) then
		local behind = {}
		for kind, wants in pairs(UI.PromptPlate.Wanting()) do
			if wants and kind ~= "interact" then
				table.insert(behind, kind)
			end
		end
		table.sort(behind)
		table.insert(words, "behind " .. table.concat(behind, ", "))
	else
		table.insert(words, "says " .. Prompt.Line(now))
	end
	if frame then
		table.insert(words, ("plate %s, seen %s, alpha %.2f, layer %s"):format(frame:IsShown() and "shown" or "hidden",
			frame:IsVisible() and "y" or "n", frame:GetAlpha() or 0, ns.Layer:IsShown() and "shown" or "HIDDEN"))
	else
		table.insert(words, "plate not made")
	end
	if Sample() then
		table.insert(words, "a sample shows")
	end
	return table.concat(words, " · ")
end

-- Reads the game again (each tick of Core/Interact.lua's watch, and on the events it hears).
function Prompt.Update()
	local sample = Sample()
	local now = sample or Prompt.Now()
	if now and not frame then
		Make()
	end
	if now then
		StartSwap(Prompt.Line(now))
		Prompt.Badge(now) -- (with nothing there it keeps its picture while the plate fades)
	end
	if not sample then
		Record(now)
	end
	if now then
		if not frame then
			Make()
		end
		want = now
		if playing ~= "out" then
			gone = 0
		end
		frame.line = Prompt.Line(now)
		frame.text:SetText(frame.line)
		-- (The hint reads quieter than a press: the window's muted grey.)
		local colour = now.blocked and C.muted or C.text
		frame.text:SetTextColor(colour[1], colour[2], colour[3], 1)
		Fit()
		if not frame:IsShown() then
			Place()
			frame:Show()
		end
	elseif frame then
		want = nil
		-- (Hidden at once where something covers the screen, or a plate ranked above has the
		-- place; else it lingers and fades.)
		if Covered() or not ns.PromptOn() or (not sample and Prompt.Raw()) or (UI.PromptPlate and UI.PromptPlate.AnyPreviewing()) then
			frame:SetAlpha(0)
			frame:Hide()
		end
	end
end

-- A sample on the screen, for the page's Live Preview and Edit Mode: shown at once, full, and
-- again whenever the prompt is turned On while it is wanted (so the switch is seen working).
function Prompt.Preview(on)
	wanted, preview, playing = on or nil, nil, nil
	Prompt.Update()
	if frame and Sample() then
		frame:SetAlpha(1)
	elseif frame and not want then
		frame:SetAlpha(0)
		frame:Hide()
	end
	return Sample() and frame or nil
end
function Prompt.Previewing()
	return Sample() ~= nil
end

-- Live Preview plays a fade (UI/Pages/Interact.lua, each 1.5 s, slowed ×4 under 0.5 s): "in"
-- from nothing to full over Fade In; "out" from full, 0.25 s, then to nothing over Fade Out. nil:
-- the plate full and still.
function Prompt.Play(phase)
	if not (frame and Sample()) then
		return
	end
	frame:Show()
	if phase == "in" then
		playing, want = nil, Sample()
		frame:SetAlpha(0)
	elseif phase == "out" then
		playing, gone = "out", 0
		frame:SetAlpha(1)
	else
		playing = nil
		frame:SetAlpha(1)
	end
end

function Prompt.Frame()
	return frame
end
-- The plate, made if it isn't yet, at its place (the other prompts' plates take the same place).
function Prompt.Ensure()
	if not frame then
		Make()
	end
	Place()
	return frame
end

-- The longest name a player could meet, for the layout check: the plate grows to fit it.
function Prompt.Sample(name)
	preview = { label = ns.GameText("INTERACT", "Interact"), name = name }
	wanted = true
	Prompt.Update()
	frame:SetAlpha(1)
	return frame
end

part.Listen("PROMPT_TICK", Prompt.Update)
part.Listen("PROMPT_MARK", Prompt.Update)
part.Listen("INTERACT_CHANGED", Prompt.Update)
part.Listen("REZ_TICK", Prompt.Update)
part.Listen("OPTIONS_TICK", Prompt.Update)
part.Listen("NEWRANK_TICK", Prompt.Update)
part.Listen("DEVICE_CHANGED", function()
	if frame and frame:IsShown() then
		Fit()
	end
end)
-- (Off: the plate hidden. On: it looks again.)
function part.Enable()
	Prompt.Update()
end
part.Disable = part.Enable

-- Edit Mode's piece: its middle, from the middle of the screen; nil = above the bar.
ns.OwnPiece({
	id = "prompt", name = "Interact Prompt",
	InUse = function() return ns.PromptOn() end,
	Frame = function() return frame end,
	Size = function()
		local scale = ns.db.prompt.scale or 1
		if frame and frame:GetWidth() > 0 then
			return frame:GetWidth() * scale, HEIGHT * scale
		end
		return 220 * scale, HEIGHT * scale
	end,
	Preview = function(on) Prompt.Preview(on) end,
	Get = function()
		if not frame then
			Make()
		end
		return ns.MiddleOf(frame)
	end,
	Set = function(_, x, y)
		ns.db.prompt.at = { x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
		Place()
	end,
	Reset = function()
		ns.db.prompt.at, ns.db.prompt.scale = nil, 1
		Place()
	end,
	Remember = function()
		return { at = ns.db.prompt.at, scale = ns.db.prompt.scale }
	end,
	Restore = function(before)
		ns.db.prompt.at, ns.db.prompt.scale = before.at, before.scale
		Place()
	end,
	scale = {
		min = 0.7, max = 1.5,
		get = function() return ns.db.prompt.scale or 1 end,
		set = function(value) ns.db.prompt.scale = value Place() end,
	},
})
