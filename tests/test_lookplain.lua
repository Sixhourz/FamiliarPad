-- The look pass where the game lacks its pictures (spec doc "Look pass", promise 1): each part
-- whose atlas is missing draws the plain look of before (main a6893e0), never a white box, and
-- /fpad check names every missing one. Here the client has none of them but the section bar.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spellbook = { { "General", 135000, { 20271 } } }
	for _, name in ipairs({ "gamepad-uiframemetal-focus", "options_innerframe", "uiframe-activetab-left",
		"_uiframe-activetab-center", "uiframe-activetab-right", "options_tab_middle", "options_list_active",
		"options_horizontaldivider", "spellbook-item-iconframe", "Minimal_SliderBar_Button" }) do
		MOCK.atlasInfo[name] = nil
	end
end

function Run(ns)
	local UI = ns.UI
	local C = UI.COLOR
	ns.db.welcomed = true
	UI.Open("Keybindings", "Binds")
	local window, page = UI.window, UI.CurrentPage()

	check(window.glow == nil and window.innerArt == nil, "no glow and no inner frame: the plain window")
	local current = window.tabs[2] -- (Keybindings, after Home)
	check(current.dress == nil, "the rail's tabs plain")
	check(current.underline:IsShown() and current.bg:IsShown(), "the current section filled and underlined, as before")
	local binds = window.pageTabs[2] -- (after Your Buttons)
	check(binds.dress == nil and binds.underline:IsShown(), "the page strip's tabs plain (one piece missing: the whole tab plain)")
	equal(binds:GetHeight(), UI.SIZES.tabs - 6, "at their old height")
	local line = page.lines[page.at - page.top + 1]
	check(line.wash == nil, "no wash")
	equal(table.concat(line.bg.colorTexture, " "), table.concat(C.selected, " "), "the focus fill as before")
	local barred, chevron = 0, 0
	for index, each in ipairs(page.lines) do
		local entry = page.list[page.top + index - 1]
		if entry and entry.fold then
			barred = barred + (each.bar:IsShown() and 1 or 0)
			chevron = chevron + (each.fold and each.fold:IsShown() and 1 or 0)
		end
	end
	check(barred > 0 and chevron == 0, "the section bar is there, so it is drawn")
	check(page.icon.frame == nil, "About's picture with no frame")
	local set = {}
	for _, atlas in ipairs(MOCK.atlasesUsed) do
		if atlas == "options_horizontaldivider" or atlas == "options_list_active" or atlas == "options_tab_left" then
			set[atlas] = true
		end
	end
	equal(next(set), nil, "no missing picture set, and no half tab")
	contains(ns.CheckReport(), "Look pictures: 27 of 37 there, plain look for: gamepad-uiframemetal-focus, options_innerframe",
		"/fpad check names the missing ones")
	contains(ns.CheckReport(), "spellbook-item-iconframe", "every one")
	-- A slider with no thumb in the game: the plain one, a round knob, a lighter fill, chevrons.
	UI.Open("Interface", "Bags")
	local slider
	for _, row in ipairs(UI.CurrentPage().rows) do
		if row.kind == "slider" then slider = row.frame.slider end
	end
	check(slider and not slider.art and not slider.bar:IsShown(), "a slider: plain when a piece is missing")
	check(slider and slider.track and slider.knob:IsShown() and slider.less and slider.more, "with its track, a knob and the marks")
end
