-- The press buttons' one writer (Core/Press.lua, the overseer's step after A, 13 Dec): a re-bind writes only
-- what changed, and that is the same as writing everything. In every scene of the key owner's tests (the same
-- scenes as tests/test_keyowner_off.lua, with the switch off), plus a Hold press pending when a game set
-- opens: every attribute the writer kept is what the buttons hold, and a re-bind from what was kept leaves
-- every key and frame exactly as one with FamiliarPadDB.dev.fullRebind (everything forgotten). Presses in and
-- out of a fight, which run the snippets, leave what was kept true.
TestKeyOwnerOn, TestShotFull = false, true
local ns_

local Equivalent -- (below the scenes)
local MS, OP, SEAL, HEAL = 12294, 7384, 20154, 635

function BeforeLoad()
	MOCK.cvarValues.GamePadEmulateShift = "none"
	FamiliarPadDB = { version = 2, dev = { keyOwner = TestKeyOwnerOn } }
	-- The game's controls stack, as in tests/test_gamestack.lua.
	local manager = { stack = {} }
	function manager:AddBindingSet(set)
		table.insert(self.stack, set)
		local was = MOCK.restricted
		MOCK.restricted = true
		for _, key in ipairs(set.keys) do
			SetOverrideBindingClick(UIParent, true, key, set.name, "LeftButton")
		end
		MOCK.restricted = was
	end
	function manager:RemoveSet(set)
		for index, entry in ipairs(self.stack) do
			if entry == set then table.remove(self.stack, index) break end
		end
		local was = MOCK.restricted
		MOCK.restricted = true
		for _, key in ipairs(set.keys) do
			SetOverrideBindingClick(UIParent, true, key, "", "LeftButton")
		end
		MOCK.restricted = was
	end
	function manager:ClearBindings() self.stack = {} end
	function manager:IsOnlyCoreBindingSetActive() return #self.stack == 0 end
	function manager:AssumeCoreBindingsAreUsable() end
	GamepadSharedUtility = { InputBindingManager = manager }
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
		table.insert(shots, Equivalent(ns, name))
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
	-- (The overseer's scene, 13 Dec: a press kept for its Hold, whose release goes to a game window that
	-- opened under the held button. The re-bind after the window must not leave the press pending.)
	MOCK.Press("PAD2")
	local holdSet = { name = "GameSetHold", keys = { "PAD2" } }
	GamepadSharedUtility.InputBindingManager:AddBindingSet(holdSet)
	MOCK.Advance(0.1)
	check(_G[MOCK.bindings.PAD2 and "FamiliarPadButton" .. ns.SPOT.right.index]:GetAttribute("padline-pending"),
		"a Hold press kept while a game set opens (its release goes to the window)")
	GamepadSharedUtility.InputBindingManager:RemoveSet(holdSet)
	MOCK.Advance(0.5)
	equal(_G["FamiliarPadButton" .. ns.SPOT.right.index]:GetAttribute("padline-pending"), nil,
		"the re-bind after the window leaves it pending no more")
	Shot("a Hold press pending when a set opened")
	ns.SetDoubleTap("LT", true)
	MOCK.Advance(0.5)
	Shot("Double Tap on")
	local manager = GamepadSharedUtility.InputBindingManager
	local editMode = { name = "GameSetEdit", keys = { "PAD1", "PADDUP" } }
	manager:AddBindingSet(editMode)
	MOCK.Advance(0.5)
	Shot("a game set up")
	local map = { name = "GameSetMap", keys = { "PAD1" } }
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
	local left = { name = "GameSetLeft", keys = { "PAD2" } }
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
	local footer = { name = "TestFooter", keys = { "PAD1", "PAD2", "PAD3", "PAD4", "PADDDOWN" } }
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

local function State()
	local index = {}
	for at, frame in ipairs(MOCK.frames) do
		index[frame] = at
	end
	local function Name(value)
		if type(value) == "table" then
			return (value.GetName and value:GetName()) or ("#" .. tostring(index[value]))
		end
		return tostring(value)
	end
	local out = {}
	local keys = {}
	for key in pairs(MOCK.bindings) do
		table.insert(keys, key)
	end
	table.sort(keys)
	for _, key in ipairs(keys) do
		local parts = {}
		for _, entry in ipairs(MOCK.bindings[key]) do
			if entry.owner ~= UIParent then
				table.insert(parts, ("%s %s %s %s"):format(Name(entry.owner), entry.kind, tostring(entry.target), tostring(entry.mouse)))
			end
		end
		if #parts > 0 then
			table.insert(out, key .. ": " .. table.concat(parts, " | "))
		end
	end
	for at, frame in ipairs(MOCK.frames) do
		if frame.attributes and next(frame.attributes) then
			local names = {}
			for name in pairs(frame.attributes) do
				table.insert(names, name)
			end
			table.sort(names)
			local parts = {}
			for _, name in ipairs(names) do
				table.insert(parts, name .. "=" .. Name(frame.attributes[name]))
			end
			table.insert(out, Name(frame) .. " #" .. at .. ": " .. table.concat(parts, " "))
		end
	end
	return table.concat(out, "\n")
