-- One sizing rule for every screen size (the author approved it 15 Dec, after the Legion Go S run:
-- "one consistent, reusable sizing rule"; the proposal is linked from docs/SPEC.md).
--
-- The game draws its UI in its own units, never pixels: the screen is 768 / UI scale of them tall (668
-- at the largest UI scale, 1.15; 768 at 1; 1200 at the author's 0.64), as wide as its shape says. The
-- game's gamepad UI never measures the screen: its pieces have one size and Edit Mode's Size. So:
--
--  1. Every piece is drawn for the design screen, UI.DESIGN_SCREEN (1229 x 768: the Deck and the
--     Legion Go S at UI scale 1), in the game's units, anchored to UIParent or to what it belongs to.
--  2. It never grows past that size on a bigger screen, unless the player's own Size asks.
--  3. It shrinks to stay inside its share of the screen (UI.FIT, one line per piece), never under
--     UI.FIT_LEAST of its size. Past that it shows less (a second row, a scroll): UI.Fit says "short".
--  4. It fits again when the screen changes (DISPLAY_SIZE_CHANGED, UI_SCALE_CHANGED): UI.FitWatch.
--
-- The kinds: "menu" takes the pad in the middle of the screen; "side" is the window docked down an
-- edge; "box" sits beside the bar or a piece during a screen; "band" runs along a whole edge; "play"
-- is a piece in play that Edit Mode moves and sizes: the rule never shrinks it (the game's way), it
-- only says how much of the design screen it may take at its starting size (tests/test_fit.lua).

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. A screen change while off is caught up at Enable.)
local part = ns.Part("Fit")
local UI = ns.UI

UI.DESIGN_SCREEN = { 1229, 768 }
UI.FIT_LEAST = 0.75

-- name = { kind, w = share of the room's width, h = share of its height, least = its own floor }
-- (w or h nil: not held on that side. A piece's room is the screen unless its call says less.)
UI.FIT = {
	-- Menus (Controller Forever's window too: the player's size, cut to what fits). Boxes inside the
	-- window (Confirm, pickers) are held by the window's own fit.
	["window"] = { "menu", w = 0.96, h = 0.94 },
	["setup"] = { "menu", w = 0.9, h = 0.8 },
	-- (The first launch's pages, docked top left: what they show stands beside them.)
	["setup.pages"] = { "side", w = 0.36, h = 0.9 },
	["chat"] = { "menu", w = 0.9, h = 0.8 },
	["textbox"] = { "menu", w = 0.96, h = 0.94 },
	-- The docked window: a third of the width, never under three quarters of its size.
	["dock"] = { "side", w = 0.33 },
	-- Boxes during a screen.
	["quick.banner"] = { "box", w = 0.45, h = 0.25 },
	["quick.extras"] = { "box", w = 0.22, h = 0.4 }, -- (Not on the Bar, beside the bar)
	-- (Choose Action: held in the room over or under the bar; down to half size rather than cover it.)
	["quick.flyout"] = { "box", w = 1, h = 1, least = 0.5 },
	["firststeps.plate"] = { "box", w = 0.4, h = 0.12 },
	["edit.options"] = { "box", w = 0.4, h = 0.4 },
	["builder.panel"] = { "box", w = 0.4, h = 0.8 }, -- (Customize Bar's Settings and lists: UI/BarBuilder.lua)
	["edit.unsaved"] = { "box", w = 0.4, h = 0.45 },
	-- (Edit Mode's panel, down the left: every piece's tick, shrunk rather than scrolled.)
	["edit.panel"] = { "side", w = 0.42, h = 0.86, least = 0.6 },
	["moving.dials"] = { "box", w = 0.9, h = 0.42 }, -- (of the width the docked window leaves free)
	["minimapmenu"] = { "box", w = 0.4, h = 0.45 },
	["trackermenu"] = { "box", w = 0.4, h = 0.6 },
	["addonbuttons"] = { "box", w = 0.4, h = 0.45 },
	["bagmenu"] = { "box", w = 0.4, h = 0.45 },
	-- (Peek Map: its Large is 810 x 540 on the design screen; held to most of the screen, never under its floor.)
	["peekmap"] = { "box", w = 0.9, h = 0.75 },
	-- Bands.
	["edit.head"] = { "band", w = 1, h = 0.12, margin = 20 },
	-- In play, at their starting size on the design screen (never shrunk by the rule).
	["bar"] = { "play", w = 0.6, h = 0.35 },
	-- (A bar layout as a whole, at the player's Size: shrunk as one only when it would pass the screen, so
	-- nothing of it is left off; on a screen it fits it is as sized. UI/Bar.lua, Bar.ScreenFit.)
	["bar.screen"] = { "play", w = 0.98, h = 0.6, least = 0.2 },
	["progress"] = { "play", w = 0.5, h = 0.15 },
	["ring"] = { "play", w = 0.5, h = 0.5 },
}

-- What UI.Fit set last, by name: { frame, scale, short, width, height, room } (for the tests and
-- /fpad debug layout).
UI.FitSeen = {}

local function Budget(name)
	local budget = UI.FIT[name]
	assert(budget, "UI.Fit: no line in UI.FIT for " .. tostring(name))
	return budget
end

-- The room a piece is held in: the screen, or { width, height } a caller gives (the free middle the
-- docked window leaves).
local function Room(room)
	if room then
		return room[1] or room.width, room[2] or room.height
	end
	-- (No size yet, as before the first layout: the design screen.)
	local width, height = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
	if width <= 0 or height <= 0 then
		return UI.DESIGN_SCREEN[1], UI.DESIGN_SCREEN[2]
	end
	return width, height
end

-- How big to draw a piece: its scale and whether it is short (even UI.FIT_LEAST doesn't fit, so it
-- should show less). width / height: its own size at scale 1 (nil: not held that way). opts.size: the
-- player's own Size (Window Size), which may go past 1 while there is room, or under the floor by hand.
-- opts.room: { width, height } its shares are of; opts.most: { width, height } it may not pass. Sets the frame's scale unless opts.measure.
function UI.FitScale(name, width, height, opts)
	local budget = Budget(name)
	local roomW, roomH = Room(opts and opts.room)
	local fit = math.huge
	if budget.w and width and width > 0 then
		fit = math.min(fit, roomW * budget.w / width)
	end
	if budget.h and height and height > 0 then
		fit = math.min(fit, roomH * budget.h / height)
	end
	-- (opts.most: { width, height } it may not pass whatever its share, such as the room beside the bar.)
	local most = opts and opts.most
	if most and most[1] and width and width > 0 then
		fit = math.min(fit, most[1] / width)
	end
	if most and most[2] and height and height > 0 then
		fit = math.min(fit, most[2] / height)
	end
	local least = budget.least or UI.FIT_LEAST
	local size = opts and opts.size or 1
	local short = fit < least
	-- (The player's own size wins under the floor: it is the player's choice, not the rule's.)
	local scale = math.min(size, math.max(fit, math.min(least, size)))
	return scale, short, roomW, roomH, size < least
end

function UI.Fit(frame, name, width, height, opts)
	local scale, short, roomW, roomH, byHand = UI.FitScale(name, width, height, opts)
	if frame and not (opts and opts.measure) then
		-- (A frame that holds protected buttons, Add-on Buttons' box, can't change size in a fight: it
		-- keeps the one it has, and fits again when it is next drawn.)
		if InCombatLockdown() and frame.IsProtected and frame:IsProtected() then
			scale = frame:GetScale() or scale
		else
			frame:SetScale(scale)
		end
	end
	local budget, most = UI.FIT[name], opts and opts.most or {}
	-- (What it may take on the screen, in UIParent's units: UI.FitProblems holds it to that.)
	local allowW = budget.w and math.min(roomW * budget.w, most[1] or math.huge) or nil
	local allowH = budget.h and math.min(roomH * budget.h, most[2] or math.huge) or nil
	UI.FitSeen[name] = { frame = frame, scale = scale, short = short, width = width, height = height,
		room = { roomW, roomH }, allow = { allowW, allowH }, byHand = byHand }
	if frame then
		frame.fitName = name
	end
	return scale, short
end

-- What breaks the rule now, for the layout check (UI/Layout.lua) and the tests: each piece UI.Fit
-- sized that shows (under root, if given) and takes more of the screen than its share, unless it said
-- it was short (then it shows less), or is drawn under the rule's least size without the player asking.
-- { name, flag = "OVERFIT" or "TINY", text }
local function Under(frame, root)
	while frame do
		if frame == root then
			return true
		end
		frame = frame:GetParent()
	end
	return false
end
function UI.FitProblems(root)
	local problems = {}
	for name, seen in pairs(UI.FitSeen) do
		local frame = seen.frame
		if frame and frame:IsShown() and frame:GetWidth() and (not root or Under(frame, root)) then
			local ratio = (frame:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
			local wide, tall = frame:GetWidth() * ratio, frame:GetHeight() * ratio
			local allowW, allowH = seen.allow[1], seen.allow[2]
			if not seen.short and ((allowW and wide > allowW + 1) or (allowH and tall > allowH + 1)) then
				table.insert(problems, { name = name, flag = "OVERFIT", text = ("OVERFIT %s %dx%d, its share %sx%s of %dx%d")
					:format(name, wide, tall, allowW and math.floor(allowW) or "-", allowH and math.floor(allowH) or "-",
					seen.room[1], seen.room[2]) })
			end
			local least = UI.FIT[name].least or UI.FIT_LEAST
			if seen.scale < least - 0.001 and not seen.short and not seen.byHand then
				table.insert(problems, { name = name, flag = "TINY", text = ("TINY    %s drawn at %.2f, under %.2f"):format(name, seen.scale, least) })
			end
		end
	end
	return problems
end

-- A band's width: the room's share less its margins, at most the band's own width.
function UI.FitWidth(name, most, opts)
	local budget = Budget(name)
	local roomW = Room(opts and opts.room)
	local width = math.floor(roomW * (budget.w or 1) - 2 * (budget.margin or 0))
	return most and math.min(most, width) or width
end

-- One pixel of the screen in a frame's units, and a length snapped to whole pixels (a 1-unit edge
-- at a part-pixel spot draws 0, 1 or 2 pixels thick: Controller Forever snaps the same way).
function UI.Pixel(frame)
	local _, high = GetPhysicalScreenSize and GetPhysicalScreenSize()
	local scale = frame and frame:GetEffectiveScale() or 1
	if high and high > 0 and scale > 0 then
		return 768 / high / scale
	end
	return 1
end
function UI.Snap(length, frame, least)
	local one = UI.Pixel(frame)
	local count = math.floor(length / one + 0.5)
	if least and count < least then
		count = least
	end
	return count * one
end

-- Fits a shown piece again when the screen changes: fn runs (out of a fight for a protected frame).
local watched = {}
function UI.FitWatch(frame, fn)
	table.insert(watched, { frame = frame, fn = fn })
end
ns.SafeSlot("fit again", { kind = "draw" })
function UI.FitAgain()
	for _, watch in ipairs(watched) do
		local frame = watch.frame
		if frame and frame:IsShown() then
			if InCombatLockdown() and frame.IsProtected and frame:IsProtected() then
				ns.WhenSafe("fit again", UI.FitAgain)
			else
				watch.fn()
			end
		end
	end
end
part.On("DISPLAY_SIZE_CHANGED", UI.FitAgain)
part.On("UI_SCALE_CHANGED", UI.FitAgain)
-- (A screen change while Gamepad mode was off is not replayed: what shows fits again at on.)
function part.Enable()
	UI.FitAgain()
end
