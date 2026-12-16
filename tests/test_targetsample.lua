-- Edit Mode's Target Frame with no target: the piece is listed while the game's frame is hidden, and
-- while picked FamiliarPad's own sample (the Target Frame and its Target of Target) shows in its place,
-- follows it as it moves and goes when Edit Mode closes. Nothing of the game's is shown.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
end

function Run(ns)
	local UI = ns.UI
	local EM = UI.EditMode
	local Samples = UI.UnitSamples
	TargetFrame.systemNameString = "Target Frame"
	PlayerFrame.systemNameString = "Player Frame"
	EditModeManagerFrame = { registeredSystemFrames = { PlayerFrame, TargetFrame } }
	TargetFrame:Hide() -- (no target)
	MOCK.cvars.showTargetOfTarget = true

	local piece = ns.Piece("game.3.2")
	check(piece ~= nil, "the Target Frame is a piece with no target")
	local listed = false
	for _, each in ipairs(ns.PiecesInUse()) do
		listed = listed or each == piece
	end
	check(listed, "and Edit Mode lists it")
	equal(piece.name, "Target Frame", "by the game's own name")
	equal(piece.sample, "target", "a sampled piece, for Edit Mode's pickers")

	check(EM.Enter(), "Edit Mode opens")
	EM.Focus("game.3.1")
	MOCK.Flush()
	check(Samples.Frame() == nil, "no sample while another piece is picked")
	EM.Focus(piece.id)
	MOCK.Flush()
	local sample = Samples.Frame()
	check(sample ~= nil, "picked: the sample shows")
	check(not TargetFrame:IsShown(), "the game's frame stays hidden")
	check(sample.tot:IsShown(), "with the Target of Target (its setting on)")
	local x, y = ns.MiddleOf(sample)
	near(x, 300, 1, "in the game frame's place (x)")
	near(y, 250, 1, "and y")
	local width = sample:GetWidth() * sample:GetEffectiveScale() / UIParent:GetEffectiveScale()
	near(width, TargetFrame:GetWidth(), 1, "at its size")

	-- Moved: the game's frame and the sample go together, its place worked out from its anchor while hidden.
	MOCK.Pad("PAD1")
	check(EM.State().held == piece, "set up: the Target Frame in hand")
	EM.MoveBy(-100, -60, true)
	local px, py = piece:Get()
	near(px, 200, 1, "the hidden frame's place moves (x)")
	near(py, 190, 1, "and y")
	x, y = ns.MiddleOf(sample)
	near(x, 200, 1, "the sample follows (x)")
	near(y, 190, 1, "and y")

	MOCK.Pad("PAD1") -- (put down)
	check(EM.State().held == nil, "set up: put down")
	-- Its setting off: no Target of Target.
	MOCK.cvars.showTargetOfTarget = false
	EM.Focus("game.3.1")
	EM.Focus(piece.id)
	MOCK.Flush()
	check(Samples.Frame() and not Samples.Frame().tot:IsShown(), "Target of Target off: only the Target Frame")

	-- With a target the game's own frame shows: no sample over it.
	TargetFrame:Show()
	EM.Focus("game.3.1")
	EM.Focus(piece.id)
	MOCK.Flush()
	check(Samples.Frame() == nil, "a target: the game's own frame, no sample")
	TargetFrame:Hide()
	EM.Focus("game.3.1")
	EM.Focus(piece.id)
	check(Samples.Frame() ~= nil, "set up: the sample again")

	MOCK.Pad("PAD2") -- (B: the unsaved box asks; Exit leaves without saving)
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PAD1")
	check(not EM.IsOpen(), "set up: Edit Mode left")
	check(Samples.Frame() == nil, "Edit Mode closed: the sample goes")
	local px2, py2 = piece:Get()
	near(px2, 300, 1, "the hidden Target Frame back in its own place (x)")
	near(py2, 250, 1, "and y")

	EditModeManagerFrame = nil
	TargetFrame:Show()
end
