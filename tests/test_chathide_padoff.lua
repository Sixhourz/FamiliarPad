-- Hide Chat with a login while the game's Gamepad mode is off (the lifecycle, the author 14 Dec 9:14 AM CT
-- "Everything off"): its engine starts the first time Gamepad mode is on, after the world event, and gets
-- the world pass it missed there: the group read, the group's hide kept over the reload put back.

local made = {}
local function Global(name, frame)
	_G[name] = frame
	table.insert(made, name)
	return frame
end

function BeforeLoad()
	MOCK.gamepadMode = false
	CHAT_FRAMES = { "ChatFrame1" }
	NUM_CHAT_WINDOWS = 1
	Global("ChatFrame1", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame1Tab", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame1EditBox", CreateFrame("EditBox", nil, UIParent)):Hide()
	IsInGroup = function() return true end
	IsInRaid = function() return false end
	-- (A reload in a party with chat hidden there: the session the engine keeps.)
	FamiliarPadCharDB = { chatHide = { session = { group = "party", override = true } } }
end

function Run(ns)
	local CH = ns.ChatHide
	check(not CH.Running(), "logged in with Gamepad mode off: Hide Chat isn't started")
	check(ChatFrame1:IsShown(), "and chat shows")
	MOCK.GamepadMode(true)
	MOCK.Advance(0.1)
	check(CH.Running(), "Gamepad mode on: Hide Chat starts")
	equal(CH.model.group, "party", "first on after a login with it off: the group is read at once")
	equal(CH.model.override, true, "and the group's hide kept over the reload is back")
	equal(ns.char.chatHide.session, nil, "(the kept session used)")
	local driver = CH.driver
	for _ = 1, 30 do MOCK.now = MOCK.now + 0.1; driver.scripts.OnUpdate(driver, 0.1) end
	check(CH.Hidden() and not ChatFrame1:IsShown(), "chat hidden, as it was before the reload")

	for _, name in ipairs(made) do _G[name] = nil end
	CHAT_FRAMES, NUM_CHAT_WINDOWS, IsInGroup, IsInRaid = nil, nil, nil, nil
end
