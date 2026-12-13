-- Shared by the Live Preview test files (tests/test_live*.lua): opening a live view, and the two long
-- checks run one page per file so each file stays short (the overseer, 13 Dec: about 3 minutes at most).
-- Loaded with Shared("live").

local L = {}

function L.BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
end

-- The add-on as a player first sees it, on a 1920x1080 screen.
function L.Start(ns)
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	MOCK.uiParentSize = { 1920, 1080 }
end

-- A live page opens as any page; R3 starts its live view (the author, 8 Dec).
function L.OpenLive(ns, section, tab)
	ns.UI.Open(section, tab)
	MOCK.Pad("PADRSTICK")
	return ns.UI.CurrentPage()
end

-- Every docked page fits every screen, in both views, with each row picked in turn: every row,
-- at the game's own text width (the author's screenshot of Moving, 12 Dec: Moving Style's About
-- ran under the prompts and two names into their sliders, on rows a step of 4 skipped).
function L.Fit(ns, section, tab)
	local UI = ns.UI
	MOCK.letterWidth = 0.56
	for which, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		-- (Every row on the smallest screen and at 1080p; every fourth on the rest, so the test
		-- stays quick.)
		local step = (which == 1 or which == 4) and 1 or 4
		for _, view in ipairs({ false, true }) do
			ns.db.advanced = view
			L.OpenLive(ns, section, tab)
			UI.FitToScreen()
			local page = UI.CurrentPage()
			check(UI.window:GetWidth() * UI.window:GetScale() <= size[1] * 0.45,
				("%s at %dx%d: the window leaves the screen to the game"):format(tab, size[1], size[2]))
			for index = 1, #page.rows, step do
				UI.Select(page, index)
				MOCK.Flush()
				MOCK.ResolveLayout()
				for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
					check(false, ("%s at %dx%d, row %d: %s"):format(tab, size[1], size[2], index, problem.text))
				end
			end
		end
	end
	ns.db.advanced = false
	MOCK.letterWidth = nil
	MOCK.uiParentSize = { 1920, 1080 }
end

-- The docked window never covers the piece its page previews (group 1 promise 11; overseer,
-- 10 Dec: at 1280 wide it covered the left end of the bar). Every layout of the bar, all
-- four sets showing, every screen, each row picked in turn (a row may move or grow it).
local function Apart(a, b)
	return a.right <= b.left or b.right <= a.left or a.top <= b.bottom or b.top <= a.bottom
end
function L.Apart(ns, section, tab)
	local UI = ns.UI
	for _, layout in ipairs({ "row", "cross", "compact" }) do
		ns.db.bar.layout, ns.db.bar.all = layout, true
		for _, size in ipairs(MOCK.SCREENS) do
			MOCK.uiParentSize = { size[1], size[2] }
			L.OpenLive(ns, section, tab)
			local page = UI.CurrentPage()
			for index = 1, #page.rows, 3 do
				UI.Select(page, index)
				MOCK.Flush()
				MOCK.ResolveLayout()
				local piece, dock = UI.PreviewBox(page), UI.DockBox()
				check(dock ~= nil, tab .. ": docked")
				if piece and dock then
					check(Apart(piece, dock), ("%s, %s layout, %dx%d, row %d: the docked window (%d to %d across, down to %d) keeps off the piece (%d to %d across, up to %d)")
						:format(tab, layout, size[1], size[2], index, dock.left, dock.right, dock.bottom, piece.left, piece.right, piece.top))
					-- (A third and a bit on the shortest screen, the Deck's at its largest UI scale: the cross
					-- is 64 taller since L1's and R1's sets sit at its top corners, 13 Dec, and that screen
					-- has no room for 40 % above it.)
					local useful = size[2] < 700 and 0.35 or 0.4
					check(dock.top - dock.bottom >= size[2] * useful, ("%s at %dx%d: still a useful height"):format(tab, size[1], size[2]))
				end
			end
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("%s, %s layout, at %dx%d: %s"):format(tab, layout, size[1], size[2], problem.text))
			end
		end
	end
	ns.db.bar.layout, ns.db.bar.all = ns.defaults.bar.layout, ns.defaults.bar.all
	MOCK.uiParentSize = { 1920, 1080 }
end

-- A page's file: the fit on every screen, then (for a page beside the bar) the docked window apart from it.
function L.PageFile(section, tab, apart)
	return function(ns)
		L.Start(ns)
		L.Fit(ns, section, tab)
		if apart then
			L.Apart(ns, section, tab)
		end
		ns.UI.window:Hide()
	end
end

return L
