-- Cast Bar: FamiliarPad's bar shows a cast and a channel in the game's cast bar art with the spell's
-- picture, fills with time behind the game's pip, shows the time left and the shading, turns red with
-- the game's word when stopped and fades, flashes when done, trails on pushback, goes steel when it
-- can't be interrupted (board CastBarLook, 12 Dec); the game's bar is see-through only while FamiliarPad's shows
-- (or None); the target's bar gets the orange edge only for a spell that can be interrupted;
-- the Advanced rows hide in the Simple view and the D-pad skips them; the page fits.

local SIZES = MOCK.SCREENS

function BeforeLoad()
	MOCK.geometry = true
	PlayerCastingBarFrame = CreateFrame("Frame", nil, UIParent)
	TargetFrameSpellBar = CreateFrame("Frame", nil, UIParent)
	-- (The game's CastingBarMixin:ApplyAlpha, which it calls with 1.0 at every cast start.)
	local function ApplyAlpha(self, alpha) self:SetAlpha(alpha) end
	PlayerCastingBarFrame.ApplyAlpha = ApplyAlpha
	TargetFrameSpellBar.ApplyAlpha = ApplyAlpha
	-- (Its two fade animations, castingbarframetemplates.xml: FadeOutAnim 1 to 0; HoldFadeOutAnim, played
	-- on every interrupt or failed cast, 1 for 1.0 s then 1 to 0. An alpha animation sets the frame's alpha
	-- while it plays: the mock's Play sets it to the first animation's from-alpha.)
	local function Alpha(from, to)
		local anim = { from = from, to = to }
		function anim:GetObjectType() return "Alpha" end
		function anim:GetFromAlpha() return self.from end
		function anim:GetToAlpha() return self.to end
		function anim:SetFromAlpha(value) self.from = value end
		function anim:SetToAlpha(value) self.to = value end
		function anim:GetTarget() return nil end
		return anim
	end
	for _, bar in ipairs({ PlayerCastingBarFrame, TargetFrameSpellBar }) do
		for key, list in pairs({ FadeOutAnim = { Alpha(1, 0) }, HoldFadeOutAnim = { Alpha(1, 1), Alpha(1, 0) } }) do
			local group = { anims = list, bar = bar }
			function group:GetAnimations() return unpack(self.anims) end
			function group:Play() self.bar:SetAlpha(self.anims[1].from) end
			bar[key] = group
		end
	end
end

function Run(ns)
	local UI, CB = ns.UI, ns.UI.CastBar
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	equal(PlayerCastingBarFrame:GetAlpha(), 0, "the game's cast bar is see-through while FamiliarPad's shows")
	-- (the author, 12 Dec: both bars showed. The game puts its bar's alpha back to 1 at every cast start.)
	PlayerCastingBarFrame:ApplyAlpha(1.0)
	equal(PlayerCastingBarFrame:GetAlpha(), 0, "and stays see-through when the game sets it back at a cast start")
	-- (the author, 12 Dec: the game's bar still showed on an interrupt: HoldFadeOutAnim plays whatever the alpha.)
	PlayerCastingBarFrame.HoldFadeOutAnim:Play()
	equal(PlayerCastingBarFrame:GetAlpha(), 0, "an interrupted or failed cast: the game's hold-and-fade stays see-through")
	PlayerCastingBarFrame.FadeOutAnim:Play()
	equal(PlayerCastingBarFrame:GetAlpha(), 0, "a finished cast's fade too")
	local hold = { PlayerCastingBarFrame.HoldFadeOutAnim:GetAnimations() }
	equal(hold[1]:GetToAlpha() + hold[2]:GetFromAlpha() + hold[2]:GetToAlpha(), 0, "every step of it fades from 0 to 0")

	local now = GetTime() * 1000
	MOCK.latency = 300
	MOCK.casting.player = { "Heroic Strike", 132282, now, now + 3000, false, 78 }
	MOCK.Fire("UNIT_SPELLCAST_START", "player")
	local frame = CB.Frame()
	check(frame and frame:IsShown(), "a cast shows FamiliarPad's bar")
	equal(frame.name:GetText(), "Heroic Strike", "with the spell's name")
	equal(frame.time:GetText(), "3.0 s", "and the time left")
	check(frame.latency:IsShown(), "latency shading shows")
	equal(math.floor(frame.latency:GetWidth() + 0.5), 30, "300 ms of a 3 s cast: a tenth")
	equal(frame.icon:GetTexture(), 132282, "the spell's picture at the left end")
	MOCK.Flush()
	MOCK.ResolveLayout()
	near(frame.icon:GetWidth(), 26, 0.5, "a little taller than the bar (18 + 8)")
	near(frame:GetLeft() - frame.icon:GetRight(), 4, 0.5, "4 units left of the bar")
	-- (the author, 12 Dec 9:28 AM CT: no black square behind the picture, as the game's own Icon has none.)
	local behind = false
	for _, region in ipairs({ frame:GetRegions() }) do
		if region ~= frame.icon and region.colorTexture and region.colorTexture[4] > 0
			and region:GetLeft() and region:GetRight() and region:GetRight() <= frame:GetLeft() then
			behind = true
		end
	end
	check(not behind and frame.iconEdge == nil, "no dark fill behind the spell's picture")
	equal(frame.border:GetAtlas(), "ui-castingbar-frame", "the game's cast bar frame")
	equal(frame.fill.atlasName, "ui-castingbar-filling-standard", "and its fill")
	check(not frame.shield:IsShown(), "no shield on a spell that can be interrupted")
	MOCK.Advance(1.5)
	frame.scripts.OnUpdate(frame, 1.5)
	equal(math.floor(frame.fill:GetWidth() + 0.5), 150, "half way: half full")
	check(frame.pip:IsShown(), "the game's pip at the fill's edge")
	-- Pushback: the fill steps back, a faint trail where it was.
	MOCK.casting.player = { "Heroic Strike", 132282, now + 500, now + 3500, false, 78 }
	MOCK.Fire("UNIT_SPELLCAST_DELAYED", "player")
	equal(math.floor(frame.fill:GetWidth() + 0.5), 100, "pushback: the fill steps back")
	check(frame.trail:IsShown(), "with a trail where it was")
	near(frame.trail:GetWidth(), 50, 1, "from there to here")
	check(frame.trail:GetAlpha() > 0.3 and frame.trail:GetAlpha() <= 0.35, "faint")
	MOCK.Advance(0.6)
	frame.scripts.OnUpdate(frame, 0.6)
	check(not frame.trail:IsShown(), "gone after half a second")
	-- Can't be interrupted: steel, with the game's shield on the picture.
	MOCK.casting.player = { "Heroic Strike", 132282, now + 500, now + 3500, true, 78 }
	MOCK.Fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "player")
	equal(frame.fill.atlasName, "ui-castingbar-uninterruptable", "can't be interrupted: steel")
	check(frame.shield:IsShown(), "with the shield")
	MOCK.casting.player = { "Heroic Strike", 132282, now + 500, now + 3500, false, 78 }
	MOCK.Fire("UNIT_SPELLCAST_INTERRUPTIBLE", "player")
	check(not frame.shield:IsShown(), "and back")
	ns.db.cast.time = "total"
	frame.scripts.OnUpdate(frame, 0)
	equal(frame.time:GetText(), "1.4 / 3.0 s", "Show Time Left can show the whole time (after the pushback)")
	MOCK.casting.player = nil
	MOCK.Fire("UNIT_SPELLCAST_INTERRUPTED", "player")
	equal(frame.name:GetText(), "Interrupted", "stopped: Interrupted")
	equal(frame.fill.atlasName, "ui-castingbar-interrupted", "the game's red bar, full")
	check(frame.icon.desaturated, "the picture greyed")
	check(not frame.latency:IsShown() and not frame.pip:IsShown(), "no shade, no pip")
	MOCK.Advance(0.4)
	frame.scripts.OnUpdate(frame, 0.4)
	equal(frame:GetAlpha(), 1, "red for half a second")
	MOCK.Advance(0.25)
	frame.scripts.OnUpdate(frame, 0.25)
	check(frame:IsShown() and frame:GetAlpha() < 1 and frame:GetAlpha() > 0, "then it fades")
	MOCK.Advance(0.2)
	frame.scripts.OnUpdate(frame, 0.2)
	check(not frame:IsShown(), "then the bar goes")

	-- A cast that runs to its end: the bar fills, flashes once and fades.
	now = GetTime() * 1000
	MOCK.casting.player = { "Holy Light", 135920, now, now + 1500, false, 635 }
	MOCK.Fire("UNIT_SPELLCAST_START", "player")
	equal(frame.name:GetText(), "Holy Light", "a new cast")
	check(not frame.icon.desaturated, "its picture in colour again")
	MOCK.Advance(1.5)
	MOCK.casting.player = nil
	MOCK.Fire("UNIT_SPELLCAST_STOP", "player")
	equal(frame.fill.atlasName, "ui-castingbar-full-standard", "done: the game's full bar")
	check(frame.glow:IsShown() and frame.glow:GetAlpha() == 1, "and its glow")
	equal(frame.glow:GetAtlas(), "ui-castingbar-full-glow-standard", "the game's own glow")
	MOCK.Advance(0.15)
	frame.scripts.OnUpdate(frame, 0.15)
	check(frame:GetAlpha() < 1 and frame.glow:GetAlpha() < 1, "it fades with the flash")
	MOCK.Advance(0.2)
	frame.scripts.OnUpdate(frame, 0.2)
	check(not frame:IsShown(), "gone after 0.3 s")

	now = GetTime() * 1000
	MOCK.channeling.player = { "Drain Life", 136169, now, now + 5000, false, 689 }
	MOCK.Fire("UNIT_SPELLCAST_CHANNEL_START", "player")
	check(frame:IsShown(), "a channel shows too")
	equal(math.floor(frame.fill:GetWidth() + 0.5), 300, "a channel starts full")
	equal(frame.fill.atlasName, "ui-castingbar-filling-channel", "in the game's channel fill")
	MOCK.channeling.player = nil
	MOCK.Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player")
	check(not frame.glow:IsShown(), "stopped early: no flash")
	MOCK.Advance(0.35)
	frame.scripts.OnUpdate(frame, 0.35)
	check(not frame:IsShown(), "it fades and goes")

	-- Show: the game's, or none.
	ns.db.cast.show = "game"
	CB.Apply()
	equal(PlayerCastingBarFrame:GetAlpha(), 1, "Game's Cast Bar: the game's shows")
	PlayerCastingBarFrame:ApplyAlpha(1.0)
	equal(PlayerCastingBarFrame:GetAlpha(), 1, "and the game's own alpha is left alone")
	hold = { PlayerCastingBarFrame.HoldFadeOutAnim:GetAnimations() }
	check(hold[1]:GetFromAlpha() == 1 and hold[1]:GetToAlpha() == 1 and hold[2]:GetFromAlpha() == 1 and hold[2]:GetToAlpha() == 0,
		"and its fades are the game's own again")
	MOCK.casting.player = { "Heroic Strike", 132282, now, now + 3000, false, 78 }
	MOCK.Fire("UNIT_SPELLCAST_START", "player")
	check(not frame:IsShown(), "and FamiliarPad's doesn't")
	MOCK.casting.player = nil
	ns.db.cast.show = "none"
	CB.Apply()
	equal(PlayerCastingBarFrame:GetAlpha(), 0, "None: no cast bar at all")
	ns.db.cast.show = "padline"
	CB.Apply()
	equal(PlayerCastingBarFrame:GetAlpha(), 0, "None, then FamiliarPad's: the game's stays see-through")
	PlayerCastingBarFrame:ApplyAlpha(1.0)
	equal(PlayerCastingBarFrame:GetAlpha(), 0, "even after the game sets it back at a cast")
	PlayerCastingBarFrame:SetAlpha(1)
	CB.Test(true)
	CB.Test(false)
	equal(PlayerCastingBarFrame:GetAlpha(), 0, "a live preview's end puts it back too")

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
	TargetFrameSpellBar:ApplyAlpha(1.0)
	equal(TargetFrameSpellBar:GetAlpha(), 0, "and stays so when the game sets it back")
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

	-- FamiliarPad Edit Mode: the cast bar is a piece (the author, 12 Dec: "I don't see fpad's castbar in edit mode").
	ns.db.cast.show = "padline"
	CB.Apply()
	local piece
	for _, each in ipairs(ns.PiecesInUse()) do
		if each.id == "castbar" then piece = each end
	end
	check(piece, "FamiliarPad's cast bar is a piece in FamiliarPad Edit Mode")
	if piece then
		local before = piece.Remember()
		piece.Set(piece, 40, -200)
		equal(ns.db.cast.where, "edit", "moving it sets Position to Where Edit Mode puts it")
		MOCK.Flush()
		MOCK.ResolveLayout()
		local x, y = piece.Get(piece)
		check(math.abs(x - 40) < 1 and math.abs(y + 200) < 1, "and it is there")
		piece.Restore(before)
		equal(ns.db.cast.where, "bar", "Put Back: where it was")
		piece.Set(piece, 0, 0)
		piece.Reset()
		check(ns.db.cast.where == "bar" and ns.db.cast.at == nil, "Reset To Default: above the bar")
		piece.Preview(true)
		check(CB.testing, "picked: the test cast runs on it")
		piece.Preview(false)

		-- LT and RT size it while held, as the other pieces (the author, 14 Dec: "I use L2 and R2 to change
		-- the size"; it had no size, so they did nothing): the Cast Bar page's steps, 10 wide and 2 tall.
		local EM = UI.EditMode
		ns.db.cast.width, ns.db.cast.height = 280, 14
		EM.Enter()
		for _, each in ipairs(EM.State().pieces) do
			if each.id == "castbar" then EM.State().at = each end
		end
		MOCK.Pad("PAD1")
		check(EM.State().held and EM.State().held.id == "castbar", "picked up")
		MOCK.Pad("PADRTRIGGER")
		equal(ns.db.cast.width, 290, "RT: 10 wider")
		equal(ns.db.cast.height, 16, "and 2 taller")
		MOCK.Flush()
		equal(math.floor(CB.Frame():GetWidth() + 0.5), 290, "the bar itself is wider")
		for _ = 1, 40 do MOCK.Pad("PADLTRIGGER") end
		equal(ns.db.cast.width, 150, "LT stops at the page's narrowest, 150")
		equal(ns.db.cast.height, 12, "and its thinnest, 12")
		MOCK.Pad("PAD3")
		local names = {}
		for _, row in ipairs(EM.State().options.rows) do table.insert(names, row.label) end
		check(table.concat(names, ", "):find("Width, Height", 1, true), "its options: Width and Height")
		MOCK.Pad("PAD2")
		MOCK.Pad("PAD2")
		equal(ns.db.cast.width, 280, "Put Back: its size as it was")
		EM.Leave(true)
		ns.db.cast.width, ns.db.cast.height = nil, nil
	end
	ns.db.cast.show = "game"
	CB.Apply()
	for _, each in ipairs(ns.PiecesInUse()) do
		check(each.id ~= "castbar", "with the game's cast bar, no FamiliarPad cast bar piece")
	end
	ns.db.cast.show = "padline"
	CB.Apply()
end
