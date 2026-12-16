-- What's New: one-time hints where the player meets each new thing (the author, 15 Dec 10:34 PM CT, "Yes: one
-- screen, hints later"; spec doc "First launch: one question, the rest where you meet it"; board
-- SetupFirstRun). The first launch asks only for the controller (UI/Setup.lua); each thing FamiliarPad
-- adds is said once, the first time the player meets it in the game, on the plate (UI/FirstSteps.lua).
--
-- Promises:
--  1. One list, ns.HINTS, feeds the plate, Home's What's New row and Help's row (rule 9).
--  2. A hint is owed only from its real thing (the bag opened with the Item Menu On, the bank or Send
--     Mail opened with Quick Moves On, a nameplate of FamiliarPad's in view, the spellbook opened,
--     FamiliarPad's window opened), and shows once per account, ticked as it shows. Met where its line
--     would be untrue (the switch Off, BagPad on), it is ticked and never shown.
--  3. It waits, never dropped, while a fight, a vehicle, a cinematic, Edit Mode or a window is over its
--     place, and shows at the next clear moment.
--  4. It only says: no button, no bind, no setting. It fades after about 10 seconds or the next press.
--  5. Hide (Home's {left}) ends them, row and plate; Help's What's New brings them back.
-- Progress is per account (FamiliarPadDB.hints).

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. With it off nothing is met.)
local part = ns.Part("Hints")

local Hints = {}
ns.Hints = Hints

ns.defaults.hints = {
	seen = {}, -- key -> true: shown in the game (ticked)
	owed = {}, -- key -> true: met, waiting for a clear moment
	hidden = false, -- (Home's Hide)
	allShown = false, -- (Home has shown "4 of 4" once; then the row is Next)
}

Hints.SHOW = 10 -- (seconds on the screen, unless a press comes first; the author, 16 Dec: "What's new should be 10 seconds")

-- key, name (the plate's title and Home's chip), line, page (Home's Show Me), where: "bag" beside the
-- game's bag, else the top centre; lines: the line by the place it was met (Hints.Met's place).
-- Bags and Bank and Mail name what a press does there, not the look (the author, 15 Dec: the bag's look
-- barely changed, so a line about it tells the player nothing; board SetupFirstRun).
ns.HINTS = {
	{ key = "bags", name = "Bags", where = "bag", page = { "Interface", "Bags" },
		line = "{top} on an item: Quick Bind, Split Stack, Inspect and more." },
	{ key = "bankmail", name = "Bank and Mail", page = { "Interface", "Bags" },
		line = "{left} on an item: To Bank.",
		lines = { bank = "{left} on an item: To Bank.", mail = "{left} on an item: Attach." } },
	{ key = "plates", name = "Nameplates", page = { "Interface", "Nameplates" },
		line = "FamiliarPad's, with quest marks. The game's: Interface › Nameplates." },
	{ key = "anybutton", name = "Any Button", page = { "Keybindings", "All Actions" },
		line = "Any spell, item or ring can go on any button. {left} Quick Bind." },
	{ key = "rings", name = "Rings", page = { "Rings", "Rings" },
		line = "Many spells on one button: Rings." },
}
local INDEX = {}
for index, hint in ipairs(ns.HINTS) do
	hint.index = index
	INDEX[hint.key] = hint
end
function Hints.Get(key)
	return INDEX[key]
end

local function Saved()
	ns.db.hints = ns.db.hints or {}
	local saved = ns.db.hints
	saved.seen = saved.seen or {}
	saved.owed = saved.owed or {}
	return saved
end
Hints.Saved = Saved

function Hints.Count()
	local count = 0
	for _, hint in ipairs(ns.HINTS) do
		if Saved().seen[hint.key] then
			count = count + 1
		end
	end
	return count
end
function Hints.AllSeen()
	return Hints.Count() == #ns.HINTS
end
function Hints.CountText()
	return ("Seen in the game: %d of %d"):format(Hints.Count(), #ns.HINTS)
end

local function Changed(why)
	ns.Log("ui", "hints: %s · %s", why, Hints.CountText())
	ns.Send("HINTS_CHANGED", why)
end

-- The thing was met in the game: its hint is owed (once). place: which of the hint's lines (its lines).
function Hints.Met(key, place)
	local saved = Saved()
	if not INDEX[key] or saved.seen[key] or saved.owed[key] or saved.hidden then
		return false
	end
	saved.owed[key] = place or true
	Changed("met " .. key .. (place and (" at the " .. place) or ""))
	return true
end

-- Met where its line would be untrue (the item menu Off, BagPad's own on {top}): ticked, never shown.
function Hints.Skip(key)
	local saved = Saved()
	if not INDEX[key] or saved.seen[key] or saved.hidden then
		return false
	end
	saved.seen[key] = true
	saved.owed[key] = nil
	Changed("skipped " .. key)
	return true
end

-- The line it says, for where it was met.
function Hints.LineOf(hint)
	local place = Saved().owed[hint.key]
	return hint.lines and hint.lines[place] or hint.line
end

-- The hint owed first, in the list's order; nil when none is.
function Hints.Next()
	local saved = Saved()
	if saved.hidden then
		return nil
	end
	for _, hint in ipairs(ns.HINTS) do
		if saved.owed[hint.key] and not saved.seen[hint.key] then
			return hint
		end
	end
	return nil
end

-- The plate shows it: ticked, owed no more.
function Hints.Shown(key)
	local saved = Saved()
	saved.seen[key] = true
	saved.owed[key] = nil
	Changed("shown " .. key)
end

function Hints.Hide()
	Saved().hidden = true
	Changed("hidden")
end
function Hints.Unhide()
	local saved = Saved()
	saved.hidden, saved.allShown = false, false
	Changed("back")
end

-- Help's words for them.
function Hints.About()
	local names = {}
	for _, hint in ipairs(ns.HINTS) do
		table.insert(names, hint.name)
	end
	return "What FamiliarPad adds, each said once where you meet it: " .. table.concat(names, ", ") .. "."
end

---------------------------------------------------------------------------
-- The real things (promise 2). Nothing here acts on them.

-- What a press of FamiliarPad's does in the bag, at the bank or the mail: said only while it is so
-- (the switch On and BagPad, which has its own keys there, off); else ticked, never shown.
local function BagPad()
	return ns.UI.BagMenu and ns.UI.BagMenu.BagPadOn()
end
-- The game's bag opened (UI/GameBags.lua): {top}'s Item Menu.
part.Listen("BAG_SHOWN", function()
	if ns.db.bagItemMenu ~= false and not BagPad() then
		Hints.Met("bags")
	else
		Hints.Skip("bags")
	end
end)
-- The bank, or the mailbox's Send Mail: {left}'s Quick Moves, once, whichever comes first.
local function BankMail(place)
	if ns.db.bagQuickMoves ~= false and not BagPad() then
		Hints.Met("bankmail", place)
	else
		Hints.Skip("bankmail")
	end
end
part.On("BANKFRAME_OPENED", function()
	BankMail("bank")
end)
local mailHooked
local function HookMail()
	local send = rawget(_G, "SendMailFrame")
	if not mailHooked and type(send) == "table" and send.HookScript then
		mailHooked = true
		part.HookScript(send, "OnShow", function()
			BankMail("mail")
		end)
	end
end
part.On("MAIL_SHOW", function()
	HookMail()
	local send = rawget(_G, "SendMailFrame")
	if type(send) == "table" and send.IsVisible and send:IsVisible() then
		BankMail("mail")
	end
end)
-- One of FamiliarPad's nameplates in view: the game's plates with FamiliarPad's start values or its
-- quest marks.
part.On("NAME_PLATE_UNIT_ADDED", function()
	local plates, marks = ns.db.nameplates, ns.db.questMarks
	if (plates and plates.started) or (marks and marks.show) then
		Hints.Met("plates")
	end
end)
-- The game's spellbook opened (UI/GameBind.lua).
part.Listen("SPELLBOOK_SHOWN", function()
	Hints.Met("anybutton")
end)
-- FamiliarPad's window opened (UI/Shell.lua): said once it closes, the window being over the place.
part.Listen("WINDOW_OPENED", function()
	Hints.Met("rings")
end)
