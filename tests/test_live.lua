-- Live preview (UI/Live.lua): a page whose settings show on the screen itself opens docked, one
-- column down a side of the screen for the whole page, and marks the real thing with a gold edge
-- and a tag naming the row picked. Things that only show in use get a stand-in while the page
-- shows: the bar playing its layer change, a test cast, a ring held open. Leaving the page, or
-- closing the window, undoes all of it. Docked pages fit every screen.

local SIZES = MOCK.SCREENS

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
end

function Run(ns)
	local UI, Live = ns.UI, ns.UI.Live
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	MOCK.uiParentSize = { 1920, 1080 }

	-- A page with nothing live: the window as it was.
	UI.Open("Keybindings")
	check(not UI.window.docked, "Keybindings: the window is not docked")
	equal(UI.window:GetWidth(), UI.WINDOW.width, "and keeps its width")
	check(Live.Showing() == nil, "nothing live")

	-- Interface › Bar: docked left, the bar marked.
	UI.Open("Interface", "Bar")
	local page = UI.CurrentPage()
	equal(page.tab, "Bar", "Interface › Bar opens")
	equal(UI.window.docked, "left", "docked down the left side")
	equal(UI.window:GetWidth(), UI.DOCK.width, "one column wide")
	check(Live.Showing() == page, "its live preview runs")
	local mark = Live.MarkFrame()
	check(mark and mark:IsShown(), "the mark shows")
	check(mark:GetParent() == UI.Bar.Box(), "round the bar itself")
	check(UI.Bar.Box():IsShown(), "which shows while its page does")
	local first = page.rows[page.selected]
	equal(mark.text:GetText(), "Live · " .. first.label .. ": " .. UI.RowValue(first), "the tag names the row picked and its value")
	MOCK.Pad("PADDDOWN")
	local second = page.rows[page.selected]
	check(second ~= first, "the D-pad moves down the one column")
	equal(mark.text:GetText(), "Live · " .. second.label .. ": " .. UI.RowValue(second), "and the tag follows")
	equal(UI.window.docked, "left", "still docked: by page, never by row")
	check(page.preview == nil, "no Preview box on a live page")

	-- Interface › Layer change: the bar plays the change by itself.
	UI.Open("Interface", "Layer change")
	page = UI.CurrentPage()
	check(Live.Showing() == page, "Layer change: live")
	equal(UI.Bar.HeldLayer(), "", "nothing held to begin with")
	MOCK.Advance(1)
	equal(UI.Bar.HeldLayer(), "LT", "a second on: the bar shows a trigger held")
	MOCK.Advance(1)
	equal(UI.Bar.HeldLayer(), "", "a second more: let go again")
	MOCK.Advance(1)
	equal(UI.Bar.HeldLayer(), "LT", "and so on")

	-- Interface › Cast Bar: a test cast, over and over.
	UI.Open("Interface", "Cast Bar")
	page = UI.CurrentPage()
	equal(UI.Bar.HeldLayer(), "", "leaving Layer change stops the bar's play")
	local cast = UI.CastBar.Frame()
	check(cast and cast:IsShown(), "Cast Bar: a test cast shows on the real bar")
	equal(cast.name:GetText(), "Test Cast", "named Test Cast")
	check(mark:GetParent() == cast, "the mark is round the cast bar")
	MOCK.Advance(2.5)
	cast.scripts.OnUpdate(cast, 2.5)
	check(cast:IsShown(), "after its 2 seconds it starts again")
	ns.db.cast.show = "game"
	UI.CastBar.Apply()
	check(not cast:IsShown(), "Show = Game's Cast Bar: Padline's goes")
	UI.Select(page, page.selected)
	check(not mark:IsShown(), "and so does the mark")
	ns.db.cast.show = "padline"
	UI.CastBar.Apply()
	check(cast:IsShown(), "back to Padline's: the test cast is back")

	-- Interface › Rings look: a ring held open where rings open, at their size.
	UI.Open("Interface", "Rings look")
	page = UI.CurrentPage()
	check(not cast:IsShown(), "leaving Cast Bar ends the test cast")
	local ring = UI.RingDemoFrame()
	check(ring and ring:IsShown(), "Rings look: a ring is held open")
	check(mark:GetParent() == ring, "and marked")
	local display
	for _, child in ipairs({ ring:GetChildren() }) do
		if child.slots then display = child end
	end
	check(display and #display.used >= 3, "it is one of your rings, with its slices")
	display.scripts.OnUpdate(display, 0)
	equal(display.slots[2].border.atlas, "gamepad-actionbar-circleslot-border-selected", "a slice is picked with the stick at rest")
	local function RowNamed(label)
		for _, row in ipairs(page.rows) do
			if row.label == label then return row end
		end
	end
	RowNamed("Size").set(1.3)
	equal(ring:GetScale(), 1.3, "Size: the ring held open follows")
	MOCK.rumbles = {}
	RowNamed("Rumble on Pick").set("strong")
	equal(#MOCK.rumbles, 1, "Rumble on Pick: felt as it is changed")
	RowNamed("Rumble on Pick").set(ns.defaults.ringLook.rumble)
	RowNamed("Size").set(1)

	-- Nameplates and Camera: docked, a note, nothing to mark.
	UI.Open("Interface", "Nameplates")
	page = UI.CurrentPage()
	check(not ring:IsShown(), "leaving Rings look closes the ring")
	equal(UI.window.docked, "left", "Nameplates: docked")
	check(not mark:IsShown(), "nothing to mark: the nameplates around you are the preview")
	check(page.liveNote:GetText():find("nameplates around you", 1, true), "and the page says so")
	UI.Open("Camera and feel", "Camera")
	page = UI.CurrentPage()
	equal(UI.window.docked, "left", "Camera: docked, so the world shows")
	check(page.liveNote:GetText():find("feel it", 1, true), "its note says to feel it")

	-- Every docked page fits every screen, in both views, with each row picked in turn.
	for _, where in ipairs({ { "Interface", "Bar" }, { "Interface", "Layer change" }, { "Interface", "Nameplates" },
		{ "Interface", "Rings look" }, { "Interface", "Cast Bar" }, { "Camera and feel", "Camera" } }) do
		for _, size in ipairs(SIZES) do
			MOCK.uiParentSize = { size[1], size[2] }
			for _, view in ipairs({ false, true }) do
				ns.db.advanced = view
				UI.Open(where[1], where[2])
				UI.FitToScreen()
				page = UI.CurrentPage()
				check(UI.window:GetWidth() * UI.window:GetScale() <= size[1] * 0.45,
					("%s at %dx%d: the window leaves the screen to the game"):format(where[2], size[1], size[2]))
				for index = 1, #page.rows, 4 do
					UI.Select(page, index)
					MOCK.Flush()
					MOCK.ResolveLayout()
					for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
						check(false, ("%s at %dx%d, row %d: %s"):format(where[2], size[1], size[2], index, problem.text))
					end
				end
			end
		end
	end
	ns.db.advanced = false
	MOCK.uiParentSize = { 1920, 1080 }

	-- Back to a page with nothing live: the window as it was, nothing left running.
	UI.Open("Interface", "Cast Bar")
	UI.Open("Keybindings")
	check(not UI.window.docked, "back on Keybindings: not docked")
	equal(UI.window:GetWidth(), UI.WINDOW.width, "its own width again")
	check(Live.Showing() == nil and not mark:IsShown(), "nothing live, no mark")
	check(not cast:IsShown(), "no test cast")

	-- Closing the window stops it too.
	UI.Open("Interface", "Rings look")
	check(UI.RingDemoFrame() ~= nil, "Rings look again: the ring is open")
	UI.window:Hide()
	check(UI.RingDemoFrame() == nil, "closing the window closes it")
	check(Live.Showing() == nil, "and nothing is live")
end
