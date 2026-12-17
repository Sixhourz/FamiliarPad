-- Quest Options on the tracker (the author, 16 Dec 12:18 AM CT: "instead of R downpress, can we add it to
-- Triangle Options. If not, Triangle Options should open our own view that adds the other native options").
--
-- The game's Options on a quest ({top}: questobjectivetracker.lua 959085, OnBlockHeaderClick, a
-- MenuUtil.CreateContextMenu built in a local) can't take an entry: an add-on's entry taints the menu,
-- and its close then calls the game's controller code tainted (the bag's More Actions, UI/BagMenu.lua,
-- GAME_FACTS). So, as the bag's Item Menu: {top} on a quest opens a short list of FamiliarPad's own
-- beside it, and {top} again is the game's own Options (Open Quest Details, Open Quest Map, Untrack,
-- Abandon).
--
-- Taking {top}: the spellbook's way (UI/GameBind.lua): while the game's tracker has the pad and its
-- pointer is on a quest (its POI or its name), out of a fight, {top} is bound to FamiliarPad's key
-- button, newest of all, again after every change of the game's controls stack. The rest of the
-- tracker's keys stay the game's.
--
-- Promises:
--  1. {top} on a quest in the tracker opens it beside that quest, out of a fight; titled with the quest.
--  2. Rows: Focus (or Stop Focus: the list stays open), Share in Chat; then All Quests: This Zone First, Focused Quest First
--     (tick boxes), Sort Quests (one of six), Completed Quests (one of three), Objective Done Sound (tick
--     box). {bottom} runs or sets one at once, a setting saved as the settings page's; the D-pad moves and
--     wraps; {right} closes it; a fight closes it.
--  3. A setting changed here sorts the tracker at once (Core/ZoneQuests.lua: the game keeps each quest's
--     block through it, so its pointer stays on the same quest).
--  4. While it shows every pad key but {top} is the list's: {top} reaches the game's footer, its own
--     Options opens on the same quest, and the list closes.
--  5. The look is FamiliarPad's (the Minimap Settings menu's): the game's metal frame and gold glow, the
--     title in the band, UI.ListRow rows, the game's tick box and dropdown dot, the prompt line under.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local Menu = {}
-- Its part and screen (Core/Lifecycle.lua): refused while off and in a fight, closed as a fight starts;
-- every pad key the list's while it shows (screen.Keys).
local part = ns.Part("TrackerMenu")
local screen
UI.TrackerMenu = Menu

local WIDTH, ROW_H, HEAD_H, PAD, HINTS_H = 300, UI.SIZES.smallRow, 20, 10, 26
local BOX, TICK, DOT = "common-dropdown-ticksquare", "common-dropdown-icon-checkmark-yellow",
	"common-dropdown-icon-radialtick-yellow"
local MAX_ROWS = 20

local frame, keys
local state -- { questID, rows, at } while open

local function Word(name, fallback)
	local value = rawget(_G, name)
	return type(value) == "string" and value ~= "" and value or fallback
end

-- {top} while it shows: the game's own Options on the quest (promise 4).
local OPTIONS = Word("CONTEXT_ACTION_LABEL_OPTIONS", "Options")

-- The rows, in their order (promise 2).
local function Rows(questID)
	local Z = ns.ZoneQuests
	local track = rawget(_G, "C_SuperTrack")
	local focused = track and track.GetSuperTrackedQuestID and track.GetSuperTrackedQuestID() == questID
	local rows = {
		{ kind = "focus", text = focused and Word("STOP_SUPER_TRACK_QUEST", "Stop Focus") or Word("SUPER_TRACK_QUEST", "Focus") },
	}
	if rawget(_G, "GetQuestLink") and UI.Chat and UI.Chat.Insert then
		table.insert(rows, { kind = "share", text = Word("SHARE_IN_CHAT", "Share in Chat") })
	end
	local order = {
		{ kind = "head", text = "All Quests" },
		{ kind = "toggle", text = "This Zone First", name = "zoneFirst",
			get = function() return ns.db.tracker.zoneFirst ~= false end, set = function(on) Z.Set("zoneFirst", on) end },
		{ kind = "toggle", text = "Focused Quest First", name = "focusFirst",
			get = function() return ns.db.tracker.focusFirst == true end, set = function(on) Z.Set("focusFirst", on) end },
		{ kind = "head", text = "Sort Quests" },
	}
	for _, row in ipairs(order) do
		table.insert(rows, row)
	end
	for _, choice in ipairs(Z.SORTS) do
		table.insert(rows, { kind = "pick", text = choice[2], name = "sort", value = choice[1] })
	end
	table.insert(rows, { kind = "head", text = "Completed Quests" })
	for _, choice in ipairs(Z.COMPLETED) do
		table.insert(rows, { kind = "pick", text = choice[2], name = "completed", value = choice[1] })
	end
	table.insert(rows, { kind = "toggle", text = "Objective Done Sound", name = "sound",
		get = function() return ns.db.tracker.sound == true end, set = function(on) ns.QuestSound.Set(on) end })
	return rows
