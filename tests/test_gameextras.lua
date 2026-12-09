-- Interface › Combat Tools: the game's own Cooldown Manager, Swing Timer and Damage Meter
-- switches; each row is the game's setting itself.

function BeforeLoad()
	MOCK.geometry = true
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	UI.Open("Interface", "Combat Tools")
	local page = UI.CurrentPage()
	equal(page.tab, "Combat Tools", "the page opens")
	local byCvar = {}
	for _, row in ipairs(page.rows) do
		byCvar[row.label] = row
	end
	local cooldowns = byCvar["Enable Cooldown Manager · Game"]
	check(cooldowns and cooldowns.kind == "toggle", "Enable Cooldown Manager, marked Game")
	cooldowns.set(true)
	equal(GetCVar("cooldownViewerEnabled"), "1", "turning it on sets the game's own setting")
	cooldowns.set(false)
	equal(GetCVar("cooldownViewerEnabled"), "0", "and off")
	check(byCvar["Enable Swing Timer · Game"], "Enable Swing Timer")
	check(byCvar["Enable Damage Meter · Game"], "Enable Damage Meter")
	local reset = byCvar["Auto Reset Damage Meter · Game"]
	check(reset and reset.get() == true, "Auto Reset Damage Meter shows the game's value")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("%dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
end
