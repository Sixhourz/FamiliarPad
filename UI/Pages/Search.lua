-- Search: View on any settings page finds a setting by name, from every page and in either
-- view (Simple or Advanced). A keyboard for the pad sits above the results, as the chat
-- keyboard's keys; a real keyboard (or the Steam keyboard) types straight in.
--   On the keys: D-pad moves · A types the key · X deletes · Y space
--   On the results: A goes to the setting on its page · D-pad ‹ › changes it here ·
--   Y Reset To Default · X deletes a letter
--   Down from the last row of keys reaches the results, up from the first result the keys.
--   B or View closes the search and goes back to the page it was opened from.
-- Going to an Advanced setting from the Simple view turns the Advanced view on.
-- A row matches when every word typed is in its label or its page's name; a row whose About
-- text has the words comes after those.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Search = {}
UI.Search = Search

-- (The keys are UI.Keyboard, the same keyboard as chat's: Cross types, Square deletes, Triangle
-- is Space; rule 9, redesign group 5.)
local KEY_W, KEY_H, KEY_GAP = 50, 34, 4
local KEY_ROWS = #UI.KEYBOARD_KEYS
local SHOWN = 9 -- results on screen at once; the list scrolls past that

local page = { section = "Keybindings", tab = "Search", title = "Search", hidden = true,
	query = "", zone = "keys", key = { 1, 1 }, at = 1, top = 1, results = {} }

local function Path(other)
	if other.tab and other.tab ~= other.section then
		return other.section .. " › " .. other.tab
	end
	return other.section
end

-- Every page builds its rows once, out of sight, so its settings can be found.
local function Built(other)
	if not other.frame then
		other.frame = CreateFrame("Frame", nil, UI.window.content)
		UI.Name(other.frame, "page")
		other.frame:SetAllPoints()
		other.frame:Hide()
		other:Build(other.frame)
	end
	return other
end
UI.BuildPage = Built -- (Reset Everything resets every page's settings: UI/Reset.lua)

function Search.Find(query)
	local words = {}
	for word in query:lower():gmatch("%S+") do
		table.insert(words, word)
	end
	local found, later = {}, {}
	if #words == 0 then
		return found
	end
	local function Has(text)
		for _, word in ipairs(words) do
			if not text:find(word, 1, true) then
				return false
			end
		end
		return true
	end
	for _, other in ipairs(UI.pages) do
		if (not other.hidden or other.settings) and other ~= page then -- (settings: a tab opened from a row, Chat Rules)
			Built(other)
			for _, row in ipairs(other.rows or {}) do
				if type(row) == "table" and row.label and row.kind and row.frame then
					-- (A button's token is found by its name on this pad: "l3", "cross".)
					local name = ns.KeyNames(Path(other) .. " " .. row.label):lower()
					if Has(name) then
						table.insert(found, { page = other, row = row })
					elseif UI.RowAbout(row) and Has(name .. " " .. ns.KeyNames(UI.RowAbout(row)):lower()) then
						table.insert(later, { page = other, row = row })
					end
				end
			end
		end
	end
	for _, result in ipairs(later) do
		table.insert(found, result)
	end
	return found
end

local function Hints()
	if page.zone == "keys" then
		return { { "bottom", "Type" }, { "left", "Delete" }, { "top", "Space" }, { "dpad", "Move" },
			{ "right", "Back" } }
	end
	return { { "bottom", "Go To Setting" }, { "dpad", "Change" }, { "left", "Delete" }, { "top", "Reset To Default" },
		{ "right", "Back" } }
end

function page:Build(frame)
	local heading = UI.Text(frame, "GameFontNormalHuge", C.text)
	heading:SetPoint("TOPLEFT", S.pad, -18)
	self.heading = heading
	local sub = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	sub:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -4)
	sub:SetText("From every page, in either view. {bottom} goes to the setting; {dpadlr} changes it here.")

	local box = CreateFrame("Frame", nil, frame)
	UI.Name(box, "search.box")
	box:SetPoint("TOPLEFT", S.pad, -76)
	box:SetSize(10 * (KEY_W + KEY_GAP) - KEY_GAP, S.row)
	UI.Background(box, C.box)
	self.edge = UI.Fill(box:CreateTexture(nil, "ARTWORK"), C.gold)
	self.edge:SetPoint("BOTTOMLEFT")
	self.edge:SetPoint("BOTTOMRIGHT")
	self.edge:SetHeight(2)
	self.text = UI.Text(box, "GameFontHighlight", C.text)
	self.text:SetPoint("LEFT", 10, 0)

	self.keyboard = UI.Keyboard(frame, "search.keyboard", KEY_W, KEY_H, KEY_GAP)
	self.keyboard:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -8)
	self.keyboard.onClick = function(r, k)
		self.zone, self.key = "keys", { r, k }
		self:OnPad("bottom")
	end
	self.keys = self.keyboard.keys

	local list = CreateFrame("Frame", nil, frame)
	UI.Name(list, "search.list")
	local top = 76 + S.row + 8 + KEY_ROWS * (KEY_H + KEY_GAP) + 12
	list:SetPoint("TOPLEFT", S.pad, -top)
	list:SetPoint("TOPRIGHT", -S.pad, -top)
	list:SetHeight(SHOWN * S.row)
	self.lines = {}
	for index = 1, SHOWN do
		local line = UI.ListRow(list, "search.result")
		line:SetPoint("TOPLEFT", 0, -(index - 1) * S.row)
		line:SetPoint("TOPRIGHT", -UI.SCROLL_LANE, -(index - 1) * S.row)
		if index > 1 then
			UI.Line(line, "TOP")
		end
		line.label = UI.Text(line, "GameFontHighlight", C.text)
		line.label:SetPoint("LEFT", 12, 0)
		line.value = UI.Text(line, "GameFontHighlight", C.text)
		line.value:SetPoint("RIGHT", -12, 0)
		line.value:SetJustifyH("RIGHT")
		UI.Mouse.Click(line, function()
			self.zone, self.at = "results", self.top + index - 1
			self:OnPad("bottom")
		end)
		self.lines[index] = line
	end
	self.empty = UI.Text(list, "GameFontHighlight", C.muted)
	self.empty:SetPoint("TOPLEFT", 12, -10)
