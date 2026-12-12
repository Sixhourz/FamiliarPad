-- The camera on L1 + R1 held (Core/Zoom.lua): the promises at its top, and the new special
-- actions in Keybindings › Binds (Open FamiliarPad, Zoom In, Zoom Out, Center Camera, Flip Camera).

function BeforeLoad()
	MOCK.geometry = true
end

local function Step(seconds)
	MOCK.Advance(seconds or 0.05)
end

function Run(ns)
	local UI = ns.UI
	SetCVar("GamePadCameraYawSpeed", "1.5")
	SetCVar("GamePadCameraPitchSpeed", "1.2")
	SetCVar("cameraZoomSpeed", "20")
	MOCK.Stick(0, 0)

	-- 1, 2. L1 + R1 held, the right stick up: in; down: out; the camera rests meanwhile.
	MOCK.Shoulders(true, false)
	MOCK.Press("PADLSHOULDER")
	MOCK.Shoulders(true, true)
	MOCK.Press("PADRSHOULDER")
	check((ns.ZoomState()), "both held: the camera hold runs")
	local turned = (MOCK.stickGame.Camera + MOCK.stickGame.Right)
	MOCK.StickFrame(nil, { 0, 0.9 })
	equal((MOCK.stickGame.Camera + MOCK.stickGame.Right), turned, "the camera doesn't turn with the stick")
	MOCK.Stick(0, 1)
	Step()
	Step()
	check(MOCK.camera.zoom > 0, "stick up: the camera comes in (" .. MOCK.camera.zoom .. ")")
	local before = MOCK.camera.zoom
	MOCK.Stick(0, -1)
	Step()
	Step()
	check(MOCK.camera.zoom < before, "stick down: it goes out")
	equal(ns.AimState(), nil, "no targeting by direction while both are held")

	-- 3. L1 + R1 + R3 turns the camera round, L3 centres it; turned back when the shoulders are let go.
	equal(ns.CombatAction("LBRB", "r3"), nil, "L3 and R3 aren't taken from the game")
	equal(GetBindingAction("PADRSTICK", true), "", "R3 alone is still the game's")
	MOCK.SticksDown(false, true)
	Step()
	equal(MOCK.camera.flips, 1, "R3 with both held: it turns round")
	Step()
	equal(MOCK.camera.flips, 1, "once a press")
	MOCK.SticksDown(true, false)
	Step()
	equal(MOCK.camera.centred, 1, "L3 with both held: it centres")
	MOCK.SticksDown(false, false)
	Step()
	SlashCmdList.FAMILIARPAD("centercamera")
	equal(MOCK.camera.centred, 2, "Center Camera from a button centres it too")
	MOCK.Stick(0, 0)
	MOCK.Shoulders(true, false)
	MOCK.Press("PADRSHOULDER", true)
	Step()
	check(not ns.ZoomState(), "R1 let go: the hold ends")
	equal(MOCK.camera.flips, 2, "and the camera turns back")
	equal(GetCVar("GamePadCameraYawSpeed"), "1.5", "the camera turns again")
	MOCK.Shoulders(false, false)
	MOCK.Press("PADLSHOULDER", true)
	Step()

	-- Zoom In and Zoom Out: a step a press.
	MOCK.camera.zoom = 0
	SlashCmdList.FAMILIARPAD("zoomin")
	check(MOCK.camera.zoom > 0, "Zoom In: a step in")
	SlashCmdList.FAMILIARPAD("zoomout")
	equal(MOCK.camera.zoom, 0, "Zoom Out: a step out")

	-- 4. FamiliarPad's Targeting off: nothing runs.
	ns.SetOwnTargeting(false)
	MOCK.Shoulders(true, true)
	MOCK.Press("PADLSHOULDER")
	MOCK.Press("PADRSHOULDER")
	Step()
	check(not ns.ZoomState(), "FamiliarPad's Targeting off: the game's own holds")
	MOCK.Shoulders(false, false)
	ns.SetOwnTargeting(true)

	-- Binds: the new rows, with their built-in ways in.
	UI.Open("Keybindings", "Binds")
	local page = UI.CurrentPage()
	page.open["tab:Special actions"] = true
	page.open["group:Camera"], page.open["group:Everyday"] = true, true
	page.side = 2 -- (Special actions is in the right column)
	page:Refresh()
	local rows = {}
	for _, entry in ipairs(page.list) do
		if entry.text then
			rows[entry.text] = entry
		end
	end
	check(rows["Open FamiliarPad"], "Open FamiliarPad is a row")
	check(rows["Zoom In"] and rows["Zoom Out"], "Zoom In and Zoom Out are rows")
	check(rows["Center Camera"] and rows["Flip Camera"], "Center Camera and Flip Camera are rows")
	local heading = false
	for _, entry in ipairs(page.list) do
		heading = heading or entry.fold == "group:Camera"
	end
	check(heading, "under a Camera group")
	equal(rows["Open FamiliarPad"].builtin(), "{l3} + {r3} held", "Open FamiliarPad shows the hold of L3 + R3")
	ns.db.holdToOpen = false
	equal(rows["Open FamiliarPad"].builtin(), nil, "not once Help turns the hold off")
	ns.db.holdToOpen = true
	check(rows["Zoom In"].builtin():find("{rstick} up", 1, true), "Zoom In shows L1 + R1 and the stick up")
	equal(rows["Flip Camera"].builtin(), "{lb} + {rb} + {r3}", "Flip Camera shows L1 + R1 + R3")
	equal(rows["Center Camera"].builtin(), "{lb} + {rb} + {l3}", "Center Camera shows L1 + R1 + L3")
	equal(ns.SpecialMacro("OPENPADLINE"), "/fpad", "Open FamiliarPad's press opens the window")
	for index, entry in ipairs(page.list) do
		if entry.text == "Open FamiliarPad" then
			page.at = index
		end
	end
	page:Refresh()
	check(page.where:GetText():find("l3.-r3.- held"), "About names the hold: " .. page.where:GetText())
	UI.window:Hide()
end
