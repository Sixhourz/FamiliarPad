-- The one sizing rule (UI/Fit.lua; the author approved it 15 Dec after the Legion Go S run). Promises:
--  1. every piece with a size of its own has a line in UI.FIT, and UI.Fit refuses a name without one;
--  2. a piece takes at most its share of the screen (the layout check's OVERFIT, run by every layout
--     test at all of MOCK.SCREENS);
--  3. it is never drawn under UI.FIT_LEAST of its size unless the player asks: it shows less instead;
--  4. on the author's desktop (3440 x 1440 at 0.64: 2867 x 1200) the boxes are at full size;
--  5. pieces in play are never shrunk by the rule, and at their starting size they are inside their
--     share of the design screen (1229 x 768);
--  6. a new resolution or UI scale fits what shows again.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
end

local DESKTOP, HANDHELD, DECK_BIG = { 2867, 1200 }, { 1229, 768 }, { 1069, 668 }

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	local function Screen(size)
		MOCK.uiParentSize = { size[1], size[2] }
	end
	local function Near(a, b)
		return math.abs(a - b) < 0.005
	end

	-- 1. Every name has a line; an unknown one is refused.
	check(not pcall(UI.FitScale, "no.such.piece", 100, 100), "UI.Fit refuses a piece with no line in UI.FIT")
	for name, budget in pairs(UI.FIT) do
		local kind = budget[1]
		check(kind == "menu" or kind == "side" or kind == "box" or kind == "band" or kind == "play",
			name .. " is one of the five kinds")
		check((budget.w or 1) <= 1 and (budget.h or 1) <= 1, name .. "'s share is at most the whole screen")
	end
	equal(UI.DESIGN_SCREEN[1], HANDHELD[1], "the design screen is the handheld's width in the game's units")

	-- 3, 4. The worked example (the proposal's table): Not on the Bar, 280 wide with five buttons, 22%.
	Screen(DESKTOP)
	equal(UI.FitScale("quick.extras", 280), 1, "full size on the author's desktop")
	Screen(HANDHELD)
	local scale, short = UI.FitScale("quick.extras", 280)
	check(Near(scale, 1229 * 0.22 / 280) and not short, ("a little smaller on the handheld (%.2f)"):format(scale))
	Screen(DECK_BIG)
	scale = UI.FitScale("quick.extras", 280)
	check(Near(scale, 1069 * 0.22 / 280), ("smaller on the Deck at UI scale 1.15 (%.2f)"):format(scale))
	scale, short = UI.FitScale("quick.extras", 384)
	equal(scale, UI.FIT_LEAST, "seven in a row: never under the least size")
	check(short, "and short: the box shows fewer to a row")
	-- The player's own size: past 1 while there is room, under the least size by hand.
	Screen(DESKTOP)
	equal(UI.FitScale("window", UI.WINDOW.width, UI.WINDOW.height, { size = 1.3 }), 1.3, "Window Size 130% where it fits")
	Screen(HANDHELD)
	scale = UI.FitScale("window", UI.WINDOW.width, UI.WINDOW.height, { size = 1.3 })
	check(Near(scale, math.min(1229 * 0.96 / 1280, 768 * 0.94 / 800)), "and cut to what fits on the handheld")
	equal(UI.FitScale("dock", UI.DOCK.width, nil, { size = 0.5 }), 0.5, "a size the player picks under the least is kept")
	-- A cap beside something: the room beside the bar.
	scale = UI.FitScale("quick.extras", 280, nil, { most = { 230 } })
	check(Near(scale, 230 / 280), "never past the room it is given (beside the bar)")
	-- A band: the screen less its margins, at most its own width.
	equal(UI.FitWidth("edit.head", 1280), 1229 - 40, "a band on the handheld: the screen less its margins")
	Screen(DESKTOP)
	equal(UI.FitWidth("edit.head", 1280), 1280, "and its own width where there is room")

	-- 4. The window at full size on the desktop; its box inside its share on every screen.
	SlashCmdList.FAMILIARPAD("")
	check(UI.window:IsShown(), "/fpad opens the window")
	for _, size in ipairs(MOCK.SCREENS) do
		Screen(size)
		UI.FitToScreen()
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(UI.FitProblems()) do
			check(false, ("window at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	Screen(DESKTOP)
	UI.FitToScreen()
	equal(UI.window:GetScale(), 1, "the window at full size on the author's desktop")

	-- 6. A new resolution while it shows: the game says so, and it fits again.
	Screen(DECK_BIG)
	MOCK.Fire("DISPLAY_SIZE_CHANGED")
	MOCK.Flush()
	check(UI.window:GetScale() < 1, ("the window fits the smaller screen at once (%.2f)"):format(UI.window:GetScale()))
	check(#UI.FitProblems() == 0, "and is inside its share there")
	Screen(DESKTOP)
	MOCK.Fire("UI_SCALE_CHANGED")
	MOCK.Flush()
	equal(UI.window:GetScale(), 1, "a new UI scale: full size again")
	UI.Toggle()

	-- Quick Bind's box and Not on the Bar, on a screen change while open.
	local Quick, Bar = UI.QuickBind, UI.Bar
	Screen(DESKTOP)
	Bar.Place()
	Quick.Enter()
	MOCK.Flush()
	MOCK.ResolveLayout()
	local banner = UI.FitSeen["quick.banner"]
	check(banner and banner.frame:IsShown(), "Quick Bind's box is sized by the rule")
	equal(banner.scale, 1, "full size on the author's desktop")
	Screen(HANDHELD)
	Bar.Place()
	MOCK.Fire("DISPLAY_SIZE_CHANGED")
	MOCK.Flush()
	MOCK.ResolveLayout()
	banner = UI.FitSeen["quick.banner"]
	check(banner.scale < 1 and banner.scale >= UI.FIT_LEAST,
		("smaller on the handheld once the screen changes (%.2f)"):format(banner.scale))
	for _, problem in ipairs(UI.FitProblems()) do
		check(false, "Quick Bind on the handheld: " .. problem.text)
	end
	Quick.Leave()
	MOCK.Flush()

	-- Choose Action: up to seven rows (the author, 18 Dec: about three quarters of the eleven rows' 786
	-- before, the tabs now in a row on top), as many rows as the room over the bar holds at full size;
	-- fewer where it doesn't (rule 3: it shows less), never under four.
	local function Choose(size)
		Screen(size)
		Bar.Place()
		Quick.Enter({ choose = { layer = "", spot = "down" } })
		MOCK.Flush()
		MOCK.ResolveLayout()
		return UI.FitSeen["quick.flyout"]
	end
	local _, oldHeight = UI.FlyoutSize(4)
	local _, tallHeight = UI.FlyoutSize()
	check(tallHeight > oldHeight and tallHeight <= 0.8 * 786, ("Choose Action's most is about three quarters of the old 786 (%d, from %d at four rows)"):format(tallHeight, oldHeight))
	equal(UI.FlyoutRowsFor(10000), 7, "seven rows where the room holds them")
	equal(UI.FlyoutRowsFor(0), 4, "never under four")
	local seen = Choose(DESKTOP)
	check(seen and seen.frame:IsShown(), "Choose Action is sized by the rule")
	equal(seen.scale, 1, "full size on the author's desktop")
	equal(seen.frame:GetHeight(), tallHeight, "and at its most there, the room over the bar allowing")
	for _, problem in ipairs(UI.FitProblems()) do
		check(not problem.text:find("quick.flyout", 1, true), "Choose Action on the desktop: " .. problem.text)
	end
	Quick.Leave()
	MOCK.Flush()
	for _, size in ipairs({ HANDHELD, DECK_BIG }) do
		seen = Choose(size)
		check(seen.frame:GetHeight() >= oldHeight and seen.scale >= UI.FIT["quick.flyout"].least,
			("%dx%d: never under four rows, nor under half size (%d tall at %.2f)"):format(size[1], size[2],
				seen.frame:GetHeight(), seen.scale))
		for _, problem in ipairs(UI.FitProblems()) do
			check(not problem.text:find("quick.flyout", 1, true), ("Choose Action at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		Quick.Leave()
		MOCK.Flush()
	end

	-- 5. Pieces in play at their starting size, inside their share of the design screen, never shrunk.
	Screen(HANDHELD)
	Bar.Place()
	MOCK.Flush()
	MOCK.ResolveLayout()
	local root = Bar.Box()
	local ratio = root:GetEffectiveScale() / UIParent:GetEffectiveScale()
	equal(root:GetScale(), ns.defaults.bar.scale, "the bar keeps its Size: the rule never shrinks a piece in play")
	check(root:GetWidth() * ratio <= HANDHELD[1] * UI.FIT.bar.w,
		("the bar at its starting size is inside its share (%d of %d)"):format(root:GetWidth() * ratio, HANDHELD[1]))
	check(ns.defaults.progress.width <= HANDHELD[1] * UI.FIT.progress.w, "the Experience Bar's starting width too")
	check(300 <= HANDHELD[2] * UI.FIT.ring.h, "and a ring's")
end
