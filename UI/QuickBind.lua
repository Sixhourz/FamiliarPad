-- Quick Bind (the author, 9 Dec: the Keybindings page "still feels very confusing ... it's difficult
-- to know at a glance where that really sits on the screen"): binding on the real screen, on
-- the real bar, the way the spellbook's Bind works.
--
-- Scope. Padline's window closes and the bar lights up where it sits. The pad only picks: the
-- button pressed, with the triggers or shoulders held for its layer as in play, opens the
-- button editor for that one button, beside the bar, with the button marked on the bar.
-- Choosing an action applies it, closes the editor and comes back here for the next button.
-- Menu leaves. Opened from Keybindings, the Quick Bind special action and /padline bind.
--
-- Promises.
--  1. While it is open every pad button and both sticks are Quick Bind's: the character
--     doesn't move, nothing is cast and no game window opens.
--  2. The bar is the real bar in its real place; a layer held shows as it does in play.
--  3. It doesn't open in a fight and closes when one starts.
--  4. Leaving puts the bar and the window back as they were; only the binds chosen changed.
--  5. The buttons the bar has no slot for (the stick clicks, View, a tap of a shoulder, the
--     paddles a controller has) can be picked too, from a row shown only here. Menu is the
--     way out, so Menu itself is changed on the Keybindings page.
--  6. The editor is the Keybindings page's own (UI.HostEditor): one editor, not a copy.
--
-- Done when seen in the game: open it: the window is gone, the bar is lit, the left stick
-- doesn't move the character. Hold LT: the left bar grows. Press X: the editor opens and that
-- slot is marked. Choose a spell: the editor closes, the slot shows it, Quick Bind is still
-- open. Menu: play is back, and LT + X casts the spell. Start a fight with it open: it closes.
--
-- Unproven until seen in the game: that a full-screen frame with EnableGamePadButton and
-- EnableGamePadStick holds the character still (Edit Mode's overlay takes the pad the same way).

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Quick = {}
UI.QuickBind = Quick

local overlay
local state -- { layer = the layer shown, editing = { layer, spot } or nil, reopen = the window was open }

-- The buttons the bar has no slot for, in the pad's own order (Menu is the way out).
local function Extras()
	local list = {}
	for _, entry in ipairs(ns.SPOTS) do
		if not ns.IN_BAR[entry.spot] and entry.spot ~= "menu" and ns.HasSpot(entry.spot) then
			table.insert(list, entry.spot)
		end
	end
	return list
end
Quick.Extras = Extras

local HINTS_PICK = { { "ltrt", "Hold: That Set" }, { "lbrb", "Hold: That Set" }, { "menu", "Leave" } }

local function Say(title, sub)
	overlay.title:SetText(title)
	overlay.sub:SetText(sub or "")
end

local EXTRA, EXTRA_STEP = 34, 52
local function MakeExtra(parent, index)
	local extra = CreateFrame("Frame", nil, parent)
	UI.Name(extra, "quick.extra")
	extra:SetSize(EXTRA_STEP - 4, EXTRA + 26)
	extra:SetPoint("BOTTOMLEFT", (index - 1) * EXTRA_STEP + 6, 4)
	extra.back = UI.Fill(extra:CreateTexture(nil, "BACKGROUND"), C.box)
	extra.back:SetSize(EXTRA, EXTRA)
	extra.back:SetPoint("TOP")
	extra.icon = extra:CreateTexture(nil, "ARTWORK")
	extra.icon:SetAllPoints(extra.back)
	UI.Round(extra, extra.icon, extra.back)
	extra.key = UI.Text(extra, "GameFontHighlightSmall", C.text)
	extra.key.keySize = 16
	extra.key:SetPoint("BOTTOM", 0, 1)
	return extra
end

-- The row of buttons that aren't on the bar: each shows what a tap does on the layer shown.
local function ShowExtras()
	local list = Extras()
	overlay.extras:SetWidth(#list * EXTRA_STEP + 8)
	for index, spot in ipairs(list) do
		local extra = overlay.extraList[index] or MakeExtra(overlay.extras, index)
		overlay.extraList[index] = extra
		extra.spot = spot
		local can = ns.CanBind(state.layer, spot)
		local action = can and ns.ButtonAction(state.layer, spot) or nil
		extra.icon:SetShown(action ~= nil and UI.ShowIcon(extra.icon, action) ~= false)
		extra.key:SetText("{" .. spot .. "}")
		extra:SetAlpha(can and 1 or 0.35)
		extra:Show()
	end
	for index = #list + 1, #overlay.extraList do
		overlay.extraList[index]:Hide()
	end
end

-- (Two rows of the grid, the rest scrolls: the editor has to fit beside the bar.)
local EDITOR_ROWS = 2
-- Where the editor goes: the bigger of the room over and under the bar, made smaller as a
-- whole if that room is less than its size, so the bar is never covered.
local function PlaceEditor()
	local host, box = overlay.host, UI.Bar and UI.Bar.Box and UI.Bar.Box()
	local width, height = UI.EditorSize(EDITOR_ROWS)
	local screenW, screenH = UIParent:GetWidth() or 1280, UIParent:GetHeight() or 768
	local top, bottom = box and box.GetTop and box:GetTop(), box and box.GetBottom and box:GetBottom()
	if not (top and bottom) then
		top, bottom = 260, 30
	end
	local over, under = screenH - top - 64, bottom - 56
	local above = over >= under
	local room = math.max(above and over or under, 200)
	local scale = math.max(0.5, math.min(1, room / height, (screenW - 24) / width))
	host:SetScale(scale)
	host:ClearAllPoints()
	if above then
		host:SetPoint("TOP", UIParent, "TOP", 0, -8 / scale)
	else
		host:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 48 / scale)
	end
	overlay.above = above
end

Quick.PlaceEditor = PlaceEditor

local function Mark(layer, spot, text)
	local slot = UI.Bar and UI.Bar.SlotOf and UI.Bar.SlotOf(layer, spot)
	if not ns.IN_BAR[spot] then
		slot = nil
		for _, extra in ipairs(overlay.extraList) do
			if extra.spot == spot and extra:IsShown() then
				slot = extra
			end
		end
	end
	if UI.Live then
		UI.Live.Mark(slot, slot and text or nil)
	end
end

local function Draw()
	local editing = state.editing
	UI.Bar.Quick(editing and editing.layer or state.layer)
	overlay.host:SetShown(editing ~= nil)
	overlay.banner:SetShown(editing == nil)
	ShowExtras()
	if editing then
		PlaceEditor()
		overlay.editor:Show()
		UI.DrawHints(overlay.hintBar, overlay.hints, overlay.editor.hints)
		Mark(editing.layer, editing.spot, "Changing")
	else
		UI.DrawHints(overlay.hintBar, overlay.hints, HINTS_PICK)
		if not state.changed then
			Mark(nil)
		end
	end
end

local function Edit(layer, spot)
	if spot == "menu" or not ns.CanBind(layer, spot) then
		return
	end
	state.editing, state.changed = { layer = layer, spot = spot }, nil
	UI.AimEditor(overlay.editor, layer, spot)
	ns.Log("ui", "quick bind: edit %s", ns.BindName(layer, spot))
	Draw()
end

-- The editor's host.
local host = { noRules = true }
function host:CloseEdit()
	state.editing = nil
	Say("Press the button to change", UI.BIND_HOW)
	Draw()
	return true
end
function host:Chosen(which, action, text)
	local editing = state.editing
	state.editing, state.changed = nil, editing
	state.layer = UI.HeldLayer()
	Say(("%s: %s"):format(ns.BindKeys(editing.layer, editing.spot), text or action and ns.ActionText(action) or "Game Default"),
		"Applied. Press the next button to change, or leave.")
	ns.Log("ui", "quick bind: %s %s = %s", ns.BindName(editing.layer, editing.spot), which, action and ns.ActionText(action) or "nothing")
	Draw()
	Mark(editing.layer, editing.spot, "Changed")
end

function Quick.Pad(spot)
	if not state then
		return
	end
	ns.Log("input", "quick bind %s", spot)
	if state.editing then
		if not overlay.editor:OnPad(spot) and spot == "menu" then
			Quick.Leave()
			return
		end
		if state and state.editing then
			UI.DrawHints(overlay.hintBar, overlay.hints, overlay.editor.hints)
		end
		return
	end
	if spot == "menu" then
		Quick.Leave()
		return
	end
	-- (The buttons held pick the layer; a shoulder by itself waits to be let go: UI.BindPress.)
	UI.BindPress(spot, Edit)
end

-- The layer shown follows the buttons held, as the bar does in play.
function Quick.Update()
	if not state or state.editing then
		return
	end
	local layer = UI.HeldLayer()
	if layer ~= state.layer then
		state.layer = layer
		if state.changed then
			state.changed = nil
			Mark(nil)
		end
		UI.Bar.Quick(layer)
		ShowExtras()
	end
end

local function Make()
	overlay = CreateFrame("Frame", nil, UIParent)
	UI.Name(overlay, "quick")
	overlay:SetAllPoints(UIParent)
	overlay:SetFrameStrata("HIGH")
	overlay:EnableMouse(true)
	overlay:EnableGamePadButton(true)
	if overlay.EnableGamePadStick then
		overlay:EnableGamePadStick(true) -- (the sticks stop here: the character and camera stay)
	end
	overlay.shade = UI.Fill(overlay:CreateTexture(nil, "BACKGROUND"), { 0, 0, 0, 0.45 })
	overlay.shade:SetAllPoints()
	overlay:Hide()

	local banner = CreateFrame("Frame", nil, overlay)
	UI.Name(banner, "quick.banner")
	banner:SetPoint("TOP", 0, -24)
	banner:SetSize(680, 76)
	UI.Background(banner, C.window)
	for _, edge in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		UI.Fill(UI.Line(banner, edge), C.gold)
	end
	local tag = UI.Text(banner, "GameFontNormalSmall", C.gold)
	tag:SetPoint("TOPLEFT", 16, -10)
	tag:SetText("QUICK BIND")
	overlay.title = UI.Text(banner, "GameFontNormalLarge", C.text)
	overlay.title.keySize = 22
	overlay.title:SetPoint("TOPLEFT", tag, "BOTTOMLEFT", 0, -4)
	overlay.title:SetWidth(648)
	overlay.title:SetJustifyH("LEFT")
	overlay.title:SetWordWrap(false)
	overlay.sub = UI.Text(banner, "GameFontHighlightSmall", C.muted)
	overlay.sub:SetPoint("TOPLEFT", overlay.title, "BOTTOMLEFT", 0, -4)
	overlay.sub:SetWidth(648)
	overlay.sub:SetJustifyH("LEFT")
	overlay.sub:SetWordWrap(false)
	overlay.banner = banner

	local hints = CreateFrame("Frame", nil, overlay)
	UI.Name(hints, "quick.hints")
	hints:SetPoint("BOTTOM", 0, 8)
	hints:SetSize(760, S.hints)
	UI.Background(hints, C.window)
	overlay.hintBar, overlay.hints = hints, {}

	-- The buttons the bar has no slot for, in the corner over the hints.
	local extras = CreateFrame("Frame", nil, overlay)
	UI.Name(extras, "quick.extras")
	extras:SetPoint("BOTTOMRIGHT", -24, 56)
	extras:SetSize(300, 90)
	UI.Background(extras, C.window)
	local label = UI.Text(extras, "GameFontNormalSmall", C.muted)
	label:SetPoint("TOPLEFT", 8, -5)
	label:SetText("NOT ON THE BAR")
	overlay.extras, overlay.extraList = extras, {}

	-- The editor, beside the bar: a frame of its own, so it can be made smaller as a whole.
	local hostFrame = CreateFrame("Frame", nil, UIParent)
	UI.Name(hostFrame, "quick.editor")
	hostFrame:SetFrameStrata("DIALOG")
	hostFrame:SetSize(UI.EditorSize(EDITOR_ROWS))
	UI.Background(hostFrame, C.panel)
	for _, edge in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		UI.Fill(UI.Line(hostFrame, edge), C.gold)
	end
	hostFrame:Hide()
	UI.AddRoot(hostFrame)
	overlay.host = hostFrame
	overlay.editor = UI.HostEditor(host, hostFrame, EDITOR_ROWS)

	overlay:SetScript("OnGamePadButtonDown", function(self, key)
		if not InCombatLockdown() then -- (blocked in a fight)
			self:SetPropagateKeyboardInput(false)
		end
		Quick.Pad(UI.KeySpot(key))
	end)
	overlay:EnableKeyboard(true)
	overlay:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		if not InCombatLockdown() then
			self:SetPropagateKeyboardInput(not escape)
		end
		if escape then
			Quick.Leave()
		end
	end)
	UI.AddRoot(overlay, true)
end

function Quick.IsOpen()
	return state ~= nil
end
function Quick.State()
	return state
end
function Quick.Frame()
	return overlay
end

function Quick.Enter()
	if ns.Asleep() or state then
		return false
	end
	if InCombatLockdown() then
		ns.Print("Quick Bind can't open in combat.")
		return false
	end
	if not (UI.Bar and UI.Bar.Box and UI.Bar.Box()) then
		return false
	end
	if not overlay then
		Make()
	end
	state = { layer = UI.HeldLayer() }
	if UI.window and UI.window:IsShown() then
		state.reopen = true
		UI.window:Hide()
	end
	UI.BindCancel()
	overlay:Show()
	-- (Asked of the pad itself, as Padline's window does for a layer held: UI.HeldLayer.)
	state.ticker = C_Timer.NewTicker(0.05, Quick.Update)
	Say("Press the button to change", UI.BIND_HOW)
	Draw()
	ns.Log("ui", "quick bind: open")
	return true
end

function Quick.Leave(quiet)
	if not state then
		return
	end
	local reopen = state.reopen and not quiet
	state.ticker:Cancel()
	state = nil
	UI.BindCancel()
	if UI.Live then
		UI.Live.Mark(nil)
	end
	UI.Bar.Quick(nil)
	overlay.host:Hide()
	overlay:Hide()
	ns.Log("ui", "quick bind: closed")
	if reopen and UI.Open then
		UI.Open("Keybindings", "Controller")
	end
end

-- A fight: the pad is the player's at once (the event comes before the lockdown).
ns.On("PLAYER_REGEN_DISABLED", function()
	if state then
		Quick.Leave(true)
		ns.Print("Quick Bind closed: a fight started.")
	end
end)
-- The game's Gamepad mode goes off: Padline is off.
ns.Listen("ACTIVE_CHANGED", function(_, on)
	if not on and state then
		Quick.Leave(true)
	end
end)

ns.Command("bind", function()
	Quick.Enter()
end, "Quick Bind: change buttons on your real bar")
