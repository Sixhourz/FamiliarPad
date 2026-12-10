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
	local root = CreateFrame("Frame", nil, UIParent)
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

	local bar = CreateFrame("Frame", nil, UIParent)
	UI.Name(bar, "bar")
	bar:SetSize(300, 80)
	bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, -40)
	Settle()
	equal(Flags(UI.CheckOnScreen({ bar })).OFFSCREEN, 1, "a piece below the screen's edge is OFFSCREEN")
	bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 20)
	Settle()
	equal(#UI.CheckOnScreen({ bar }), 0, "moved back up: on the screen")
end
