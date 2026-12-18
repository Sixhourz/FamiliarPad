-- The key owner switched off (Core/KeyOwner.lua, restructure step B4, promise 18): every scene leaves the
-- stand-in's whole binding table, frame by frame and in order, exactly as before the owner existed. The
-- table below was taken at 2e1ab0c, the commit before it. (A change that means to change a binding
-- updates it, and says so.)
TestKeyOwnerOn, TestShotFull = false, true

-- @@SCENES@@ (the same in test_keyowner_off.lua and test_keyowner_on.lua)
local MS, OP, SEAL, HEAL = 12294, 7384, 20154, 635

-- (Written for the Interact Prompt Off, as it was out of the box before 18 Dec: tests/test_prompt.lua
-- has it On.)
function AfterFiles(ns)
	ns.defaults.prompt.on = false
end

function BeforeLoad()
	MOCK.cvarValues.GamePadEmulateShift = "none"
	FamiliarPadDB = { version = 2, dev = { keyOwner = TestKeyOwnerOn } }
	-- The game's controls stack, as in tests/test_gamestack.lua (the engine's, held to the game's code).
	MOCK.UseKeyStack({ PAD1 = "", PAD2 = "", PAD3 = "", PAD4 = "",
		PADDUP = "", PADDDOWN = "", PADDLEFT = "", PADDRIGHT = "" })
	-- The spellbook and the pointer, as in tests/test_gamebind.lua.
	MOCK.spells[635] = { "Holy Light", 135920 }
	MOCK.spellbook = { { "Holy", 135002, { 635 } } }
	PlayerSpellsUtil = { FrameTabs = { SpellBook = 1, ClassTalents = 2 } }
	PlayerSpellsFrame = CreateFrame("Frame", "PlayerSpellsFrame", UIParent)
	PlayerSpellsFrame.tab = 1
	function PlayerSpellsFrame:IsFrameTabActive(tab) return self.tab == tab end
	function PlayerSpellsFrame:SetTab(tab) self.tab = tab end
	PlayerSpellsFrame:Hide()
	SmartNavigation = { GetCurrentButton = function() return MOCK.navButton end }
	GamepadActionBarEditFrame = CreateFrame("Frame", "GamepadActionBarEditFrame", UIParent)
	GamepadActionBarEditFrame:Hide()
end

-- Each key's whole list of override bindings, owners by first sight (full), or what it does now (now).
local function Table(full)
	local names, count = {}, 0
	local function Owner(frame)
		if not names[frame] then
			local name = frame.GetName and frame:GetName()
			if not name then
				count = count + 1
				name = "frame" .. count
			end
			names[frame] = name
		end
		return names[frame]
	end
	local keys = {}
	for key, list in pairs(MOCK.bindings) do
		if #list > 0 then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	local lines = {}
	for _, key in ipairs(keys) do
		if full then
			local parts = {}
			for _, entry in ipairs(MOCK.bindings[key]) do
				table.insert(parts, ("%s %s %s %s %s"):format(Owner(entry.owner), tostring(entry.priority), entry.kind,
					tostring(entry.target), tostring(entry.mouse)))
			end
			table.insert(lines, key .. ": " .. table.concat(parts, " | "))
		else
			local now = MOCK.BindingOf(key)
			table.insert(lines, ("%s: %s %s %s"):format(key, now.kind, tostring(now.target), tostring(now.mouse)))
		end
	end
	return table.concat(lines, "\n")
end

