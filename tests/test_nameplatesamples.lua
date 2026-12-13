-- Sample nameplates in Live Preview (UI/NameplateSamples.lua, board NameplateSamples, the author picked
-- "Build as drawn" 12 Dec 5:23 PM CT): on Interface › Nameplates and Nameplate details, two samples in
-- the middle of the free screen, made the way the game's Options preview makes its own (the game's base
-- mixin and unit frame template on frames of FamiliarPad's own, explicit values), never through the
-- game's nameplate driver or its pool. Each row says what they act as; the Watch mark rings the one it
-- changes; a kind turned off dims; Names rows say why they can't show; leaving hides them; without the
-- game's nameplate code the rows say where to look, as before.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
end

function Run(ns)
	local UI = ns.UI
	local Samples = UI.NameplateSamples
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	-- The author's game, 12 Dec 6:09 PM CT: the game's nameplate code run from FamiliarPad on the unit
	-- "player" failed on a secret health value (TextStatusBar.lua:110, execution tainted by FamiliarPad).
	UI.Open("Interface", "Nameplates")
	MOCK.Pad("PADRSTICK")
	local page = UI.CurrentPage()
	for index, row in ipairs(page.rows) do
		if row.label == "Enemy Unit Nameplate" then UI.Select(page, index) end
	end
	equal(#MOCK.namePlateDriverCalls, 0, "the game's nameplate unit code is never run from FamiliarPad (no SetUnit on a real unit)")
	check(not (Samples.Frame() and Samples.Frame():IsShown()), "no samples from the game's code")
	contains(UI.Live.Note(page, page.rows[page.selected]), "Stand by someone", "the row says where to look")
end

