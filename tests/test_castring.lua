-- The cast ring on the crosshair (board CastRing, the author 12 Dec: "Build it as drawn"). A cast fills the
-- ring with time, the spell's picture in its middle and the time left under it; a channel is green
-- and drains; the end is red by the latency; pushback leaves a trail; can't be interrupted is steel;
-- finished glows then fades; interrupted is red, greyed, with the game's word, then fades. It sits on
-- the game's crosshair and goes see-through while the crosshair hides (the mouse pointer); the
-- crosshair look fades under it. Off: nothing. It shows with Show None on the bar. The Cast Bar
-- page has the On the Crosshair group, and its live test runs on the ring too.

local SIZES = MOCK.SCREENS

function BeforeLoad()
	MOCK.geometry = true
	GamepadReticle = CreateFrame("Frame", nil, UIParent)
	GamepadReticle:SetSize(32, 32)
	GamepadReticle:SetPoint("CENTER", UIParent, "CENTER", 0, 90)
	GamepadReticle.Icons = CreateFrame("Frame", nil, GamepadReticle)
	GamepadReticle.Icons:SetAllPoints()
	GamepadReticle.Icons.StandardIcon = GamepadReticle.Icons:CreateTexture(nil, "ARTWORK")
	GamepadReticle.SwingTimer = CreateFrame("Frame", nil, GamepadReticle)
	GamepadReticle.SwingTimer:Hide()
end

