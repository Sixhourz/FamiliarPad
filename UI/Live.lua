-- Live preview (the author picked, 8 Dec): a setting whose change shows on the screen itself is
-- shown there, on the real bar, ring, cast bar or nameplates, and not as a drawing in a box. A
-- page with such settings says so with page.live, and opens docked: the window as one column
-- down a side of the screen (UI/Shell.lua, UI/Rows.lua), for the whole page, so nothing jumps
-- about as the rows are walked.
--
--   page.live = {
--     side = "left" or "right",     where the window docks: the side away from what changes
--     note = "text",                the line under About this setting
--     Start = fn(page),             the page shows: get the real thing on screen (a test cast,
--     Stop = fn(page),              a ring held open, the bar playing its layer change); undo it
--     Target = fn() frame or nil,   the frame to mark as Live (nil: nothing to mark, the
--   }                               nameplates around the player or the feel of the camera)
--
-- The mark is a light edge round the real thing and a tag over it, "Live · Layout: Row", that
-- follows the row picked. It is the text colour, never gold (redesign group 1: gold is only
-- where you are, so two gold edges would read as two focuses). It belongs to the thing it marks, so it hides and moves with it.
-- Nothing here runs in a fight: the window closes when one starts.
--
-- Before and after, one setting at a time (board LiveBeforeAfter, the author OK'd 11 Dec 10:41 PM; his
-- words, 5:16 PM: "when you toggle something, you need a before and after"):
--   1. Only the row picked moves: page.live.Focus(row) narrows the preview to its part, and
--      page.live.Play(row) plays that part again every 1.5 s.
--   2. A Watch mark rings that part and names it: page.live.Watch(row) gives { region, words }.
--   3. On a row whose change is in a motion or a time (Live.TurnsOn: row.time, row.turns or the
--      page's live.turns; the author, 13 Dec), once the value is changed, Before (the value when the
--      row was picked) and Now take turns, 1.5 s each, and the tag says which. Any other change shows
--      at once and stays. Leaving the row, the page or the window, logging out,
--      always puts Now back: nothing swapped is ever saved.
--   4. A time under half a second (row.time) plays four times slower and the tag says Slow ×4
--      (Live.Stretch, read by what plays it). Only the preview is slowed.
--   page.live.Changed(row): the row's value changed; a preview drawn from the settings draws again
--   (the sample nameplates: the author's game, 13 Dec, "Changing the look settings doens't update").
--   page.live.beforeAfter = false: a page whose rows can't take turns (Camera: you can't feel two
--   values at once; Interact: its switch moves a pick onto a button).
--   Target(row) is told the row picked, so the mark can follow the part of the screen it changes.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. Off, a preview under way puts Now back, as at a log out.)
local part = ns.Part("LivePreview")
local UI = ns.UI
local C = UI.COLOR

local Live = {}
UI.Live = Live

local mark -- the edge and its tag
local showing -- the page whose live preview runs

local function Try(what, fn, ...)
	local ok, problem = pcall(fn, ...)
	if not ok then
		ns.Log("error", "live %s: %s", what, tostring(problem))
	end
end

local function MakeMark()
	mark = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(mark, "live.mark", "overhang")
	mark:SetFrameStrata("HIGH")
	mark.lines = { UI.Line(mark, "TOP"), UI.Line(mark, "BOTTOM"), UI.Line(mark, "LEFT"), UI.Line(mark, "RIGHT") }
	for _, line in ipairs(mark.lines) do
		UI.Fill(line, C.text)
		if line:GetHeight() == 1 then line:SetHeight(2) else line:SetWidth(2) end
	end
	mark.tag = CreateFrame("Frame", nil, mark)
	UI.Name(mark.tag, "live.tag", "overhang")
	mark.tag:SetHeight(20)
	mark.tag:SetPoint("BOTTOMLEFT", mark, "TOPLEFT", 0, 2)
	UI.Background(mark.tag, C.box)
	UI.Outline(mark.tag, 1, C.text)
	mark.text = UI.Text(mark.tag, "GameFontNormalSmall", C.text)
	mark.text:SetPoint("LEFT", 8, 0)
	mark.text:SetWordWrap(false)
	mark:Hide()
	UI.AddRoot(mark, true)
end