end

function page:Show()
	local count = #self.results
	if self.query == "" then
		self.heading:SetText("Search")
	else
		self.heading:SetText(("%d %s match \"%s\""):format(count, count == 1 and "setting" or "settings", self.query))
	end
	self.text:SetText(self.query .. (self.zone == "keys" and "|cfff0b44c_|r" or ""))
	self.edge:SetShown(self.zone == "keys")
	self.keyboard:Draw(self.zone == "keys" and self.key or nil)
	self.at = math.max(1, math.min(count, self.at))
	if self.at < self.top then
		self.top = self.at
	elseif self.at >= self.top + SHOWN then
		self.top = self.at - SHOWN + 1
	end
	self.top = math.max(1, math.min(self.top, math.max(1, count - SHOWN + 1)))
	for index, line in ipairs(self.lines) do
		local result = self.results[self.top + index - 1]
		line:SetShown(result ~= nil)
		if result then
			line.label:SetText(("|cff9aa3ad%s › |r%s"):format(Path(result.page), result.row.label))
			line.value:SetText(UI.RowValue(result.row))
			local on = self.zone == "results" and self.top + index - 1 == self.at
			UI.ListRowOn(line, on)
		end
	end
	self.scroll = self.scroll or UI.ScrollBar(self.lines[1], self.lines[SHOWN])
	self.scroll:Set(self.top, SHOWN, count)
	self.empty:SetShown(count == 0)
	self.empty:SetText(self.query == "" and "Type a word: Rumble, Nameplates, Bags..."
		or "No setting has those words. Try one word, or fewer letters.")
	UI.SetHints(Hints())
end

function Search.SetQuery(query)
	page.query = query
	page.results = Search.Find(query)
	page.at, page.top = 1, 1
	if page.zone == "results" and #page.results == 0 then
		page.zone = "keys"
	end
	page:Show()
end

local function Type(key)
	if key == "SPACE" then
		if page.query ~= "" and page.query:sub(-1) ~= " " then
			Search.SetQuery(page.query .. " ")
		end
	elseif key == "DELETE" then
		Search.SetQuery(page.query:sub(1, -2))
	elseif #page.query < 30 then
		Search.SetQuery(page.query .. key)
	end
end

function Search.Close()
	ns.Log("ui", "search closed")
	UI.ShowPage(page.back or UI.pages[1])
end

function page:OnPad(spot)
	local result = self.results[self.at]
	if spot == "right" or spot == "view" then
		Search.Close()
		return true
	elseif spot == "left" then
		Type("DELETE")
		return true
	elseif self.zone == "keys" then
		if spot == "up" or spot == "down" or spot == "dleft" or spot == "dright" then
			-- (Down from the last row of keys goes to the results; up from the first result
			-- comes back.)
			if not self.keyboard:Step(self.key, spot) and spot == "down" and #self.results > 0 then
				self.zone = "results"
			end
		elseif spot == "bottom" then
			Type(self.keyboard:Key(self.key))
			return true
		elseif spot == "top" then
			Type("SPACE")
			return true
		else
			return false
		end
	elseif spot == "up" then
		if self.at == 1 then
			self.zone = "keys"
		else
			self.at = self.at - 1
		end
	elseif spot == "down" then
		self.at = math.min(#self.results, self.at + 1)
	elseif not result then
		return false
	elseif spot == "dleft" or spot == "dright" then
		UI.ChangeRow(result.row, spot == "dleft" and -1 or 1)
	elseif spot == "top" then
		local row = result.row
		if row.default ~= nil and row.set then
			row.set(row.default)
			UI.RefreshRow(row)
			ns.Log("ui", "%s: back to default", row.label)
		end
	elseif spot == "bottom" then
		ns.Log("ui", "search: go to %s › %s", Path(result.page), result.row.label)
		if (result.row.advanced or result.page.advanced) and not ns.db.advanced then
			ns.db.advanced = true -- (an Advanced setting: the view changes so it shows)
		end
		result.page.selected = result.row.index
		UI.ShowPage(result.page)
		return true
	else
		return false
	end
	self:Show()
	return true
end

-- A real keyboard: letters, digits, Space and Backspace go in; Enter goes to the first result.
-- Returns true for a key it used, so the window keeps that key from the game.
local TYPED = { SPACE = "SPACE", BACKSPACE = "DELETE" }
function Search.Key(key)
	if UI.CurrentPage() ~= page then
		return false
	end
	if TYPED[key] then
		Type(TYPED[key])
	elseif key:match("^[A-Z0-9]$") then
		Type(key:lower())
	elseif key == "ENTER" and page.results[1] then
		page.zone, page.at = "results", 1
		page:OnPad("bottom")
	else
		return false
	end
	return true
end

-- View on a settings page opens the search, keeping what was typed last time.
function Search.Open()
	local from = UI.CurrentPage()
	if from == page then
		return
	end
	page.back = from
	page.section = from and from.section or UI.SECTIONS[1]
	page.zone = "keys"
	ns.Log("ui", "search opened from %s", from and Path(from) or "?")
	UI.ShowPage(page)
	Search.SetQuery(page.query)
end

function Search.Page()
	return page
end

UI.AddPage(page)