end
Menu.Rows = Rows

local function On(row)
	if row.kind == "toggle" then
		return row.get()
	end
	return row.kind == "pick" and ns.db.tracker[row.name] == row.value
end

local function Draw()
	if not state then
		return
	end
	local y = UI.FRAME.top + 4
	for index, widget in ipairs(frame.rows) do
		local row = state.rows[index]
		widget:SetShown(row ~= nil)
		if row then
			local head = row.kind == "head"
			local height = head and HEAD_H or ROW_H
			widget:SetHeight(height)
			widget:ClearAllPoints()
			widget:SetPoint("TOPLEFT", PAD, -y)
			widget:SetPoint("RIGHT", -PAD, 0)
			y = y + height
			widget.text:SetText(row.text)
			local color = head and C.title or C.text
			widget.text:SetTextColor(color[1], color[2], color[3])
			widget.text:ClearAllPoints()
			widget.text:SetPoint("LEFT", (head or row.kind == "focus" or row.kind == "share") and 8 or 32, 0)
			widget.text:SetPoint("RIGHT", -8, 0)
			widget.box:SetShown(row.kind == "toggle")
			widget.tick:SetShown(row.kind == "toggle" and On(row) and true or false)
			widget.dot:SetShown(row.kind == "pick" and On(row) and true or false)
			UI.ListRowOn(widget, index == state.at)
		end
	end
	frame.base = y + 6 + HINTS_H + UI.FRAME.bottom
	frame:SetHeight(frame.base)
	UI.Fit(frame, "trackermenu", WIDTH, frame.base) -- (UI/Fit.lua: the one sizing rule)
	UI.PieceHints(frame.hintBar, frame.hintTexts,
		{ { "bottom", Word("SELECT", "Select") }, { "top", OPTIONS },
			{ "right", Word("BACK", "Back") } })
end

-- Beside the tracker, on its left, at the quest's top (read only).
local function Place(block)
	frame:ClearAllPoints()
	local tracker = ns.Game.Tracker()
	local left = tracker and tracker.GetLeft and tracker:GetLeft()
	local blockLeft = block and block.GetLeft and block:GetLeft()
	if left and blockLeft then
		frame:SetPoint("TOPRIGHT", block, "TOPLEFT", left - blockLeft - 12, 0)
	elseif left then
		frame:SetPoint("TOPRIGHT", tracker, "TOPLEFT", -12, 0)
	else
		frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -320, -260)
	end
end

function Menu.IsOpen()
	return frame ~= nil and frame:IsShown() and state ~= nil
end

