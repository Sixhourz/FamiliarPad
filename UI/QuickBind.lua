-- Quick Bind (the author, 9 Dec: the Keybindings page "still feels very confusing ... it's difficult
-- to know at a glance where that really sits on the screen"): binding on the real screen, on
-- the real bar. It is the game's own Edit Action Bars (the spellbook's Bind, then Y:
-- actionbareditframe.lua), press for press, and extended (the author, 9 Dec: Padline "is creating a
-- conflicting flow from WoW Forever's ... match it and extend it"; the one rule: "this is
-- good"). Boards M1 to M6.
--
-- Scope. Padline's window closes and the bar lights up where it sits. One rule for every
-- button: press it, with the triggers or shoulders held for its layer as in play, and it is
-- selected. What the player has on it is in hand, its slot empty, as in the game.
--   As the game:   another button pressed takes what is in hand; what was there comes into
--                  hand. With no layer held, X is Unbind and B is Cancel (what is in hand goes
--                  to the button first selected, if that is where it isn't).
--   Padline adds:  with no layer held, Y is Choose Action: a flyout from the button selected
--                  (UI/Flyout.lua) with every action that can go on it. Every button takes
--                  part: the shoulder layers and the buttons the bar has no slot for too. An
--                  empty button can be selected (the game only says it has nothing to move).
-- From a row of Keybindings › Binds it opens with that action in hand, as the spellbook's Bind
-- does with a spell: the next button takes it, and the list comes back.
-- Menu leaves. Opened from Keybindings, the Quick Bind special action and /padline bind.
--
-- Promises.
--  1. While it is open every pad button and both sticks are Quick Bind's: the character
--     doesn't move, nothing is cast and no game window opens.
--  2. The bar is the real bar in its real place; a layer held shows as it does in play.
--  3. It doesn't open in a fight and closes when one starts.
--  4. A press the game's Edit Action Bars gave a meaning means the same here. Padline only
--     adds where the game does nothing.
--  5. Nothing is lost by moving: an action in hand is written when it lands, and one with no
--     button under it (what a landing pushed out) goes to the empty button first selected on
--     Cancel, on leaving and when a fight starts. Only Unbind takes an action off; an action
--     put on from a list replaces what was there, as the spellbook's Bind does.
--  6. What moves is everything the player put on the button: In Combat, Out of Combat, Hold.
--     The game's own action on a button (Jump, a targeting default) isn't moved; Choose
--     Action replaces it.
--  7. With something selected and no layer held, the face buttons are the commands, as in
--     the game; they take an action from the flyout, not from the hand.
--  8. The flyout never covers the bar or the banner, and keeps a size that can be read.
--  9. An action lives on one of the player's buttons: chosen for another, or put on another
--     from the list, it moves there.
--
-- Done when seen in the game: open it: the window is gone, the bar is lit, the left stick
-- doesn't move the character. Hold LT, press X: that slot is empty and marked, the banner
-- names the spell. Hold LT, press A: the spell is on LT + A and what was there is in hand.
-- B: it goes to LT + X (the two swapped). Hold LT, press D-pad down (empty): it is selected;
-- Y: the flyout opens over the bar, pointing at it, the game's tooltip beside; choose a spell:
-- it is on the slot and Quick Bind is still open. Menu: play is back and the buttons cast what
-- they show. Start a fight with it open: it closes. From Keybindings › Binds, A on a spell:
-- the bar is lit with the spell in hand; LT + B: it is there, and the list is back.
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
-- choosing = { layer, spot } while the flyout is open; carry = an entry of the lists in hand
-- (from Keybindings › Binds); reopen = the window was open; back = the page to show again;
-- once = opened for one button's Choose Action (Button rules' Otherwise): leave when it is done.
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
local function Game(global, fallback)
	return type(_G[global]) == "string" and _G[global] or fallback
end
local PICK_HOW = Game("GAMEPAD_EDIT_FRAME_EDIT_ACTION_BARS_INFO_FRAME_PICKUP_INSTRUCTION", "Press the button combination you want to change.")
local UNBIND, CANCEL = UI.UNBIND, Game("FRAME_ACTION_CANCEL", "Cancel")
local HINTS_PICK = { { "ltrt", "Hold: That Set" }, { "lbrb", "Hold: That Set" }, { "menu", "Leave" } }
local HINTS_HAND = { { "left", UNBIND }, { "right", CANCEL }, { "top", "Choose Action" }, { "ltrt", "Hold: That Set" }, { "menu", "Leave" } }
local HINTS_EMPTY = { { "top", "Choose Action" }, { "right", CANCEL }, { "ltrt", "Hold: That Set" }, { "menu", "Leave" } }
local HINTS_CARRY = { { "ltrt", "Hold: That Set" }, { "lbrb", "Hold: That Set" }, { "menu", "Leave, Nothing Changed" } }

-- The banner: what is selected or in hand (its picture too), and what to press. game: one of
-- the game's own shoulder-layer buttons (ns.GameLayerAction), for its picture.
local function Say(title, sub, action, game)
	local icon = overlay.hand
	icon:SetTexCoord(0, 1, 0, 1)
	local shown = (action ~= nil and UI.ShowIcon(icon, action) ~= false) or (game ~= nil and UI.ShowGameIcon(icon, game))
	icon:SetShown(shown)
	overlay.tag:SetPoint("TOPLEFT", shown and 70 or 16, -10)
	overlay.title:SetWidth(shown and 594 or 648)
	overlay.sub:SetWidth(shown and 594 or 648)
	overlay.title:SetText(title)
	overlay.sub:SetText(sub or "")
end
local NEXT = "Press the next button to change, or leave."
local function SayPick()
	Say(PICK_HOW, "That selects it. Then move it, {left} " .. UNBIND .. ", {right} " .. CANCEL .. " or {top} Choose Action.")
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
	local lifted = UI.Bar.lifted
	overlay.extras:SetWidth(#list * EXTRA_STEP + 8)
	for index, spot in ipairs(list) do
		local extra = overlay.extraList[index] or MakeExtra(overlay.extras, index)
		overlay.extraList[index] = extra
		extra.spot = spot
		local can = ns.CanBind(state.layer, spot)
		local action = can and ns.ButtonAction(state.layer, spot) or nil
		if lifted and lifted.layer == state.layer and lifted.spot == spot then
			action = nil -- (in hand: it has left its button)
		end
		extra.icon:SetShown(action ~= nil and UI.ShowIcon(extra.icon, action) ~= false)
		extra.key:SetText("{" .. spot .. "}")
		extra:SetAlpha(can and 1 or 0.35)
		extra:Show()
	end
	for index = #list + 1, #overlay.extraList do
		overlay.extraList[index]:Hide()
	end
end

local TRIGGER_LAYER = { LT = true, RT = true, LTRT = true }
-- Whether a layer's buttons are on screen now: the trigger bars always, the Button bar's
-- place holds the shoulder layer held (and the row off the bar follows the layer shown).
local function OnScreen(layer, spot)
	if not ns.IN_BAR[spot] then
		return layer == state.layer
	end
	return TRIGGER_LAYER[layer] or layer == (TRIGGER_LAYER[state.layer] and "" or state.layer)
end

-- The frame a button is drawn in now: its slot on the bar, or its place in the row off the bar.
local function SlotFrame(layer, spot)
	if not OnScreen(layer, spot) then
		return nil
	end
	if ns.IN_BAR[spot] then
		return UI.Bar and UI.Bar.SlotOf and UI.Bar.SlotOf(layer, spot) or nil
	end
	for _, extra in ipairs(overlay.extraList) do
		if extra.spot == spot and extra:IsShown() then
			return extra
		end
	end
	return nil
end

local function Mark(layer, spot, text)
	local slot = layer and SlotFrame(layer, spot) or nil
	if UI.Live then
		UI.Live.Mark(slot, slot and text or nil)
	end
end

-- The mark for what is going on: the button chosen for, the one selected, or the one just changed.
local function MarkNow()
	local choosing, sel, changed = state.choosing, state.sel, state.changed
	if choosing then
		Mark(choosing.layer, choosing.spot, "Choosing")
	elseif sel then
		Mark(sel.layer, sel.spot, sel.loose and "From Here" or sel.own and "In Hand" or "Selected")
	elseif changed then
		Mark(changed.layer, changed.spot, "Changed")
	else
		Mark(nil)
	end
end

-- Where the flyout goes: over the bar (under it, if there is more room there), its pointer on
-- the button, made smaller as a whole if the room is less than its size. The bar and the
-- banner are never covered.
local POINTER, BANNER_ROOM = 14, 108
local function PlaceFlyout()
	local choosing = state and state.choosing
	if not choosing then
		return
	end
	local host, box = overlay.host, UI.Bar and UI.Bar.Box and UI.Bar.Box()
	local width, height = UI.FlyoutSize()
	local screenW, screenH = UIParent:GetWidth() or 1280, UIParent:GetHeight() or 768
	local top, bottom = box and box.GetTop and box:GetTop(), box and box.GetBottom and box:GetBottom()
	if not (top and bottom) then
		top, bottom = 260, 30
	end
	local target = SlotFrame(choosing.layer, choosing.spot)
	local left, right = target and target.GetLeft and target:GetLeft(), target and target.GetRight and target:GetRight()
	local aim = left and right and (left + right) / 2 or screenW / 2
	-- (The row off the bar is lower than the bar: the flyout stays clear of both.)
	local targetTop = target and target.GetTop and target:GetTop()
	local over, under = screenH - math.max(top, targetTop or top) - BANNER_ROOM - POINTER, bottom - 56 - POINTER
	local above = over >= under or not ns.IN_BAR[choosing.spot]
	local room = math.max(above and over or under, 120)
	local scale = math.max(0.5, math.min(1, room / height, (screenW - 16) / width))
	host:SetScale(scale)
	host:ClearAllPoints()
	local x = math.max(8, math.min(screenW - 8 - width * scale, aim - width * scale / 2))
	if above then
		host:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / scale, (math.max(top, targetTop or top) + POINTER) / scale)
	else
		host:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, (bottom - POINTER) / scale)
	end
	overlay.flyout:Point((aim - x) / scale, above)
	overlay.above = above
