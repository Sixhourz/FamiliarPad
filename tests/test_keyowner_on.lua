-- The key owner switched on (Core/KeyOwner.lua, restructure step B4, promise 19): the same scenes as
-- tests/test_keyowner_off.lua, and each key does the same thing as with it off (taken at 2e1ab0c, the
-- commit before the owner), though only the owner writes them, on a frame of its own for each level.
TestKeyOwnerOn, TestShotFull = true, false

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

-- Taken at 2e1ab0c: what each key does in each scene. Taken again 13 Dec on the engine's controls stack: the
-- game's core keys now show at login; with the map over Edit Mode and Edit Mode gone, Cross stays the map's
-- (the game binds a gone set's keys to the set under it); and the spellbook closed gives the keys back (the
-- hand-made stack kept the footer twice when it bound itself again, so the gate never opened).
local GOLDEN = [==[
## login
PAD1: click  LeftButton
PAD2: click  LeftButton
PAD3: click  LeftButton
PAD4: click  LeftButton
PADDDOWN: click  LeftButton
PADDLEFT: click  LeftButton
PADDRIGHT: click  LeftButton
PADDUP: click  LeftButton
PADFORWARD: click FamiliarPadButton14 nil
## binds set
PAD1: click FamiliarPadButton1 nil
PAD2: click FamiliarPadButton2 nil
PAD3: click  LeftButton
PAD4: click  LeftButton
PADDDOWN: click  LeftButton
PADDLEFT: click  LeftButton
PADDRIGHT: click  LeftButton
PADDUP: click  LeftButton
PADFORWARD: click FamiliarPadButton14 nil
## Double Tap on
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click FamiliarPadButton1 nil
PAD2: click FamiliarPadButton2 nil
PAD3: click FamiliarPadButton3 nil
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click FamiliarPadButton6 nil
PADDLEFT: click FamiliarPadButton7 nil
PADDRIGHT: click FamiliarPadButton8 nil
PADDUP: click FamiliarPadButton5 nil
PADFORWARD: click FamiliarPadButton14 nil
PADLSTICK: click FamiliarPadButton11 nil
PADLTRIGGER: click FamiliarPadTrigger1 nil
PADRSTICK: click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
## a game set up
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click GameSetEdit LeftButton
PAD2: click FamiliarPadButton2 nil
PAD3: click FamiliarPadButton3 nil
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click FamiliarPadButton6 nil
PADDLEFT: click FamiliarPadButton7 nil
PADDRIGHT: click FamiliarPadButton8 nil
PADDUP: click GameSetEdit LeftButton
PADFORWARD: click FamiliarPadButton14 nil
PADLSTICK: click FamiliarPadButton11 nil
PADLTRIGGER: click FamiliarPadTrigger1 nil
PADRSTICK: click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
## two in a row, the first gone
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click GameSetMap LeftButton
PAD2: click FamiliarPadButton2 nil
PAD3: click FamiliarPadButton3 nil
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click FamiliarPadButton6 nil
PADDLEFT: click FamiliarPadButton7 nil
PADDRIGHT: click FamiliarPadButton8 nil
PADDUP: click  LeftButton
PADFORWARD: click FamiliarPadButton14 nil
PADLSTICK: click FamiliarPadButton11 nil
PADLTRIGGER: click FamiliarPadTrigger1 nil
PADRSTICK: click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
## the last gone in a fight
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click  LeftButton
PAD2: click FamiliarPadButton2 nil
PAD3: click FamiliarPadButton3 nil
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click FamiliarPadButton6 nil
PADDLEFT: click FamiliarPadButton7 nil
PADDRIGHT: click FamiliarPadButton8 nil
PADDUP: click  LeftButton
PADFORWARD: click FamiliarPadButton14 nil
PADLSTICK: click FamiliarPadButton11 nil
PADLTRIGGER: click FamiliarPadTrigger1 nil
PADRSTICK: click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
## the fight over
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click FamiliarPadButton1 nil
PAD2: click FamiliarPadButton2 nil
PAD3: click FamiliarPadButton3 nil
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click FamiliarPadButton6 nil
PADDLEFT: click FamiliarPadButton7 nil
PADDRIGHT: click FamiliarPadButton8 nil
PADDUP: click FamiliarPadButton5 nil
PADFORWARD: click FamiliarPadButton14 nil
PADLSTICK: click FamiliarPadButton11 nil
PADLTRIGGER: click FamiliarPadTrigger1 nil
PADRSTICK: click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
## a set left behind
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click FamiliarPadButton1 nil
PAD2: click GameSetLeft LeftButton
PAD3: click FamiliarPadButton3 nil
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click FamiliarPadButton6 nil
PADDLEFT: click FamiliarPadButton7 nil
PADDRIGHT: click FamiliarPadButton8 nil
PADDUP: click FamiliarPadButton5 nil
PADFORWARD: click FamiliarPadButton14 nil
PADLSTICK: click FamiliarPadButton11 nil
PADLTRIGGER: click FamiliarPadTrigger1 nil
PADRSTICK: click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
## a window's own keys up
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PAD1: click TestPadKeysButton LeftButton
ALT-PAD2: click TestPadKeysButton right
ALT-PAD3: click TestPadKeysButton left
ALT-PAD4: click TestPadKeysButton top
ALT-PADBACK: click TestPadKeysButton view
ALT-PADDDOWN: click TestPadKeysButton down
ALT-PADDLEFT: click TestPadKeysButton dleft
ALT-PADDRIGHT: click TestPadKeysButton dright
ALT-PADDUP: click TestPadKeysButton up
ALT-PADFORWARD: click TestPadKeysButton menu
ALT-PADLSHOULDER: click TestPadKeysButton lb
ALT-PADLSTICK: click TestPadKeysButton l3
ALT-PADLTRIGGER: click TestPadKeysButton lt
ALT-PADPADDLE1: click TestPadKeysButton p1
ALT-PADPADDLE2: click TestPadKeysButton p2
ALT-PADPADDLE3: click TestPadKeysButton p3
ALT-PADPADDLE4: click TestPadKeysButton p4
ALT-PADRSHOULDER: click TestPadKeysButton rb
ALT-PADRSTICK: click TestPadKeysButton r3
ALT-PADRTRIGGER: click TestPadKeysButton rt
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PAD1: click TestPadKeysButton LeftButton
CTRL-PAD2: click TestPadKeysButton right
CTRL-PAD3: click TestPadKeysButton left
CTRL-PAD4: click TestPadKeysButton top
CTRL-PADBACK: click TestPadKeysButton view
CTRL-PADDDOWN: click TestPadKeysButton down
CTRL-PADDLEFT: click TestPadKeysButton dleft
CTRL-PADDRIGHT: click TestPadKeysButton dright
CTRL-PADDUP: click TestPadKeysButton up
CTRL-PADFORWARD: click TestPadKeysButton menu
CTRL-PADLSHOULDER: click TestPadKeysButton lb
CTRL-PADLSTICK: click TestPadKeysButton l3
CTRL-PADLTRIGGER: click TestPadKeysButton lt
CTRL-PADPADDLE1: click TestPadKeysButton p1
CTRL-PADPADDLE2: click TestPadKeysButton p2
CTRL-PADPADDLE3: click TestPadKeysButton p3
CTRL-PADPADDLE4: click TestPadKeysButton p4
CTRL-PADRSHOULDER: click TestPadKeysButton rb
CTRL-PADRSTICK: click TestPadKeysButton r3
CTRL-PADRTRIGGER: click TestPadKeysButton rt
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click TestPadKeysButton LeftButton
PAD2: click TestPadKeysButton right
PAD3: click TestPadKeysButton left
PAD4: click TestPadKeysButton top
PADBACK: click TestPadKeysButton view
PADDDOWN: click TestPadKeysButton down
PADDLEFT: click TestPadKeysButton dleft
PADDRIGHT: click TestPadKeysButton dright
PADDUP: click TestPadKeysButton up
PADFORWARD: click TestPadKeysButton menu
PADLSHOULDER: click TestPadKeysButton lb
PADLSTICK: click TestPadKeysButton l3
PADLTRIGGER: click TestPadKeysButton lt
PADPADDLE1: click TestPadKeysButton p1
PADPADDLE2: click TestPadKeysButton p2
PADPADDLE3: click TestPadKeysButton p3
PADPADDLE4: click TestPadKeysButton p4
PADRSHOULDER: click TestPadKeysButton rb
PADRSTICK: click TestPadKeysButton r3
PADRTRIGGER: click TestPadKeysButton rt
SHIFT-PAD1: click TestPadKeysButton LeftButton
SHIFT-PAD2: click TestPadKeysButton right
SHIFT-PAD3: click TestPadKeysButton left
SHIFT-PAD4: click TestPadKeysButton top
SHIFT-PADBACK: click TestPadKeysButton view
SHIFT-PADDDOWN: click TestPadKeysButton down
SHIFT-PADDLEFT: click TestPadKeysButton dleft
SHIFT-PADDRIGHT: click TestPadKeysButton dright
SHIFT-PADDUP: click TestPadKeysButton up
SHIFT-PADFORWARD: click TestPadKeysButton menu
SHIFT-PADLSHOULDER: click TestPadKeysButton lb
SHIFT-PADLSTICK: click TestPadKeysButton l3
SHIFT-PADLTRIGGER: click TestPadKeysButton lt
SHIFT-PADPADDLE1: click TestPadKeysButton p1
SHIFT-PADPADDLE2: click TestPadKeysButton p2
SHIFT-PADPADDLE3: click TestPadKeysButton p3
SHIFT-PADPADDLE4: click TestPadKeysButton p4
SHIFT-PADRSHOULDER: click TestPadKeysButton rb
SHIFT-PADRSTICK: click TestPadKeysButton r3
SHIFT-PADRTRIGGER: click TestPadKeysButton rt
## a re-bind under the window
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PAD1: click TestPadKeysButton LeftButton
ALT-PAD2: click TestPadKeysButton right
ALT-PAD3: click TestPadKeysButton left
ALT-PAD4: click TestPadKeysButton top
ALT-PADBACK: click TestPadKeysButton view
ALT-PADDDOWN: click TestPadKeysButton down
ALT-PADDLEFT: click TestPadKeysButton dleft
ALT-PADDRIGHT: click TestPadKeysButton dright
ALT-PADDUP: click TestPadKeysButton up
ALT-PADFORWARD: click TestPadKeysButton menu
ALT-PADLSHOULDER: click TestPadKeysButton lb
ALT-PADLSTICK: click TestPadKeysButton l3
ALT-PADLTRIGGER: click TestPadKeysButton lt
ALT-PADPADDLE1: click TestPadKeysButton p1
ALT-PADPADDLE2: click TestPadKeysButton p2
ALT-PADPADDLE3: click TestPadKeysButton p3
ALT-PADPADDLE4: click TestPadKeysButton p4
ALT-PADRSHOULDER: click TestPadKeysButton rb
ALT-PADRSTICK: click TestPadKeysButton r3
ALT-PADRTRIGGER: click TestPadKeysButton rt
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PAD1: click TestPadKeysButton LeftButton
CTRL-PAD2: click TestPadKeysButton right
CTRL-PAD3: click TestPadKeysButton left
CTRL-PAD4: click TestPadKeysButton top
CTRL-PADBACK: click TestPadKeysButton view
CTRL-PADDDOWN: click TestPadKeysButton down
CTRL-PADDLEFT: click TestPadKeysButton dleft
CTRL-PADDRIGHT: click TestPadKeysButton dright
CTRL-PADDUP: click TestPadKeysButton up
CTRL-PADFORWARD: click TestPadKeysButton menu
CTRL-PADLSHOULDER: click TestPadKeysButton lb
CTRL-PADLSTICK: click TestPadKeysButton l3
CTRL-PADLTRIGGER: click TestPadKeysButton lt
CTRL-PADPADDLE1: click TestPadKeysButton p1
CTRL-PADPADDLE2: click TestPadKeysButton p2
CTRL-PADPADDLE3: click TestPadKeysButton p3
CTRL-PADPADDLE4: click TestPadKeysButton p4
CTRL-PADRSHOULDER: click TestPadKeysButton rb
CTRL-PADRSTICK: click TestPadKeysButton r3
CTRL-PADRTRIGGER: click TestPadKeysButton rt
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click TestPadKeysButton LeftButton
PAD2: click TestPadKeysButton right
PAD3: click TestPadKeysButton left
PAD4: click TestPadKeysButton top
PADBACK: click TestPadKeysButton view
PADDDOWN: click TestPadKeysButton down
PADDLEFT: click TestPadKeysButton dleft
PADDRIGHT: click TestPadKeysButton dright
PADDUP: click TestPadKeysButton up
PADFORWARD: click TestPadKeysButton menu
PADLSHOULDER: click TestPadKeysButton lb
PADLSTICK: click TestPadKeysButton l3
PADLTRIGGER: click TestPadKeysButton lt
PADPADDLE1: click TestPadKeysButton p1
PADPADDLE2: click TestPadKeysButton p2
PADPADDLE3: click TestPadKeysButton p3
PADPADDLE4: click TestPadKeysButton p4
PADRSHOULDER: click TestPadKeysButton rb
PADRSTICK: click TestPadKeysButton r3
PADRTRIGGER: click TestPadKeysButton rt
SHIFT-PAD1: click TestPadKeysButton LeftButton
SHIFT-PAD2: click TestPadKeysButton right
SHIFT-PAD3: click TestPadKeysButton left
SHIFT-PAD4: click TestPadKeysButton top
SHIFT-PADBACK: click TestPadKeysButton view
SHIFT-PADDDOWN: click TestPadKeysButton down
SHIFT-PADDLEFT: click TestPadKeysButton dleft
SHIFT-PADDRIGHT: click TestPadKeysButton dright
SHIFT-PADDUP: click TestPadKeysButton up
SHIFT-PADFORWARD: click TestPadKeysButton menu
SHIFT-PADLSHOULDER: click TestPadKeysButton lb
SHIFT-PADLSTICK: click TestPadKeysButton l3
SHIFT-PADLTRIGGER: click TestPadKeysButton lt
SHIFT-PADPADDLE1: click TestPadKeysButton p1
SHIFT-PADPADDLE2: click TestPadKeysButton p2
SHIFT-PADPADDLE3: click TestPadKeysButton p3
SHIFT-PADPADDLE4: click TestPadKeysButton p4
SHIFT-PADRSHOULDER: click TestPadKeysButton rb
SHIFT-PADRSTICK: click TestPadKeysButton r3
SHIFT-PADRTRIGGER: click TestPadKeysButton rt
## the window's keys gone
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click FamiliarPadButton1 nil
PAD2: click FamiliarPadButton2 nil
PAD3: click FamiliarPadButton3 nil
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click FamiliarPadButton6 nil
PADDLEFT: click FamiliarPadButton7 nil
PADDRIGHT: click FamiliarPadButton8 nil
PADDUP: click FamiliarPadButton5 nil
PADFORWARD: click FamiliarPadButton14 nil
PADLSTICK: click FamiliarPadButton11 nil
PADLTRIGGER: click FamiliarPadTrigger1 nil
PADRSTICK: click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
## a bind made in a fight
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click FamiliarPadButton1 nil
PAD2: click FamiliarPadButton2 nil
PAD3: click FamiliarPadButton3 nil
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click FamiliarPadButton6 nil
PADDLEFT: click FamiliarPadButton7 nil
PADDRIGHT: click FamiliarPadButton8 nil
PADDUP: click FamiliarPadButton5 nil
PADFORWARD: click FamiliarPadButton14 nil
PADLSTICK: click FamiliarPadButton11 nil
PADLTRIGGER: click FamiliarPadTrigger1 nil
PADRSTICK: click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
## after that fight
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click FamiliarPadButton1 nil
PAD2: click FamiliarPadButton2 nil
PAD3: click FamiliarPadButton3 nil
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click FamiliarPadButton6 nil
PADDLEFT: click FamiliarPadButton7 nil
PADDRIGHT: click FamiliarPadButton8 nil
PADDUP: click FamiliarPadButton5 nil
PADFORWARD: click FamiliarPadButton14 nil
PADLSTICK: click FamiliarPadButton11 nil
PADLTRIGGER: click FamiliarPadTrigger1 nil
PADRSTICK: click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
## the Game Menu armed on Cross
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: command TOGGLEGAMEMENU nil
PAD2: click FamiliarPadButton2 nil
PAD3: click FamiliarPadButton3 nil
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click FamiliarPadButton6 nil
PADDLEFT: click FamiliarPadButton7 nil
PADDRIGHT: click FamiliarPadButton8 nil
PADDUP: click FamiliarPadButton5 nil
PADFORWARD: click FamiliarPadButton14 nil
PADLSTICK: click FamiliarPadButton11 nil
PADLTRIGGER: click FamiliarPadTrigger1 nil
PADRSTICK: click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
## disarmed
ALT-CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-PADLTRIGGER: click FamiliarPadTrigger1 nil
ALT-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-PADLTRIGGER: click FamiliarPadTrigger1 nil
CTRL-SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
PAD1: click FamiliarPadButton1 nil
PAD2: click FamiliarPadButton2 nil
PAD3: click FamiliarPadButton3 nil
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click FamiliarPadButton6 nil
PADDLEFT: click FamiliarPadButton7 nil
PADDRIGHT: click FamiliarPadButton8 nil
PADDUP: click FamiliarPadButton5 nil
PADFORWARD: click FamiliarPadButton14 nil
PADLSTICK: click FamiliarPadButton11 nil
PADLTRIGGER: click FamiliarPadTrigger1 nil
PADRSTICK: click FamiliarPadButton12 nil
SHIFT-PADLTRIGGER: click FamiliarPadTrigger1 nil
## Double Tap off
PAD1: click FamiliarPadButton1 nil
PAD2: click FamiliarPadButton2 nil
PAD3: click  LeftButton
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click  LeftButton
PADDLEFT: click  LeftButton
PADDRIGHT: click  LeftButton
PADDUP: click  LeftButton
PADFORWARD: click FamiliarPadButton14 nil
## the spellbook open on a spell
PAD1: click TestFooter LeftButton
PAD2: click TestFooter LeftButton
PAD3: click FamiliarPadSpellbookKeys PAD3
PAD4: click FamiliarPadSpellbookKeys PAD4
PADDDOWN: click TestFooter LeftButton
PADDLEFT: click  LeftButton
PADDRIGHT: click  LeftButton
PADDUP: click  LeftButton
PADFORWARD: click FamiliarPadButton14 nil
## the spellbook's footer binds itself again
PAD1: click TestFooter LeftButton
PAD2: click TestFooter LeftButton
PAD3: click FamiliarPadSpellbookKeys PAD3
PAD4: click FamiliarPadSpellbookKeys PAD4
PADDDOWN: click TestFooter LeftButton
PADDLEFT: click  LeftButton
PADDRIGHT: click  LeftButton
PADDUP: click  LeftButton
PADFORWARD: click FamiliarPadButton14 nil
## a fight with the spellbook open
PAD1: click TestFooter LeftButton
PAD2: click TestFooter LeftButton
PAD3: click TestFooter LeftButton
PAD4: click TestFooter LeftButton
PADDDOWN: click TestFooter LeftButton
PADDLEFT: click  LeftButton
PADDRIGHT: click  LeftButton
PADDUP: click  LeftButton
PADFORWARD: click FamiliarPadButton14 nil
## that fight over
PAD1: click TestFooter LeftButton
PAD2: click TestFooter LeftButton
PAD3: click FamiliarPadSpellbookKeys PAD3
PAD4: click FamiliarPadSpellbookKeys PAD4
PADDDOWN: click TestFooter LeftButton
PADDLEFT: click  LeftButton
PADDRIGHT: click  LeftButton
PADDUP: click  LeftButton
PADFORWARD: click FamiliarPadButton14 nil
## the spellbook closed
PAD1: click FamiliarPadButton1 nil
PAD2: click FamiliarPadButton2 nil
PAD3: click  LeftButton
PAD4: click FamiliarPadButton4 nil
PADDDOWN: click  LeftButton
PADDLEFT: click  LeftButton
PADDRIGHT: click  LeftButton
PADDUP: click  LeftButton
PADFORWARD: click FamiliarPadButton14 nil]==]

function Run(ns)
	local got = Scenes(ns)
	-- (DUMP_GOLDEN=<path> writes the scenes to <path>-on, to take the table again.)
	if os.getenv("DUMP_GOLDEN") then local out = io.open(os.getenv("DUMP_GOLDEN") .. "-on", "w") out:write(got) out:close() end
	check(ns.KeyOwner.On(), "the switch is on")
	-- (Only the owner wrote: nothing of FamiliarPad's on the press core's header or the parts' own frames.)
	local others = 0
	for _, list in pairs(MOCK.bindings) do
		for _, entry in ipairs(list) do
			if entry.owner ~= UIParent and not ns.KeyOwner.OwnsFrame(entry.owner) then
				others = others + 1
			end
		end
	end
	equal(others, 0, "every binding of FamiliarPad's is on the owner's frames")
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
