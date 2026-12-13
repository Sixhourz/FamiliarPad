-- Live preview (UI/Live.lua): a page whose settings show on the screen itself opens as any page;
-- R3 starts its live view, docked as one column down a side of the screen (Back leaves it), and marks the real thing with a gold edge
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
	-- A live page opens as any page; R3 starts its live view (the author, 8 Dec).
	local function OpenLive(section, tab)
		UI.Open(section, tab)
		MOCK.Pad("PADRSTICK")
		return UI.CurrentPage()
	end
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	MOCK.uiParentSize = { 1920, 1080 }

	-- A page with nothing live: the window as it was.
	UI.Open("Keybindings")
	check(not UI.window.docked, "Keybindings: the window is not docked")
	equal(UI.window:GetWidth(), UI.WINDOW.width, "and keeps its width")
	check(Live.Showing() == nil, "nothing live")

	-- Interface › Bar opens as any page: its layout, no docking, nothing live, a hint for R3.
	UI.Open("Interface", "Bar")
	local normal = UI.CurrentPage()
	check(not UI.window.docked, "Interface › Bar opens in the window's own layout")
	check(Live.Showing() == nil, "with nothing live")
	check(normal.preview == nil, "no Preview box: it only said the setting's value again (the author, 9 Dec)")
	check(normal.liveCard and normal.liveCard:IsVisible() and normal.liveHint:GetText():find("Live Preview", 1, true),
		"a card on top of the side panel says R3 starts the live preview (the author, 9 Dec: one small line was \"way too hidden\")")
	check(normal.liveCard:GetHeight() >= 60 and normal.liveCard:GetTop() >= normal.about:GetTop(), "big, and over About This Setting")
	MOCK.Pad("PADDDOWN")
	local picked = normal.selected

	-- R3: docked left, the bar marked, on the row that was picked.
	MOCK.Pad("PADRSTICK")
	local page = UI.CurrentPage()
	check(page ~= normal and page.normal == normal, "R3: the page's live view")
	equal(page.selected, picked, "on the row picked on the page")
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
	check(not page.liveCard, "no card for it in the live view itself")
	-- A fixed flow (the author, 9 Dec): the section, tab and Search buttons do nothing here.
	for _, key in ipairs({ "PADLSHOULDER", "PADRSHOULDER", "PADLTRIGGER", "PADRTRIGGER", "PADBACK" }) do
		MOCK.Pad(key)
		check(UI.CurrentPage() == page and UI.window.docked == "left", key .. " in the live view: still the same page")
	end
	check(not (UI.Search and UI.Search.IsOpen and UI.Search.IsOpen()), "and Search didn't open")
	-- Back: the page as it was.
	MOCK.Pad("PADDDOWN")
	local now = page.selected
	MOCK.Pad("PAD2")
	check(UI.CurrentPage() == normal, "Back: the page again")
	check(not UI.window.docked, "not docked")
	equal(UI.window:GetWidth(), UI.WINDOW.width, "the window's own width")
	check(Live.Showing() == nil, "nothing live")
	equal(normal.selected, now, "on the row picked in the live view")
	-- One value in both views (the author, 11 Dec 5:19 PM, twice): a switch changed in the live view
	-- reads the same on the page after Back, and the other way round.
	local function Switch(view)
		for _, row in ipairs(view.rows) do
			if row.kind == "toggle" and row.frame then
				return row
			end
		end
	end
	local pageSwitch = Switch(normal)
	page = OpenLive("Interface", "Bar")
	local liveSwitch = Switch(page)
	equal(liveSwitch.label, pageSwitch.label, "the same switch in both views: " .. pageSwitch.label)
	local was = liveSwitch.get()
	liveSwitch.set(not was)
	UI.RefreshRow(liveSwitch)
	MOCK.Pad("PAD2")
	equal(pageSwitch.frame.value:GetText(), UI.RowValue(pageSwitch), "after Back the page's row reads the changed value")
	equal(pageSwitch.get(), not was, "which is the one saved value")
	pageSwitch.set(was)
	UI.RefreshRow(pageSwitch)
	page = OpenLive("Interface", "Bar")
	equal(liveSwitch.frame.value:GetText(), UI.RowValue(liveSwitch), "and the live view reads the page's change")
	equal(UI.RowValue(liveSwitch), UI.RowValue(pageSwitch), "both views say the same")
	MOCK.Pad("PAD2")
	page = OpenLive("Interface", "Bar")
	check(UI.CurrentPage() == page and UI.window.docked == "left", "R3 again: the same live view")

	-- Interface › Set change: the bar plays the change by itself.
	page = OpenLive("Interface", "Set change")
	check(Live.Showing() == page, "Set change: live")
	-- (Before and after, board LiveBeforeAfter: only the picked row's part moves; the {lt} set
	-- stays held, so the part is seen against it.)
	equal(page.rows[page.selected].part, "held", "the first row is about the held bar")
	equal(UI.Bar.HeldLayer(), "LT", "the bar holds {lt} for it")
	MOCK.Advance(1)
	equal(UI.Bar.HeldLayer(), "LT", "and keeps holding it: nothing else plays")
	local watch = Live.WatchFrame()
	check(watch and watch:IsShown(), "the Watch mark rings the part")
	contains(watch.text:GetText(), "Watch: the held bar", "and names it")
	-- (The author, 12 Dec 5:43 PM CT: no mark round the part at all, everywhere; only its name.)
	check(watch.lines == nil and watch.glow == nil and watch.edge == nil, "no box or glow round the part")
	local regions = { watch:GetRegions() }
	equal(#regions, 1, "only the name")
	contains(page.liveNote:GetText(), "only Grow plays", "the gold line says only that row plays")
	-- Before and Now take turns once the value is changed; Now is what is saved.
	local grow = page.rows[page.selected]
	local was = grow.get()
	MOCK.Pad("PADDRIGHT")
	equal(grow.get(), not was, "Right: the row holds the new value")
	equal(ns.db.bar.expand, not was, "saved")
	contains(mark.text:GetText(), "Now · Grow", "the tag says Now")
	MOCK.Advance(1.5)
	contains(mark.text:GetText(), "Before · Grow", "1.5 s on: Before")
	equal(ns.db.bar.expand, was, "the bar shows the old value meanwhile")
	equal(grow.get(), not was, "while the row still reads Now")
	MOCK.Advance(1.5)
	contains(mark.text:GetText(), "Now · Grow", "and Now again")
	equal(ns.db.bar.expand, not was, "the new value back")
	MOCK.Advance(1.5)
	equal(ns.db.bar.expand, was, "(Before again)")
	MOCK.Pad("PADDDOWN")
	equal(ns.db.bar.expand, not was, "leaving the row mid-turn: Now is put back")
	MOCK.Pad("PADDUP")
	MOCK.Pad("PADDLEFT")
	equal(ns.db.bar.expand, was, "(the row back as it was)")

	-- Before and Now take turns only where the change is in a motion or a time (the author, 13 Dec:
	-- "only on ones that have some sort of timer or animation"); a picture's change shows at once.
	local advanced = ns.db.advanced
	ns.db.advanced = true
	local TURNS = {
		{ "Interface", "Bar", { ["Show Global Cooldown"] = true, ["Cast Effects"] = true, ["Spell Alerts"] = true,
			["Show Numbers for Cooldowns"] = true, ["Motion"] = true } },
		{ "Interface", "Rings look", { ["Tooltip Delay"] = true, ["Open Animation"] = true } },
		{ "Interface", "Crosshair", {} }, { "Interface", "Cast Bar", {} }, { "Interface", "Nameplates", {} },
		{ "Interface", "Nameplate details", {} }, { "Targeting", "Interact", { ["Fade In"] = true, ["Fade Out"] = true } },
	}
	for _, where in ipairs(TURNS) do
		UI.Open(where[1], where[2])
		local open = UI.CurrentPage()
		for _, row in ipairs(open.rows) do
			if row.kind == "toggle" or row.kind == "choice" or row.kind == "slider" then
				equal(UI.Live.TurnsOn(open, row), where[3][row.label] or false,
					("%s › %s: Before and Now take turns only on a motion or a time"):format(where[2], tostring(row.label)))
			end
		end
	end
	UI.Open("Interface", "Set change")
	check(UI.Live.TurnsOn(UI.CurrentPage(), UI.CurrentPage().rows[1]), "Set change: every row is part of the change as it plays")
	ns.db.advanced = advanced
	UI.window:Hide()
	page = OpenLive("Interface", "Set change")
	-- A time under half a second plays four times slower, and says so.
	local flash
	for index, row in ipairs(page.rows) do
		if row.part == "flash" then
			flash = index
		end
	end
	UI.Select(page, flash)
	contains(mark.text:GetText(), "Slow ×4", "Flash, 0.3 s: Slow ×4 on the tag")
	equal(Live.Stretch(), 4, "and the bar's fades take four times as long")
	contains(Live.WatchFrame().text:GetText(), "the flash on", "Watch: the flash")
	for index, row in ipairs(page.rows) do
		if row.part == "held" and row.kind == "slider" then
			UI.Select(page, index)
		end
	end
	equal(Live.Stretch(), 1, "a row that isn't a time: no slowing")

	-- Interface › Cast Bar: a test cast, over and over.
	page = OpenLive("Interface", "Cast Bar")
	equal(UI.Bar.HeldLayer(), "", "leaving Set change stops the bar's play")
	local cast = UI.CastBar.Frame()
	check(cast and cast:IsShown(), "Cast Bar: a test cast shows on the real bar")
	equal(cast.name:GetText(), "Test Cast", "named Test Cast")
	check(mark:GetParent() == cast, "the mark is round the cast bar")
	MOCK.Advance(2.5)
	cast.scripts.OnUpdate(cast, 2.5)
	check(cast:IsShown(), "after its 2 seconds it starts again")
	contains(page.liveNote:GetText(), "test cast", "the gold line says what runs")
	ns.db.cast.show = "game"
	UI.CastBar.Apply()
	check(not cast:IsShown(), "Show = Game's Cast Bar: FamiliarPad's goes")
	UI.Select(page, page.selected)
	check(not mark:IsShown(), "with no cast bar of the game's to find, so does the mark")
	-- (the author, 9 Dec: "cast bar shows nothing in live preview", Show = Game's Cast Bar.)
	PlayerCastingBarFrame = CreateFrame("Frame", nil, UIParent)
	PlayerCastingBarFrame:SetSize(208, 16)
	PlayerCastingBarFrame:SetPoint("BOTTOM", 0, 220)
	PlayerCastingBarFrame:Hide()
	UI.CastBar.Apply()
	UI.Select(page, page.selected)
	local ghost = UI.CastBar.Ghost()
	check(ghost and ghost:IsShown(), "the game's cast bar: a test cast shows where the game draws it")
	check(mark:IsShown() and mark:GetParent() == ghost, "marked Live")
	contains(page.liveNote:GetText(), "where the game draws its cast bar", "and the gold line says what runs")
	equal(ghost.fill:GetAtlas(), "ui-castingbar-filling-standard", "drawn with the game's own cast bar art")
	equal(ghost.text:GetText(), "Test Cast", "named Test Cast")
	MOCK.Flush()
	MOCK.ResolveLayout()
	near(ghost:GetBottom(), PlayerCastingBarFrame:GetBottom(), 1, "it sits on the game's cast bar")
	near(ghost:GetWidth(), 208, 1, "at its size")
	local before = ghost.fill:GetWidth()
	ghost.scripts.OnUpdate(ghost, 1)
	check(ghost.fill:GetWidth() > before, "and it fills")
	-- Target Cast Bar (the author, 12 Dec: "Target castbar doesn't look like there's any preview really
	-- here"): a test cast where the Target Frame draws its cast bar, never over your bar.
	TargetFrame = CreateFrame("Frame", nil, UIParent)
	TargetFrame:SetSize(232, 100)
	TargetFrame:SetPoint("TOPLEFT", 250, -20)
	local targetRow
	for index, row in ipairs(page.rows) do
		if row.targetBar and row.label == "Show" then
			targetRow = index
		end
	end
	ns.db.cast.target, ns.db.cast.interrupt = "game", "edge"
	UI.Select(page, targetRow)
	local sample = UI.CastBar.TargetSample(true)
	check(sample and sample:IsShown() and sample ~= ghost, "Target Cast Bar: a test cast of its own")
	check(mark:GetParent() == sample, "marked Live")
	MOCK.Flush()
	MOCK.ResolveLayout()
	check(sample:GetTop() <= TargetFrame:GetBottom() and sample:GetLeft() >= TargetFrame:GetLeft(),
		"under the Target Frame, where the game draws the target's")
	check(sample:GetBottom() > 400, "nowhere near your bar")
	check(sample.edge:IsShown(), "Interruptible Spells, Orange edge: the edge shows")
	contains(page.liveNote:GetText(), "target's cast bar", "the gold line says which bar")
	ns.db.cast.interrupt = "game"
	UI.Select(page, targetRow)
	check(not sample.edge:IsShown(), "Game's look: no edge")
	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.Select(page, targetRow)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ sample }))) do
			check(false, ("the target's test cast at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	ns.db.cast.target = "off"
	UI.Select(page, targetRow)
	check(not sample:IsShown(), "Show Off: no test cast")
	contains(page.liveNote:GetText(), "Off", "and the gold line says why")
	ns.db.cast.target, ns.db.cast.interrupt = "game", "edge"
	UI.Select(page, 1)
	check(not sample:IsShown(), "your cast bar's rows: the target's goes")
	TargetFrame = nil
	ns.db.cast.show = "none"
	UI.CastBar.Apply()
	UI.Select(page, page.selected)
	check(not ghost:IsShown() and not mark:IsShown(), "None: no box, no mark")
	contains(page.liveNote:GetText(), "None", "and the gold line says why")
	ns.db.cast.show = "game"
	UI.CastBar.Apply()
	check(ghost:IsShown(), "(the game's again: the box is back)")
	ns.db.cast.show = "padline"
	UI.CastBar.Apply()
	check(cast:IsShown(), "back to FamiliarPad's: the test cast is back")

	-- Interface › Rings look: a ring held open where rings open, at their size.
	page = OpenLive("Interface", "Rings look")
	check(not cast:IsShown(), "leaving Cast Bar ends the test cast")
	check(not ghost:IsShown(), "and the box for the game's cast bar is gone")
	PlayerCastingBarFrame = nil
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
	page = OpenLive("Interface", "Nameplates")
	check(not ring:IsShown(), "leaving Rings look closes the ring")
	equal(UI.window.docked, "left", "Nameplates: docked")
	check(not mark:IsShown(), "nothing to mark: the sample nameplates are the preview (UI/NameplateSamples.lua)")
	check(page.liveNote:GetText():find("sample nameplates", 1, true), "and the page says so")
	page = OpenLive("Camera and feel", "Camera")
	equal(UI.window.docked, "left", "Camera: docked, so the world shows")
	check(page.liveNote:GetText():find("felt, not drawn", 1, true), "its note says it is felt")

	-- Every docked page fits every screen, in both views, with each row picked in turn: every row,
	-- at the game's own text width (the author's screenshot of Moving, 12 Dec: Moving Style's About
	-- ran under the prompts and two names into their sliders, on rows a step of 4 skipped).
	MOCK.letterWidth = 0.56
	for _, where in ipairs({ { "Interface", "Bar" }, { "Interface", "Set change" }, { "Interface", "Nameplates" },
		{ "Interface", "Rings look" }, { "Interface", "Cast Bar" }, { "Camera and feel", "Camera" } }) do
		for which, size in ipairs(SIZES) do
			MOCK.uiParentSize = { size[1], size[2] }
			-- (Every row on the smallest screen and at 1080p; every fourth on the rest, so the test
			-- stays quick.)
			local step = (which == 1 or which == 4) and 1 or 4
			for _, view in ipairs({ false, true }) do
				ns.db.advanced = view
				OpenLive(where[1], where[2])
				UI.FitToScreen()
				page = UI.CurrentPage()
				check(UI.window:GetWidth() * UI.window:GetScale() <= size[1] * 0.45,
					("%s at %dx%d: the window leaves the screen to the game"):format(where[2], size[1], size[2]))
				for index = 1, #page.rows, step do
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
	MOCK.letterWidth = nil

	-- The docked window never covers the piece its page previews (group 1 promise 11; overseer,
	-- 10 Dec: at 1280 wide it covered the left end of the bar). Every layout of the bar, all
	-- four sets showing, every screen, each row picked in turn (a row may move or grow it).
	local function Apart(a, b)
		return a.right <= b.left or b.right <= a.left or a.top <= b.bottom or b.top <= a.bottom
	end
	for _, layout in ipairs({ "row", "cross", "compact" }) do
		ns.db.bar.layout, ns.db.bar.all = layout, true
		for _, where in ipairs({ { "Interface", "Bar" }, { "Interface", "Set change" }, { "Interface", "Rings look" },
			{ "Interface", "Cast Bar" } }) do
			for _, size in ipairs(SIZES) do
				MOCK.uiParentSize = { size[1], size[2] }
				OpenLive(where[1], where[2])
				page = UI.CurrentPage()
				for index = 1, #page.rows, 3 do
					UI.Select(page, index)
					MOCK.Flush()
					MOCK.ResolveLayout()
					local piece, dock = UI.PreviewBox(page), UI.DockBox()
					check(dock ~= nil, where[2] .. ": docked")
					if piece and dock then
						check(Apart(piece, dock), ("%s, %s layout, %dx%d, row %d: the docked window (%d to %d across, down to %d) keeps off the piece (%d to %d across, up to %d)")
							:format(where[2], layout, size[1], size[2], index, dock.left, dock.right, dock.bottom, piece.left, piece.right, piece.top))
						check(dock.top - dock.bottom >= size[2] * 0.4, ("%s at %dx%d: still a useful height"):format(where[2], size[1], size[2]))
					end
				end
				for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
					check(false, ("%s, %s layout, at %dx%d: %s"):format(where[2], layout, size[1], size[2], problem.text))
				end
			end
		end
	end
	ns.db.bar.layout, ns.db.bar.all = ns.defaults.bar.layout, ns.defaults.bar.all
	MOCK.uiParentSize = { 1920, 1080 }

	-- Back to a page with nothing live: the window as it was, nothing left running.
	OpenLive("Interface", "Cast Bar")
	UI.Open("Keybindings")
	check(not UI.window.docked, "back on Keybindings: not docked")
	equal(UI.window:GetWidth(), UI.WINDOW.width, "its own width again")
	check(Live.Showing() == nil and not mark:IsShown(), "nothing live, no mark")
	check(not cast:IsShown(), "no test cast")

	-- Closing the window stops it too.
	OpenLive("Interface", "Rings look")
	check(UI.RingDemoFrame() ~= nil, "Rings look again: the ring is open")
	UI.window:Hide()
	check(UI.RingDemoFrame() == nil, "closing the window closes it")
	check(Live.Showing() == nil, "and nothing is live")

	-- Every row of every live page reaches the game: changed with the pad's Right, the value it
	-- reads back is the new one, a row of the game's own setting holds it in the setting, and the
	-- log says "live: <row> = <value> (game now <value>)" (the author, 11 Dec 8:13 AM: Turn Player with
	-- Camera didn't take). Then Triangle puts it back.
	ns.db.advanced = true
	ns.db.debug.on = true
	local checked = 0
	for _, page in ipairs(UI.pages) do
		if page.live and not page.hidden then
			UI.Open(page.section, page.tab)
			local open = UI.CurrentPage()
			for index, row in ipairs(open.rows) do
				if (row.kind == "toggle" or row.kind == "choice" or row.kind == "slider") and row.get and row.set
					and UI.RowShown(row) and not UI.RowDimmed(row) then
					local before = row.get()
					UI.Select(open, index)
					MOCK.Pad("PADDRIGHT")
					local after = row.get()
					local name = ("%s › %s › %s"):format(page.section, page.tab or "", tostring(row.label))
					local single = row.kind == "choice" and #row.choices < 2
						or row.kind == "slider" and before ~= nil and before >= row.max
					if not single then
						check(after ~= before, name .. ": the value changed (" .. tostring(before) .. " to " .. tostring(after) .. ")")
					end
					if row.cvar then
						equal(tonumber(GetCVar(row.cvar)) or GetCVar(row.cvar), row.kind == "toggle" and (after and 1 or 0) or after,
							name .. ": the game's setting holds it")
					end
					local logged = false
					for _, line in ipairs(ns.db.debug.lines or {}) do
						if tostring(line):find("live: " .. tostring(row.label):gsub("%p", "%%%0") .. " = ", 1) then logged = true end
					end
					check(logged, name .. ": logged as live")
					checked = checked + 1
					if row.default ~= nil then
						MOCK.Pad("PAD4")
					end
				end
			end
		end
	end
	check(checked >= 20, "every live row tried (" .. checked .. ")")
	ns.db.advanced = false
	UI.window:Hide()

end