end
Quick.PlaceFlyout = PlaceFlyout

local function Draw()
	local choosing, sel = state.choosing, state.sel
	-- (What is in hand has left its slot, as in the game: UI/Bar.lua draws it empty.)
	UI.Bar.lifted = not choosing and sel and sel.own and not sel.loose and sel or nil
	UI.Bar.Quick(choosing and choosing.layer or state.layer)
	ShowExtras()
	overlay.host:SetShown(choosing ~= nil)
	if choosing then
		PlaceFlyout()
		overlay.flyout:Show()
		UI.DrawHints(overlay.hintBar, overlay.hints, overlay.flyout.hints)
	else
		overlay.flyout:Hide()
		UI.DrawHints(overlay.hintBar, overlay.hints, state.carry and HINTS_CARRY
			or sel and (sel.own and HINTS_HAND or HINTS_EMPTY) or HINTS_PICK)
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
		Say(("%s in hand, from %s"):format(Text(own), keys), "Press the button to put it on. Its old button is empty until you do.", Icon(own))
	else
		local shows = ns.ButtonAction(layer, spot)
		-- (What the game itself has on a shoulder layer's button, while Padline's Targeting is off.)
		local game = not shows and ns.SHOULDER_SPOT[layer] and not ns.GetBind(layer, spot) and ns.GameLayerAction
			and not ns.OwnTargeting() and ns.GameLayerAction(layer, spot) or nil
		Say(("%s: %s"):format(keys, game and game.text or ns.ActionText(shows)),
			fixed and "The game's own: move it from the spellbook. {top} Choose Action puts something else here."
			or (shows or game) and "The game's own action. {top} Choose Action puts something else here."
			or "{top} Choose Action to put something on it.", shows, game)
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
		Say(("%s in hand, from %s"):format(Text(sel.own), ns.BindKeys(sel.layer, sel.spot)),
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
		Say(("%s in hand"):format(Text(there)), ("%s is on %s now. %s was there."):format(Text(sel.own), keys, Text(there)), Icon(there))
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

-- Choose Action: the flyout for a button. What is in hand goes back first.
local function Choose(layer, spot)
	if spot == "menu" or not ns.CanBind(layer, spot) then
		return
	end
	Settle()
	state.choosing, state.changed = { layer = layer, spot = spot }, nil
	overlay.flyout:Aim(layer, spot, state.slot)
	local shows = ns.ButtonAction(layer, spot)
	if state.slot then
		Say(state.slot.title, state.slot.sub, state.slot.current)
	else
		Say(("Choose Action for %s"):format(ns.BindKeys(layer, spot)),
			shows and ("%s is on it now. Pick what goes there."):format(ns.ActionText(shows)) or "Pick what goes there.", shows)
	end
	ns.Log("ui", "quick bind: choose for %s", ns.BindName(layer, spot))
	Draw()
end

-- An action from the list is in hand (Keybindings › Binds): the button pressed takes it, as
-- the spellbook's Bind does, and the list comes back.
local function LandCarry(layer, spot)
	local entry = state.carry
	if spot == "menu" or not ns.CanBind(layer, spot) then
		return
	end
	local _, fixed = ns.ButtonOwn(layer, spot)
	if fixed then
		Say(("%s in hand"):format(entry.text), "That button holds something of the game's that Padline can't move. Press another.", entry.action)
		return
	end
	-- (A special action that belongs out of a fight, Mount, goes on as Out of Combat; with Out
	-- of Combat Buttons off, Keybindings › Config, as In Combat, or it would do nothing.)
	local which = entry.which == "idle" and not ns.db.idleButtons and "combat" or entry.which or "combat"
	ns.SetBind(layer, spot, which, entry.action)
	ns.UnbindAction(entry.action, { layer = layer, spot = spot, which = which })
	ns.Log("ui", "quick bind: %s on %s (%s), from the list", entry.text, ns.BindName(layer, spot), which)
	Quick.Leave()
end

-- With a button selected and no layer held, the face buttons are the commands, as in the game.
local COMMANDS = {
	left = Unbind,
	right = Cancel,
	top = function()
		Choose(state.sel.layer, state.sel.spot)
	end,
	bottom = function() end, -- (the game gives it nothing here either)
}

-- A button is known (now, or when a lone shoulder is let go: UI.BindPress).
local function Press(layer, spot)
	local sel = state.sel
	if state.carry then
		LandCarry(layer, spot)
	elseif not sel then
		Select(layer, spot)
	elseif layer == "" and COMMANDS[spot] then
		COMMANDS[spot]()
	elseif sel.own then
		Land(layer, spot)
	else
		Select(layer, spot) -- (nothing in hand: the selection moves)
	end
end

-- The flyout's host.
local host = {}
function host:CloseChoose()
	if state.once then
		Quick.Leave()
		return true
	end
	-- (Back: the button is still the one selected.)
	local choosing = state.choosing
	state.choosing = nil
	state.layer = UI.HeldLayer()
	Select(choosing.layer, choosing.spot)
	return true
end
function host:Chosen(which, action, text, from)
	local choosing = state.choosing
	state.choosing, state.changed = nil, choosing
	state.layer = UI.HeldLayer()
	Say(("%s: %s"):format(ns.BindKeys(choosing.layer, choosing.spot), text or ns.ActionText(action)),
		(from and ("Moved from %s. "):format(ns.BindKeys(from.layer, from.spot)) or "Applied. ") .. NEXT, action)
	ns.Log("ui", "quick bind: %s %s = %s", ns.BindName(choosing.layer, choosing.spot), which, ns.ActionText(action))
	if state.once then
		Quick.Leave()
		return
	end
	Draw()
end
-- (The Advanced view's Button rules, for the button chosen for: in Padline's window.)
function host:Rules(layer, spot)
	Quick.Leave(true)
	UI.Open("Keybindings", "Binds")
	UI.EditRules(layer, spot, UI.CurrentPage())
end

function Quick.Pad(spot)
	if not state then
		return
	end
	ns.Log("input", "quick bind %s", spot)
	if state.choosing then
		if not overlay.flyout:OnPad(spot) and spot == "menu" then
			Quick.Leave()
			return
		end
		if state and state.choosing then
			UI.DrawHints(overlay.hintBar, overlay.hints, overlay.flyout.hints)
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
	if not state or state.choosing then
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
	UI.Outline(banner, 1)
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
	overlay.sub.keySize = 16
	overlay.sub:SetPoint("TOPLEFT", overlay.title, "BOTTOMLEFT", 0, -4)
	overlay.sub:SetWidth(648)
	overlay.sub:SetJustifyH("LEFT")
	overlay.sub:SetWordWrap(false)
	overlay.banner = banner

	local hints = CreateFrame("Frame", nil, overlay)
	UI.Name(hints, "quick.hints")
	hints:SetPoint("BOTTOM", 0, 8)
	hints:SetSize(780, S.hints)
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

	-- The flyout, over the lit bar: a frame of its own, so it can be made smaller as a whole.
	local hostFrame = CreateFrame("Frame", nil, UIParent)
	UI.Name(hostFrame, "quick.flyout")
	hostFrame:SetFrameStrata("FULLSCREEN")
	hostFrame:SetSize(UI.FlyoutSize())
	hostFrame:Hide()
	UI.AddRoot(hostFrame)
	overlay.host = hostFrame
	overlay.flyout = UI.Flyout(host, hostFrame)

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

-- Opens it. how.carry: an entry of the lists (UI.ActionTabs) in hand; how.choose = { layer,
-- spot }: Choose Action for that button and nothing else; how.back: the page of Padline's
-- window to show again after (Keybindings › Binds if none); how.slot, with how.choose: the flyout
-- picks for a place that is not the button's bind (UI.Flyout's Aim).
function Quick.Enter(how)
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
	state = { layer = UI.HeldLayer(), carry = how and how.carry or nil, back = how and how.back or nil,
		once = how and how.choose and true or nil, slot = how and how.choose and how.slot or nil }
	if UI.window and UI.window:IsShown() then
		state.reopen = true
		UI.window:Hide()
	end
	UI.BindCancel()
	overlay:Show()
	-- (Asked of the pad itself, as Padline's window does for a layer held: UI.HeldLayer.)
	state.ticker = C_Timer.NewTicker(0.05, Quick.Update)
	if state.carry then
		Say(("%s in hand: press the button to put it on"):format(state.carry.text), UI.BIND_HOW .. " Empty buttons are dashed.", state.carry.action)
	else
		SayPick()
	end
	Draw()
	if how and how.choose then
		Choose(how.choose.layer, how.choose.spot)
	end
	ns.Log("ui", "quick bind: open%s", state.carry and (" with " .. tostring(state.carry.text) .. " in hand") or "")
	return true
end

function Quick.Leave(quiet)
	if not state then
		return
	end
	local reopen, back = state.reopen and not quiet, state.back
	state.ticker:Cancel()
	Settle() -- (what is in hand with no button under it goes back: nothing is lost)
	state = nil
	UI.Bar.lifted = nil
	UI.BindCancel()
	if UI.Live then
		UI.Live.Mark(nil)
	end
	UI.Bar.Quick(nil)
	overlay.flyout:Hide()
	overlay.host:Hide()
	overlay:Hide()
	ns.Log("ui", "quick bind: closed")
	if reopen and UI.Open then
		if back and back.section and back.tab and not back.hidden then
			UI.Open(back.section, back.tab)
		else
			UI.Open("Keybindings", "Binds")
			if back then
				UI.ShowPage(back)
			end
		end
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