local function Scenes(ns)
	local shots = {}
	local function Shot(name)
		table.insert(shots, "## " .. name .. "\n" .. Table(TestShotFull))
	end
	ns.SetOwnTargeting(false)
	Shot("login")
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = MS })
	ns.SetBind("", "bottom", "idle", { kind = "command", name = "TARGETNEARESTENEMY" })
	ns.SetBind("LT", "left", "combat", { kind = "spell", id = OP })
	ns.SetBind("", "right", "combat", { kind = "spell", id = SEAL })
	ns.SetBind("", "right", "hold", { kind = "spell", id = HEAL })
	MOCK.Advance(0.5)
	Shot("binds set")
	ns.SetDoubleTap("LT", true)
	MOCK.Advance(0.5)
	Shot("Double Tap on")
	local manager = GamepadSharedUtility.InputBindingManager
	local editMode = MOCK.KeySet("GameSetEdit", { "PAD1", "PADDUP" })
	manager:AddBindingSet(editMode)
	MOCK.Advance(0.5)
	Shot("a game set up")
	local map = MOCK.KeySet("GameSetMap", { "PAD1" })
	manager:AddBindingSet(map)
	manager:RemoveSet(editMode)
	MOCK.Advance(0.5)
	Shot("two in a row, the first gone")
	MOCK.EnterCombat()
	manager:RemoveSet(map)
	MOCK.Advance(0.5)
	Shot("the last gone in a fight")
	MOCK.LeaveCombat()
	MOCK.Advance(0.5)
	Shot("the fight over")
	local left = MOCK.KeySet("GameSetLeft", { "PAD2" })
	manager:AddBindingSet(left)
	MOCK.Advance(3)
	Shot("a set left behind")
	manager:RemoveSet(left)
	MOCK.Advance(0.5)
	-- (The test's stand-in for one of FamiliarPad's windows: its own, for the write guard.)
	local frame = MOCK.guard.Own(CreateFrame("Frame", nil, UIParent))
	frame:Hide()
	local button = MOCK.guard.Own(CreateFrame("Button", "TestPadKeysButton", frame, "SecureActionButtonTemplate"))
	ns.UI.PadKeys(frame, button, "bottom", function() end)
	frame:Show()
	MOCK.Advance(0.1)
	Shot("a window's own keys up")
	ns.ApplyBinds("test: a re-bind under the window")
	MOCK.Advance(0.1)
	Shot("a re-bind under the window")
	frame:Hide()
	MOCK.Advance(0.1)
	Shot("the window's keys gone")
	MOCK.EnterCombat()
	ns.SetBind("", "top", "combat", { kind = "spell", id = MS })
	MOCK.Advance(0.1)
	Shot("a bind made in a fight")
	MOCK.LeaveCombat()
	MOCK.Advance(0.1)
	Shot("after that fight")
	ns.MainMenu.Arm("TOGGLEGAMEMENU")
	MOCK.Advance(0.1)
	Shot("the Game Menu armed on Cross")
	ns.MainMenu.Disarm("test")
	MOCK.Advance(0.1)
	Shot("disarmed")
	ns.SetDoubleTap("LT", false)
	MOCK.Advance(0.5)
	Shot("Double Tap off")
	-- The spellbook open with the pointer on a spell: its keys while it has the pad.
	local item = CreateFrame("Frame", nil, UIParent)
	item.spellBookItemInfo = { spellID = 635, name = "Holy Light", isPassive = false }
	MOCK.navButton = CreateFrame("Button", nil, item)
	MOCK.navButton.buttonContext = "ButtonContext_SpellButton"
	local footer = MOCK.KeySet("TestFooter", { "PAD1", "PAD2", "PAD3", "PAD4", "PADDDOWN" })
	PlayerSpellsFrame:Show()
	manager:AddBindingSet(footer)
	MOCK.Advance(0.1)
	Shot("the spellbook open on a spell")
	manager:AddBindingSet(footer)
	MOCK.Advance(0.1)
	Shot("the spellbook's footer binds itself again")
	MOCK.EnterCombat()
	MOCK.Advance(0.1)
	Shot("a fight with the spellbook open")
	MOCK.LeaveCombat()
	MOCK.Advance(0.1)
	Shot("that fight over")
	PlayerSpellsFrame:Hide()
	manager:RemoveSet(footer)
	MOCK.Advance(0.5)
	Shot("the spellbook closed")
	GamepadSharedUtility, SmartNavigation, PlayerSpellsUtil = nil, nil, nil
	PlayerSpellsFrame, GamepadActionBarEditFrame = nil, nil
	return table.concat(shots, "\n")
end
-- @@END@@

