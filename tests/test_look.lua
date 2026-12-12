-- The look pass (UI/Look.lua; spec doc section "Look pass", the author's pick 11 Dec: the game's art,
-- motion and sound). Here, on Keybindings › Binds and the window round it:
--  1. the window: the game's glow round the frame, its Settings inner frame over the back;
--  2. the rail: a picture before each section, the current one on the game's lit tab, the others
--     plain; the page strip: the game's Settings tabs, the current one its active tab, no
--     underline or fill; gold only on the current names;
--  3. Binds: section rows on the game's section bar with + (closed) and − (open) and no chevron,
--     the count clear of it; the focus row's wash; pictures' edges cut; the divider under the
--     column labels and About's title; About's picture in the spellbook's frame;
--  4. sound: a move ticks (once in 0.08 s held), L1 / R1 and L2 / R2 play the tab sound and the
--     page fades in, Cross plays choose, a switch on / off, Circle back, open and close;
--  5. motion: the focus glides on a single press, not held and not in a fight; the result line
--     glows; the window rises in;
--  6. Motion and Sound Off (Camera and feel › Your Controller): no sound, no motion, the art stays;
--  7. the cost: what each Binds row adds, made once.
-- (The plain look where the game lacks a picture: tests/test_lookplain.lua.)

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spellbook = { { "General", 135000, { 20271 } }, { "Retribution", 135001, { 20154 } } }
end

local function Atlases(strip)
	return ("%s %s %s"):format(tostring(strip[1].atlas), tostring(strip[2].atlas), tostring(strip[3].atlas))
end

