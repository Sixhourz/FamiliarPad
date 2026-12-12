-- The saved settings' version (Core/Upgrade.lua). Promise 17: a file from a newer FamiliarPad than this
-- one is left as it is (no step runs, its number stays) and the player is told once. A new install
-- (no character file) starts at the newest step.

function BeforeLoad()
	FamiliarPadDB = { version = 999, holdTicks = 4 }
	FamiliarPadCharDB = nil
end

function Run(ns)
	equal(FamiliarPadDB.version, 999, "a newer file keeps its number")
	equal(FamiliarPadDB.holdTicks, 4, "and its settings")
	equal(FamiliarPadCharDB.version, ns.SETTINGS_VERSION, "a new character file starts at the newest step")
	local said = select(2, MOCK.Printed():gsub("newer FamiliarPad", ""))
	equal(said, 1, "the player is told once")
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, true)
	said = select(2, MOCK.Printed():gsub("newer FamiliarPad", ""))
	equal(said, 1, "and not again on a loading screen")
end
