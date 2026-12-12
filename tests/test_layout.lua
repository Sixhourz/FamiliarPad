-- The layout check (UI/Layout.lua) on made-up frames: a clean frame passes; text on top of
-- text, text cut short, a piece out of its parent and a piece off the screen are each found.

function BeforeLoad()
	MOCK.geometry = true
end

local function Settle()
	MOCK.Flush()
	MOCK.ResolveLayout()
end

local function Flags(problems)
	local flags = {}
	for _, problem in ipairs(problems) do
		flags[problem.flag] = (flags[problem.flag] or 0) + 1
	end
	return flags
end

function Run(ns)
	local UI = ns.UI
	local root = MOCK.guard.Own(CreateFrame("Frame", nil, UIParent))
	root:SetSize(400, 200)
	root:SetPoint("CENTER")
	UI.Name(root, "test.root")
	local a = root:CreateFontString(nil, "OVERLAY")
	a:SetPoint("TOPLEFT", 10, -10)
	a:SetText("Mortal Strike")
	local b = root:CreateFontString(nil, "OVERLAY")
	b:SetPoint("TOPLEFT", 200, -10)
	b:SetText("Overpower")
	Settle()
	local problems = UI.CheckLayout(root)
	equal(#problems, 0, "two labels apart: no problems")

	-- A line drawn straight up has a box with no width; it is no problem (the author's report, 9 Dec:
	-- "ZERO ring/Line 0x88.8" on a ring's wheel), while a picture with no width is.
	local line = root:CreateLine(nil, "OVERLAY")
	line:SetPoint("TOPLEFT", 100, -60)
	line:SetPoint("BOTTOMRIGHT", root, "TOPLEFT", 100, -100)
	Settle()
	equal(Flags(UI.CheckLayout(root)).ZERO, nil, "a line straight up isn't ZERO")
	local flat = root:CreateTexture(nil, "OVERLAY")
	flat:SetPoint("TOPLEFT", 140, -60)
	flat:SetPoint("BOTTOMRIGHT", root, "TOPLEFT", 140, -100)
	Settle()
	equal(Flags(UI.CheckLayout(root)).ZERO, 1, "a picture with no width is")
	flat:Hide()

	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", 30, -10)
	Settle()
	equal(Flags(UI.CheckLayout(root)).OVER, 1, "a label over another is OVER")

	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", 390, -10)
	Settle()
	check((Flags(UI.CheckLayout(root)).OUT or 0) >= 1, "a label past the frame's edge is OUT")

	local bar = MOCK.guard.Own(CreateFrame("Frame", nil, UIParent))
	UI.Name(bar, "bar")
	bar:SetSize(300, 80)
	bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, -40)
	Settle()
	equal(Flags(UI.CheckOnScreen({ bar })).OFFSCREEN, 1, "a piece below the screen's edge is OFFSCREEN")
	bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 20)
	Settle()
	equal(#UI.CheckOnScreen({ bar }), 0, "moved back up: on the screen")

	-- A page's column reaches its aside: only the scroll bar's lane and one gap between them
	-- (the author's screenshot of Edit Mode, 11 Dec: a wide empty band).
	local page = MOCK.guard.Own(CreateFrame("Frame", nil, UIParent))
	page:SetSize(UI.WINDOW.width - 2 * UI.FRAME.side, 300)
	page:SetPoint("CENTER")
	UI.Name(page, "test.page")
	local aside = UI.Name(MOCK.guard.Own(CreateFrame("Frame", nil, page)), "aside")
	aside:SetPoint("TOPRIGHT")
	aside:SetPoint("BOTTOMRIGHT")
	aside:SetWidth(360)
	local column = UI.Name(MOCK.guard.Own(CreateFrame("Frame", nil, page)), "page.body")
	column:SetPoint("TOPLEFT", 28, -10)
	column:SetSize(600, 200)
	Settle()
	equal(Flags(UI.CheckLayout(page)).BAND, 1, "a column 600 wide, far short of the aside: BAND")
	column:SetWidth(UI.ColumnWidth(360))
	Settle()
	equal(Flags(UI.CheckLayout(page)).BAND, nil, "reaching the aside, less the lane and a gap: no BAND")
	equal(UI.ColumnWidth(360), UI.WINDOW.width - 2 * UI.FRAME.side - UI.COLUMN.left - 360 - UI.SCROLL_LANE - UI.SIZES.gap,
		"UI.ColumnWidth: the page less its margin, the aside, the lane and a gap")
	equal(UI.ColumnWidth(UI.WINDOW.width), UI.COLUMN.width, "never under UI.COLUMN.width")
	page:Hide()

	-- A picture beside its words shares their centre line, within 2; a row's picture fits its row.
	local row = UI.Name(MOCK.guard.Own(CreateFrame("Frame", nil, UIParent)), "test.row")
	row:SetSize(300, 36)
	row:SetPoint("CENTER")
	local icon = row:CreateTexture(nil, "ARTWORK")
	icon:SetSize(24, 24)
	icon:SetPoint("LEFT", 8, 0)
	local words = row:CreateFontString(nil, "OVERLAY")
	words:SetPoint("LEFT", 40, 0)
	words:SetText("Judgement")
	Settle()
	equal(Flags(UI.CheckLayout(row)).ALIGN, nil, "a picture and its words on one centre line: no ALIGN")
	icon:SetPoint("LEFT", 8, 6)
	Settle()
	equal(Flags(UI.CheckLayout(row)).ALIGN, 1, "the picture 6 higher than its words: ALIGN")
	icon:SetPoint("LEFT", 8, 0)
	icon:SetSize(40, 40)
	Settle()
	equal(Flags(UI.CheckLayout(row)).TALL, 1, "a picture 40 tall in a 36 row: TALL")
	row:Hide()
end
