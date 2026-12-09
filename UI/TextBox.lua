-- A box of text to copy or paste: the debug log, the layout report, a profile to share or
-- one to import. UI.ShowText(title, text) shows text already selected, so Ctrl+C (or the
-- Steam keyboard's copy) takes it. UI.AskText(title, note, done) shows an empty box; A (or
-- Enter) passes what was pasted to done(text). B or Escape closes it.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local box

local function Make()
	box = CreateFrame("Frame", nil, UIParent)
	UI.Name(box, "textbox")
	box:SetSize(720, 460)
	box:SetPoint("CENTER")
	box:SetFrameStrata("DIALOG")
	box:EnableMouse(true)
	box:EnableGamePadButton(true)
	UI.Background(box, C.window)
	box:Hide()
	box.title = UI.Text(box, "GameFontNormalLarge", C.gold)
	box.title:SetPoint("TOPLEFT", 20, -16)
	box.note = UI.Text(box, "GameFontHighlightSmall", C.muted)
	box.note:SetPoint("TOPLEFT", box.title, "BOTTOMLEFT", 0, -6)
	box.note:SetWidth(680)
	box.note:SetJustifyH("LEFT")

	local scroll = CreateFrame("ScrollFrame", nil, box, "ScrollFrameTemplate")
	UI.Name(scroll, "textbox.scroll")
	scroll:SetPoint("TOPLEFT", 20, -64)
	scroll:SetPoint("BOTTOMRIGHT", -40, 50)
	local edit = CreateFrame("EditBox", nil, scroll)
	UI.Name(edit, "textbox.edit")
	edit:SetMultiLine(true)
	-- (No length limit: the check's report and the log are thousands of letters.)
	edit:SetMaxLetters(0)
	edit:SetAutoFocus(false)
	-- (As Hitlist's copy box, which shows its text in the game: ChatFontSmall, a width and no
	-- height of its own. Padline's had a height and showed nothing, 8 Dec.)
	edit:SetFontObject("ChatFontSmall")
	edit:SetWidth(650)
	scroll:SetScrollChild(edit)
	box.edit = edit

	box.hints = UI.Text(box, "GameFontHighlight", C.text)
	box.hints:SetPoint("BOTTOMRIGHT", -20, 16)

	local function Done()
		local done = box.done
		box:Hide()
		if done then
			done(edit:GetText() or "")
		end
	end
	edit:SetScript("OnEscapePressed", function() box:Hide() end)
	edit:SetScript("OnEnterPressed", function()
		if box.done then Done() end
	end)
	local function Pad(self, key)
		if not InCombatLockdown() then -- blocked in combat
			self:SetPropagateKeyboardInput(false)
		end
		local spot = UI.KeySpot(key)
		if spot == "right" or spot == "menu" then
			box:Hide()
		elseif spot == "bottom" and box.done then
			Done()
		end
	end
	box:SetScript("OnGamePadButtonDown", Pad)
	-- (The text has the focus while the box shows, so the pad's presses can come to it and not
	-- to the box: it answers them the same way, or B couldn't close the box.)
	if edit.EnableGamePadButton then
		edit:EnableGamePadButton(true)
		edit:SetScript("OnGamePadButtonDown", Pad)
	end
	box.Done = Done
	UI.AddRoot(box)
end

local function Hints(asking)
	return asking and "{bottom} Import    {right} Back" or "{right} Back"
end

function UI.ShowText(title, text, note)
	if not box then
		Make()
	end
	box.done = nil
	box.title:SetText(title)
	box.note:SetText(note or "The text is selected: copy it with Ctrl+C (on a Steam Deck, the Steam keyboard's copy).")
	box.hints:SetText(Hints(false))
	-- (Shown first, then the text: set while the box was hidden, the game drew none of it,
	-- seen 8 Dec. Hitlist's copy box, which works in the game, does it in this order.)
	box:Show()
	box.edit:SetText(text or "")
	box.edit:HighlightText()
	box.edit:SetFocus()
	return box
end

function UI.AskText(title, note, done)
	if not box then
		Make()
	end
	box.done = done
	box.title:SetText(title)
	box.note:SetText(note or "")
	box.hints:SetText(Hints(true))
	box:Show()
	box.edit:SetText("")
	box.edit:SetFocus()
	return box
end

function UI.TextBox()
	return box
end
