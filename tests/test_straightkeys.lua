-- The game's keys that need the key itself (held list items 7 and 17, the author 11 Dec): Auto Run and
-- the ping key, whose hold opens the game's ping wheel. A macro can't run either, so a button
-- holding one, with nothing else on it in any set, has its key bound straight to the game's
-- command; anywhere else Ping is one press of /ping and Auto Run says why it can't. L3 and R3
-- start with the game's own Auto Run and ping, shown as the game's, as A shows Jump.

local SEAL = 20154

function BeforeLoad()
	MOCK.spells[SEAL] = { "Seal of Righteousness", 135960 }
end

function Run(ns)
	ns.SetOwnTargeting(false)
	local function Bound(key)
		local binding = MOCK.BindingOf(key)
		return binding and (binding.kind == "click" and ("click:" .. binding.target) or binding.target) or nil
	end
	local AUTORUN = { kind = "command", name = "TOGGLEAUTORUN" }
	local PING = { kind = "special", name = "PING" }

	-- The game's own, untouched.
	equal(ns.ButtonAction("", "l3").name, "TOGGLEAUTORUN", "L3: the game's own Auto Run")
	equal(ns.ButtonAction("", "r3").name, "PING", "R3: the game's own ping")
	equal(Bound("PADLSTICK"), nil, "FamiliarPad takes neither: the game's own keys work as ever")
	equal(Bound("PADRSTICK"), nil, "")
	contains(ns.WhereBound(AUTORUN, "l3"), "{l3} (game)", "Binds: Auto Run on L3, the game's")
	local listed = false
	for _, entry in ipairs(ns.SpecialActions()) do
		listed = listed or ns.SameAction(entry.action, AUTORUN)
	end
	check(listed, "Auto Run is a special action")

	-- On a paddle with nothing else: the key itself is the game's command.
	ns.SetBind("", "p1", "combat", AUTORUN)
	equal(Bound("PADPADDLE1"), "TOGGLEAUTORUN", "Auto Run on a paddle: bound straight")
	equal(ns.StraightBound("p1"), "TOGGLEAUTORUN", "and known so")
	ns.SetBind("", "p2", "combat", PING)
	equal(Bound("PADPADDLE2"), "TOGGLEPINGLISTENER", "Ping on a paddle: the game's ping key, its hold the wheel")
	-- Something on another set of that button: no longer straight.
	ns.SetBind("LT", "p2", "combat", { kind = "spell", id = SEAL })
	local button = _G["FamiliarPadButton" .. ns.SPOT.p2.index]
	equal(Bound("PADPADDLE2"), "click:" .. button:GetName(), "LT + that paddle has a spell: FamiliarPad's button")
	contains(button:GetAttribute("n-combat-macrotext") or "", "/ping", "and its Ping is one press of /ping")
	ns.SetBind("LT", "p2", "combat", nil)
	equal(Bound("PADPADDLE2"), "TOGGLEPINGLISTENER", "taken off: straight again")
	-- A Hold on it: not straight either (the press must wait for the release).
	ns.SetBind("", "p1", "hold", { kind = "spell", id = SEAL })
	check(Bound("PADPADDLE1") ~= "TOGGLEAUTORUN", "with a Hold: not straight")
	button = _G["FamiliarPadButton" .. ns.SPOT.p1.index]
	equal(button:GetAttribute("n-combat-macrotext"), "/fpad autorun", "Auto Run there says why it can't")
	ns.SetBind("", "p1", "hold", nil)
	equal(Bound("PADPADDLE1"), "TOGGLEAUTORUN", "Hold gone: straight again")

	-- A face button has the game's crossbar on its trigger sets: never straight.
	ns.SetBind("", "top", "combat", PING)
	button = _G["FamiliarPadButton" .. ns.SPOT.top.index]
	equal(Bound("PAD4"), "click:" .. button:GetName(), "Ping on Y: FamiliarPad's button")
	contains(button:GetAttribute("n-combat-macrotext") or "", "/ping", "one press of /ping")
	ns.SetBind("", "top", "combat", nil)
	ns.SetGameFaceOff("top", false)

	-- The game's own L3 on a button FamiliarPad takes for another set: the same thing as FamiliarPad's.
	ns.SetBind("LT", "l3", "combat", { kind = "spell", id = SEAL })
	button = _G["FamiliarPadButton" .. ns.SPOT.l3.index]
	equal(Bound("PADLSTICK"), "click:" .. button:GetName(), "LT + L3 has a spell: FamiliarPad takes L3")
	equal(button:GetAttribute("n-combat-macrotext"), "/fpad autorun", "L3 alone: Auto Run, saying why it can't")
	ns.SetBind("LT", "l3", "combat", nil)
	equal(Bound("PADLSTICK"), nil, "taken off: the game's own L3 again")

	-- Ping put back on R3, its own: the game's own again, not FamiliarPad's.
	ns.SetBind("", "r3", "combat", { kind = "spell", id = SEAL })
	check(ns.GameFaceOff("r3"), "a spell on R3 takes the game's ping off it")
	ns.SetBind("", "r3", "combat", PING)
	check(not ns.GameFaceOff("r3") and not (ns.GetBind("", "r3") or {}).combat, "Ping put back on R3: the game's own again")
	equal(Bound("PADRSTICK"), nil, "and the key the game's")

	-- Moving the game's own Auto Run off L3 onto a paddle: L3 gives it up.
	ns.SetBind("", "p1", "combat", nil)
	ns.UnbindAction(AUTORUN, { layer = "", spot = "p3", which = "combat" })
	ns.SetBind("", "p3", "combat", AUTORUN)
	check(ns.GameFaceOff("l3"), "Auto Run moved: L3's is off")
	equal(Bound("PADPADDLE3"), "TOGGLEAUTORUN", "and the paddle has it, straight")
	check(Bound("PADLSTICK") ~= nil and Bound("PADLSTICK") ~= "TOGGLEAUTORUN", "L3 is FamiliarPad's, doing nothing")

	-- Ping on a shoulder's set (the author, 12 Dec: his RB + R3 Ping only tapped): the shoulder held alone
	-- makes the key the game's ping key, as Controller Forever's hold pages; let go, FamiliarPad's again.
	ns.SetOwnTargeting(true)
	ns.SetBind("RB", "r3", "combat", PING)
	ns.SetBind("", "r3", "combat", { kind = "spell", id = SEAL })
	local rb = _G["FamiliarPadButton" .. ns.SPOT.rb.index]
	local r3 = _G["FamiliarPadButton" .. ns.SPOT.r3.index]
	equal(rb:GetAttribute("padline-pingkey"), "PADRSTICK", "RB's button knows R3 is Ping on its set")
	equal(Bound("PADRSTICK"), "click:" .. r3:GetName(), "R3 alone: FamiliarPad's button")
	MOCK.Shoulders(false, true)
	MOCK.Press("PADRSHOULDER")
	equal(Bound("PADRSTICK"), "TOGGLEPINGLISTENER", "RB held: R3 is the game's ping key, so its hold opens the wheel")
	MOCK.Shoulders(false, false)
	MOCK.Press("PADRSHOULDER", true)
	equal(Bound("PADRSTICK"), "click:" .. r3:GetName(), "RB let go: FamiliarPad's button again")
	MOCK.Triggers(false, true)
	MOCK.Shoulders(false, true)
	MOCK.Press("PADRSHOULDER")
	equal(Bound("PADRSTICK"), "click:" .. r3:GetName(), "with a trigger held too: nothing bound, that set stays FamiliarPad's")
	MOCK.Shoulders(false, false)
	MOCK.Press("PADRSHOULDER", true)
	MOCK.Triggers(false, false)
	contains(ns.PingWays().RB or "", "the game's ping key while {rb} is held", "the recorder and /fpad check say which way it went")
	local report = ns.CheckReport()
	contains(report, "Ping: ", "/fpad check has a Ping line")
	-- A Hold on that set's R3: the press must wait, so no wheel, and the check says so.
	ns.SetBind("RB", "r3", "hold", { kind = "spell", id = SEAL })
	equal(rb:GetAttribute("padline-pingkey"), nil, "a Hold there: no ping key")
	contains(ns.PingWays().RB or "", "no wheel", "the check says no wheel here")
	ns.SetBind("RB", "r3", "hold", nil)
	ns.SetBind("RB", "r3", "combat", nil)
	ns.SetBind("", "r3", "combat", PING)
	ns.SetOwnTargeting(false)

	-- /fpad autorun says why.
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("autorun")
	contains(MOCK.Printed(), "Auto Run works only on a button with nothing else", "the press explains")
end
