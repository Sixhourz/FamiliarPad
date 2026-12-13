-- The key owner's switch is read once, at load (Core/KeyOwner.lua): a flip mid-session changes nothing
-- until the next /reload, and /fpad keys says which path is live and that a reload is waiting.

function BeforeLoad()
	FamiliarPadDB = { version = 2, dev = { keyOwner = false } } -- step 2 would turn it On
end

function Run(ns)
	local K = ns.KeyOwner
	local partFrame = CreateFrame("Frame")
	check(not K.On(), "the switch read at load: off")
	check(not K.ReloadPending(), "nothing waiting for a reload at first")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("keys")
	check(not MOCK.Printed():find("after /reload", 1, true), "/fpad keys says nothing of a reload at first")

	-- Flipped on mid-session (as /fpad dev keyOwner on does): the old path stays.
	ns.db.dev.keyOwner = true
	check(not K.On(), "flipped on mid-session: the off path is still the live one")
	check(K.ReloadPending(), "and a reload is waiting")
	K.Click("test part", "row", partFrame, "PADX1", "TestFlipButton")
	local binding = MOCK.BindingOf("PADX1")
	equal(binding and binding.owner, partFrame, "a key is still written on the part's own frame, as with the switch off")
	check(not K.OwnsFrame(binding and binding.owner), "not on one of the owner's frames")
	K.Clear("test part", partFrame)
	equal(MOCK.BindingOf("PADX1"), nil, "a Clear still clears the part's own frame")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("keys")
	local printed = MOCK.Printed()
	contains(printed, "Key owner: Off", "/fpad keys: the live path")
	contains(printed, "Key owner after /reload: On", "/fpad keys: what the next /reload brings")
	local saved = table.concat(FamiliarPadDB.debug and FamiliarPadDB.debug.lines or {}, "\n")
	contains(saved, "keys: Key owner after /reload: On", "/fpad keys' lines go into the saved file too")

	-- Flipped back before any reload: nothing waits.
	ns.db.dev.keyOwner = false
	check(not K.ReloadPending(), "flipped back: no reload waiting")
end
