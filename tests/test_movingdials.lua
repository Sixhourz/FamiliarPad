-- Moving Style's dials (UI/MovingDials.lua, board MovingStyle, the author OK'd 12 Dec 4:56 PM CT): in Live
-- Preview of Camera and feel › Camera, the moving rows show two dials in the middle of the free screen,
-- drawn from the face angles as they are now; the left stick's chevron and the line under them follow the
-- stick; any other row, Back or leaving hides them; they fit every screen, clear of the docked window.

local ART = { "gamepad-targetingradial-section-focused", "gamepad-targetingradial-radial-circle",
	"gamepad-targetingradial-active", "gamepad-targetingradial-incombat", "gamepad-targetingradial-softindicator",
	"UI-HUD-Minimap-Arrow-Player" }

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
	-- (The game has these: atlas tables 1.60.1.71346. The stand-in learns them here.)
	for _, name in ipairs(ART) do
		MOCK.atlasInfo[name] = { file = 1, width = 64, height = 64, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 }
	end
end

local function LeftStick(x, y)
	MOCK.padState = { stickCount = 2, sticks = { { x = x, y = y, len = math.sqrt(x * x + y * y) }, { x = 0, y = 0, len = 0 } },
		buttons = MOCK.padState and MOCK.padState.buttons or {} }
end