-- Puts the mark round a frame (nil takes it away). The mark is the frame's own child, so it
-- shows only while the frame does.
function Live.Mark(target, text)
	if not mark then
		if not target then
			return
		end
		MakeMark()
	end
	mark.target = target
	if not target then
		mark:Hide()
		mark:SetParent(ns.Layer)
		return
	end
	mark:SetParent(target)
	mark:SetFrameStrata(text and "FULLSCREEN" or "HIGH") -- (Quick Bind's is over the lit bar)
	mark:ClearAllPoints()
	mark:SetPoint("TOPLEFT", target, "TOPLEFT", -8, 8)
	mark:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 8, -8)
	mark:Show()
	-- (With its own words: the same mark for something that isn't a live setting, as Quick
	-- Bind's button picked.)
	if text then
		mark.text:SetText(text)
		mark.tag:SetWidth(math.floor((mark.text:GetStringWidth() or 60) + 16))
	end
end

local Watch -- (below)

-- What the tag says: "Live", then the row picked and its value.
function Live.Label(page, text)
	if page ~= showing then
		return
	end
	-- (A change may have made the thing to mark, or swapped it: ask again.)
	local row = page.rows and page.rows[page.selected or 1]
	local target = page.live.Target and page.live.Target(row) or nil
	if target ~= (mark and mark.target) then
		Live.Mark(target)
	end
	if UI.FitDocked then
		UI.FitDocked(page) -- (the piece may have moved or grown: the docked window keeps clear)
	end
	if not mark then
		return
	end
	text = "Live" .. (text and (" · " .. text) or "")
	mark.text:SetText(text)
	mark.tag:SetWidth(math.floor((mark.text:GetStringWidth() or 60) + 16))
end

function Live.Start(page)
	if showing == page or not page.live then
		return
	end
	Live.Stop()
	showing = page
	if page.live.Start then
		Try("start", page.live.Start, page)
	end
	local row = page.rows and page.rows[page.selected or 1]
	Live.Label(page, row and (row.label .. ": " .. UI.RowValue(row)) or nil)
	Live.Row(page, row)
	ns.Log("ui", "live: %s%s", page.section, page.tab and (" › " .. page.tab) or "")
end

function Live.Stop()
	local page = showing
	if not page then
		return
	end
	Live.Leave()
	showing = nil
	Live.Mark(nil)
	if page.live.Stop then
		Try("stop", page.live.Stop, page)
	end
end

function Live.Showing()
	return showing
end

function Live.MarkFrame()
	return mark
end

-- Before and after ------------------------------------------------------------------------------

local SWAP = 1.5 -- seconds each of Before and Now
local SLOW, SHORT = 4, 0.5 -- a time under SHORT plays SLOW times slower
local TAKES_TURNS = { toggle = true, choice = true, slider = true }
local current -- { page, row, before, now, phase = "now" or "before", get / set = the row's own while Before shows }
local Unshadow
local ticker

local function Same(a, b)
	if type(a) == "number" and type(b) == "number" then
		return math.abs(a - b) < 1e-6
	end
	return a == b
end

-- The row's value as words, for a value it may not hold now.
local function ValueOf(row, value)
	local get = row.get
	row.get = function() return value end
	local ok, text = pcall(UI.RowValue, row)
	row.get = get
	return ok and text or tostring(value)
end

-- Before and Now take turns only where the change is in something that moves or waits, and so can't be
-- seen by looking once (the author, 13 Dec: "we dont need a befoer and after animation thing for every
-- live preview, only on ones that have some sort of timer or animation"): a time (row.time), a row
-- marked row.turns, or every row of a page whose live.turns is true. Any other change shows at once
-- and stays.
local function TurnsOn(page, row)
	return row and page.live.beforeAfter ~= false and (row.time or row.turns or page.live.turns == true)
		and TAKES_TURNS[row.kind] and row.set and row.get and not row.noTurns and true or false
end
Live.TurnsOn = TurnsOn

-- The row's own get and set back.
Unshadow = function(row, which)
	which = which or current
	if which and which.get then
		row.get, row.set = which.get, which.set
		which.get, which.set = nil, nil
	end
end

-- Puts a value on the screen without it being the row's: the row still reads Now meanwhile.
local function Show(value)
	local row = current.row
	if value == nil or Same(value, current.now) then
		local set = current.set or row.set
		Unshadow(row)
		Try("now", set, current.now)
		current.phase = "now"
	else
		local set = current.set or row.set
		if not current.get then
			-- (While Before shows, the row reads Now, and a change made meanwhile is a change from
			-- Now: its set first puts the row back as it was.)
			current.get, current.set = row.get, row.set
			local now, own = current.now, current
			row.get = function() return now end
			row.set = function(changed)
				Unshadow(row, own)
				own.phase = "now"
				return own.realSet(changed)
			end
			current.realSet = set
		end
		Try("before", set, value)
		current.phase = "before"
	end
end

-- Whether the preview is slowed now: the row picked is a time under half a second.
function Live.Stretch()
	if not (showing and current and current.row and current.row.time) then
		return 1
	end
	local value = current.phase == "before" and current.before or current.now
	return type(value) == "number" and value > 0 and value < SHORT and SLOW or 1
end

local function Tag()
	local row = current.row
	local changed = not Same(current.before, current.now) and TurnsOn(current.page, row)
	local value = current.phase == "before" and current.before or current.now
	local head = not changed and "Live" or (current.phase == "before" and "Before" or "Now")
	local text = head .. " · " .. row.label .. ": " .. ValueOf(row, value)
	if Live.Stretch() > 1 then
		text = text .. " · Slow ×" .. SLOW
	end
	if mark and mark.target then
		mark.text:SetText(text)
		mark.tag:SetWidth(math.floor((mark.text:GetStringWidth() or 60) + 16))
	end
	return text
end
Live.Tag = function() return current and Tag() or nil end

local function Play()
	if current and current.page.live.Play then
		Try("play", current.page.live.Play, current.row)
	end
end

-- Every 1.5 s: Before and Now change places (once the value has changed), then the part plays.
local function Turn()
	if not (showing and current) then
		return
	end
	if not Same(current.before, current.now) and TurnsOn(current.page, current.row) then
		Show(current.phase == "now" and current.before or nil)
	end
	Tag()
	Play()
end

-- Back to Now, the row's own get again, the part let go.
function Live.Leave()
	if ticker then
		ticker:Cancel()
		ticker = nil
	end
	if not current then
		return
	end
	if current.phase == "before" or current.get then
		Show(nil)
	end
	local page = current.page
	current = nil
	if page.live.Focus then
		Try("focus", page.live.Focus, nil)
	end
	Watch(nil)
end

-- The row picked, or its value changed (UI/Rows.lua's Describe on a live view).
function Live.Row(page, row)
	if page ~= showing then
		return
	end
	if not current or current.row ~= row then
		Live.Leave()
		if not row then
			return
		end
		local value = row.get and row.get()
		current = { page = page, row = row, before = value, now = value, phase = "now" }
		if page.live.Focus then
			Try("focus", page.live.Focus, row)
		end
		ticker = part.Ticker(SWAP, Turn)
		Play()
	else
		-- (A change: Now is what the row holds; the screen shows Now first.)
		local get = current.get or row.get
		local value = get and get()
		if not Same(value, current.now) then
			Unshadow(row)
			current.now = value
			current.phase = "now"
			if page.live.Changed then
				Try("changed", page.live.Changed, row)
			end
			Play()
		end
	end
	local region, words
	if page.live.Watch then
		local ok, a, b = pcall(page.live.Watch, row)
		if ok then
			region, words = a, b
		end
	end
	Watch(region, words)
	Tag()
	-- (The gold line may follow the row picked: Live.Start comes after the page drew it.)
	if page.liveNote then
		local note = Live.Note(page, row)
		if note then
			page.liveNote:SetText(note)
		end
	end
end

-- Why a row has nothing to show on the screen, or nil (the author, 12 Dec: "These also have no effect
-- for live preview. Nothing happens"). Every row of a live page either shows its own change (its
-- page's Watch rings the part that changes, or a sample plays) or says here, plainly, why it
-- can't: row.noPreview, or the page's live.noPreview, a string or a function of the row.
-- tests/test_livepreview.lua fails on a row with neither.
function Live.NoPreview(page, row)
	local why = row and row.noPreview
	if why == nil and page and page.live then
		why = page.live.noPreview
	end
	if type(why) == "function" then
		local ok, text = pcall(why, row)
		why = ok and text or nil
	end
	return why
end

-- The gold line for a row: why it has nothing to show, else the page's note.
function Live.Note(page, row)
	local why = Live.NoPreview(page, row)
	if why then
		return "Live: " .. why
	end
	local note = page.live and page.live.note
	if type(note) == "function" then
		local ok, text = pcall(note)
		note = ok and text or nil
	end
	return note
end

function Live.Current()
	return current
end

-- The Watch mark: only the part's name, "Watch: ...", under the part that moves. No box or glow round it
-- (the author, 12 Dec 5:43 PM CT: "drop the gold live watch mark ... This can be for everything"; the white
-- box went before it, 5:11 PM).
local watch
Watch = function(region, words)
	if not region then
		if watch then
			watch:Hide()
		end
		return
	end
	if not watch then
		watch = CreateFrame("Frame", nil, ns.Layer)
		UI.Name(watch, "live.watch", "overhang")
		watch.text = UI.Text(watch, "GameFontNormalSmall", C.text)
		watch.text.keySize = 16
		watch.text:SetPoint("TOPLEFT", watch, "BOTTOMLEFT", 0, -4)
		watch.text:SetWordWrap(false)
	end
	-- (A texture or a text can't hold the frame the name hangs from: its frame does.)
	local parent = region.CreateTexture and region or region:GetParent()
	watch:SetParent(parent)
	watch:SetFrameStrata("FULLSCREEN")
	watch:ClearAllPoints()
	watch:SetPoint("TOPLEFT", region, "TOPLEFT", -4, 4)
	watch:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", 4, -4)
	watch.text:SetText("Watch: " .. (words or ""))
	watch:Show()
end
function Live.WatchFrame()
	return watch
end

-- (A /reload or log out mid-turn: Now goes back before the game saves.)
part.On("PLAYER_LOGOUT", function() Live.Leave() end)
function part.Disable()
	Live.Leave()
end
