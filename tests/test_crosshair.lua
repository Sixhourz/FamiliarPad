-- Crosshair looks (held list item 18, board CrosshairLooks approved by the author 11 Dec 10:41 PM).
-- Game's Dot (the default) leaves the game's dot alone and draws nothing. Any other look is
-- FamiliarPad's picture in a frame of its own inside the game's crosshair icons, in the colour, size
-- and edge picked, while the game's dot is faded by alpha (never hidden). The hold timer's copy
-- fades it as the game's swing timer fades the dot. With the game's Gamepad mode off, the game's
-- dot is the game's again. The page: Colour, Size and Dark Edge greyed on Game's Dot; the list shows
-- each look's picture; it fits at every size.

local SIZES = MOCK.SCREENS

function BeforeLoad()
	MOCK.geometry = true
	-- (The game's crosshair, gamepadreticle.xml 6429359: 32 x 32, its Icons over it, the 4 x 4 dot.)
	GamepadReticle = CreateFrame("Frame", nil, UIParent)
	GamepadReticle:SetSize(32, 32)
	GamepadReticle:SetPoint("CENTER", UIParent, "CENTER", 0, 90)
	GamepadReticle:SetFrameStrata("LOW")
	GamepadReticle.Icons = CreateFrame("Frame", nil, GamepadReticle)
	GamepadReticle.Icons:SetAllPoints()
	GamepadReticle.Icons.StandardIcon = GamepadReticle.Icons:CreateTexture(nil, "ARTWORK")
	GamepadReticle.Icons.StandardIcon:SetSize(4, 4)
	GamepadReticle.Icons.StandardIcon:SetPoint("CENTER")
end

function Run(ns)
	local UI, Cross = ns.UI, ns.UI.Crosshair
	ns.db.welcomed = true
	local dot = GamepadReticle.Icons.StandardIcon
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)

	-- Game's Dot: nothing of FamiliarPad's.
	equal(Cross.Setting("look"), "game", "Game's Dot at first")
	equal(dot:GetAlpha(), 1, "the game's dot is left as it is")
	local frame = Cross.Frame()
	check(frame == GamepadReticle, "nothing of FamiliarPad's: the live mark stands on the game's crosshair")

	-- Another look: FamiliarPad's picture inside the game's crosshair icons.
	ns.db.crosshair.look = "dotcircle"
	ns.db.crosshair.colour = "yellow"
	Cross.Apply()
	frame = Cross.Frame()
	check(frame ~= GamepadReticle and frame:IsShown(), "Dot in Circle: FamiliarPad's mark shows")
	check(frame:GetParent() == GamepadReticle.Icons, "in the game's crosshair icons (so the game's own code moves, hides and fades it)")
	equal(frame.art:GetTexture(), "Interface\\AddOns\\FamiliarPad\\Media\\Crosshair\\DotInCircle", "its own picture")
	local r, g, b = frame.art:GetVertexColor()
	equal(("%.2f %.2f %.2f"):format(r, g, b), "1.00 0.82 0.00", "in Game Yellow")
	equal(math.floor(frame:GetWidth() + 0.5), 32, "Small: the game's crosshair frame, 32 units")
	check(frame.edge:IsShown(), "Dark Edge on at first")
	equal(frame.edge:GetTexture(), "Interface\\AddOns\\FamiliarPad\\Media\\Crosshair\\DotInCircleEdge", "the look's edge")
	equal(dot:GetAlpha(), 0, "the game's dot fades to nothing")
	check(dot:IsShown(), "and is never hidden")

	ns.db.crosshair.size = 2
	ns.db.crosshair.edge = false
	Cross.Apply()
	equal(math.floor(frame:GetWidth() + 0.5), 64, "Large: twice the size")
	check(not frame.edge:IsShown(), "Dark Edge off: no edge")

	for _, entry in ipairs(Cross.LOOKS) do
		if entry[3] then
			ns.db.crosshair.look = entry[1]
			Cross.Apply()
			equal(frame.art:GetTexture(), "Interface\\AddOns\\FamiliarPad\\Media\\Crosshair\\" .. entry[3], entry[2] .. ": its picture")
		end
	end

	-- The hold timer's copy on the crosshair covers it, as the game's swing timer does the dot.
	Cross.Cover(true)
	equal(frame:GetAlpha(), 0, "a hold ring on the crosshair: the mark fades")
	Cross.Cover(false)
	equal(frame:GetAlpha(), 1, "gone: the mark is back")

	-- Back to Game's Dot.
	ns.db.crosshair.look = "game"
	Cross.Apply()
	check(not frame:IsShown(), "Game's Dot: FamiliarPad's mark goes")
	equal(dot:GetAlpha(), 1, "and the game's dot is back")

	-- The game's Gamepad mode off: the game's dot is the game's.
	ns.db.crosshair.look = "cross"
	Cross.Apply()
	equal(dot:GetAlpha(), 0, "Small Cross: the dot faded")
	MOCK.GamepadMode(false)
	equal(dot:GetAlpha(), 1, "Gamepad mode off: the game's dot is back")
	check(not frame:IsShown(), "and no mark")
	MOCK.GamepadMode(true)
	check(frame:IsShown(), "on again: the mark is back")

	-- The page.
	UI.Open("Interface", "Crosshair")
	local page = UI.CurrentPage()
	equal(page and page.tab, "Crosshair", "Interface › Crosshair opens")
	local rows = {}
	for _, row in ipairs(page.rows) do
		rows[row.label] = row
	end
	check(rows.Crosshair and rows.Color and rows.Size and rows["Dark Edge"], "its four rows")
	check(not UI.RowDimmed(rows.Color), "a look of FamiliarPad's: Colour can be changed")
	ns.db.crosshair.look = "game"
	check(UI.RowDimmed(rows.Color) and UI.RowDimmed(rows.Size) and UI.RowDimmed(rows["Dark Edge"]),
		"Game's Dot: Colour, Size and Dark Edge are greyed")
	-- (A greyed row says why, on its About line: the review of 15 Dec.)
	UI.Select(page, rows.Color.index)
	contains(page.about:GetText(), "Greyed out: Game's Dot leaves the game's own dot as it is", "and Color's About says why")
	-- (the author's screenshot, 12 Dec: Dark Edge's switch drew see-through, and stayed greyed after the
	-- look changed. A change greys and un-greys the rows with it at once; a greyed switch is solid.)
	rows.Crosshair.set("game")
	local edgeRow = rows["Dark Edge"]
	equal(edgeRow.frame:GetAlpha(), 1, "a greyed switch is never see-through")
	equal(edgeRow.frame.label:GetAlpha(), 0.5, "its words are greyed")
	rows.Crosshair.set("circle")
	equal(edgeRow.frame.label:GetAlpha(), 1, "a look picked: Dark Edge is back at once")
	equal(rows.Color.frame:GetAlpha(), 1, "and Colour")
	for _, choice in ipairs(rows.Crosshair.choices) do
		check(choice[3] ~= nil, choice[2] .. ": a picture in the list")
	end
	UI.Select(page, 1)
	UI.OpenChoiceList(rows.Crosshair)
	check(UI.ChoiceListShown(), "the list opens")
	MOCK.Flush()
	UI.CloseChoiceList()

	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("crosshair page at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	GamepadReticle = nil
end
