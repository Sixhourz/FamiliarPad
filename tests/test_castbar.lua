-- Cast Bar: FamiliarPad's bar shows a cast and a channel, fills with time, shows the time left and
-- the shading, turns red when stopped; the game's bar is see-through only while FamiliarPad's shows
-- (or None); the target's bar gets the orange edge only for a spell that can be interrupted;
-- the Advanced rows hide in the Simple view and the D-pad skips them; the page fits.

local SIZES = MOCK.SCREENS

function BeforeLoad()
	MOCK.geometry = true
	PlayerCastingBarFrame = CreateFrame("Frame", nil, UIParent)
	TargetFrameSpellBar = CreateFrame("Frame", nil, UIParent)
end

function Run(ns)
	local UI, CB = ns.UI, ns.UI.CastBar
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	equal(PlayerCastingBarFrame:GetAlpha(), 0, "the game's cast bar is see-through while FamiliarPad's shows")

	local now = GetTime() * 1000
	MOCK.latency = 300
	MOCK.casting.player = { "Heroic Strike", 132282, now, now + 3000, false, 78 }
	MOCK.Fire("UNIT_SPELLCAST_START", "player")
	local frame = CB.Frame()
	check(frame and frame:IsShown(), "a cast shows FamiliarPad's bar")
	equal(frame.name:GetText(), "Heroic Strike", "with the spell's name")
	equal(frame.time:GetText(), "3.0 s", "and the time left")
	check(frame.latency:IsShown(), "latency shading shows")
	equal(math.floor(frame.latency:GetWidth() + 0.5), math.floor(298 * 0.1 + 0.5), "300 ms of a 3 s cast: a tenth")
	MOCK.Advance(1.5)
	frame.scripts.OnUpdate(frame, 1.5)
	equal(math.floor(frame.fill:GetWidth() + 0.5), 149, "half way: half full")
	ns.db.cast.time = "total"
	frame.scripts.OnUpdate(frame, 0)
	equal(frame.time:GetText(), "1.5 / 3.0 s", "Show Time Left can show the whole time")
	MOCK.casting.player = nil
	MOCK.Fire("UNIT_SPELLCAST_INTERRUPTED", "player")
	equal(frame.name:GetText(), "Interrupted", "stopped: Interrupted")
	MOCK.Advance(0.6)
	check(not frame:IsShown(), "then the bar goes")

	now = GetTime() * 1000
	MOCK.channeling.player = { "Drain Life", 136169, now, now + 5000, false, 689 }
	MOCK.Fire("UNIT_SPELLCAST_CHANNEL_START", "player")
	check(frame:IsShown(), "a channel shows too")
	equal(math.floor(frame.fill:GetWidth() + 0.5), 298, "a channel starts full")
	MOCK.channeling.player = nil
	MOCK.Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player")
	check(not frame:IsShown(), "and goes when it ends")

	-- Show: the game's, or none.
	ns.db.cast.show = "game"
	CB.Apply()
	equal(PlayerCastingBarFrame:GetAlpha(), 1, "Game's Cast Bar: the game's shows")
	MOCK.casting.player = { "Heroic Strike", 132282, now, now + 3000, false, 78 }
	MOCK.Fire("UNIT_SPELLCAST_START", "player")
	check(not frame:IsShown(), "and FamiliarPad's doesn't")
	MOCK.casting.player = nil
	ns.db.cast.show = "none"
	CB.Apply()
	equal(PlayerCastingBarFrame:GetAlpha(), 0, "None: no cast bar at all")
	ns.db.cast.show = "padline"
	CB.Apply()

	-- The target's bar.
	MOCK.units.target = { name = "Kobold" }
	MOCK.casting.target = { "Fireball", 135812, now, now + 2000, false, 133 }
	MOCK.Fire("UNIT_SPELLCAST_START", "target")
	check(CB.edge:IsShown(), "a spell that can be interrupted gets the orange edge")
	MOCK.casting.target = { "Fireball", 135812, now, now + 2000, true, 133 }
	MOCK.Fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "target")
	check(not CB.edge:IsShown(), "one that can't, doesn't")
	-- In a fight the answer is secret (the author, 9 Dec: an error on entering combat): never tested,
	-- handed straight to the edge's alpha.
	MOCK.casting.target = { "Fireball", 135812, now, now + 2000, MOCK.SECRET, 133 }
	local handed
	CB.edge.SetAlphaFromBoolean = function(_, value, yes, no) handed = { value, yes, no } end
	MOCK.Fire("UNIT_SPELLCAST_START", "target")
	check(handed and handed[1] == MOCK.SECRET and handed[2] == 0 and handed[3] == 1, "a secret answer goes to the edge's alpha untested")
	check(CB.edge:IsShown(), "and the edge is up for the game to show or not")
	CB.edge.SetAlphaFromBoolean = nil
	MOCK.casting.target = nil
	MOCK.channeling.target = { "Mind Flay", 136208, now, now + 3000, false, 15407 }
	MOCK.Fire("UNIT_SPELLCAST_CHANNEL_START", "target")
	check(CB.edge:IsShown(), "a channel that can be interrupted too")
	ns.db.cast.target = "off"
	CB.Apply()
	equal(TargetFrameSpellBar:GetAlpha(), 0, "Target Cast Bar Off: see-through")
	check(not CB.edge:IsShown(), "and no edge")
	MOCK.channeling.target = nil
	MOCK.units.target = nil

	-- The page: Advanced rows only in the Advanced view.
	ns.db.advanced = false
	UI.Open("Interface", "Cast Bar")
	MOCK.Pad("PADRSTICK")
	local page = UI.CurrentPage()
	equal(page.tab, "Cast Bar", "Interface › Cast Bar opens (its live view, R3)")
	local last, shown = nil, 0
	for _, row in ipairs(page.rows) do
		if UI.RowShown(row) then shown = shown + 1 end
	end
	UI.Select(page, 1)
	for _ = 1, shown - 1 do MOCK.Pad("PADDDOWN") end
	last = page.rows[page.selected]
	equal(last.label, "Interruptible Spells", "Simple view: the D-pad's last row is before the Advanced rows")
	MOCK.Pad("PADDDOWN")
	equal(page.selected, 1, "and Down there wraps to the first row (redesign group 1)")
	MOCK.Pad("PADDUP")
	-- (The live view is docked: its rows are one list that follows the row picked.)
	local function RowShows(label)
		for _, item in ipairs(page.items) do
			if item.row and item.row.label == label then
				return item.frame:IsShown()
			end
		end
	end
	check(not RowShows("Latency Shading"), "and they don't show")
	MOCK.Pad("PADLSTICK")
	for _ = 1, #page.rows do
		if page.rows[page.selected].label == "Latency Shading" then break end
		MOCK.Pad("PADDDOWN")
	end
	equal(page.rows[page.selected].label, "Latency Shading", "L3 (Advanced view): the D-pad reaches them")
	check(RowShows("Latency Shading"), "and they show")
	MOCK.Pad("PADLSTICK")
	check(not page.rows[page.selected].advanced, "back to Simple: the selection leaves the hidden row")
	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		for _, view in ipairs({ false, true }) do
			ns.db.advanced = view
			UI.ShowPage(page)
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
				check(false, ("cast bar page at %dx%d: %s"):format(size[1], size[2], problem.text))
			end
		end
	end
	ns.db.advanced = false

	-- Search finds an Advanced row and turns the view on to show it.
	UI.Search.Open()
	UI.Search.SetQuery("latency")
	local search = UI.Search.Page()
	equal(search.results[1] and search.results[1].row.label, "Latency Shading", "search finds it in the Simple view")
	search.zone, search.at = "results", 1
	MOCK.Pad("PAD1")
	check(ns.db.advanced, "going to it turns the Advanced view on")
	equal(UI.CurrentPage().rows[UI.CurrentPage().selected].label, "Latency Shading", "with it selected")
	PlayerCastingBarFrame, TargetFrameSpellBar = nil, nil
end