end
local function SetCloses()
	local manager = GamepadSharedUtility.InputBindingManager
	local set = { name = "TestSetKeysOnly", keys = { "PAD1", "PAD2", "PADDUP" } }
	manager:AddBindingSet(set)
	manager:RemoveSet(set)
	MOCK.Advance(0.1)
end
local function FirstDiff(a, b)
	local la, lb = {}, {}
	for line in (a .. "\n"):gmatch("(.-)\n") do table.insert(la, line) end
	for line in (b .. "\n"):gmatch("(.-)\n") do table.insert(lb, line) end
	for i = 1, math.max(#la, #lb) do
		if la[i] ~= lb[i] then
			return ("line %d: keys only %q, full %q"):format(i, tostring(la[i]), tostring(lb[i]))
		end
	end
	return "?"
end

-- After each scene: every name the writer kept is what the buttons hold, and a re-bind made from what was
-- kept leaves every key and every attribute of every frame as one made with it all forgotten.
local function Kept(name)
	local checked, wrong = ns_.PressWriter.Differences()
	check(#wrong == 0, ("%s: button attributes as written: %d of %d%s"):format(name, checked - #wrong, checked,
		#wrong > 0 and (" (" .. table.concat(wrong, "; ", 1, math.min(3, #wrong)) .. ")") or ""))
end
function Equivalent(ns, name)
	ns_ = ns
	Kept(name)
	ns.ApplyBinds("test: from what was kept")
	MOCK.Advance(0.1)
	local keptWay = State()
	Kept(name .. ", re-bound")
	ns.db.dev.fullRebind = true
	ns.ApplyBinds("test: all forgotten")
	ns.db.dev.fullRebind = false
	MOCK.Advance(0.1)
	local full = State()
	check(keptWay == full, ("%s: the same as a re-bind with everything forgotten, %s"):format(name,
		keptWay == full and "" or FirstDiff(keptWay, full)))
	return name
end

-- Presses, in and out of a fight, run the snippets (which write their own names): what was kept still holds.
local function Presses(ns)
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = MS })
	ns.SetBind("", "right", "hold", { kind = "spell", id = HEAL })
	ns.SetBind("LT", "left", "combat", { kind = "spell", id = OP })
	MOCK.Advance(0.5)
	for _, fight in ipairs({ false, true }) do
		if fight then
			MOCK.EnterCombat()
		end
		for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PAD4", "PADDUP", "PADLSHOULDER", "PADRSHOULDER" }) do
			MOCK.Press(key)
			MOCK.Advance(0.05)
			MOCK.Press(key, true)
			MOCK.Advance(0.05)
		end
		MOCK.Press("PAD2")
		MOCK.Advance(1) -- (a Hold)
		MOCK.Press("PAD2", true)
		MOCK.Advance(0.1)
		Kept(fight and "presses in a fight" or "presses out of a fight")
		if fight then
			MOCK.LeaveCombat()
			MOCK.Advance(0.5)
			Kept("after that fight's re-bind")
		end
	end
	ns.SetBind("", "bottom", "combat", nil)
	ns.SetBind("", "right", "hold", nil)
	ns.SetBind("LT", "left", "combat", nil)
	MOCK.Advance(0.5)
end

-- (Kept from step A: a macro edited in the game's macro window is picked up when its set closes.)
local function MacroEdited(ns)
	-- (The twin's mock_secure.lua GetMacroInfo, by id to a name only, shadows mock_wow.lua's, which gives the
	-- body: the game's own gives name, icon, body. Its own here for these lines, put back after.)
	local twinMacroInfo = GetMacroInfo
	GetMacroInfo = function(id)
		local macro = MOCK.macroList[type(id) == "string" and GetMacroIndexByName(id) or id]
		if macro then
			return macro.name, macro.icon, macro.body
		end
	end
	CreateMacro("TestWriter", 134400, "/say one")
	ns.SetRules("", "bottom", { { when = "help", action = { kind = "macro", name = "TestWriter" } } })
	MOCK.Advance(0.1)
	local button = _G["FamiliarPadButton" .. ns.SPOT.bottom.index]
	local function Text()
		for name, value in pairs(button.attributes) do
			if type(value) == "string" and value:find("/say ", 1, true) then
				return value
			end
		end
	end
	equal(Text(), "/say one", "a rule's macro: its text on the button")
	MOCK.macroList[GetMacroIndexByName("TestWriter")].body = "/say two"
	SetCloses()
	equal(Text(), "/say two", "edited in the game's macro window: the new text once its set closes")
	ns.SetRules("", "bottom", nil)
	GetMacroInfo = twinMacroInfo
	MOCK.Advance(0.1)
end

function Run(ns)
	ns.SetDebug(true)
	-- (Before the scenes: the last of them take the game's files away.)
	ns_ = ns
	Presses(ns)
	MacroEdited(ns)
	Scenes(ns)
	local writes, skipped = ns.PressWriter.Counts()
	check(skipped > writes, ("most writes the re-binds noted were the value already there (%d written, %d skipped)"):format(writes, skipped))
end
