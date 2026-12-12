-- The key owner's levels with the switch on (Core/KeyOwner.lua, restructure step B4, promises 19, 20):
-- the highest level holds a key, the newest on a tie; a key let go goes to the claim under it; a
-- Clear takes every part that bound on that frame; /fpad keys lists who holds what and what waits.

function BeforeLoad()
	FamiliarPadDB = { dev = { keyOwner = true } }
end

function Run(ns)
	local K = ns.KeyOwner
	local function Now(key)
		local binding = MOCK.BindingOf(key)
		return binding and tostring(binding.target) or "none"
	end
	local rowFrame, windowFrame, modalFrame = CreateFrame("Frame"), CreateFrame("Frame"), CreateFrame("Frame")
	K.Click("test row", "row", rowFrame, "PADX1", "TestRowButton")
	K.Click("test row", "row", rowFrame, "PADX2", "TestRowButton2")
	equal(Now("PADX1"), "TestRowButton", "the row holds its key")
	K.Click("test spellbook", "gamewindow", windowFrame, "PADX1", "TestSpellbookKeys")
	equal(Now("PADX1"), "TestSpellbookKeys", "a game window's keys over the row")
	K.Click("test row", "row", rowFrame, "PADX1", "TestRowButton")
	equal(Now("PADX1"), "TestSpellbookKeys", "the row set again stays under the game window's")
	K.Command("test menu", "modal", modalFrame, "PADX1", "TOGGLEGAMEMENU")
	equal(Now("PADX1"), "TOGGLEGAMEMENU", "a modal key over both")
	local lines = table.concat(K.Lines(), "\n")
	contains(lines, "PADX1: test menu, modal, TOGGLEGAMEMENU · under it: test row (row), test spellbook (gamewindow)",
		"/fpad keys: the holder, its level, and what waits under it")
	contains(lines, "In secure code: ring and ping (secure)", "and the keys bound in secure code")
	K.Clear("test menu", modalFrame)
	equal(Now("PADX1"), "TestSpellbookKeys", "the modal one gone: the game window's again")
	K.Command("test spellbook", "gamewindow", windowFrame, "PADX1", nil)
	equal(Now("PADX1"), "TestRowButton", "the game window's let go: the row's again")
	K.Click("test feature", "feature", rowFrame, "PADX2", "TestFeature")
	equal(Now("PADX2"), "TestFeature", "a feature over the row")
	K.Clear("test row", rowFrame)
	equal(Now("PADX1"), "none", "a Clear lets the part's keys go")
	equal(Now("PADX2"), "none", "and every part's on that frame, as the game's ClearOverrideBindings does")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("keys")
	contains(MOCK.Printed(), "Key owner: On", "/fpad keys says the switch")
end
