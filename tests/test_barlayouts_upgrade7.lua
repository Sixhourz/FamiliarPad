-- Bar Frame and the experience bar's hold, carried over once (Core/Upgrade.lua step 7, 17 Dec): a saved bar
-- layout's Bar Frame pieces become Diamond Frames and its old choice of experience bar goes (new-bar promise 7);
-- an Experience Bar › Show hold in force is dropped with the setting left as it shows now (promise 14).

function BeforeLoad()
	MOCK.geometry = true
	FamiliarPadDB = { welcomed = true, version = 6,
		progress = { show = "padline" },
		barLayouts = { ["Framed"] = { version = 1, from = "classic", experience = "padline", pieces = {
			{ kind = "group", id = 1, shows = "" },
			{ kind = "art", id = 2, art = "frame", x = 0, y = 0, w = 400, h = 60, flip = true },
			{ kind = "extra", id = "experience", x = 0, y = -50, w = 400, h = 17 },
		} } },
		barLayoutPick = "Framed",
		-- (An older build's hold: the player had The Game's Bars, Classic set FamiliarPad's.)
		barHolds = { experienceBar = { before = "game", set = "padline", users = { ["?"] = true }, active = true } },
	}
end

function Run(ns)
	local M, Bar, PB = ns.BarLayouts, ns.UI.Bar, ns.UI.ProgressBars
	local saved = FamiliarPadDB.barLayouts.Framed
	equal(saved.pieces[2].art, "diamondframe", "a saved Bar Frame is a Diamond Frame")
	check(saved.pieces[2].flip == nil, "which doesn't flip")
	check(saved.experience == nil, "its old choice of experience bar is gone")
	equal(saved.pieces[3].id, "experience", "its experience bar piece stays: the spot it offers")
	for _, layout in pairs(FamiliarPadDB.barLayouts) do
		for _, piece in ipairs(layout.pieces) do
			check(piece.art ~= "frame", "no Bar Frame left in saved data")
		end
	end
	check(FamiliarPadDB.barHolds.experienceBar == nil, "no experience bar hold left")
	equal(FamiliarPadDB.progress.show, "padline", "the setting stays as it showed: nothing flips")
	equal(FamiliarPadDB.version, ns.SETTINGS_VERSION, "upgraded to the newest step")
	-- Drawn, picked, nothing held.
	equal((M.Current()), "Framed", "still picked")
	Bar.Update(true)
	local framed = Bar.arts[1]
	check(framed and framed:IsShown() and framed.parts.topLeft:GetAtlas() == "UI-Frame-DiamondMetal-CornerTopLeft",
		"drawn with the Diamond Frame, never nothing")
	M.SpecChanged()
	equal(ns.db.progress.show, "padline", "a login changes nothing")
	equal(#M.Held(), 0, "nothing held")
	PB.Apply()
	check(PB.OnBar() ~= nil, "the experience bar on the spot the layout offers")
end
