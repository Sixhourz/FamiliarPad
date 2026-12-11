-- The hold mark and the hold timer (held list items 10 and 14, the author 11 Dec). A button with a Hold
-- has the Hold's own picture on its corner. While it is held, a ring fills round its slot on the
-- bar, following the press clock's own counts: it creeps between two counts but is never drawn
-- full until the counts say letting go does the Hold; then it glows and the Hold's picture takes
-- the slot's middle until the release. Hold Timer Bar and Crosshair shows a copy
-- under the crosshair too; Off shows nothing.

local SEAL, HEAL = 20154, 635

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[SEAL] = { "Seal of Righteousness", 135960 }
	MOCK.spells[HEAL] = { "Holy Light", 135920 }
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	function GamepadMainActionBarFrame:PressActionButton() end
	GamepadActionBarEditFrame = CreateFrame("Frame", nil, UIParent)
	GamepadActionBarEditFrame.PageUnit = CreateFrame("Frame", nil, GamepadActionBarEditFrame)
	GamepadActionBarEditFrame:Hide()
end

function Run(ns)
	local UI, Bar, Slot, Hold = ns.UI, ns.UI.Bar, ns.UI.Slot, ns.UI.HoldTimer
	ns.SetOwnTargeting(false)
	local function Draw()
		MOCK.Flush()
		local fn = Hold.driver.scripts.OnUpdate
		if fn then
			fn(Hold.driver, 0)
		end
	end

	-- The hold mark: the Hold's own picture on the corner.
	ns.SetBind("", "right", "combat", { kind = "spell", id = SEAL })
	ns.SetBind("", "right", "hold", { kind = "spell", id = HEAL })
	Bar.Refresh()
	MOCK.Flush()
	local slot = Bar.SlotOf("", "right")
	check(slot ~= nil, "B has a slot on the bar")
	check(slot.holdMark:IsShown(), "a Hold: the mark shows")
	check(slot.holdIcon:IsShown(), "with a picture")
	equal(slot.holdIcon:GetTexture(), 135920, "the Hold's own picture (Holy Light)")
	check(not Bar.SlotOf("", "left").holdMark:IsShown(), "no Hold: no mark")
	-- (Its picture takes the slot's colours: the author, 11 Dec 4:16 PM.)
	local function Colour()
		local r, g, b = slot.holdIcon:GetVertexColor()
		return ("%.1f %.1f %.1f"):format(r, g, b)
	end
	equal(Colour(), "1.0 1.0 1.0", "usable: as it is")
	MOCK.noMana["spell" .. HEAL] = true
	MOCK.unusable["spell" .. HEAL] = true
	MOCK.Fire("SPELL_UPDATE_USABLE")
	MOCK.Flush()
	equal(Colour(), "0.5 0.5 1.0", "no mana: blue")
	MOCK.noMana["spell" .. HEAL] = nil
	MOCK.Fire("SPELL_UPDATE_USABLE")
	MOCK.Flush()
	equal(Colour(), "0.4 0.4 0.4", "can't be used: grey")
	MOCK.unusable["spell" .. HEAL] = nil
	MOCK.Fire("SPELL_UPDATE_USABLE")
	MOCK.Flush()
	equal(Colour(), "1.0 1.0 1.0", "usable again")
	equal(Hold.Mode(), "both", "Hold Timer: Bar and Crosshair at first (the author, 4:21 PM)")
	Hold.SetMode("bar")
	check(not slot.holdTimer or not slot.holdTimer:IsShown(), "not held: no ring")

	-- Held: the ring follows the counts.
	MOCK.Triggers(false, false)
	equal(Hold.Delay(), 2, "Hold Timer Delay: 0.4 s at first")
	ns.db.holdTimerDelay = 1 -- (one count, for the steps below)
	MOCK.Press("PAD2")
	Draw()
	check(not slot.holdTimer or not slot.holdTimer:IsShown(), "just pressed: no ring yet (a tap never shows it)")
	MOCK.UpdateDrivers()
	Draw()
	local timer = slot.holdTimer
	check(timer and timer:IsShown(), "held past the first count: the ring shows")
	check(timer.fill:IsShown() and not timer.full:IsShown(), "filling, not full")
	local need = ns.db.holdTicks
	local function Progress()
		local start, duration = timer.fill:GetCooldownTimes()
		return (GetTime() * 1000 - start) / duration
	end
	check(math.abs(Progress() - 1 / need) < 0.01, ("one count: a %d part (%.3f)"):format(need, Progress()))
	MOCK.Advance(0.1)
	Draw()
	check(math.abs(Progress() - 1.5 / need) < 0.01, ("half a count on: it creeps (%.3f)"):format(Progress()))
	MOCK.Advance(1)
	Draw()
	check(math.abs(Progress() - 1.95 / need) < 0.01, ("a slow count: it stops short of the next (%.3f)"):format(Progress()))
	check(not timer.full:IsShown(), "never full before the counts say so")
	for _ = 2, need do
		MOCK.UpdateDrivers()
	end
	Draw()
	check(timer.full:IsShown() and timer.glow:IsShown(), "enough counts: full and glowing")
	check(not timer.fill:IsShown(), "the sweep gives way to the full ring")
	check(timer.face:IsShown(), "the Hold's picture takes the middle")
	equal(timer.face:GetTexture(), 135920, "Holy Light")
	MOCK.fired = {}
	MOCK.Press("PAD2", true)
	Draw()
	equal(MOCK.fired[1], "spell:" .. HEAL, "let go: the Hold")
	check(not timer:IsShown() and not timer.face:IsShown(), "let go: the ring and the picture go")
	check(Hold.driver.scripts.OnUpdate == nil, "nothing runs every frame once let go")

	-- A quick tap: no ring at all.
	MOCK.Press("PAD2")
	Draw()
	check(not timer:IsShown(), "tap: no ring")
	MOCK.Press("PAD2", true)
	Draw()
	check(not timer:IsShown(), "nor after")

	-- By the crosshair too.
	Hold.SetMode("both")
	MOCK.Press("PAD2")
	MOCK.UpdateDrivers()
	Draw()
	local cross
	for _, frame in ipairs(MOCK.frames) do
		if frame.padlineName == "holdtimer.cross" then
			cross = frame
		end
	end
	check(cross and cross:IsShown(), "both: the copy by the crosshair shows")
	check(timer:IsShown(), "and the bar's ring too")
	check(cross.slot.holdTimer and cross.slot.holdTimer:IsShown(), "the copy has its ring")
	-- (The Hold's picture in its middle, dim while it fills: the author, 11 Dec 4:48 PM.)
	check(cross.icon:IsShown(), "the copy shows the Hold's picture in its middle")
	equal(cross.icon:GetTexture(), 135920, "Holy Light's")
	check(cross.icon:GetAlpha() < 1, "dim while it fills")
	check(math.abs(cross.icon:GetWidth() - 15) < 0.5, "inside the ring's hole")
	-- (The swing timer's sparkle: the spinner tip turns with the fill's front edge; the glow grows.)
	local t = cross.slot.holdTimer
	check(t.tip:IsShown(), "the spinner tip shows while it fills")
	check(t.tip.rotation and t.tip.rotation < 0, "turned clockwise to the fill's edge")
	check(t.grow:GetAlpha() > 0 and t.grow:GetAlpha() < 1, "the glow grows in as it fills")
	MOCK.ResolveLayout()
	local x, y = cross:GetCenter()
	check(math.abs(y - UIParent:GetHeight() / 2) < 0.5 and math.abs(x - UIParent:GetWidth() / 2) < 0.5,
		"on the middle of the screen (no crosshair in the test)")
	check(math.abs(cross.slot.holdTimer:GetWidth() - 26) < 0.5, "the ring the size of the game's swing timer")
	for _ = 2, need do
		MOCK.UpdateDrivers()
	end
	Draw()
	check(cross.slot.holdTimer.full:IsShown(), "the copy fills with the bar's")
	check(cross.icon:GetAlpha() == 1, "full: the picture bright")
	check(not cross.slot.holdTimer.tip:IsShown(), "full: the tip gives way to the glow")
	equal(cross.slot.holdTimer.grow:GetAlpha(), 1, "full: the glow whole")
	MOCK.Press("PAD2", true)
	Draw()
	check(not cross:IsShown(), "let go: the copy goes")
	-- Its size is a setting (the author, 11 Dec 5:21 PM): Large, at the next hold, picture and all.
	ns.db.holdTimerCrossSize = 48
	MOCK.Press("PAD2")
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	Draw()
	check(cross:IsShown(), "held again: the copy shows")
	check(math.abs(cross.slot.holdTimer:GetWidth() - 48) < 0.5, "Large: the ring 48 across")
	check(math.abs(cross.icon:GetWidth() - 48 * 15 / 26) < 0.5, "the picture grows with it")
	MOCK.Press("PAD2", true)
	Draw()
	ns.db.holdTimerCrossSize = nil

	-- Off: nothing.
	Hold.SetMode("off")
	MOCK.Press("PAD2")
	for _ = 1, need do
		MOCK.UpdateDrivers()
	end
	Draw()
	check(not timer:IsShown(), "Off: no ring on the bar")
	check(not cross:IsShown(), "and none by the crosshair")
	MOCK.Press("PAD2", true)
	Hold.SetMode("bar")

	-- In a fight too: only drawing.
	MOCK.EnterCombat()
	MOCK.Press("PAD2")
	MOCK.UpdateDrivers()
	Draw()
	check(timer:IsShown(), "in a fight: the ring shows")
	MOCK.Press("PAD2", true)
	Draw()
	check(not timer:IsShown(), "and goes")
	MOCK.LeaveCombat()

	-- Hold Timer Delay: the ring waits that many counts.
	ns.db.holdTimerDelay = 2
	MOCK.Press("PAD2")
	MOCK.UpdateDrivers()
	Draw()
	check(not timer:IsShown(), "0.4 s: not after one count")
	MOCK.UpdateDrivers()
	Draw()
	check(timer:IsShown() and not timer.full:IsShown(), "after two: it shows, not full yet")
	MOCK.Press("PAD2", true)
	Draw()
	ns.db.holdTimerDelay = 3
	MOCK.Press("PAD2")
	for _ = 1, need - 1 do
		MOCK.UpdateDrivers()
	end
	Draw()
	check(not timer:IsShown(), "a delay as long as the Hold Time: nothing before it is full")
	MOCK.UpdateDrivers()
	Draw()
	check(timer:IsShown() and timer.full:IsShown(), "then full at once")
	MOCK.Press("PAD2", true)
	Draw()
	ns.db.holdTimerDelay = nil

	-- No Hold: no ring (the press acts at once).
	ns.SetBind("", "right", "hold", nil)
	MOCK.Press("PAD2")
	Draw()
	check(not timer:IsShown(), "no Hold: no ring")
	MOCK.Press("PAD2", true)
	GamepadMainActionBarFrame, GamepadActionBarEditFrame = nil, nil
end