-- Taken at 2e1ab0c (before the key owner), each key: its bindings oldest first, "frame priority kind target mouse".
-- Taken again 13 Dec on the engine's controls stack (MOCK.UseKeyStack, held to the game's code) in place of
-- the hand-made one: FamiliarPad's own frames' bindings are line for line as at 2e1ab0c; only the game's
-- (UIParent: its core set at login, and what RemoveSet binds back) changed.
local GOLDEN = [==[
## login
PAD1: UIParent true click  LeftButton
PAD2: UIParent true click  LeftButton
PAD3: UIParent true click  LeftButton
PAD4: UIParent true click  LeftButton
PADDDOWN: UIParent true click  LeftButton
PADDLEFT: UIParent true click  LeftButton
PADDRIGHT: UIParent true click  LeftButton
PADDUP: UIParent true click  LeftButton
PADFORWARD: frame1 true click FamiliarPadButton14 nil
## binds set
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton
PAD4: UIParent true click  LeftButton
PADDDOWN: UIParent true click  LeftButton
PADDLEFT: UIParent true click  LeftButton
PADDRIGHT: UIParent true click  LeftButton
PADDUP: UIParent true click  LeftButton
PADFORWARD: frame1 true click FamiliarPadButton14 nil
## Double Tap on
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil
PADDUP: UIParent true click  LeftButton | frame1 true click FamiliarPadButton5 nil
PADFORWARD: frame1 true click FamiliarPadButton14 nil
PADLSTICK: frame1 true click FamiliarPadButton11 nil
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PADRSTICK: frame1 true click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
## a game set up
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: frame1 true click FamiliarPadButton1 nil | UIParent true click GameSetEdit LeftButton
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil
PADDUP: frame1 true click FamiliarPadButton5 nil | UIParent true click GameSetEdit LeftButton
PADFORWARD: frame1 true click FamiliarPadButton14 nil
PADLSTICK: frame1 true click FamiliarPadButton11 nil
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PADRSTICK: frame1 true click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
## two in a row, the first gone
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: frame1 true click FamiliarPadButton1 nil | UIParent true click GameSetMap LeftButton
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil
PADDUP: frame1 true click FamiliarPadButton5 nil | UIParent true click  LeftButton
PADFORWARD: frame1 true click FamiliarPadButton14 nil
PADLSTICK: frame1 true click FamiliarPadButton11 nil
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PADRSTICK: frame1 true click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
## the last gone in a fight
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: frame1 true click FamiliarPadButton1 nil | UIParent true click  LeftButton
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil
PADDUP: frame1 true click FamiliarPadButton5 nil | UIParent true click  LeftButton
PADFORWARD: frame1 true click FamiliarPadButton14 nil
PADLSTICK: frame1 true click FamiliarPadButton11 nil
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PADRSTICK: frame1 true click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
## the fight over
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil
PADDUP: UIParent true click  LeftButton | frame1 true click FamiliarPadButton5 nil
PADFORWARD: frame1 true click FamiliarPadButton14 nil
PADLSTICK: frame1 true click FamiliarPadButton11 nil
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PADRSTICK: frame1 true click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
## a set left behind
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil
PAD2: frame1 true click FamiliarPadButton2 nil | UIParent true click GameSetLeft LeftButton
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil
PADDUP: UIParent true click  LeftButton | frame1 true click FamiliarPadButton5 nil
PADFORWARD: frame1 true click FamiliarPadButton14 nil
PADLSTICK: frame1 true click FamiliarPadButton11 nil
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PADRSTICK: frame1 true click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
## a window's own keys up
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PAD1: TestPadKeysButton true click TestPadKeysButton LeftButton
ALT-PAD2: TestPadKeysButton true click TestPadKeysButton right
ALT-PAD3: TestPadKeysButton true click TestPadKeysButton left
ALT-PAD4: TestPadKeysButton true click TestPadKeysButton top
ALT-PADBACK: TestPadKeysButton true click TestPadKeysButton view
ALT-PADDDOWN: TestPadKeysButton true click TestPadKeysButton down
ALT-PADDLEFT: TestPadKeysButton true click TestPadKeysButton dleft
ALT-PADDRIGHT: TestPadKeysButton true click TestPadKeysButton dright
ALT-PADDUP: TestPadKeysButton true click TestPadKeysButton up
ALT-PADFORWARD: TestPadKeysButton true click TestPadKeysButton menu
ALT-PADLSHOULDER: TestPadKeysButton true click TestPadKeysButton lb
ALT-PADLSTICK: TestPadKeysButton true click TestPadKeysButton l3
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil | TestPadKeysButton true click TestPadKeysButton lt
ALT-PADPADDLE1: TestPadKeysButton true click TestPadKeysButton p1
ALT-PADPADDLE2: TestPadKeysButton true click TestPadKeysButton p2
ALT-PADPADDLE3: TestPadKeysButton true click TestPadKeysButton p3
ALT-PADPADDLE4: TestPadKeysButton true click TestPadKeysButton p4
ALT-PADRSHOULDER: TestPadKeysButton true click TestPadKeysButton rb
ALT-PADRSTICK: TestPadKeysButton true click TestPadKeysButton r3
ALT-PADRTRIGGER: TestPadKeysButton true click TestPadKeysButton rt
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PAD1: TestPadKeysButton true click TestPadKeysButton LeftButton
CTRL-PAD2: TestPadKeysButton true click TestPadKeysButton right
CTRL-PAD3: TestPadKeysButton true click TestPadKeysButton left
CTRL-PAD4: TestPadKeysButton true click TestPadKeysButton top
CTRL-PADBACK: TestPadKeysButton true click TestPadKeysButton view
CTRL-PADDDOWN: TestPadKeysButton true click TestPadKeysButton down
CTRL-PADDLEFT: TestPadKeysButton true click TestPadKeysButton dleft
CTRL-PADDRIGHT: TestPadKeysButton true click TestPadKeysButton dright
CTRL-PADDUP: TestPadKeysButton true click TestPadKeysButton up
CTRL-PADFORWARD: TestPadKeysButton true click TestPadKeysButton menu
CTRL-PADLSHOULDER: TestPadKeysButton true click TestPadKeysButton lb
CTRL-PADLSTICK: TestPadKeysButton true click TestPadKeysButton l3
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil | TestPadKeysButton true click TestPadKeysButton lt
CTRL-PADPADDLE1: TestPadKeysButton true click TestPadKeysButton p1
CTRL-PADPADDLE2: TestPadKeysButton true click TestPadKeysButton p2
CTRL-PADPADDLE3: TestPadKeysButton true click TestPadKeysButton p3
CTRL-PADPADDLE4: TestPadKeysButton true click TestPadKeysButton p4
CTRL-PADRSHOULDER: TestPadKeysButton true click TestPadKeysButton rb
CTRL-PADRSTICK: TestPadKeysButton true click TestPadKeysButton r3
CTRL-PADRTRIGGER: TestPadKeysButton true click TestPadKeysButton rt
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil | TestPadKeysButton true click TestPadKeysButton LeftButton
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil | TestPadKeysButton true click TestPadKeysButton right
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil | TestPadKeysButton true click TestPadKeysButton left
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil | TestPadKeysButton true click TestPadKeysButton top
PADBACK: TestPadKeysButton true click TestPadKeysButton view
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil | TestPadKeysButton true click TestPadKeysButton down
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil | TestPadKeysButton true click TestPadKeysButton dleft
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil | TestPadKeysButton true click TestPadKeysButton dright
PADDUP: UIParent true click  LeftButton | frame1 true click FamiliarPadButton5 nil | TestPadKeysButton true click TestPadKeysButton up
PADFORWARD: frame1 true click FamiliarPadButton14 nil | TestPadKeysButton true click TestPadKeysButton menu
PADLSHOULDER: TestPadKeysButton true click TestPadKeysButton lb
PADLSTICK: frame1 true click FamiliarPadButton11 nil | TestPadKeysButton true click TestPadKeysButton l3
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil | TestPadKeysButton true click TestPadKeysButton lt
PADPADDLE1: TestPadKeysButton true click TestPadKeysButton p1
PADPADDLE2: TestPadKeysButton true click TestPadKeysButton p2
PADPADDLE3: TestPadKeysButton true click TestPadKeysButton p3
PADPADDLE4: TestPadKeysButton true click TestPadKeysButton p4
PADRSHOULDER: TestPadKeysButton true click TestPadKeysButton rb
PADRSTICK: frame1 true click FamiliarPadButton12 nil | TestPadKeysButton true click TestPadKeysButton r3
PADRTRIGGER: TestPadKeysButton true click TestPadKeysButton rt
SHIFT-PAD1: TestPadKeysButton true click TestPadKeysButton LeftButton
SHIFT-PAD2: TestPadKeysButton true click TestPadKeysButton right
SHIFT-PAD3: TestPadKeysButton true click TestPadKeysButton left
SHIFT-PAD4: TestPadKeysButton true click TestPadKeysButton top
SHIFT-PADBACK: TestPadKeysButton true click TestPadKeysButton view
SHIFT-PADDDOWN: TestPadKeysButton true click TestPadKeysButton down
SHIFT-PADDLEFT: TestPadKeysButton true click TestPadKeysButton dleft
SHIFT-PADDRIGHT: TestPadKeysButton true click TestPadKeysButton dright
SHIFT-PADDUP: TestPadKeysButton true click TestPadKeysButton up
SHIFT-PADFORWARD: TestPadKeysButton true click TestPadKeysButton menu
SHIFT-PADLSHOULDER: TestPadKeysButton true click TestPadKeysButton lb
SHIFT-PADLSTICK: TestPadKeysButton true click TestPadKeysButton l3
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil | TestPadKeysButton true click TestPadKeysButton lt
SHIFT-PADPADDLE1: TestPadKeysButton true click TestPadKeysButton p1
SHIFT-PADPADDLE2: TestPadKeysButton true click TestPadKeysButton p2
SHIFT-PADPADDLE3: TestPadKeysButton true click TestPadKeysButton p3
SHIFT-PADPADDLE4: TestPadKeysButton true click TestPadKeysButton p4
SHIFT-PADRSHOULDER: TestPadKeysButton true click TestPadKeysButton rb
SHIFT-PADRSTICK: TestPadKeysButton true click TestPadKeysButton r3
SHIFT-PADRTRIGGER: TestPadKeysButton true click TestPadKeysButton rt
## a re-bind under the window
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PAD1: TestPadKeysButton true click TestPadKeysButton LeftButton
ALT-PAD2: TestPadKeysButton true click TestPadKeysButton right
ALT-PAD3: TestPadKeysButton true click TestPadKeysButton left
ALT-PAD4: TestPadKeysButton true click TestPadKeysButton top
ALT-PADBACK: TestPadKeysButton true click TestPadKeysButton view
ALT-PADDDOWN: TestPadKeysButton true click TestPadKeysButton down
ALT-PADDLEFT: TestPadKeysButton true click TestPadKeysButton dleft
ALT-PADDRIGHT: TestPadKeysButton true click TestPadKeysButton dright
ALT-PADDUP: TestPadKeysButton true click TestPadKeysButton up
ALT-PADFORWARD: TestPadKeysButton true click TestPadKeysButton menu
ALT-PADLSHOULDER: TestPadKeysButton true click TestPadKeysButton lb
ALT-PADLSTICK: TestPadKeysButton true click TestPadKeysButton l3
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil | TestPadKeysButton true click TestPadKeysButton lt
ALT-PADPADDLE1: TestPadKeysButton true click TestPadKeysButton p1
ALT-PADPADDLE2: TestPadKeysButton true click TestPadKeysButton p2
ALT-PADPADDLE3: TestPadKeysButton true click TestPadKeysButton p3
ALT-PADPADDLE4: TestPadKeysButton true click TestPadKeysButton p4
ALT-PADRSHOULDER: TestPadKeysButton true click TestPadKeysButton rb
ALT-PADRSTICK: TestPadKeysButton true click TestPadKeysButton r3
ALT-PADRTRIGGER: TestPadKeysButton true click TestPadKeysButton rt
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PAD1: TestPadKeysButton true click TestPadKeysButton LeftButton
CTRL-PAD2: TestPadKeysButton true click TestPadKeysButton right
CTRL-PAD3: TestPadKeysButton true click TestPadKeysButton left
CTRL-PAD4: TestPadKeysButton true click TestPadKeysButton top
CTRL-PADBACK: TestPadKeysButton true click TestPadKeysButton view
CTRL-PADDDOWN: TestPadKeysButton true click TestPadKeysButton down
CTRL-PADDLEFT: TestPadKeysButton true click TestPadKeysButton dleft
CTRL-PADDRIGHT: TestPadKeysButton true click TestPadKeysButton dright
CTRL-PADDUP: TestPadKeysButton true click TestPadKeysButton up
CTRL-PADFORWARD: TestPadKeysButton true click TestPadKeysButton menu
CTRL-PADLSHOULDER: TestPadKeysButton true click TestPadKeysButton lb
CTRL-PADLSTICK: TestPadKeysButton true click TestPadKeysButton l3
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil | TestPadKeysButton true click TestPadKeysButton lt
CTRL-PADPADDLE1: TestPadKeysButton true click TestPadKeysButton p1
CTRL-PADPADDLE2: TestPadKeysButton true click TestPadKeysButton p2
CTRL-PADPADDLE3: TestPadKeysButton true click TestPadKeysButton p3
CTRL-PADPADDLE4: TestPadKeysButton true click TestPadKeysButton p4
CTRL-PADRSHOULDER: TestPadKeysButton true click TestPadKeysButton rb
CTRL-PADRSTICK: TestPadKeysButton true click TestPadKeysButton r3
CTRL-PADRTRIGGER: TestPadKeysButton true click TestPadKeysButton rt
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil | TestPadKeysButton true click TestPadKeysButton LeftButton
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil | TestPadKeysButton true click TestPadKeysButton right
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil | TestPadKeysButton true click TestPadKeysButton left
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil | TestPadKeysButton true click TestPadKeysButton top
PADBACK: TestPadKeysButton true click TestPadKeysButton view
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil | TestPadKeysButton true click TestPadKeysButton down
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil | TestPadKeysButton true click TestPadKeysButton dleft
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil | TestPadKeysButton true click TestPadKeysButton dright
PADDUP: UIParent true click  LeftButton | frame1 true click FamiliarPadButton5 nil | TestPadKeysButton true click TestPadKeysButton up
PADFORWARD: frame1 true click FamiliarPadButton14 nil | TestPadKeysButton true click TestPadKeysButton menu
PADLSHOULDER: TestPadKeysButton true click TestPadKeysButton lb
PADLSTICK: frame1 true click FamiliarPadButton11 nil | TestPadKeysButton true click TestPadKeysButton l3
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil | TestPadKeysButton true click TestPadKeysButton lt
PADPADDLE1: TestPadKeysButton true click TestPadKeysButton p1
PADPADDLE2: TestPadKeysButton true click TestPadKeysButton p2
PADPADDLE3: TestPadKeysButton true click TestPadKeysButton p3
PADPADDLE4: TestPadKeysButton true click TestPadKeysButton p4
PADRSHOULDER: TestPadKeysButton true click TestPadKeysButton rb
PADRSTICK: frame1 true click FamiliarPadButton12 nil | TestPadKeysButton true click TestPadKeysButton r3
PADRTRIGGER: TestPadKeysButton true click TestPadKeysButton rt
SHIFT-PAD1: TestPadKeysButton true click TestPadKeysButton LeftButton
SHIFT-PAD2: TestPadKeysButton true click TestPadKeysButton right
SHIFT-PAD3: TestPadKeysButton true click TestPadKeysButton left
SHIFT-PAD4: TestPadKeysButton true click TestPadKeysButton top
SHIFT-PADBACK: TestPadKeysButton true click TestPadKeysButton view
SHIFT-PADDDOWN: TestPadKeysButton true click TestPadKeysButton down
SHIFT-PADDLEFT: TestPadKeysButton true click TestPadKeysButton dleft
SHIFT-PADDRIGHT: TestPadKeysButton true click TestPadKeysButton dright
SHIFT-PADDUP: TestPadKeysButton true click TestPadKeysButton up
SHIFT-PADFORWARD: TestPadKeysButton true click TestPadKeysButton menu
SHIFT-PADLSHOULDER: TestPadKeysButton true click TestPadKeysButton lb
SHIFT-PADLSTICK: TestPadKeysButton true click TestPadKeysButton l3
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil | TestPadKeysButton true click TestPadKeysButton lt
SHIFT-PADPADDLE1: TestPadKeysButton true click TestPadKeysButton p1
SHIFT-PADPADDLE2: TestPadKeysButton true click TestPadKeysButton p2
SHIFT-PADPADDLE3: TestPadKeysButton true click TestPadKeysButton p3
SHIFT-PADPADDLE4: TestPadKeysButton true click TestPadKeysButton p4
SHIFT-PADRSHOULDER: TestPadKeysButton true click TestPadKeysButton rb
SHIFT-PADRSTICK: TestPadKeysButton true click TestPadKeysButton r3
SHIFT-PADRTRIGGER: TestPadKeysButton true click TestPadKeysButton rt
## the window's keys gone
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil
PADDUP: UIParent true click  LeftButton | frame1 true click FamiliarPadButton5 nil
PADFORWARD: frame1 true click FamiliarPadButton14 nil
PADLSTICK: frame1 true click FamiliarPadButton11 nil
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PADRSTICK: frame1 true click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
## a bind made in a fight
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil
PADDUP: UIParent true click  LeftButton | frame1 true click FamiliarPadButton5 nil
PADFORWARD: frame1 true click FamiliarPadButton14 nil
PADLSTICK: frame1 true click FamiliarPadButton11 nil
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PADRSTICK: frame1 true click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
## after that fight
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil
PADDUP: UIParent true click  LeftButton | frame1 true click FamiliarPadButton5 nil
PADFORWARD: frame1 true click FamiliarPadButton14 nil
PADLSTICK: frame1 true click FamiliarPadButton11 nil
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PADRSTICK: frame1 true click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
## the Game Menu armed on Cross
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil | frame2 true command TOGGLEGAMEMENU nil
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil
PADDUP: UIParent true click  LeftButton | frame1 true click FamiliarPadButton5 nil
PADFORWARD: frame1 true click FamiliarPadButton14 nil
PADLSTICK: frame1 true click FamiliarPadButton11 nil
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PADRSTICK: frame1 true click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
## disarmed
ALT-CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton | frame1 true click FamiliarPadButton3 nil
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton | frame1 true click FamiliarPadButton6 nil
PADDLEFT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton7 nil
PADDRIGHT: UIParent true click  LeftButton | frame1 true click FamiliarPadButton8 nil
PADDUP: UIParent true click  LeftButton | frame1 true click FamiliarPadButton5 nil
PADFORWARD: frame1 true click FamiliarPadButton14 nil
PADLSTICK: frame1 true click FamiliarPadButton11 nil
PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
PADRSTICK: frame1 true click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: frame1 true click FamiliarPadTrigger1 nil
## Double Tap off
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton
PADDLEFT: UIParent true click  LeftButton
PADDRIGHT: UIParent true click  LeftButton
PADDUP: UIParent true click  LeftButton
PADFORWARD: frame1 true click FamiliarPadButton14 nil
## the spellbook open on a spell
PAD1: frame1 true click FamiliarPadButton1 nil | UIParent true click TestFooter LeftButton
PAD2: frame1 true click FamiliarPadButton2 nil | UIParent true click TestFooter LeftButton
PAD3: UIParent true click TestFooter LeftButton | FamiliarPadSpellbookKeys true click FamiliarPadSpellbookKeys PAD3
PAD4: frame1 true click FamiliarPadButton4 nil | UIParent true click TestFooter LeftButton | FamiliarPadSpellbookKeys true click FamiliarPadSpellbookKeys PAD4
PADDDOWN: UIParent true click TestFooter LeftButton
PADDLEFT: UIParent true click  LeftButton
PADDRIGHT: UIParent true click  LeftButton
PADDUP: UIParent true click  LeftButton
PADFORWARD: frame1 true click FamiliarPadButton14 nil
## the spellbook's footer binds itself again
PAD1: frame1 true click FamiliarPadButton1 nil | UIParent true click TestFooter LeftButton
PAD2: frame1 true click FamiliarPadButton2 nil | UIParent true click TestFooter LeftButton
PAD3: UIParent true click TestFooter LeftButton | FamiliarPadSpellbookKeys true click FamiliarPadSpellbookKeys PAD3
PAD4: frame1 true click FamiliarPadButton4 nil | UIParent true click TestFooter LeftButton | FamiliarPadSpellbookKeys true click FamiliarPadSpellbookKeys PAD4
PADDDOWN: UIParent true click TestFooter LeftButton
PADDLEFT: UIParent true click  LeftButton
PADDRIGHT: UIParent true click  LeftButton
PADDUP: UIParent true click  LeftButton
PADFORWARD: frame1 true click FamiliarPadButton14 nil
## a fight with the spellbook open
PAD1: frame1 true click FamiliarPadButton1 nil | UIParent true click TestFooter LeftButton
PAD2: frame1 true click FamiliarPadButton2 nil | UIParent true click TestFooter LeftButton
PAD3: UIParent true click TestFooter LeftButton
PAD4: frame1 true click FamiliarPadButton4 nil | UIParent true click TestFooter LeftButton
PADDDOWN: UIParent true click TestFooter LeftButton
PADDLEFT: UIParent true click  LeftButton
PADDRIGHT: UIParent true click  LeftButton
PADDUP: UIParent true click  LeftButton
PADFORWARD: frame1 true click FamiliarPadButton14 nil
## that fight over
PAD1: frame1 true click FamiliarPadButton1 nil | UIParent true click TestFooter LeftButton
PAD2: frame1 true click FamiliarPadButton2 nil | UIParent true click TestFooter LeftButton
PAD3: UIParent true click TestFooter LeftButton | FamiliarPadSpellbookKeys true click FamiliarPadSpellbookKeys PAD3
PAD4: frame1 true click FamiliarPadButton4 nil | UIParent true click TestFooter LeftButton | FamiliarPadSpellbookKeys true click FamiliarPadSpellbookKeys PAD4
PADDDOWN: UIParent true click TestFooter LeftButton
PADDLEFT: UIParent true click  LeftButton
PADDRIGHT: UIParent true click  LeftButton
PADDUP: UIParent true click  LeftButton
PADFORWARD: frame1 true click FamiliarPadButton14 nil
## the spellbook closed
PAD1: UIParent true click  LeftButton | frame1 true click FamiliarPadButton1 nil
PAD2: UIParent true click  LeftButton | frame1 true click FamiliarPadButton2 nil
PAD3: UIParent true click  LeftButton
PAD4: UIParent true click  LeftButton | frame1 true click FamiliarPadButton4 nil
PADDDOWN: UIParent true click  LeftButton
PADDLEFT: UIParent true click  LeftButton
PADDRIGHT: UIParent true click  LeftButton
PADDUP: UIParent true click  LeftButton
PADFORWARD: frame1 true click FamiliarPadButton14 nil]==]

function Run(ns)
	local got = Scenes(ns)
	-- (DUMP_GOLDEN=<path> writes the scenes to <path>-off, to take the table again.)
	if os.getenv("DUMP_GOLDEN") then local out = io.open(os.getenv("DUMP_GOLDEN") .. "-off", "w") out:write(got) out:close() end
	check(not ns.KeyOwner.On(), "the switch is off at first")
	local want = GOLDEN:gsub("\n$", "")
	if got == want then
		check(true, "the same bindings in every scene")
		return
	end
	local a, b = {}, {}
	for line in (got .. "\n"):gmatch("(.-)\n") do table.insert(a, line) end
	for line in (want .. "\n"):gmatch("(.-)\n") do table.insert(b, line) end
	local scene = "?"
	for i = 1, math.max(#a, #b) do
		if (b[i] or ""):sub(1, 3) == "## " then scene = b[i] end
		if a[i] ~= b[i] then
			check(false, ("%s, line %d: expected %q, got %q"):format(scene, i, tostring(b[i]), tostring(a[i])))
			return
		end
	end
end