function Run(ns)
	local UI, Ring = ns.UI, ns.UI.CastRing
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	local function Tick()
		local frame = Ring.Frame()
		local fn = frame and frame.scripts.OnUpdate
		if fn then fn(frame, 0) end
	end
	-- Where a sweep's point is, 0 at the top round to 1 (a fill from the top shows up to it; the lag at
	-- a cast's end shows from it to the top).
	local function Fill(sweep)
		local share = sweep.bar:GetRadialProgressBarPercent() or 0
		return sweep.bar:GetRadialProgressBarReverse() and (1 - share) or share
	end
	local function Colour(sweep)
		local r, g, b = sweep.bar:GetVertexColor()
		return ("%.2f %.2f %.2f"):format(r or -1, g or -1, b or -1)
	end

	equal(Ring.Set("ring"), true, "Crosshair Cast Ring: On at first (the author, 10:53 PM)")
	equal(Ring.Set("ringSize"), 40, "Medium, 40 units")

	-- A cast.
	local now = GetTime() * 1000
	MOCK.latency = 300
	MOCK.casting.player = { "Holy Light", 135920, now, now + 3000, false, 635 }
	MOCK.Fire("UNIT_SPELLCAST_START", "player")
	local frame = Ring.Frame()
	check(frame and frame:IsShown(), "a cast shows the ring")
	equal(math.floor(frame:GetWidth() + 0.5), 40, "40 units")
	local _, anchor = frame:GetPoint(1)
	check(anchor == GamepadReticle, "on the game's crosshair")
	equal(frame.icon:GetTexture(), 135920, "the spell's picture in the middle")
	near(frame.icon:GetWidth(), 40 * 0.46, 0.5, "at its size")
	equal(frame.time:GetText(), "3.0", "the time left under it")
	check(not frame.fill:IsShown() or Fill(frame.fill) < 0.01, "empty at the start")
	check(frame.lagEnd:IsShown(), "the latency at the end")
	near(Fill(frame.lagEnd), 0.9, 0.01, "300 ms of a 3 s cast: the last tenth")
	-- The fill is drawn as the game draws its swing timer's ring (gamepadreticle.xml 6429359 l.22-23): a
	-- radial progress bar from the top, clockwise. A cooldown's swipe drew the part ahead of the tip in
	-- game, so the fill behind it seemed to vanish part way (the author's screenshots, 14 Dec).
	check(frame.fill.bar:GetObjectType() == "Texture", "the fill is a texture, not a cooldown's swipe")
	equal(frame.fill.bar:GetRadialProgressBarStartOffset(), 0.5, "it starts at the top, as the game's ring")
	equal(frame.fill.bar:GetRadialProgressBarReverse(), false, "and fills clockwise, behind the tip")
	equal(frame.lagEnd.bar:GetRadialProgressBarStartOffset(), 0.5, "the latency starts at the top too")
	equal(frame.lagEnd.bar:GetRadialProgressBarReverse(), true, "turned back from it")
	near(frame.lagEnd.bar:GetRadialProgressBarPercent(), 0.1, 0.01, "a tenth of the ring: the end of the cast")
	MOCK.Advance(1.5)
	Tick()
	near(Fill(frame.fill), 0.5, 0.01, "half way: half full")
	equal(Colour(frame.fill), "0.94 0.71 0.30", "a cast: gold")
	equal(frame.time:GetText(), "1.5", "1.5 left")
	near(frame.grow:GetAlpha(), 0.5, 0.01, "the soft glow grows in with it")

	-- Pushback: the end moves, the ring steps back, a trail shows where it was.
	MOCK.casting.player = { "Holy Light", 135920, now, now + 4000, false, 635 }
	MOCK.Fire("UNIT_SPELLCAST_DELAYED", "player")
	Tick()
	near(Fill(frame.fill), 1.5 / 4, 0.01, "pushback: the ring steps back")
	check(frame.ghost:IsShown(), "a faint trail of how far")
	near(Fill(frame.ghost), 0.5, 0.01, "to where it was")
	MOCK.Advance(0.6)
	Tick()
	check(not frame.ghost:IsShown(), "gone after half a second")

	-- The crosshair look fades under it.
	ns.db.crosshair.look = "dotcircle"
	UI.Crosshair.Apply()
	local mark = UI.Crosshair.Frame()
	equal(mark:GetAlpha(), 0, "the crosshair look fades while the ring shows")

	-- The game's swing timer plays inside: the picture is smaller.
	GamepadReticle.SwingTimer:Show()
	Tick()
	near(frame.icon:GetWidth(), 40 * 0.36, 0.5, "the game's swing ring inside: a smaller picture")
	GamepadReticle.SwingTimer:Hide()

	-- The mouse pointer shows: the game hides its crosshair icons, the ring goes see-through.
	GamepadReticle.Icons:Hide()
	Tick()
	equal(frame:GetAlpha(), 0, "the pointer shows: the ring with the crosshair")
	GamepadReticle.Icons:Show()
	Tick()
	equal(frame:GetAlpha(), 1, "back with it")

	-- Finished: full, the glow, then it fades in 0.3 s.
	MOCK.Advance(2.6)
	MOCK.casting.player = nil
	MOCK.Fire("UNIT_SPELLCAST_STOP", "player")
	Tick()
	check(frame.full:IsShown() and frame.glow:IsShown(), "finished: full ring and the casting-complete glow")
	check(not frame.fill:IsShown() and not frame.tip:IsShown(), "no moving parts")
	MOCK.Advance(0.15)
	Tick()
	near(frame:GetAlpha(), 0.5, 0.05, "fading")
	MOCK.Advance(0.2)
	Tick()
	check(not frame:IsShown(), "then gone")
	equal(mark:GetAlpha(), 1, "and the crosshair look is back")

	-- A channel: green, starts full and drains; the latency at its end, by the top.
	now = GetTime() * 1000
	MOCK.channeling.player = { "Drain Life", 136169, now, now + 5000, false, 689 }
	MOCK.Fire("UNIT_SPELLCAST_CHANNEL_START", "player")
	Tick()
	check(frame:IsShown(), "a channel shows")
	equal(Colour(frame.fill), "0.50 0.82 0.50", "green")
	near(Fill(frame.fill), 1, 0.01, "starts full")
	check(frame.lagStart:IsShown() and not frame.lagEnd:IsShown(), "its latency where it ends, from the top")
	MOCK.Advance(2.5)
	Tick()
	near(Fill(frame.fill), 0.5, 0.01, "drains")
	-- Interrupted: red, the picture greyed, the game's word, then it fades.
	MOCK.channeling.player = nil
	MOCK.Fire("UNIT_SPELLCAST_INTERRUPTED", "player")
	Tick()
	check(frame.full:IsShown(), "interrupted: the ring in red")
	local r, g, b = frame.full:GetVertexColor()
	equal(("%.2f %.2f %.2f"):format(r, g, b), "1.00 0.34 0.28", "red")
	check(frame.icon:IsDesaturated(), "the picture greyed")
	contains(frame.time:GetText(), "nterrupted", "the game's word under it")
	MOCK.Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player")
	MOCK.Advance(0.4)
	Tick()
	equal(frame:GetAlpha(), 1, "held for half a second")
	MOCK.Advance(0.5)
	Tick()
	check(not frame:IsShown(), "then gone")

	-- Can't be interrupted: steel.
	now = GetTime() * 1000
	MOCK.casting.player = { "Hearthstone", 134414, now, now + 10000, true, 8690 }
	MOCK.Fire("UNIT_SPELLCAST_START", "player")
	Tick()
	equal(Colour(frame.fill), "0.78 0.82 0.88", "can't be interrupted: steel")
	-- Stopped early (moved): it only fades, no glow, no red.
	MOCK.casting.player = nil
	MOCK.Fire("UNIT_SPELLCAST_STOP", "player")
	Tick()
	check(not frame.full:IsShown() and not frame.glow:IsShown(), "stopped early: no glow, no red")
	MOCK.Advance(0.4)
	Tick()
	check(not frame:IsShown(), "it fades away")

	-- With the bar's Show on None, the ring still shows.
	ns.db.cast.show = "none"
	UI.CastBar.Apply()
	now = GetTime() * 1000
	MOCK.casting.player = { "Holy Light", 135920, now, now + 2500, false, 635 }
	MOCK.Fire("UNIT_SPELLCAST_START", "player")
	check(frame:IsShown(), "Show None on the bar: the ring alone")
	MOCK.casting.player = nil
	MOCK.Fire("UNIT_SPELLCAST_STOP", "player")
	MOCK.Advance(0.5)
	Tick()
	ns.db.cast.show = "padline"

	-- Off: nothing.
	ns.db.cast.ring = false
	Ring.Apply()
	now = GetTime() * 1000
	MOCK.casting.player = { "Holy Light", 135920, now, now + 2500, false, 635 }
	MOCK.Fire("UNIT_SPELLCAST_START", "player")
	check(not frame:IsShown(), "Crosshair Cast Ring Off: no ring")
	MOCK.casting.player = nil
	MOCK.Fire("UNIT_SPELLCAST_STOP", "player")
	ns.db.cast.ring = true
	ns.db.cast.ringSize = 52
	Ring.Apply()

	-- The page: the On the Crosshair group first; its live test runs on the ring too.
	MOCK.latency = 0
	UI.Open("Interface", "Cast Bar")
	MOCK.Pad("PADRSTICK")
	local page = UI.CurrentPage()
	equal(page.rows[1].label, "Crosshair Cast Ring", "On the Crosshair comes first")
	equal(page.rows[2].label, "Ring Size", "then Ring Size")
	check(frame:IsShown(), "the live view runs a test cast on the ring")
	equal(math.floor(frame:GetWidth() + 0.5), 52, "at the size picked: Large, 52")
	ns.db.cast.ring = false
	check(UI.RowDimmed(page.rows[2]), "Ring Size greyed while the ring is Off")
	ns.db.cast.ring = true
	-- (the author, 12 Dec in game: with Show on the game's cast bar, Width and the rows like it did
	-- nothing. They grey, and come back with FamiliarPad's bar; Width then changes the bar.)
	local rows = {}
	for _, row in ipairs(page.rows) do
		rows[row.label] = rows[row.label] or row
	end
	rows.Show.set("game")
	for _, label in ipairs({ "Position", "Width", "Height", "Show Spell Name", "Hide Game Cast Bar" }) do
		check(UI.RowDimmed(rows[label]), "Show: Game's Cast Bar: " .. label .. " greyed")
		contains(UI.RowAbout(rows[label]), "Only for FamiliarPad's cast bar", label .. " says why")
	end
	check(not UI.RowDimmed(rows["Show Time Left"]) and not UI.RowDimmed(rows["Latency Shading"]),
		"Show Time Left and Latency Shading stay: the cast ring uses them")
	rows["Crosshair Cast Ring"].set(false)
	check(UI.RowDimmed(rows["Show Time Left"]) and UI.RowDimmed(rows["Latency Shading"]), "with the ring Off too, they grey")
	rows["Crosshair Cast Ring"].set(true)
	rows.Show.set("padline")
	check(not UI.RowDimmed(rows.Width), "FamiliarPad Cast Bar: Width is back")
	rows.Width.set(400)
	equal(math.floor(UI.CastBar.Frame():GetWidth() + 0.5), 400, "and Width changes the bar")
	rows.Width.set(300)
	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("cast bar page at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	UI.window:Hide()
	check(not frame:IsShown(), "closed: the test cast goes")
	GamepadReticle = nil
end