function Run(ns)
	local UI = ns.UI
	local Dials = UI.MovingDials
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	MOCK.uiParentSize = { 1920, 1080 }

	local function Open()
		UI.Open("Camera and feel", "Camera")
		MOCK.Pad("PADRSTICK")
		return UI.CurrentPage()
	end
	local function Pick(page, label)
		for index, row in ipairs(page.rows) do
			if row.label == label then
				UI.Select(page, index)
				return row
			end
		end
	end

	local page = Open()
	Pick(page, "Horizontal Speed")
	check(not (Dials.Frame() and Dials.Frame():IsShown()), "a camera row: no dials")
	local style = Pick(page, "Moving Style")
	local dials = Dials.Frame()
	check(dials and dials:IsShown(), "Moving Style picked: the dials show")
	contains(UI.Live.WatchFrame().text:GetText(), "Moving Style dials", "the Watch mark names them")
	contains(page.liveNote:GetText(), "dials", "the gold line says where to look")

	-- Tank: Out of Combat 0 (no sidestep fan), In Combat 180 (all round).
	style.set("Tank")
	Dials.Update()
	equal(GetCVar("GamePadFaceMovementMaxAngleCombat"), "180", "Tank sets In Combat to 180")
	local function Fan(dial)
		local shown = 0
		for _, wedge in ipairs(dial.wedges) do
			if wedge:IsShown() then shown = shown + 1 end
		end
		return shown
	end
	equal(Fan(dials.travel), 0, "Tank, Out of Combat 0°: no sidestep fan, it always turns")
	equal(Fan(dials.combat), 9, "Tank, In Combat 180°: the fan all round")
	contains(dials.combat.caption:GetText(), "In Combat: 180°", "the dial's caption")
	contains(dials.title:GetText(), "Tank", "the title names the style")
	equal(dials.combat.ring.atlas, "gamepad-targetingradial-incombat", "In Combat: the game's red ring")
	equal(dials.travel.ring.atlas, "gamepad-targetingradial-active", "Out of Combat: its white ring")

	-- The stick: at rest, then pulled back.
	LeftStick(0, 0)
	Dials.Update()
	check(not dials.combat.chevron:IsShown(), "stick at rest: no chevron")
	contains(dials.verdict:GetText(), "to see what it does", "and the line asks for a push")
	LeftStick(0, -1)
	Dials.Update()
	check(dials.combat.chevron:IsShown() and dials.travel.chevron:IsShown(), "pulled back: a chevron on each ring")
	contains(dials.verdict:GetText(), "Out of Combat: turns to face the way you push", "Tank out of combat turns")
	contains(dials.verdict:GetText(), "In Combat: backs up, facing the camera", "and backs up in combat")
	LeftStick(1, 0)
	Dials.Update()
	contains(dials.verdict:GetText(), "In Combat: sidesteps", "pushed right: sidesteps in combat")

	-- The game's own: In Combat 105; a light pull back backpedals (Backpedal Stick Threshold 0.6).
	style.set("game")
	SetCVar("GamePadBackPedalThreshold", "0.6")
	Dials.Update()
	equal(Fan(dials.combat), 5, "The Game's, In Combat 105°: a fan of five over 210°")
	LeftStick(0, -0.4)
	Dials.Update()
	contains(dials.verdict:GetText():lower(), "backs up", "a light pull back, under the threshold: backs up")
	LeftStick(0, -1)
	Dials.Update()
	contains(dials.verdict:GetText():lower(), "turns to face", "a full pull back: turns")
	-- Follow: both 0, the same everywhere: one sentence.
	style.set("Follow")
	LeftStick(1, 0)
	Dials.Update()
	equal(dials.verdict:GetText():find("Out of Combat", 1, true), nil, "Follow: both alike, one sentence")
	contains(dials.verdict:GetText(), "Turns to face", "Follow always turns")

	-- A press on Moving Style redraws the angle rows at once, and an angle changed by hand makes the
	-- style Your Own (the author, 12 Dec 5:11 PM: the rows kept their old values).
	local travelRow, combatRow
	for _, row in ipairs(page.rows) do
		if row.label == "Movement Face Angle" then travelRow = row end
		if row.label == "Movement Face Angle Combat" then combatRow = row end
	end
	Pick(page, "Moving Style")
	style.set("game")
	UI.RefreshRow(style)
	UI.ChangeRow(style, 1) -- (The Game's -> Tank)
	equal(style.frame.value:GetText(), "Tank", "Right on Moving Style: Tank")
	equal(combatRow.frame.value:GetText(), "180°", "Movement Face Angle Combat shows 180° at once")
	equal(travelRow.frame.value:GetText(), "0°", "Movement Face Angle shows 0°")
	UI.ChangeRow(style, 1) -- (Tank -> Balanced)
	equal(travelRow.frame.value:GetText(), "115°", "Balanced: Movement Face Angle 115° at once")
	equal(combatRow.frame.value:GetText(), "115°", "and Combat 115°")
	UI.ChangeRow(combatRow, 1)
	equal(style.frame.value:GetText(), "Your Own", "an angle changed by hand: Moving Style says Your Own at once")
	style.set("Follow")

	-- The same in the window's own layout, not in Live Preview (the author, 12 Dec 5:19 PM: the two must
	-- agree), and each layout shows what the other changed once it is back.
	MOCK.Pad("PAD2")
	local normal = UI.CurrentPage()
	check(normal ~= page and not normal.docking, "Back: the window's own layout")
	local function Named(on, label)
		for _, row in ipairs(on.rows) do
			if row.label == label then return row end
		end
	end
	local nStyle, nTravel, nCombat = Named(normal, "Moving Style"), Named(normal, "Movement Face Angle"), Named(normal, "Movement Face Angle Combat")
	equal(nStyle.frame.value:GetText(), "Follow", "what Live Preview set shows in the window's own layout")
	equal(nCombat.frame.value:GetText(), "0°", "and its angles")
	Pick(normal, "Moving Style")
	UI.ChangeRow(nStyle, -1) -- (Follow -> Balanced)
	equal(nStyle.frame.value:GetText(), "Balanced", "not in Live Preview: Left on Moving Style, Balanced")
	equal(nTravel.frame.value:GetText(), "115°", "Movement Face Angle 115° at once there too")
	equal(nCombat.frame.value:GetText(), "115°", "and Combat 115°")
	UI.ChangeRow(nTravel, 1)
	equal(nStyle.frame.value:GetText(), "Your Own", "an angle by hand: Your Own at once there too")
	MOCK.Pad("PADRSTICK")
	page = UI.CurrentPage()
	check(page.docking, "R3: Live Preview again")
	equal(Named(page, "Moving Style").frame.value:GetText(), "Your Own", "Live Preview shows what the window's own layout set")
	equal(Named(page, "Movement Face Angle").frame.value:GetText(), "116°", "and the angle")
	style = Named(page, "Moving Style")
	style.set("Follow")
	UI.RefreshRow(style)

	-- The rows under it show them too; another row, Back and leaving hide them.
	for _, label in ipairs({ "Movement Face Angle", "Movement Face Angle Combat", "Backpedal Stick Threshold" }) do
		Pick(page, label)
		check(dials:IsShown(), label .. ": the dials")
	end
	Pick(page, "Stick Run Threshold")
	check(not dials:IsShown(), "Stick Run Threshold: no dials")
	Pick(page, "Moving Style")
	check(dials:IsShown(), "back on Moving Style")
	MOCK.Pad("PAD2")
	check(not dials:IsShown(), "Back: gone")
	UI.window:Hide()

	-- Every screen: on it, clear of the docked window, the stick pushed so every part shows.
	LeftStick(0.7, 0.7)
	style.set("Tank")
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		page = Open()
		UI.FitToScreen()
		Pick(page, "Moving Style")
		Dials.Update()
		MOCK.Flush()
		MOCK.ResolveLayout()
		local where = ("%dx%d"):format(size[1], size[2])
		check(dials:IsShown(), where .. ": the dials")
		for _, problem in ipairs(UI.CheckOnScreen({ dials })) do
			check(false, where .. ": " .. problem.text)
		end
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(dials))) do
			-- (The Watch mark's name hangs under what it rings, on purpose.)
			check(problem.text:find("live.watch", 1, true) ~= nil, where .. ": " .. problem.text)
		end
		local dock = UI.DockBox()
		local scale = dials:GetScale()
		local left = dials:GetLeft() * scale
		check(dock and left >= dock.right, ("%s: the dials (from %d) keep right of the docked window (to %d)"):format(where, left, dock and dock.right or -1))
		MOCK.Pad("PAD2")
		UI.window:Hide()
	end
	style.set("game")
	SetCVar("GamePadBackPedalThreshold", "0.6")
end
