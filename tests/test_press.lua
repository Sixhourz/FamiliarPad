-- Binds become presses without changing anything of the game's first: LT and RT stay Forever's
-- own, an untouched button keeps the game's binding, and only a button changed in Padline is
-- taken. Its snippet picks the layer from the triggers held and the fight, on the press; a
-- Hold acts on the release; a layer Padline has nothing for does what the game would.

local MS, OP, EAT, HEAL, SEAL = 12294, 7384, 5512, 635, 20154

-- The game's own bare-layer face buttons (mainactionbarframe.lua): each acts on the down press
-- and some on the release too (Jump: JUMP down, then up), so a click must bring both.
local gameClicks = {}
local function GameFaceButton(name)
	local button = CreateFrame("Button", name, UIParent)
	button:SetScript("OnClick", function(_, mouse, down)
		table.insert(gameClicks, name .. (down and " down" or " up"))
	end)
	return button
end

function BeforeLoad()
	MOCK.cvarValues.GamePadEmulateShift = "none"
	local right = { [5] = GameFaceButton("GameInteract"), [8] = GameFaceButton("GameJump") }
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	GamepadMainActionBarFrame.PageUnit = { actionBars = { topBar = {
		GetActionButtonByIndex = function(_, index) return right[index] end,
	} } }
end

local function Press(key, lt, rt)
	MOCK.Triggers(lt, rt)
	MOCK.Press(key)
	MOCK.Press(key, true)
	MOCK.Triggers(false, false)
end