function Run(ns)
	local UI = ns.UI
	local C = UI.COLOR
	ns.db.welcomed = true
	ns.SetBind("LT", "left", "combat", { kind = "spell", id = 20154 })
	wipe(MOCK.sounds)
	UI.Open("Keybindings", "Binds")
	local window = UI.window
	local page = UI.CurrentPage()
	equal(page.tab, "Binds", "Keybindings opens on Binds")

	-- 1. The window.
	equal(window.glow and window.glow.atlas, "gamepad-uiframemetal-focus", "the game's glow round the frame")
	check(window.glow:IsShown(), "the glow shows")
	local _, _, _, x, y = window.glow:GetPoint(1)
	equal(("%d,%d"):format(x, y), "-11,9", "the glow hugs the frame as the game's own windows wear it: 11 out at the sides, 9 at the top")
	check(window.innerArt ~= nil, "the Settings inner frame over the back")
	equal(window.innerArt.texture, 1318750, "from the game's Settings file")
	local l = window.innerArt.texCoord[1]
	check(math.abs(l - (0.000976562 + (0.866211 - 0.000976562) * 202 / 886)) < 0.0001, "its page side only, from 202 of 886 across")
	equal(MOCK.sounds[1], 850, "opening plays IG_MAINMENU_OPEN")
	check(window.fadeIn and window.fadeIn:IsPlaying(), "the window rises and fades in")
	equal(window.fadeIn.rise.offset[2], 6, "by 6")
	equal(window.fadeIn.fade.duration, 0.15, "over 0.15 s")

	-- 2. The rail and the page strip.
	local current, others = nil, 0
	for _, tab in ipairs(window.tabs) do
		local picture = UI.SECTION_ICONS[tab.section]
		check(tab.icon:IsShown() and (tab.icon.texture == picture or tab.icon.atlas == picture), tab.section .. ": its picture")
		-- (The game's Start-wheel pictures, whole and at their own shape; Rings FamiliarPad's own ring.
		-- the author, 11 Dec 5:01 PM: the spell and item paintings showed dark squares on the rail.)
		check(not tostring(picture):find("Icons\\", 1, true), tab.section .. ": not a painting on a black square")
		check(tab.icon.texCoord == nil or (tab.icon.texCoord[1] == 0 and tab.icon.texCoord[2] == 1), tab.section .. ": nothing cut off it")
		if tab.section == "Keybindings" then
			current = tab
		elseif not tab.art:IsShown() then
			others = others + 1
		end
	end
	equal(Atlases(current.art), "uiframe-activetab-left _uiframe-activetab-center uiframe-activetab-right",
		"the current section on the game's lit tab")
	equal(current.art[1]:GetHeight(), UI.SIZES.rail - 2 * UI.PILL.inset, "inset top and bottom in the rail: it floats (spec A)")
	equal(others, #window.tabs - 1, "the other sections plain")
	check(not current.underline:IsShown() and not current.bg:IsShown(), "no underline or fill under the art")
	local r, g, b = current.label:GetTextColor()
	equal(("%.3f %.3f %.3f"):format(r, g, b), ("%.3f %.3f %.3f"):format(C.gold[1], C.gold[2], C.gold[3]), "its name gold")
	local binds, config = window.pageTabs[2], window.pageTabs[3] -- (after Your Buttons)
	equal(Atlases(binds.art), "options_tab_active_left options_tab_active_middle options_tab_active_right", "Binds: the game's active tab")
	equal(binds.art[2]:GetHeight(), 26, "26 tall")
	equal(Atlases(config.art), "options_tab_left options_tab_middle options_tab_right", "Config: the game's tab")
	equal(config.art[2]:GetHeight(), 23, "23 tall")
	equal(binds:GetHeight(), UI.SIZES.tabs, "the tab stands on the strip's foot")
	r, g, b = config.label:GetTextColor()
	equal(("%.3f"):format(r), ("%.3f"):format(C.text[1]), "Config's name not gold")

	-- 3. Binds.
	local function Line()
		return page.lines[page.at - page.top + 1]
	end
	local function FoldLine(open)
		for index, line in ipairs(page.lines) do
			local entry = page.list[page.top + index - 1]
			if entry and entry.fold and entry.open == open then
				return line, entry
			end
		end
	end
	local open, openEntry = FoldLine(true)
	local shut = FoldLine(false)
	check(open ~= nil and shut ~= nil, "an open and a closed section on screen (" .. tostring(openEntry and openEntry.text) .. ")")
	equal(Atlases(open.bar), "options_listexpand_left _options_listexpand_middle options_listexpand_right_expanded", "open: the bar with its −")
	equal(Atlases(shut.bar), "options_listexpand_left _options_listexpand_middle options_listexpand_right", "closed: the bar with its +")
	check(not (open.fold and open.fold:IsShown()), "no chevron on a barred row")
	local _, _, _, countX = open.count:GetPoint(1)
	equal(countX, -42, "the count clear of the + and −")
	local plain
	for index, line in ipairs(page.lines) do
		local entry = page.list[page.top + index - 1]
		if entry and not entry.fold and not entry.header and line.icon:IsShown() then
			plain = line
		end
	end
	check(plain and not plain.bar:IsShown(), "an action's row has no bar")
	equal(plain.icon.texCoord and table.concat(plain.icon.texCoord, " "), "0.08 0.92 0.08 0.92", "a picture's edge cut off")
	check(plain.icon.edge == nil, "and no dark square behind it (the author saw a black box, 11 Dec)")
	local focus = Line()
	check(focus.wash and focus.wash:IsShown() and focus.wash.atlas == "options_list_active", "the focus row: the game's wash")
	equal(focus.bg.colorTexture and ("%.2f"):format(focus.bg.colorTexture[4]), "0.25", "over a dark fill")
	local dividers = 0
	for _, atlas in ipairs(MOCK.atlasesUsed) do
		if atlas == "options_horizontaldivider" then dividers = dividers + 1 end
	end
	check(dividers >= 2, "the game's divider under the column labels and About's title")
	check(page.icon.frame and page.icon.frame.atlas == "spellbook-item-iconframe", "About's picture in the spellbook's frame")

	-- (How many glides and fades have started, on every row and page.)
	local function Plays()
		local count = 0
		for _, line in ipairs(page.lines) do
			count = count + (line.glide and line.glide.plays or 0)
		end
		for _, each in ipairs(UI.pages) do
			count = count + (each.frame and each.frame.fadeIn and each.frame.fadeIn.plays or 0)
		end
		return count
	end

	-- 4 and 5. Sound and motion.
	page.at = 1
	page:OnPad("none")
	wipe(MOCK.sounds)
	local from = Line()
	MOCK.Pad("PADDDOWN")
	local to = Line()
	check(to ~= from, "Down moves the focus")
	equal(MOCK.sounds[1], 229883, "a move ticks (SCROLLBAR_STEP)")
	check(to.glide and to.glide:IsPlaying(), "the focus glides to the row")
	local jump = to.glide.legs[1]
	equal(jump[2].duration, 0.1, "in 0.1 s")
	check(jump[1].offset[2] ~= 0, "from where it was")
	MOCK.FinishAnimation(to.glide)
	wipe(MOCK.sounds)
	MOCK.Pad("PADDDOWN")
	equal(#MOCK.sounds, 0, "a second tick within 0.08 s is left out")
	MOCK.Advance(0.1)
	-- Held: the focus jumps, no glide.
	local before = Line()
	UI.repeating = true
	UI.Pad("down")
	UI.repeating = nil
	check(Line() ~= before and not (Line().glide and Line().glide:IsPlaying()), "held: no glide")
	MOCK.Advance(0.1)
	-- L1 / R1, L2 / R2.
	wipe(MOCK.sounds)
	MOCK.Pad("PADRSHOULDER")
	equal(MOCK.sounds[1], 841, "R1 plays the tab sound (IG_CHARACTER_INFO_TAB)")
	local shown = UI.CurrentPage()
	check(shown.frame.fadeIn and shown.frame.fadeIn:IsPlaying(), "and the page fades in")
	equal(shown.frame.fadeIn.fade.duration, 0.2, "over 0.2 s")
	MOCK.Pad("PADLSHOULDER")
	equal(UI.CurrentPage(), page, "back on Binds")
	-- Cross.
	page.at = 1 -- (Quick Bind: Cross opens it; the window closes)
	page:OnPad("none")
	for index, entry in ipairs(page.list) do
		if entry.fold then page.at = index break end
	end
	page:OnPad("none")
	wipe(MOCK.sounds)
	MOCK.Pad("PAD1")
	equal(MOCK.sounds[1], 852, "Cross on a section plays choose (IG_MAINMENU_OPTION)")
	-- The result line glows.
	UI.ShowResult(page, "Seal of Righteousness is off its button.")
	check(page.result.glowWash and page.result.glowWash.group:IsPlaying(), "the result line glows once")
	equal(page.result.glowWash.group.steps[1].duration, 0.4, "over 0.4 s")
	-- A slider: the game's Minimal slider, its thumb at the value, a fill to it, its steppers.
	UI.Open("Interface", "Bags")
	local sliderRow
	for _, row in ipairs(UI.CurrentPage().rows) do
		if row.kind == "slider" then sliderRow = row end
	end
	local slider = sliderRow and sliderRow.frame.slider
	check(slider and slider.art, "a slider in the game's art")
	equal(slider and slider.knob.atlas, "Minimal_SliderBar_Button", "its thumb")
	equal(slider and slider.less.atlas, "Minimal_SliderBar_Button_Left", "its Left stepper")
	equal(slider and slider.more.atlas, "Minimal_SliderBar_Button_Right", "its Right stepper")
	if slider then
		UI.SliderSet(slider, 0.5)
		equal(math.floor(slider.fill:GetWidth() + 0.5), 45, "half way: the fill half the bar inside its ends")
		UI.SliderSet(slider, 1)
		equal(math.floor(slider.fill:GetWidth() + 0.5), 90, "full: to the bar's right end")
	end
	-- Every slider's value clears its right arrow, at the longest value ("0.33 s": the arrow sat on
	-- its first digit, the author's screenshot, 11 Dec 5:16 PM). The value's room holds 50, the game's
	-- "0.33 s" about 46.
	for _, where in ipairs({ { "Interface", "Bags" }, { "Interface", "Set change" } }) do
		UI.Open(where[1], where[2])
		MOCK.ResolveLayout()
		for _, row in ipairs(UI.CurrentPage().rows) do
			if row.kind == "slider" and row.frame and row.frame:IsShown() then
				local more, value = row.frame.slider.more, row.frame.value
				check(value:GetLeft() >= more:GetRight() + 4, row.label .. ": the value's room starts clear of the right arrow")
				check(value:GetWidth() >= 50, row.label .. ": room for a six-letter value")
			end
		end
	end
	-- A switch: on and off.
	UI.Open("Camera and feel", "Your Controller")
	local controller = UI.CurrentPage()
	local motionRow
	for index, row in ipairs(controller.rows) do
		if row.label == "Motion and Sound" then motionRow = index end
	end
	check(motionRow ~= nil, "Camera and feel › Your Controller has Motion and Sound")
	equal(controller.rows[motionRow].default, true, "On by default")
	UI.Select(controller, motionRow)
	wipe(MOCK.sounds)
	MOCK.Pad("PAD1")
	equal(ns.db.motion, false, "Cross turns it Off")
	equal(#MOCK.sounds, 0, "and Off is quiet at once")
	MOCK.Pad("PAD1")
	equal(MOCK.sounds[1], 856, "On again: the switch's on sound")
	-- In a fight: none of it.
	UI.Open("Keybindings", "Binds")
	MOCK.combat = true
	wipe(MOCK.sounds)
	from = Line()
	local plays = Plays()
	UI.Pad("down")
	check(Line() ~= from, "in a fight the focus still moves")
	equal(Plays(), plays, "with no glide")
	equal(#MOCK.sounds, 0, "and no sound")
	MOCK.combat = false

	-- 6. Off: no sound, no motion, the art stays.
	ns.db.motion = false
	MOCK.Advance(0.2)
	wipe(MOCK.sounds)
	from = Line()
	plays = Plays()
	MOCK.Pad("PADDDOWN")
	check(Line() ~= from, "Off: the focus moves")
	equal(Plays(), plays, "Off: no glide")
	MOCK.Pad("PADRSHOULDER")
	equal(Plays(), plays, "Off: no fade")
	equal(#MOCK.sounds, 0, "Off: no sound")
	MOCK.Pad("PADLSHOULDER")
	check(Line().wash:IsShown() and window.glow:IsShown(), "Off keeps the art")
	window:Hide()
	equal(#MOCK.sounds, 0, "Off: closing is quiet")
	ns.db.motion = true
	UI.Open("Keybindings", "Binds")
	wipe(MOCK.sounds)
	window:Hide()
	equal(MOCK.sounds[1], 851, "closing plays IG_MAINMENU_CLOSE")

	-- 8. Every page (batch 2): a group's name on the game's divider, About's title too; the
	-- tabs of every action picker (UI.ActionColumn) down the left, the one showing on the game's
	-- list highlight with its name gold (the author, 11 Dec: a column, not a row).
	UI.Open("Camera and feel", "Your Controller")
	local function Divided(frame)
		for _, region in ipairs({ frame:GetRegions() }) do
			if region.atlas == "options_horizontaldivider" and region:IsShown() then return true end
		end
		return false
	end
	local settings = UI.CurrentPage()
	check(Divided(settings.items[1].frame), "a group's name on the game's divider")
	check(Divided(settings.about:GetParent()), "About this setting's title on it too")
	local strip = UI.ActionColumn(settings.frame, 300, "test.tabs")
	strip.frame:SetPoint("TOPLEFT", 20, -20)
	strip:Set({ { name = "General", icon = 135000 }, { name = "Items", icon = 134400 } }, 1, function() end)
	local first, second = strip.buttons[1], strip.buttons[2]
	check(first.wash and first.wash:IsShown() and first.wash.atlas == "options_list_active", "a picker's tab showing: the game's list highlight")
	check(not second.wash:IsShown(), "the others: none")
	equal((first.label:GetTextColor()), UI.COLOR.gold[1], "its name gold")
	MOCK.ResolveLayout()
	check(second:GetTop() < first:GetTop() and math.abs(second:GetLeft() - first:GetLeft()) < 0.5, "the tabs one under another")
	check(first.icon.edge == nil, "the picture's edge cut, no dark square behind it")
	strip.frame:Hide()

	-- 7. A section's picture sits inside its bar's body with room above and below (the author saw it
	-- poke out, 11 Dec); a plain row keeps its own size.
	local barred, plainRow
	for _, line in ipairs(page.lines) do
		if line:IsShown() and line.bar[1]:IsShown() then barred = barred or line
		elseif line:IsShown() and line.icon:IsShown() then plainRow = plainRow or line end
	end
	check(barred ~= nil, "a section bar is drawn")
	if barred then
		check(barred.icon:GetHeight() <= UI.FOLD_BAR - 8, ("its picture %d tall inside the %d bar, 4 clear of each edge"):format(barred.icon:GetHeight(), UI.FOLD_BAR))
	end
	if plainRow then
		equal(plainRow.icon:GetHeight(), plainRow.iconSize, "a plain row's picture keeps its size")
	end

	-- 8. The cost: each Binds row gains its bar (3) and its wash (1), made with the row; nothing
	-- runs each frame (no OnUpdate of the look's own).
	local textures = 0
	for _, line in ipairs(page.lines) do
		textures = textures + 3 + (line.wash and 1 or 0)
	end
	equal(textures, 4 * #page.lines, ("Binds: %d textures more, %d rows"):format(4 * #page.lines, #page.lines))
end
