-- Targeting › Targeting Buttons (the author, 10 Dec: "It was never explained what these buttons do ...
-- This is L1 sets"). Redesign group 7b, board G7Targeting, overseer's review 11 Dec.
--
-- Scope. A read-only page: what each shoulder does tapped, and every button of the L1, the R1 and
-- the L1 + R1 sets, with the game's own name for its action, read from the binds as they are now
-- (ns.CombatAction: FamiliarPad's defaults, Core/Targeting.lua, and what you put there). Yours marks a
-- button changed from FamiliarPad's start; Game's marks the game's own hold of both shoulders (the
-- camera, Core/Zoom.lua). Nothing to step through: Triangle opens Quick Bind to change one. The
-- same list (UI.TargetingButtons, one widget) shows on the setup guide's Targeting page, and Help
-- has a row that opens this tab.
--
-- Promises.
--  1. Every button listed is what a press does now, from the binds; a button with nothing on it
--     isn't listed.
--  2. A button the player changed says Yours; nothing else is marked but the game's own camera.
--  3. A button is named as its picture, the D-pad by its direction's picture (rule 8).
--  4. FamiliarPad's Targeting off: the page says so and lists nothing (the game's own bars then).
--  5. The page passes the layout check at every size, every button of every set bound.
--
-- Done when seen in the game: Targeting › Targeting Buttons lists L1 tapped Target Nearest Friend,
-- R1 tapped Target Nearest Enemy, L1 held with Cross Target Self and the D-pad's four party
-- members; R1 + Cross shows Yours once changed in Quick Bind. Triangle opens Quick Bind.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local SPOTS = { "bottom", "left", "right", "top", "up", "dright", "down", "dleft" }
local LINE_H = S.smallRow
local KEY_W = 48 -- (one picture: the stick's direction is in the name)
local TAG_GAP = 8
local ROW_KEY, KEY_SIZE = 20, UI.FOLD_ICON -- (a row's picture; a heading's, inside the bar)
local HEAD_H = UI.FOLD_BAR

-- The groups, from the binds: { title, lines = { { keys, name, tag } } }, and which column each goes in.
function UI.TargetingGroups()
	if not ns.OwnTargeting() then
		return {}
	end
	local function Line(keys, action, tag)
		return { keys = keys, name = ns.ActionText(action), tag = tag or (not action.default and "Yours" or nil) }
	end
	local groups = {}
	-- (Columns: L1's and R1's sets on the left, tapped and L1 + R1, with the camera, on the right:
	-- every button of every set bound still fits at 1280x800.)
	local tapped = { title = "Tapped", lines = {}, column = 2 }
	for _, spot in ipairs({ "lb", "rb" }) do
		local action = ns.CombatAction("", spot)
		if action then
			table.insert(tapped.lines, Line("{" .. spot .. "}", action))
		end
	end
	table.insert(groups, tapped)
	local both
	for _, set in ipairs({ { "LB", "{lb} Held", 1 }, { "RB", "{rb} Held", 1 }, { "LBRB", "{lb} + {rb} Held", 2 } }) do
		local group = { title = set[2], lines = {}, column = set[3] }
		for _, spot in ipairs(SPOTS) do
			local action = ns.CombatAction(set[1], spot)
			if action then
				table.insert(group.lines, Line("{" .. spot .. "}", action))
			end
		end
		table.insert(groups, group)
		both = group
	end
	-- (Walk Group Frames on its own hold, Core/GroupWalk.lua: only while it is on no button.)
	if ns.GroupWalkPlace and select(3, ns.GroupWalkPlace()) then
		table.insert(groups, { title = "{lt} + {lb} Held", column = 2,
			lines = { Line("{dpad}", { kind = "special", name = "GROUPWALK", default = true }) } })
	end
	-- (The game's own hold of both shoulders, done by Core/Zoom.lua, in the same set: one heading
	-- for L1 + R1, Game marks what is the camera's. A stick bound on L1 + R1 is yours instead.
	-- The stick's direction goes with the name, so every row's picture sits in one column.)
	local function Special(name)
		return { kind = "special", name = name, default = true }
	end
	local zoomIn, zoomOut = Line("{rstick}", Special("ZOOMIN"), "Game"), Line("{rstick}", Special("ZOOMOUT"), "Game")
	zoomIn.name, zoomOut.name = zoomIn.name .. " (up)", zoomOut.name .. " (down)"
	table.insert(both.lines, zoomIn)
	table.insert(both.lines, zoomOut)
	for _, each in ipairs({ { "l3", "CENTERCAMERA" }, { "r3", "FLIPCAMERA" } }) do
		local mine = ns.CombatAction("LBRB", each[1])
		table.insert(both.lines, mine and Line("{" .. each[1] .. "}", mine) or Line("{" .. each[1] .. "}", Special(each[2]), "Game"))
	end
	return groups
end

-- The list, in one column or two: UI.TargetingButtons(parent, { width, columns }). :Refresh()
-- reads the binds again; .height is how tall it drew.
function UI.TargetingButtons(parent, options)
	local list = { lines = {}, headings = {}, columns = options.columns or 2 }
	local frame = CreateFrame("Frame", nil, parent)
	UI.Name(frame, "targetingbuttons")
	list.frame = frame
	local gap = S.pad
	local width = list.columns == 2 and math.floor((options.width - gap) / 2) or options.width
	frame:SetSize(options.width, 10)
	list.empty = UI.Text(frame, "GameFontHighlight", C.muted)
	list.empty:SetPoint("TOPLEFT")
	list.empty:SetWidth(options.width)
	list.empty:SetJustifyH("LEFT")
	list.empty:SetText("Needs FamiliarPad's Targeting (Targeting Options tab). Off, {lb} and {rb} are the game's own targeting bars.")
	-- A set's heading: the game's section bar (as Keybindings › Binds' sections), its pictures in the
	-- rows' picture column and on one centre line with its words (the author, 11 Dec: "headers are
	-- aligned bad").
	local function Heading(index)
		local heading = list.headings[index]
		if not heading then
			heading = CreateFrame("Frame", nil, frame)
			UI.Name(heading, "targetingbuttons.heading")
			heading:SetSize(width, HEAD_H)
			heading.bar = UI.Strip(heading)
			heading.bar:Set({ "options_listexpand_left", "_options_listexpand_middle", "_options_listexpand_middle" }, HEAD_H)
			heading.text = UI.Text(heading, "GameFontNormalSmall", C.muted)
			heading.text.keySize = KEY_SIZE
			heading.text:SetPoint("LEFT", 4 + (ROW_KEY - KEY_SIZE) / 2, 0)
			heading.text:SetJustifyH("LEFT")
			heading.text:SetWordWrap(false)
			list.headings[index] = heading
		end
		return heading
	end
	local function Line(index)
		local line = list.lines[index]
		if not line then
			line = CreateFrame("Frame", nil, frame)
			UI.Name(line, "targetingbuttons.line")
			line:SetSize(width, LINE_H)
			local edge = line:CreateTexture(nil, "BACKGROUND")
			edge:SetColorTexture(C.line[1], C.line[2], C.line[3], 1)
			edge:SetPoint("TOPLEFT")
			edge:SetPoint("TOPRIGHT")
			edge:SetHeight(1)
			line.keys = UI.Text(line, "GameFontHighlight", C.text)
			line.keys.keySize = ROW_KEY
			line.keys:SetPoint("LEFT", 4, 0)
			line.keys:SetWidth(KEY_W - 8)
			line.keys:SetJustifyH("LEFT")
			line.keys:SetWordWrap(false)
			line.name = UI.Text(line, "GameFontHighlight", C.text)
			line.name:SetPoint("LEFT", KEY_W, 0)
			line.name:SetJustifyH("LEFT")
			line.name:SetWordWrap(false)
			line.tag = UI.Text(line, "GameFontHighlightSmall", C.muted)
			line.tag:SetPoint("LEFT", line.name, "RIGHT", TAG_GAP, 0)
			line.tag:SetJustifyH("LEFT")
			-- (Game: the window's one mark for the game's own, the blue box of UI.GameTag.)
			line.tagBox = CreateFrame("Frame", nil, line)
			UI.Name(line.tagBox, "setting.game")
			line.tagBox:SetPoint("TOPLEFT", line.tag, "TOPLEFT", -6, 3)
			line.tagBox:SetPoint("BOTTOMRIGHT", line.tag, "BOTTOMRIGHT", 6, -3)
			UI.Outline(line.tagBox, 1, C.blue)
			list.lines[index] = line
		end
		return line
	end
	function list:Refresh()
		local groups = UI.TargetingGroups()
		local y = { 0, 0 }
		local lineAt, headingAt = 0, 0
		for _, group in ipairs(groups) do
			if #group.lines > 0 then
				local column = self.columns == 2 and group.column or 1
				local x = (column - 1) * (width + gap)
				headingAt = headingAt + 1
				local heading = Heading(headingAt)
				heading:ClearAllPoints()
				heading:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y[column])
				heading.text:SetText(group.title)
				heading:Show()
				y[column] = y[column] + HEAD_H + 2
				for _, each in ipairs(group.lines) do
					lineAt = lineAt + 1
					local line = Line(lineAt)
					line:ClearAllPoints()
					line:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y[column])
					line.keys:SetText(each.keys)
					line.tag:SetText(each.tag or "")
					line.tag:SetShown(each.tag ~= nil)
					local game = each.tag == "Game"
					local tc = game and C.blue or C.muted
					line.tag:SetTextColor(tc[1], tc[2], tc[3], 1)
					line.tagBox:SetShown(game)
					local tag = each.tag and (line.tag:GetStringWidth() + TAG_GAP + (game and 6 or 0)) or 0
					line.name:SetWidth(math.min(width - KEY_W - 4 - tag, 400))
					line.name:SetText(each.name or "?")
					line.name:SetWidth(math.min(line.name:GetStringWidth() + 2, width - KEY_W - 4 - tag))
					line:Show()
					y[column] = y[column] + LINE_H
				end
				y[column] = y[column] + S.gap
			end
		end
		for index = lineAt + 1, #self.lines do
			self.lines[index]:Hide()
		end
		for index = headingAt + 1, #self.headings do
			self.headings[index]:Hide()
		end
		self.empty:SetShown(#groups == 0)
		self.height = math.max(y[1], y[2], #groups == 0 and 40 or 0)
		frame:SetHeight(self.height)
	end
	return list
end

local page = { section = "Targeting", tab = "Targeting Buttons", title = "Targeting Buttons",
	sub = "What each button does while you hold a shoulder, as your binds are now. Change one in Quick Bind.",
	hints = { { "lbrb", "Section" }, { "ltrt", "Tab" }, { "top", "Quick Bind" }, { "right", "Back" } } }
UI.TargetingButtonsPage = page

function page:Build(frame)
	local heading = UI.Text(frame, "GameFontNormalHuge", C.text)
	heading:SetPoint("TOPLEFT", S.pad, -18)
	heading:SetText(self.title)
	local sub = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	sub:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -4)
	sub:SetText(self.sub)

	local asideW = UI.COLUMN.aside
	local aside = CreateFrame("Frame", nil, frame)
	UI.Name(aside, "aside")
	aside:SetPoint("TOPRIGHT")
	aside:SetPoint("BOTTOMRIGHT")
	aside:SetWidth(asideW)
	UI.Background(aside, C.panel)
	UI.Line(aside, "LEFT")
	local title = UI.Text(aside, "GameFontNormalSmall", C.muted)
	title:SetPoint("TOPLEFT", S.pad, -18)
	title:SetText("About this page")
	local about = UI.Text(aside, "GameFontHighlight", C.text)
	about:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -12)
	about:SetWidth(asideW - 2 * S.pad)
	about:SetJustifyH("LEFT")
	about:SetText("Read from your binds each time it opens. Yours: a button you changed.\nGame: the game's own hold of both shoulders.\n\n{top} Quick Bind opens your bar, to change any of them.")
	self.about = about

	local width = UI.WINDOW.width - 2 * UI.FRAME.side - asideW - 2 * S.pad
	self.list = UI.TargetingButtons(frame, { width = width, columns = 2 })
	self.list.frame:SetPoint("TOPLEFT", S.pad, -UI.PAGE_TOP + 4)
end

function page:Show()
	self.list:Refresh()
	if UI.CurrentPage and UI.CurrentPage() == self and UI.SetHints then
		UI.SetHints(self.hints)
	end
end

function page:OnPad(spot)
	if spot == "top" then
		UI.QuickBind.Enter()
		return true
	end
	return false
end

UI.AddPage(page)