function Run(ns)
	-- (These are the game's own shoulders: Padline's Targeting off. On: tests/test_targeting.lua.)
	ns.SetOwnTargeting(false)
	equal(ns.BoundButtons(), 0, "first start: no button taken from the game")
	equal(MOCK.BindingOf("PAD1"), nil, "A keeps the game's own binding")
	equal(GetCVar("GamePadEmulateShift"), "none", "LT stays the game's: not made the pad's Shift")

	-- A spell put on LT + X from the spellbook's Bind is the game's own: still nothing taken.
	ns.SetBind("LT", "left", "combat", { kind = "spell", id = OP })
	local slot = ns.CrossbarSlot("LT", "left")
	equal(MOCK.actions[slot] and MOCK.actions[slot][2], OP, "LT + X: Overpower in the game's crossbar slot")
	equal(MOCK.BindingOf("PAD3"), nil, "X still the game's: its crossbar does it")

	-- A gets Mortal Strike in a fight and Interact out of one: now Padline takes A.
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = MS })
	ns.SetBind("", "bottom", "idle", { kind = "command", name = "TARGETNEARESTENEMY" })
	check(MOCK.BindingOf("PAD1") ~= nil, "A is taken once it has an Out of Combat action")
	equal(MOCK.BindingOf("PAD3"), nil, "X still isn't")
	MOCK.fired = {}
	Press("PAD1")
	equal(MOCK.fired[1], "macro:/targetenemy", "out of a fight A does its Out of Combat action")
	MOCK.EnterCombat()
	MOCK.fired = {}
	Press("PAD1")
	equal(MOCK.fired[1], "spell:" .. MS, "in a fight, In Combat, chosen at the press: nothing bound again")
	MOCK.LeaveCombat()

	-- The same button on another layer: the game's crossbar slot when Padline has nothing.
	ns.SetBind("RT", "bottom", "combat", { kind = "spell", id = EAT })
	MOCK.fired = {}
	Press("PAD1", false, true)
	local rtSlot = ns.CrossbarSlot("RT", "bottom")
	equal(MOCK.fired[1], "action:" .. rtSlot, "RT held: RT + A's crossbar slot")
	MOCK.Press("PAD1", true)
	equal(#MOCK.fired, 1, "nothing fires on the way up")

	-- Hold: B gets a spell and a Hold. A tap fires on the release, a long hold the Hold.
	ns.SetBind("", "right", "combat", { kind = "spell", id = SEAL })
	ns.SetBind("", "right", "hold", { kind = "spell", id = HEAL })
	MOCK.fired = {}
	MOCK.Triggers(false, false)
	MOCK.Press("PAD2")
	equal(#MOCK.fired, 0, "a layer with a Hold waits: nothing on the press")
	MOCK.Press("PAD2", true)
	equal(MOCK.fired[1], "spell:" .. SEAL, "a quick release: the tap")
	MOCK.fired = {}
	MOCK.Press("PAD2")
	MOCK.UpdateDrivers()
	MOCK.UpdateDrivers()
	MOCK.Press("PAD2", true)
	equal(MOCK.fired[1], "spell:" .. SEAL, "two counts is still a tap")
	MOCK.fired = {}
	MOCK.Press("PAD2")
	for _ = 1, 3 do
		MOCK.UpdateDrivers()
	end
	MOCK.Press("PAD2", true)
	equal(MOCK.fired[1], "spell:" .. HEAL, "held three counts: the Hold")
	local ltB = ns.CrossbarSlot("LT", "right")
	MOCK.actions[ltB] = { "spell", OP }
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", ltB)
	MOCK.fired = {}
	MOCK.Triggers(true, false)
	MOCK.Press("PAD2")
	equal(MOCK.fired[1], "action:" .. ltB, "LT + B has no Hold: it acts on the press, with the game's slot")
	MOCK.Press("PAD2", true)
	MOCK.Triggers(false, false)

	-- X gets only an Out of Combat action: in a fight bare X still does the game's Interact,
	-- with both its down and its up (the game's "click" action alone would send only the up).
	ns.SetBind("", "left", "idle", { kind = "command", name = "TARGETNEARESTFRIEND" })
	check(MOCK.BindingOf("PAD3") ~= nil, "X taken once it has an Out of Combat action")
	MOCK.EnterCombat()
	wipe(gameClicks)
	MOCK.Triggers(false, false)
	MOCK.Press("PAD3")
	equal(gameClicks[1], "GameInteract down", "in a fight X presses the game's Interact down")
	equal(gameClicks[2], nil, "and holds it")
	MOCK.Press("PAD3", true)
	equal(gameClicks[2], "GameInteract up", "and lets go of it on the release")
	MOCK.LeaveCombat()
	MOCK.fired = {}
	Press("PAD3")
	equal(MOCK.fired[1], "macro:/targetfriend", "out of a fight X does its Out of Combat action")
	-- Jump as an action of Padline's own, on a Hold's tap: down and up together on the release.
	ns.SetBind("", "dleft", "combat", { kind = "command", name = "JUMP" })
	ns.SetBind("", "dleft", "hold", { kind = "spell", id = HEAL })
	wipe(gameClicks)
	MOCK.Press("PADDLEFT")
	equal(gameClicks[1], nil, "a Hold's button waits")
	MOCK.Press("PADDLEFT", true)
	equal(table.concat(gameClicks, ", "), "GameJump down, GameJump up", "the tap jumps on the release")
	ns.SetBind("", "dleft", "hold", nil)
	ns.SetBind("", "dleft", "combat", nil)
	ns.SetBind("", "left", "idle", nil)

	-- Clearing a button's Padline actions gives it back to the game.
	ns.SetBind("", "right", "hold", nil)
	ns.SetBind("", "right", "combat", nil)
	equal(MOCK.BindingOf("PAD2"), nil, "B given back to the game")

	-- The other talent group has its own binds.
	MOCK.talentGroup = 2
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED")
	equal(MOCK.BindingOf("PAD1"), nil, "talent group 2: A is the game's")
	MOCK.talentGroup = 1
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED")
	check(MOCK.BindingOf("PAD1") ~= nil, "back to group 1: A taken again")

	SlashCmdList.PADLINE("debug")
	MOCK.EnterCombat()
	Press("PAD1")
	MOCK.Fire("UNIT_SPELLCAST_SENT", "player", "", "", MS)
	MOCK.LeaveCombat()
	contains(ns.LogText(), "press   A · spell " .. MS, "debug: the press is logged")
	contains(ns.LogText(), "cast    sent " .. MS .. " +", "and the time to the cast")
	equal(ns.BindName("LT", "bottom", "ps"), "L2 + Cross", "names follow the controller")
	equal(ns.BindName("LTRT", "p1", "deck"), "L2 + R2 + L4", "the Deck's back buttons")
	GamepadMainActionBarFrame, GameInteract, GameJump = nil, nil, nil
end
