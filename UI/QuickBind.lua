-- Quick Bind (the author, 9 Dec: the Keybindings page "still feels very confusing ... it's difficult
-- to know at a glance where that really sits on the screen"): binding on the real screen, on
-- the real bar. It is the game's own Edit Action Bars (the spellbook's Bind, then Y:
-- actionbareditframe.lua), press for press, and extended (the author, 9 Dec: Padline "is creating a
-- conflicting flow from WoW Forever's ... match it and extend it"; the one rule: "this is good").
--
-- Scope. Padline's window closes and the bar lights up where it sits. One rule for every
-- button: press it, with the triggers or shoulders held for its layer as in play, and it is
-- selected. What is on it is in hand, its slot empty, as in the game.
--   As the game:   another button pressed takes what is in hand; what was there comes into
--                  hand. With no layer held, X is Unbind and B is Cancel (what is in hand goes
--                  to the button first selected, if that is where it isn't).
--   Padline adds:  with no layer held, Y is Choose Action: the Keybindings page's own editor
--                  for the button selected, empty or not. Every button takes part: the shoulder
--                  layers and the buttons the bar has no slot for too. An empty button can be
--                  selected (the game only says it has nothing to move).
-- Menu leaves. Opened from Keybindings, the Quick Bind special action and /padline bind.
--
-- Promises.
--  1. While it is open every pad button and both sticks are Quick Bind's: the character
--     doesn't move, nothing is cast and no game window opens.
--  2. The bar is the real bar in its real place; a layer held shows as it does in play.
--  3. It doesn't open in a fight and closes when one starts.
--  4. A press the game's Edit Action Bars gave a meaning means the same here. Padline only
--     adds where the game does nothing.
--  5. Nothing is ever lost: an action in hand is written when it lands, and one with no
--     button under it (what a landing pushed out) goes to the empty button first selected
--     on Cancel, on leaving and when a fight starts. Only Unbind takes an action off.
--  6. What moves is everything the player put on the button: In Combat, Out of Combat, Hold.
--     The game's own action on a button (Jump, a targeting default) isn't moved; Choose
--     Action replaces it.
--  7. With something selected and no layer held, the face buttons are the commands, as in
--     the game; they take an action from the list (Choose Action), not from the hand.
--  8. The editor is the Keybindings page's own (UI.HostEditor): one editor, not a copy.
--
-- Done when seen in the game: open it: the window is gone, the bar is lit, the left stick
-- doesn't move the character. Hold LT, press X: that slot is empty and marked, the banner
-- names the spell. Hold LT, press A: the spell is on LT + A and what was there is in hand.
-- B: it goes to LT + X (the two swapped). Hold LT, press D-pad down (empty): it is selected;
-- Y: the editor opens for it; choose a spell: it is on the slot and Quick Bind is still open.
-- Menu: play is back and the buttons cast what they show. Start a fight with it open: it closes.
--
-- Unproven until seen in the game: that a full-screen frame with EnableGamePadButton and
-- EnableGamePadStick holds the character still (Edit Mode's overlay takes the pad the same way).

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Quick = {}
UI.QuickBind = Quick

local overlay
-- state: layer = the layer shown; sel = the button selected, { layer, spot, own, loose };
-- editing = { layer, spot } while the editor is open; reopen = the window was open.
-- sel.own is what is in hand (ns.ButtonOwn), nil for a button with nothing to move. sel.loose:
-- what is in hand has no button under it (a landing pushed it out); sel's button is the empty
-- one it goes to on Cancel.
local state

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

-- (The game's own words for its Edit Action Bars, where it has them.)
local PICK_HOW = _G.GAMEPAD_EDIT_FRAME_EDIT_ACTION_BARS_INFO_FRAME_PICKUP_INSTRUCTION or "Press the button combination you want to change."
local UNBIND, CANCEL = _G.FRAME_ACTION_UNBIND or "Unbind", _G.FRAME_ACTION_CANCEL or "Cancel"
local HINTS_PICK = { { "ltrt", "Hold: That Set" }, { "lbrb", "Hold: That Set" }, { "menu", "Leave" } }
local HINTS_HAND = { { "left", UNBIND }, { "right", CANCEL }, { "top", "Choose Action" }, { "ltrt", "Hold: That Set" }, { "menu", "Leave" } }
local HINTS_EMPTY = { { "top", "Choose Action" }, { "right", CANCEL }, { "ltrt", "Hold: That Set" }, { "menu", "Leave" } }

-- The banner: what is selected or in hand (its picture too), and what to press.
local function Say(title, sub, action)
	local icon = overlay.hand
	local shown = action ~= nil and UI.ShowIcon(icon, action) ~= false
	icon:SetShown(shown)
	overlay.tag:SetPoint("TOPLEFT", shown and 70 or 16, -10)
	overlay.title:SetWidth(shown and 594 or 648)
	overlay.sub:SetWidth(shown and 594 or 648)
	overlay.title:SetText(title)
	overlay.sub:SetText(sub or "")
end
local NEXT = "Press the next button to change, or leave."
local function SayPick()
	Say(PICK_HOW, UI.BIND_HOW)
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

local TRIGGER_LAYER = { LT = true, RT = true, LTRT = true }
-- Whether a layer's buttons are on screen now: the trigger bars always, the Button bar's
-- place holds the shoulder layer held (and the row off the bar follows the layer shown).
local function OnScreen(layer, spot)
	if not ns.IN_BAR[spot] then
		return layer == state.layer
	end
	return TRIGGER_LAYER[layer] or layer == (TRIGGER_LAYER[state.layer] and "" or state.layer)
end

local function Mark(layer, spot, text)
	local slot = layer and OnScreen(layer, spot) and UI.Bar and UI.Bar.SlotOf and UI.Bar.SlotOf(layer, spot) or nil
	if layer and not ns.IN_BAR[spot] then
		slot = nil
		for _, extra in ipairs(overlay.extraList) do
			if extra.spot == spot and extra:IsShown() and OnScreen(layer, spot) then
				slot = extra
			end
		end
	end
	if UI.Live then
		UI.Live.Mark(slot, slot and text or nil)
	end
end

-- The mark for what is going on: the button edited, the one selected, or the one just changed.
local function MarkNow()
	local editing, sel, changed = state.editing, state.sel, state.changed
	if editing then
		Mark(editing.layer, editing.spot, "Changing")
	elseif sel then
		Mark(sel.layer, sel.spot, sel.loose and "From Here" or sel.own and "In Hand" or "Selected")
	elseif changed then
		Mark(changed.layer, changed.spot, "Changed")
	else
		Mark(nil)
	end
end

local function Draw()
	local editing, sel = state.editing, state.sel
	-- (What is in hand has left its slot, as in the game: UI/Bar.lua draws it empty.)
	UI.Bar.lifted = not editing and sel and sel.own and not sel.loose and sel or nil
	UI.Bar.Quick(editing and editing.layer or state.layer)
	overlay.host:SetShown(editing ~= nil)
	overlay.banner:SetShown(editing == nil)
	ShowExtras()
	if editing then
		PlaceEditor()
		overlay.editor:Show()
		UI.DrawHints(overlay.hintBar, overlay.hints, overlay.editor.hints)
	else
		UI.DrawHints(overlay.hintBar, overlay.hints, sel and (sel.own and HINTS_HAND or HINTS_EMPTY) or HINTS_PICK)
	end
	MarkNow()
end

local function Text(own)
	return ns.ActionText(own and (own.combat or own.idle or own.hold) or nil)
end
local function Icon(own)
	return own and (own.combat or own.idle or own.hold) or nil
end

-- A button pressed with nothing in hand: it is selected, and what the player has on it is
-- in hand.
local function Select(layer, spot)
	if spot == "menu" or not ns.CanBind(layer, spot) then
		return
	end
	local own, fixed = ns.ButtonOwn(layer, spot)
	state.sel, state.changed = { layer = layer, spot = spot, own = own }, nil
	local keys = ns.BindKeys(layer, spot)
	if own then
		Say(("%s, from %s"):format(Text(own), keys), "Press the button to move it to, with its layer held.", Icon(own))
	else
		local shows = ns.ButtonAction(layer, spot)
		Say(("%s: %s"):format(keys, ns.ActionText(shows)),
			fixed and "The game's own: move it from the spellbook. {top} puts something else here."
			or shows and "The game's own action. {top} puts something else here." or "{top} puts something here.", shows)
	end
	ns.Log("ui", "quick bind: select %s (%s)", ns.BindName(layer, spot), own and Text(own) or "nothing to move")
	Draw()
end

-- What is in hand goes back under a button, if it has none: the empty one first selected.
local function Settle()
	local sel = state and state.sel
	if sel and sel.loose and sel.own then
		ns.SetButton(sel.layer, sel.spot, sel.own)
		ns.Log("ui", "quick bind: %s back on %s", Text(sel.own), ns.BindName(sel.layer, sel.spot))
	end
	if state then
		state.sel = nil
	end
end

-- Another button pressed with something in hand: it lands there, and what was there is in hand.
local function Land(layer, spot)
	local sel = state.sel
	if not ns.CanBind(layer, spot) or spot == "menu" then
		return
	end
	if layer == sel.layer and spot == sel.spot then
		-- (Its own button: back where it was, as in the game.)
		Settle()
		SayPick()
		Draw()
		return
	end
	local there, fixed = ns.ButtonOwn(layer, spot)
	if fixed then
		Say(("%s, from %s"):format(Text(sel.own), ns.BindKeys(sel.layer, sel.spot)),
			"That button holds something of the game's that Padline can't move. Press another.", Icon(sel.own))
		return
	end
	if not sel.loose then
		ns.SetButton(sel.layer, sel.spot, nil)
	end
	ns.SetButton(layer, spot, sel.own)
	ns.Log("ui", "quick bind: %s to %s", Text(sel.own), ns.BindName(layer, spot))
	local keys = ns.BindKeys(layer, spot)
	if there then
		-- (As the game: stay holding, now the action that was there.)
		Say(("%s in hand"):format(Text(there)), ("%s is on %s now. Press the button to move this one to."):format(Text(sel.own), keys), Icon(there))
		state.sel = { layer = sel.layer, spot = sel.spot, own = there, loose = true }
	else
		Say(("%s: %s"):format(keys, Text(sel.own)), "Moved. " .. NEXT, Icon(sel.own))
		state.sel, state.changed = nil, { layer = layer, spot = spot }
	end
	Draw()
end

local function Unbind()
	local sel = state.sel
	if not sel.own then
		return -- (nothing of the player's on it)
	end
	if not sel.loose then
		ns.SetButton(sel.layer, sel.spot, nil)
	end
	ns.Log("ui", "quick bind: unbind %s", Text(sel.own))
	Say(("%s: %s"):format(Text(sel.own), UNBIND), "It is off the bar. " .. NEXT)
	state.sel, state.changed = nil, not sel.loose and { layer = sel.layer, spot = sel.spot } or nil
	Draw()
end

local function Cancel()
	Settle()
	SayPick()
	Draw()
end

local function Edit(layer, spot)
	if spot == "menu" or not ns.CanBind(layer, spot) then
		return
	end
	Settle()
	state.editing, state.changed = { layer = layer, spot = spot }, nil
	UI.AimEditor(overlay.editor, layer, spot)
	ns.Log("ui", "quick bind: edit %s", ns.BindName(layer, spot))
	Draw()
end

-- With a button selected and no layer held, the face buttons are the commands, as in the game.
local COMMANDS = {
	left = Unbind,
	right = Cancel,
	top = function()
		Edit(state.sel.layer, state.sel.spot)
	end,
	bottom = function() end, -- (the game gives it nothing here either)
}

-- A button is known (now, or when a lone shoulder is let go: UI.BindPress).
local function Press(layer, spot)
	local sel = state.sel
	if not sel then
		Select(layer, spot)
	elseif layer == "" and COMMANDS[spot] then
		COMMANDS[spot]()
	elseif sel.own then
		Land(layer, spot)
	else
		Select(layer, spot) -- (nothing in hand: the selection moves)
	end
end

-- The editor's host.
local host = { noRules = true }
function host:CloseEdit()
	-- (Back: the button is still the one selected.)
	local editing = state.editing
	state.editing = nil
	Select(editing.layer, editing.spot)
	return true
end
function host:Chosen(which, action, text)
	local editing = state.editing
	state.editing, state.changed = nil, editing
	state.layer = UI.HeldLayer()
	Say(("%s: %s"):format(ns.BindKeys(editing.layer, editing.spot), text or action and ns.ActionText(action) or "Game Default"),
		"Applied. " .. NEXT, action)
	ns.Log("ui", "quick bind: %s %s = %s", ns.BindName(editing.layer, editing.spot), which, action and ns.ActionText(action) or "nothing")
	Draw()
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
	UI.BindPress(spot, Press)
end

-- The layer shown follows the buttons held, as the bar does in play.
function Quick.Update()
	if not state or state.editing then
		return
	end
	local layer = UI.HeldLayer()
	if layer ~= state.layer then
		state.layer = layer
		state.changed = nil
		UI.Bar.Quick(layer)
		ShowExtras()
		MarkNow() -- (the mark shows only while its button is on screen)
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
	overlay.tag = tag
	-- (What is selected or in hand, as its picture.)
	overlay.hand = banner:CreateTexture(nil, "ARTWORK")
	overlay.hand:SetSize(44, 44)
	overlay.hand:SetPoint("LEFT", 14, 0)
	overlay.hand:Hide()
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
	SayPick()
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
	Settle() -- (what is in hand with no button under it goes back: nothing is lost)
	state = nil
	UI.Bar.lifted = nil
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
end, "Quick Bind: move and change buttons on your real bar")