function Menu.Close(why)
	if not Menu.IsOpen() then
		return
	end
	state = nil
	frame:Hide()
	ns.Log("ui", "quest options: closed (%s)", why or "")
	if UI.GameBind then
		UI.GameBind.Refresh() -- ({top} is FamiliarPad's again on a quest)
	end
end

local function Run()
	local row = state and state.rows[state.at]
	if not row or row.kind == "head" then
		return
	end
	local questID = state.questID
	if row.kind == "focus" then
		local track = rawget(_G, "C_SuperTrack")
		local on = track.GetSuperTrackedQuestID and track.GetSuperTrackedQuestID() == questID
		track.SetSuperTrackedQuestID(on and 0 or questID)
		ns.Log("ui", "quest options: %s %s", on and "Stop Focus" or "Focus", tostring(questID))
		-- (The list stays open, its row now the other way round: closed, the next {bottom} reached the
		-- game's own Focus on the quest's picture and turned the focus off again, the author's log 17 Dec.)
		row.text = on and Word("SUPER_TRACK_QUEST", "Focus") or Word("STOP_SUPER_TRACK_QUEST", "Stop Focus")
		UI.Sound("tab")
		Draw()
		return
	elseif row.kind == "share" then
		Menu.Close("Share in Chat")
		local link = GetQuestLink(questID)
		if link then
			UI.Chat.Insert(link)
		end
		return
	elseif row.kind == "toggle" then
		row.set(not row.get())
	else
		ns.ZoneQuests.Set(row.name, row.value)
	end
	UI.Sound("tab")
	Draw()
end

-- The next row that isn't a heading, up or down, wrapping.
local function Step(from, by)
	local count = #state.rows
	local at = from
	for _ = 1, count do
		at = (at - 1 + by) % count + 1
		if state.rows[at].kind ~= "head" then
			return at
		end
	end
	return from
end

local function Pad(spot)
	if not state then
		return
	end
	if spot == "up" or spot == "down" then
		state.at = Step(state.at, spot == "up" and -1 or 1)
		UI.Sound("move")
		Draw()
	elseif spot == "bottom" then
		Run()
	elseif spot == "right" then
		UI.Sound("close")
		Menu.Close("Back")
	end
end
Menu.Pad = Pad

local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(frame)
	UI.Name(frame, "trackermenu")
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetSize(WIDTH, 200)
	frame:SetClampedToScreen(true)
	frame:Hide()
	UI.Background(frame, C.window)
	UI.GameFrame(frame)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		frame.glow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
		frame.glow:SetAtlas("gamepad-uiframemetal-focus")
		frame.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		frame.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
	end
	local band = CreateFrame("Frame", nil, frame)
	band:SetAllPoints()
	band:SetFrameLevel(frame:GetFrameLevel() + 25)
	frame.title = UI.BandTitle(UI.Text(band, "GameFontNormal", C.title))
	frame.title:SetPoint("LEFT", frame, "TOPLEFT", PAD + 4, -UI.FRAME.top / 2)
	local boxed, ticked, dotted = UI.HasArt(BOX), UI.HasArt(TICK), UI.HasArt(DOT)
	frame.rows = {}
	for index = 1, MAX_ROWS do
		local row = UI.ListRow(frame, "trackermenu.row", ROW_H)
		row.box = row:CreateTexture(nil, "ARTWORK")
		row.box:SetSize(16, 16)
		row.box:SetPoint("LEFT", 8, 0)
		row.tick = row:CreateTexture(nil, "OVERLAY")
		row.tick:SetSize(16, 16)
		row.tick:SetPoint("CENTER", row.box)
		row.dot = row:CreateTexture(nil, "OVERLAY")
		row.dot:SetSize(12, 12)
		row.dot:SetPoint("CENTER", row.box)
		if boxed then
			row.box:SetAtlas(BOX)
		else
			UI.Fill(row.box, C.edge)
		end
		if ticked then
			row.tick:SetAtlas(TICK)
		else
			UI.Fill(row.tick, C.title)
			row.tick:SetSize(8, 8)
		end
		if dotted then
			row.dot:SetAtlas(DOT)
		else
			UI.Fill(row.dot, C.title)
			UI.Round(row, row.dot)
		end
		row.text = UI.Text(row, "GameFontHighlight", C.text)
		row.text:SetJustifyH("LEFT")
		row.text:SetWordWrap(false)
		row.text.padlineMayCut = true
		UI.Mouse.Click(row, function()
			if state and state.rows[index] then
				state.at = index
				Run()
			end
		end)
		frame.rows[index] = row
	end
	local hints = CreateFrame("Frame", nil, frame)
	UI.Name(hints, "trackermenu.hints")
	hints:SetPoint("BOTTOMLEFT", 6, UI.FRAME.bottom)
	hints:SetPoint("BOTTOMRIGHT", -6, UI.FRAME.bottom)
	hints:SetHeight(HINTS_H)
	hints:SetWidth(WIDTH - 12)
	hints.rowHeight, hints.leftPad = HINTS_H, 8
	hints.grow = function(extra)
		frame:SetHeight((frame.base or frame:GetHeight()) + extra)
	end
	frame.hintBar, frame.hintTexts = hints, {}
	-- The pad: every key but {top} is the list's while it is open (UI.PadKeys, as the bag's Item Menu):
	-- {top} reaches the game's footer, its Options (promise 4).
	keys = CreateFrame("Button", "FamiliarPadTrackerMenu", UIParent, "SecureActionButtonTemplate")
	keys:RegisterForClicks("AnyDown")
	keys:Hide()
	screen.Keys(frame, keys, "bottom", Pad, { top = true })
end

-- Opens it on the quest the tracker's pointer is on (promise 1). The owner refuses it in a fight or while
-- off (screen.Open).
local function OpenNow()
	local questID, block = ns.Game.PointedQuest()
	if not questID then
		return false
	end
	if not frame then
		Make()
	end
	state = { questID = questID, rows = Rows(questID), at = 1 }
	local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
	frame.title:SetText(title or ns.GameText("TRACKER_HEADER_QUESTS", "Quests"))
	Place(block)
	frame:Show()
	Draw()
	UI.Sound("open")
	ns.Log("ui", "quest options: open on %s (%s)", tostring(title), tostring(questID))
	return true
end
screen = part.Screen({ name = "Quest Options", Open = OpenNow, Close = function(why) Menu.Close(why) end,
	IsOpen = function() return Menu.IsOpen() end })
Menu.Open = screen.Open

-- Whether {top} is FamiliarPad's now (UI/GameBind.lua asks on every change of the game's stack): the
-- tracker's pointer on a quest.
function Menu.Wanted()
	if not (ns.db and part.on) or InCombatLockdown() or Menu.IsOpen() then
		return false
	end
	return ns.Game.PointedQuest() ~= nil
end

-- The game's controls stack changed while open: its Options came up ({top}) or the tracker let go of the
-- pad (Back), and the list goes; else its keys go on top again (UI.PadKeys, newest).
function Menu.StackChanged()
	if not Menu.IsOpen() or InCombatLockdown() then
		return
	end
	if not ns.Game.TrackerHasPad() then
		Menu.Close("the game's Options or another window took the controller")
		return
	end
	frame:Hide()
	frame:Show() -- (UI.PadKeys binds again on show: newest of all)
	Draw()
end

-- (For the tests.)
function Menu.State() return state end
function Menu.Frame() return frame end
