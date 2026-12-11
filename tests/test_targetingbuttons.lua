-- Targeting › Targeting Buttons (UI/Pages/TargetingButtons.lua): the promises at its top, the
-- Help row that opens it, and Triangle's Quick Bind.

function BeforeLoad()
	MOCK.geometry = true
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	UI.Open("Targeting", "Targeting Buttons")
	local page = UI.CurrentPage()
	equal(page.tab, "Targeting Buttons", "a third tab on Targeting")
	local tabs = {}
	for _, each in ipairs(UI.pages) do
		if each.section == "Targeting" and not each.hidden then
			table.insert(tabs, each.tab)
		end
	end
	equal(table.concat(tabs, ","), "Game's Targeting,Interact,Targeting Buttons,Ground Spells,Healer {dpad}", "after Game's Targeting and Interact")

	local function Shown()
		local lines = {}
		for _, line in ipairs(page.list.lines) do
			if line:IsShown() then
				lines[line.keys.raw or line.keys:GetText()] = lines[line.keys.raw or line.keys:GetText()] or {}
				table.insert(lines[line.keys.raw or line.keys:GetText()], line.name:GetText() .. (line.tag:IsShown() and (" [" .. line.tag:GetText() .. "]") or ""))
			end
		end
		return lines
	end
	local function Groups()
		local titles = {}
		for _, heading in ipairs(page.list.headings) do
			if heading:IsShown() then
				table.insert(titles, heading.raw or heading:GetText())
			end
		end
		return table.concat(titles, " | ")
	end

	-- 1. From the binds: Padline's start.
	local groups = UI.TargetingGroups()
	local by = {}
	for _, group in ipairs(groups) do
		by[group.title] = group
	end
	equal(by["Tapped"].lines[1].name, "Target Nearest Friend", "L1 tapped: Target Nearest Friend")
	equal(by["Tapped"].lines[2].name, "Target Nearest Enemy", "R1 tapped: Target Nearest Enemy")
	equal(by["{lb} held"].lines[1].keys, "{bottom}", "L1 held: Cross first")
	equal(by["{lb} held"].lines[1].name, "Target Self", "Target Self")
	local party = {}
	for _, line in ipairs(by["{lb} held"].lines) do
		if line.name:find("Party Member") then
			table.insert(party, line.keys)
		end
	end
	-- 3. The D-pad by its directions' pictures, never in words (rule 8).
	equal(table.concat(party, " "), "{up} {dright} {down} {dleft}", "the four party members on the D-pad's directions")
	for _, group in ipairs(groups) do
		for _, line in ipairs(group.lines) do
			check(not (line.keys:find("up") and not line.keys:find("{up}") and not line.keys:find("{rstick}")), "no direction in words: " .. line.keys)
			if group.title ~= "{lb} + {rb} held: the camera" then
				equal(line.tag, nil, "nothing marked at the start: " .. line.name)
			end
		end
	end
	equal(by["{lb} + {rb} held: the camera"].lines[1].tag, "Game's", "the camera is the game's own")
	equal(by["{lb} + {rb} held: the camera"].lines[3].name, "Center Camera", "L3: Center Camera")

	-- 2. Yours: the author's two changes (R1 + Cross Sit/Move Down, R1 + D-pad up Toggle World Map).
	ns.SetBind("RB", "bottom", "combat", { kind = "command", name = "SITORSTAND" })
	ns.SetBind("RB", "up", "combat", { kind = "command", name = "TOGGLEWORLDMAP" })
	page:Show()
	local shown = Shown()
	check(Groups():find("{rb} held", 1, true), "R1's set is a group: " .. Groups())
	local marked = 0
	for _, names in pairs(shown) do
		for _, name in ipairs(names) do
			if name:find("[Yours]", 1, true) then
				marked = marked + 1
			end
		end
	end
	equal(marked, 2, "the two changed buttons say Yours")
	contains(table.concat(shown["{up}"] or {}, ","), "[Yours]", "R1 + up: Yours")

	-- 1. A button with nothing on it isn't listed.
	ns.UnbindAction({ kind = "command", name = "TARGETPET" })
	page:Show()
	local pet = false
	for _, names in pairs(Shown()) do
		for _, name in ipairs(names) do
			pet = pet or name:find("Target Pet", 1, true) ~= nil
		end
	end
	check(not pet, "Target Pet unbound: not listed")

	-- Triangle: Quick Bind.
	local hints = {}
	for _, hint in ipairs(UI.OrderHints(page.hints)) do
		table.insert(hints, hint[2])
	end
	equal(table.concat(hints, ", "), "Close, Section, Tab, Quick Bind, Back", "the prompt line")
	MOCK.Pad("PAD4")
	check(UI.QuickBind.IsOpen(), "Triangle opens Quick Bind")
	UI.QuickBind.Leave()

	-- 5. Layout, every button of every set bound, at every size.
	for _, set in ipairs({ "LB", "RB", "LBRB" }) do
		for _, spot in ipairs({ "bottom", "left", "right", "top", "up", "dright", "down", "dleft" }) do
			ns.SetBind(set, spot, "combat", { kind = "command", name = "TARGETPARTYMEMBER4" })
		end
	end
	UI.Open("Targeting", "Targeting Buttons")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Targeting Buttons at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	UI.FitToScreen()

	-- 4. Padline's Targeting off.
	ns.SetOwnTargeting(false)
	UI.ShowPage(page)
	check(page.list.empty:IsShown(), "off: the page says so")
	equal(Groups(), "", "and lists nothing")
	ns.SetOwnTargeting(true)

	-- Help's row opens it.
	UI.Open("Help", "Help")
	local help = UI.CurrentPage()
	local found
	for index, row in ipairs(help.rows or {}) do
		if row.label == "Targeting Buttons" then
			found = row
		end
	end
	check(found, "Help has a Targeting Buttons row")
	if found then
		found.open()
		equal(UI.CurrentPage(), page, "and it opens this tab")
	end
	UI.window:Hide()
end
