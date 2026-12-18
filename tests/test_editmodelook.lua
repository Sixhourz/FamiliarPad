-- Edit Mode in FamiliarPad's look (board EditModeLook, the author 12 Dec; board EditModePanel, 16 Dec):
-- Square with a piece in hand opens its Settings, whose All Settings row goes to its page (the unsaved
-- box asks first), Back there comes back to Edit Mode on the same
-- piece; the slim head with one tab of prompts, at the top or the bottom; L1 hides and shows them,
-- remembered.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
end

local function Words(texts)
	local words = {}
	for _, text in ipairs(texts or {}) do
		if text:IsShown() then
			words[#words + 1] = text:GetText() or ""
		end
	end
	return table.concat(words, " | ")
end

function Run(ns)
	local UI = ns.UI
	local EM = UI.EditMode
	ns.db.bags.where = "left"
	ns.db.progress.show = "game"

	-- Not held: Square is the panel (Pieces and Layout); Settings waits for a piece in hand.
	check(EM.Enter(), "Edit Mode opens")
	EM.Focus("bar")
	MOCK.Flush()
	local overlay, state = EM.Overlay(), EM.State()
	local hints = Words(overlay.hints)
	contains(hints, "Pieces and Layout", "Square Pieces and Layout on the tab")
	check(not hints:find("Settings", 1, true), "no Settings until a piece is in hand")
	contains(hints, "Hide Prompts", "and L1 Hide Prompts")
	contains(overlay.head.title:GetText(), "Edit Mode · FamiliarPad Bar", "the head's title: Edit Mode and the piece")
	equal(overlay.head.whose:GetText(), "FamiliarPad's", "whose piece at the left")
	contains(overlay.head.line:GetText(), "Snap: On · Changes: 0", "Snap and the changes at the right")
	equal(overlay.head:GetHeight(), UI.FRAME.top + 8, "the head is only the band tall")

	-- Held: Square is its Settings; a game piece with no page of FamiliarPad's has no All Settings row.
	EM.Focus("player")
	MOCK.Pad("PAD1")
	check(state.held ~= nil, "set up: the Player Frame in hand")
	contains(Words(overlay.hints), "Settings", "Square Settings while a piece is held")
	MOCK.Pad("PAD3")
	check(state.options ~= nil, "Square: its Settings")
	for _, row in ipairs(state.options.rows) do
		check(row.label ~= "All Settings", "no All Settings on the game's Player Frame")
	end
	MOCK.Pad("PAD2")
	MOCK.Pad("PAD2") -- (put back)
	check(not state.held and state.changes == 0, "put back, nothing changed")

	-- The bar: Settings, then All Settings (the last row) goes to its page, and Back comes back.
	local function AllSettings(id)
		EM.Focus(id)
		MOCK.Pad("PAD1")
		MOCK.Pad("PAD3")
		local options = EM.State().options
		local last = options and options.rows[#options.rows]
		check(last and last.label == "All Settings", "set up: All Settings on " .. id .. "'s Settings")
		MOCK.Pad("PADDUP")
		MOCK.Pad("PAD1")
	end
	AllSettings("bar")
	check(not EM.IsOpen(), "All Settings: Edit Mode closes")
	check(UI.window:IsShown(), "and the window opens")
	local page = UI.CurrentPage()
	equal(page.section .. " › " .. page.tab, "Interface › Bar", "on the bar's page")
	contains(Words(UI.window.hintTexts), "Back to Edit Mode", "Back says it goes back to Edit Mode")
	MOCK.Pad("PAD2")
	check(not UI.window:IsShown(), "Back: the window closes")
	check(EM.IsOpen(), "and Edit Mode opens again")
	state = EM.State()
	equal(state.at and state.at.id, "bar", "with the bar picked")
	equal(state.changes, 0, "and nothing changed by going")
	EM.Leave()
	check(not EM.IsOpen() and not UI.window:IsShown(), "leaving it then goes nowhere (it was opened from a command)")

	-- Progress Bars: the bar's page, on the first Progress Bars row.
	local progress = ns.Piece("progress")
	if progress and progress.InUse and not progress.InUse() then
		ns.db.progress.show = nil
	end
	EM.Enter()
	EM.Focus("progress")
	state = EM.State()
	if state.at and state.at.id == "progress" then
		AllSettings("progress")
		page = UI.CurrentPage()
		local row = page.rows[page.selected or 1]
		check(row and row.progress, "Progress Bars: its first row picked on Interface › Bar")
		MOCK.Pad("PAD2")
		equal(EM.State() and EM.State().at.id, "progress", "Back: Progress Bars picked again")
		EM.Leave(true)
	else
		check(false, "set up: the Progress Bars piece in Edit Mode")
		EM.Leave(true)
	end
	ns.db.progress.show = "game"

	-- With changes made: the unsaved box asks first; Exit goes on to the page, changes dropped.
	EM.Enter()
	EM.Focus("bags")
	state = EM.State()
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDLEFT")
	MOCK.Pad("PAD1")
	check(state.changes > 0, "set up: a change")
	AllSettings("bags")
	check(EM.IsOpen() and overlay.unsaved:IsShown(), "All Settings with changes: the unsaved box asks first")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1") -- (Exit)
	check(not EM.IsOpen(), "Exit: Edit Mode closes")
	page = UI.CurrentPage()
	check(UI.window:IsShown() and page.tab == "Bags", "and the bags' page opens")
	-- Another tab: Back is that page's own again.
	MOCK.Pad("PADRTRIGGER")
	check(UI.CurrentPage() ~= page, "set up: another tab")
	check(not Words(UI.window.hintTexts):find("Edit Mode", 1, true), "Back no longer says Edit Mode there")
	MOCK.Pad("PAD2")
	check(not UI.window:IsShown() and not EM.IsOpen(), "and Back just closes the window")

	-- Opened from the window (Interface › Edit Mode): Back to Edit Mode, then leaving goes back there.
	UI.Open("Interface", "Edit Mode")
	EM.Enter()
	check(EM.reopen, "set up: Edit Mode opened from the window")
	AllSettings("bar")
	MOCK.Pad("PAD2")
	check(EM.IsOpen(), "Back to Edit Mode")
	EM.Leave()
	check(UI.window:IsShown() and UI.CurrentPage().tab == "Edit Mode", "leaving goes back to where it was opened")
	UI.window:Hide()

	-- L1 hides the head and its tab, remembered; a small tab in the corner says how to bring them back.
	EM.Enter()
	overlay, state = EM.Overlay(), EM.State()
	MOCK.Pad("PADLSHOULDER")
	MOCK.Flush()
	equal(ns.db.layout.prompts, false, "L1: hidden, remembered")
	check(not overlay.head:IsShown() and not overlay.tab:IsShown(), "the head and its tab hide")
	check(overlay.corner:IsShown(), "the corner tab shows")
	contains(Words(overlay.corner.texts), "Show Prompts", "saying L1 Show Prompts")
	EM.Leave(true)
	EM.Enter()
	overlay = EM.Overlay()
	check(not overlay.head:IsShown() and overlay.corner:IsShown(), "still hidden the next time")
	-- The unsaved box shows them: its prompts are how to answer.
	state = EM.State()
	MOCK.Pad("PAD1")
	MOCK.Pad("PADDLEFT")
	check(state.held, "set up: a piece in hand")
	MOCK.Pad("PADLSHOULDER")
	check(overlay.head:IsShown() and ns.db.layout.prompts ~= false, "L1 while holding shows them again")
	MOCK.Pad("PADLSHOULDER")
	check(not overlay.head:IsShown(), "and hides them")
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD2")
	check(overlay.unsaved:IsShown() and overlay.head:IsShown() and overlay.tab:IsShown(), "the unsaved box: the prompts show")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	check(not EM.IsOpen(), "Exit")
	ns.db.layout.prompts = true

	-- The head and tab: slim at every size, whole on the screen, one row of prompts on wide screens.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = size
		EM.Enter()
		EM.Focus("bar")
		MOCK.Flush()
		MOCK.ResolveLayout()
		overlay = EM.Overlay()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(overlay))) do
			check(false, ("edit mode at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		for _, problem in ipairs(UI.CheckOnScreen({ overlay.head, overlay.tab })) do
			check(false, ("edit mode's head at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		local tall = overlay.head:GetHeight() + overlay.tab:GetHeight()
		check(tall <= 2 * UI.HintRow.ICON + UI.HintRow.ROW_GAP + 2 * UI.HintRow.PAD + UI.FRAME.top + 8,
			("slim at %dx%d: %d tall"):format(size[1], size[2], tall))
		if size[1] >= 1900 or (size[1] == 1280 and size[2] == 800) then
			check(overlay.tab:GetHeight() <= UI.HintRow.ICON + 2 * UI.HintRow.PAD + 1,
				("one row of prompts at %dx%d (%d tall)"):format(size[1], size[2], overlay.tab:GetHeight()))
		end
		EM.Leave(true)
	end
	MOCK.uiParentSize = { 1920, 1080 }
end
