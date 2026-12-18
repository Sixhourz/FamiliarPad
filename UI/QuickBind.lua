-- Quick Bind (the author, 9 Dec: the Keybindings page "still feels very confusing ... it's difficult
-- to know at a glance where that really sits on the screen"): binding on the real screen, on
-- the real bar. It is the game's own Edit Action Bars (the spellbook's Bind, then Y:
-- actionbareditframe.lua), press for press, and extended (the author, 9 Dec: FamiliarPad "is creating a
-- conflicting flow from WoW Forever's ... match it and extend it"; the one rule: "this is
-- good"). Boards M1 to M6.
--
-- Scope. FamiliarPad's window closes and the bar lights up where it sits, opened to all four sets
-- whatever the bar's layout. One rule for every button: press it, with the triggers or
-- shoulders held for its set as in play, and it is selected; what is on it is in hand.
--   As the game:   its two boxes, in its own words, in the middle of the screen: Edit Action
--                  Bars ("Press the button combination you want to change.") and, with an
--                  action in hand, Bind to Action Bar ("Press the button combination you want
--                  to use for:", the action). Another button pressed takes what is in hand;
--                  what was there comes into hand.
--   FamiliarPad's way (the author, 11 Dec 1:16 PM: "I can't bind anything to the X default set ... holding
--   for circle and square is going to annoy a lot of people"; 1:17 PM picked Options): every
--                  pad button places or selects, bare A, B, X and Y too, with one press; no
--                  holds anywhere. The game's X Unbind and B Cancel move into Options ({menu}),
--                  a short list (UI.OpenChoiceList, the one list): with an action in hand
--                  Unbind, Put Back, Choose Action, Close; an empty button selected Choose
--                  Action, Close; an action from a list Back to the List, Close. With nothing
--                  selected {menu} leaves at once. Put back is also the press of the button it
--                  came from. Choose Action is a flyout from the button (UI/Flyout.lua) with
--                  every action that can go on it; inside it B is Back, as in any list.
--                  Every button takes part: the shoulder sets, the buttons the bar has no
--                  slot for, and the bare face buttons, which the game can't change. An empty
--                  button can be selected (the game only says it has nothing to move).
--   What comes into hand (the author, 9 Dec: "it picks it up and grabs it from the Bar. Ours does
--   this, but not always"):
--     the player's own action: it moves, its slot empty meanwhile;
--     FamiliarPad's default (Target Nearest Friend on LB): it moves too, the default taken off;
--     the game's own action on a bare face button (Jump, Interact, Inspect, Back): an action like
--       any other (the author, 11 Dec: "the full gamepad should be rebindable"). Its button is drawn
--       empty while it is in hand; it moves, the game's button left with nothing (ns.SetGameFaceOff),
--       as Unbind leaves it. Landing on a face button that has the game's action brings that
--       into hand, the normal swap, and sets it off; anything put on a face button does
--       (ns.SetBind), so it never comes back by itself once that leaves;
--     a flyout or a set in the game's slot (a paladin's Auras): it moves slot to slot, as
--       the game moves it, so only between buttons of the bar.
-- From a cell of Keybindings › All Actions it opens with that action in hand, as the spellbook's Bind
-- does with a spell: the next button takes it, and the list comes back.
-- {menu} with nothing selected leaves; Escape leaves too. Opened from Keybindings, the Quick Bind special action and /fpad bind.
--
-- Promises.
--  1. While it is open every pad button is Quick Bind's: nothing is cast and no game window
--     opens. The character can still be walked, as in the game's own Edit Action Bars (seen
--     in the game by the author, 9 Dec, who asked to keep it).
--  2. The bar is the real bar in its real place; a set held shows as it does in play.
--  3. It doesn't open in a fight and closes when one starts.
--  4. Every pad button press places or selects; the commands are in Options ({menu}), the one
--     button that never takes an action here. No press is held for a meaning.
--  5. Nothing is lost by moving: an action in hand is written when it lands, and one with no
--     button under it (what a landing pushed out) goes to the empty button first selected on
--     Put Back, on leaving and when a fight starts. Only Unbind takes an action off; an action
--     put on from a list replaces what was there, as the spellbook's Bind does.
--  6. What moves is everything the player put on the button: In Combat, Out of Combat, Hold.
--  7. Options lists only what the state allows: in hand Unbind, Put Back, Choose Action, Close,
--     and with a spell that can have it, "Start Attack: Off" / "On" after Put Back (the author, 12 Dec
--     12:47 AM; Cross flips it and the list stays open, Core/StartAttack.lua); an empty button selected Choose Action, Close; from a list Back to the List, Close. The
--     tab under the box says "Press a button: Put It Here" (or Select It) and "{menu} Options". With an
--     empty button selected, bare {top} is Choose Action too (the author, 11 Dec 1:59 PM) and bare
--     {right} goes back to nothing selected (the author, 11 Dec 3:01 PM); any other press still selects.
--  8. The flyout never covers the bar, and keeps a size that can be read. While it is open the box
--     is hidden (its title names the button); it shows again as the flyout closes.
--  9. An action put on a button from a list (the spellbook's Bind, Choose Action, All Actions)
--     stays on the player's other buttons too, as the game lets a spell sit in any number of
--     slots (ns.PlacedOn); only one picked up off a button moves.
-- 10. A move or a swap re-makes the buttons once (the author, 9 Dec: lag between picking up and
--     putting down): ns.BindsTogether.
-- 11. Putting back is the press of the button it came from (or Options › Put Back); backing out
--     of a list's action is Options › Back to the List, never a face button (the author's log, 9 Dec:
--     B pressed to back out put the action on B).
--
-- Done when seen in the game: open it: the window is gone, the bar shows all four sets, the
-- box in the middle says Edit Action Bars, its tab "Press a button: Select It" and
-- "{menu} Options". Hold LT, press X: that slot is empty and marked, the box says Bind to
-- Action Bar and names the spell. Hold LT, press A: the spell is on LT + A and what was there
-- is in hand, with no pause. Hold LT, press X: it goes on LT + X (the two swapped). Press X
-- with nothing held: Interact is in hand, X drawn empty; press B: Interact is on B, Back in
-- hand; press X: Back is on X (the two swapped, no holds). {menu}: Options lists Unbind, Put Back,
-- Choose Action, Close; Put Back: everything as it was. Tap L1: Target Nearest
-- Friend is in hand (hold L1 past Hold Time and let go: its set was shown, nothing in hand); {menu} › Unbind: it is off L1, the bar's L1 slot gone. Hold LT, press
-- D-pad down (empty): it is selected; {menu} › Choose Action: the flyout opens over the bar,
-- pointing at it; B inside it is Back; choose a spell: it is on the slot and Quick Bind is
-- still open. {menu} with nothing selected: play is back and the buttons cast what they show.
-- Start a fight with it open: it closes. From Keybindings › Binds, A on a spell: the bar is
-- lit with the spell in hand; {menu} › Back to the List: nothing changed; A again, LT + B: it
-- is there, and the list is back.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local Quick = {}
UI.QuickBind = Quick
local part = ns.Part("QuickBind")

local overlay
-- state: layer = the layer shown; sel = the button selected, { layer, spot, own, loose };
-- choosing = { layer, spot } while the flyout is open; carry = an entry of the lists in hand
-- (from Keybindings › Binds); back = the page to show again (the owner says whether the window comes back);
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
local Game = ns.GameText
-- (the author, 9 Dec: "match the wording ... that the native game uses". Its two boxes: Edit Action
-- Bars, "Press the button combination you want to change.", Cancel; and Bind to Action Bar,
-- "Press the button combination you want to use for:", the action, Unbind, Cancel or Back.)
local EDIT_TITLE = Game("GAMEPAD_EDIT_FRAME_EDIT_ACTION_BARS_INFO_FRAME_TITLE", "Edit Action Bars")
local PICK_HOW = Game("GAMEPAD_EDIT_FRAME_EDIT_ACTION_BARS_INFO_FRAME_PICKUP_INSTRUCTION", "Press the button combination you want to change.")
local BIND_TITLE = Game("GAMEPAD_EDIT_FRAME_BIND_INFO_FRAME_TITLE", "Bind to Action Bar")
local BIND_HOW = Game("GAMEPAD_EDIT_FRAME_BIND_INFO_FRAME_BIND_INSTRUCTION", "Press the button combination you want to use for:")
local UNBIND, CANCEL, BACK = UI.UNBIND, Game("FRAME_ACTION_CANCEL", "Cancel"), Game("FRAME_ACTION_BACK", "Back")
-- (the author, 11 Dec 1:17 PM, replacing the hold of 9:24 AM: every pad button places or selects, so
-- no button is Unbind, Cancel or Back here; {menu} opens Options for those. Holding a trigger or
-- shoulder shows that set's buttons on the bar; group 4 review: "Hold: That Set" didn't read.)
-- (The author, 12 Dec 10:29 AM: as in the game's own bind window, the prompts sit on a tab hung under
-- the box, not in a line at the screen's foot: UI.HintRow, in the game's order, Back last. The two
-- Hold prompts are one: every shoulder and trigger shows its buttons the same way. Board QuickBindTab.)
local HINTS_PICK = { { "press", "Press a Button: Change It" }, { "holds", "Hold: Show Its Buttons" }, { "menu", "Close" } }
local HINTS_HAND = { { "press", "Press a Button: Put It Here" }, { "holds", "Hold: Show Its Buttons" }, { "menu", "Options" } }
local HINTS_EMPTY = { { "press", "Press a Button: Select It" }, { "holds", "Hold: Show Its Buttons" }, { "top", "Choose Action" }, { "right", "Back" }, { "menu", "Options" } }
local HINTS_CARRY = HINTS_HAND

-- The box's sizes: its width, the gap under the divider, the picture (40) and the room the
-- spellbook's frame takes round it (UI.ICON_FRAME at 40: 20 left, 8 right, 8 above, 16 below).
local BANNER_WIDTH, BODY_GAP, HAND = 680, 10, 40
local HAND_LEFT, HAND_TOP, HAND_BELOW = 20, 8, 16
local HAND_ROOM = HAND_LEFT + HAND + 8 + 12
-- (Start Attack's mark after the name in hand. Up here: Say uses it, and a local declared below
-- a function is a nil global inside it. The author's game, 12 Dec 8:18 AM.)
local ATTACK_CHIP = 18
-- The banner: what is selected or in hand (its picture too), and what to press. game: one of
-- the game's own shoulder-layer buttons (ns.GameLayerAction), for its picture.
-- A button's actions, one row each, when it has more than one (held list item 11, the author 11 Dec
-- 2:59 PM): only the ones set, never an Empty row, each with its picture and which it is, and Now
-- on the one a press does now. One action alone shows as before: its picture and name.
local PART_H, PART_ICON, PART_LABEL = 30, 24, 120
local function PartRow(index)
	local rows = overlay.parts
	if rows[index] then
		return rows[index]
	end
	local row = CreateFrame("Frame", nil, overlay.banner)
	UI.Name(row, "quick.part")
	row:SetSize(BANNER_WIDTH - 32, PART_H)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(PART_ICON, PART_ICON)
	row.icon:SetPoint("LEFT", 0, 0)
	UI.IconEdge(row.icon)
	row.which = UI.Text(row, "GameFontHighlightSmall", C.muted)
	row.which:SetPoint("LEFT", PART_ICON + 10, 0)
	row.which:SetWidth(PART_LABEL)
	row.which:SetJustifyH("LEFT")
	row.which:SetWordWrap(false)
	row.name = UI.Text(row, "GameFontNormal", C.text)
	row.name:SetPoint("LEFT", PART_ICON + 10 + PART_LABEL, 0)
	row.name:SetWidth(BANNER_WIDTH - 32 - PART_ICON - 10 - PART_LABEL - 60)
	row.name:SetJustifyH("LEFT")
	row.name:SetWordWrap(false)
	row.now = UI.NowTag(row)
	row.now:SetPoint("RIGHT", 0, 0)
	rows[index] = row
	return row
end
-- Which of a button's actions a press does now: In Combat in a fight; out of one its Out of
-- Combat action if it has one (and Out of Combat Buttons is on), else In Combat. (Bar.Shows.)
local function NowWhich(own)
	if not InCombatLockdown() and not UnitAffectingCombat("player") and ns.db.idleButtons and own.idle then
		return "idle"
	end
	return own.combat and "combat" or nil
end
local function Parts(own)
	if not own or own.text then
		return nil
	end
	local list = {}
	for _, which in ipairs(ns.WHICH) do
		if own[which] then
			table.insert(list, { which = which, action = own[which], now = which == NowWhich(own) })
		end
	end
	return #list > 1 and list or nil
end
Quick.Parts = Parts

local function Say(title, sub, action, game, head, how, parts)
	-- (Dressed as the look pass, board QuickBindLook: the game's title in its yellow over its
	-- divider, then the action's picture in the spellbook's frame beside the words.)
	overlay.tag:SetText(head or EDIT_TITLE)
	local icon = overlay.hand
	icon:SetTexCoord(0, 1, 0, 1)
	-- (With a list of the button's actions, each row has its own picture: no big one.)
	local shown = not parts and ((action ~= nil and UI.ShowIcon(icon, action) ~= false) or (game ~= nil and UI.ShowGameIcon(icon, game)))
	icon:SetShown(shown and true or false)
	if icon.frame then
		icon.frame:SetShown(shown and true or false)
	end
	local indent = shown and HAND_ROOM or 0
	-- (how: the game's instruction over the action's name, as in its Bind to Action Bar box.)
	overlay.how:SetText(how or "")
	overlay.how:SetShown(how ~= nil)
	overlay.how:ClearAllPoints()
	overlay.how:SetPoint("TOPLEFT", overlay.rule, "BOTTOMLEFT", indent, -BODY_GAP)
	overlay.title:ClearAllPoints()
	if how then
		overlay.title:SetPoint("TOPLEFT", overlay.how, "BOTTOMLEFT", 0, -4)
	else
		overlay.title:SetPoint("TOPLEFT", overlay.rule, "BOTTOMLEFT", indent, -BODY_GAP)
	end
	local wide = BANNER_WIDTH - 32 - indent
	overlay.how:SetWidth(wide)
	overlay.title:SetWidth(wide)
	overlay.sub:SetWidth(wide)
	overlay.title:SetText(parts and "" or title)
	overlay.title:SetShown(not parts)
	-- (Start Attack On for the spell in hand: its mark after the name, Core/StartAttack.lua.)
	local attack = not parts and UI.AttackOn(action)
	overlay.attack:SetShown(attack and true or false)
	if attack then
		overlay.attack:ClearAllPoints()
		overlay.attack:SetPoint("LEFT", overlay.title, "LEFT", math.min(overlay.title:GetStringWidth(), wide - ATTACK_CHIP - 4) + 4, 0)
	end
	overlay.sub:SetText(sub or "")
	-- (The rows in place of the name, then the words under them.)
	local above = parts and (how and overlay.how or overlay.rule) or overlay.title
	for index, part in ipairs(parts or {}) do
		local row = PartRow(index)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, index == 1 and -4 or 0)
		row.icon:SetShown(UI.ShowIcon(row.icon, part.action) ~= false)
		row.which:SetText(ns.WHICH_SAID[part.which])
		row.name:SetText(ns.ActionText(part.action))
		row.now:SetShown(part.now and true or false)
		row:Show()
		above = row
	end
	for index = #(parts or {}) + 1, #overlay.parts do
		overlay.parts[index]:Hide()
	end
	overlay.sub:ClearAllPoints()
	overlay.sub:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, parts and -4 or -6)
	-- (The box is as tall as what it says, pictures in the text included: the author, 10 Dec, its last
	-- line hung below a box of a fixed 104. GAME_FACTS, sizes on a real screen.)
	local head = UI.FRAME.top + 4 + 1 + BODY_GAP
	local body = (how and (overlay.how:GetStringHeight() + 4) or 0)
		+ (parts and (4 + #parts * PART_H - 2) or overlay.title:GetStringHeight())
	if (sub or "") ~= "" then
		body = body + 6 + overlay.sub:GetStringHeight()
	end
	if shown then
		body = math.max(body, HAND + HAND_BELOW)
	end
	overlay.bannerBase = math.ceil(head + body + 14)
	overlay.banner:SetHeight(overlay.bannerBase)
end
local NEXT = "Press the next button to change, or {menu} to close."
local function SayPick(after)
	-- (In a form whose bar covers a set, the box says so: spec "Forms and stances in v1".)
	local covered, form
	if ns.FormCover then
		covered, form = ns.FormCover()
	end
	local sets = { LT = "{lt}", RT = "{rt}", LTRT = "{lt} + {rt}" }
	local note = covered and sets[covered] and ("%s: the %s set is your form's bar."):format(form, sets[covered]) or nil
	Say(PICK_HOW, (after or "Hold {lt}, {rt}, {lb} or {rb} first for that set.") .. (note and (" " .. note) or ""))
end
-- (In hand: the game's Bind to Action Bar box, its own words and the action.)
-- own: the whole of what is in hand, to list a button's actions when it has more than one.
local function SayHand(name, from, action, note, own)
	local sub = from and ("From " .. from .. ".") or ""
	if note then
		sub = (sub ~= "" and sub .. " " or "") .. note .. "."
	end
	Say(name, sub, action, nil, BIND_TITLE, BIND_HOW, Parts(own))
end
-- The box sits in the middle of the screen, as the game's (the author, 9 Dec: "more to the middle
-- ... instead of the top"); at the top while Choose Action's list is open over the bar.
-- With its tab under it the box moves up by the tab's height, so the two end where the box alone
-- did and the bar keeps the room it had (the mark and the action in hand go over their slot); never
-- off the top of the screen.
-- (Its size: UI/Fit.lua's rule, "quick.banner", the box and its tab together, at one scale.)
local function PlaceBanner(choosing)
	local tab = overlay.tab:IsShown() and overlay.tab:GetHeight() or 0
	local scale = UI.Fit(overlay.banner, "quick.banner", BANNER_WIDTH, (overlay.banner:GetHeight() or 0) + tab)
	overlay.tab:SetScale(scale)
	overlay.banner:ClearAllPoints()
	if choosing then
		overlay.banner:SetPoint("TOP", 0, -24 / scale)
	else
		local most = ((UIParent:GetHeight() or 768) - (overlay.banner:GetHeight() or 0) * scale) / 2 - 8
		overlay.banner:SetPoint("CENTER", 0, math.min(110 + tab * scale, most) / scale)
	end
end

-- The box's prompts on its tab (the game's hint row hung from the box's BOTTOMLEFT, as wide as the
-- box, wrapping). overlay.hints: the tab's texts. No line at the screen's foot.
local function TabHints(list)
	overlay.tab:Show()
	UI.HintRow.Words(overlay.tab, list, overlay.banner:GetWidth() or BANNER_WIDTH)
	overlay.hints = overlay.tab.texts
end
-- While Choose Action is open (the box hidden), its prompts hang the same way under it (board
-- QuickBindTab, step 4: held until Choose Action showed names, built with board ActionNames).
local function FlyHints(list)
	overlay.tab:Hide()
	local tab = overlay.flyTab
	tab:Show()
	UI.HintRow.Words(tab, list, overlay.host:GetWidth())
	overlay.hints = tab.texts
end

-- (the author, 10 Dec, at 3440x1440: the row was hard to read, its button pictures small and the
-- Selected tag over its name. The pictures are the size of the window's button tokens now (22,
-- 34.8 wide in the game), and the row has room above its buttons for the mark and its tag, and
-- round them for the mark's edge: nothing of it leaves the row's panel.)
local EXTRA, EXTRA_STEP, EXTRA_KEY = 40, 52, 22
local EXTRA_EDGE, EXTRA_HIGH = 14, EXTRA + 44 -- (the mark is 8 out, its tag 22 above that)
local EXTRA_TAG_ROOM = 8 + 2 + 20 + 6
local EXTRA_TITLE_WIDTH = 150 -- (room for "Not on the Bar" in the band with one button)
-- How big the box is drawn: UI/Fit.lua's rule, "quick.extras" (a share of the screen's width, so a
-- pad with back buttons doesn't make it long; the author's first Legion Go S run, 14 Dec, 1920 x 1200
-- on an 8-inch screen at UI scale 1: "too large for smaller screens". At 3440 x 1440 at 0.64 it was
-- 11% of the width; there it was 26%, and 46% with the back buttons). Full size where it fits.
local EXTRA_COLUMNS = 5
-- How big (fit, 1 = full size) and how many buttons to a row (at most five: the back buttons go on a
-- second row above, with room between for the mark's tag; fewer to a row when even the rule's least
-- size is too wide).
local EXTRA_RIGHT, EXTRA_BAR_GAP = 24, 8 -- (its right edge from the screen's; clear of the bar)
-- The width beside the bar (the box sits at the screen's bottom right): nil when the bar isn't placed.
local function BesideBar()
	local bar = UI.Bar and UI.Bar.Box and UI.Bar.Box()
	local left = bar and bar:IsShown() and bar:GetLeft()
	if not left then
		return nil
	end
	local ratio = (bar:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
	return math.max(0, (UIParent:GetWidth() or 0) - EXTRA_RIGHT - EXTRA_BAR_GAP - (left + bar:GetWidth()) * ratio)
end
local function ExtrasFit(count)
	local columns = math.max(1, math.min(count, EXTRA_COLUMNS))
	local beside = BesideBar()
	while true do
		local rows = math.max(1, math.ceil(count / columns))
		local width = columns * EXTRA_STEP - 8 + 2 * EXTRA_EDGE
		local height = UI.FRAME.top + rows * EXTRA_TAG_ROOM + rows * EXTRA_HIGH + EXTRA_EDGE
		local fit, short = UI.Fit(overlay and overlay.extras, "quick.extras", width, height, { measure = true, most = { beside } })
		if not short or columns == 1 then
			return fit, columns, rows
		end
		columns = columns - 1
	end
end
Quick.ExtrasFit = ExtrasFit
local function LayExtra(extra, index, fit, columns, rows)
	local cell = math.floor(EXTRA * fit + 0.5)
	local column, row = (index - 1) % columns, rows - 1 - math.floor((index - 1) / columns)
	extra:SetSize(math.floor((EXTRA_STEP - 8) * fit + 0.5), math.floor(EXTRA_HIGH * fit + 0.5))
	extra:ClearAllPoints()
	extra:SetPoint("BOTTOMLEFT", (column * EXTRA_STEP + EXTRA_EDGE) * fit,
		(EXTRA_EDGE + row * EXTRA_HIGH) * fit + row * EXTRA_TAG_ROOM)
	extra.back:SetSize(cell, cell)
	extra.socket:SetSize(cell, cell)
	extra.key.keySize = math.floor(EXTRA_KEY * fit + 0.5)
end
local function MakeExtra(parent, index)
	local extra = CreateFrame("Frame", nil, parent)
	UI.Name(extra, "quick.extra")
	extra:SetSize(EXTRA_STEP - 8, EXTRA_HIGH)
	extra:SetPoint("BOTTOMLEFT", (index - 1) * EXTRA_STEP + EXTRA_EDGE, EXTRA_EDGE)
	-- (Dressed, board QuickBindLook b: the game's empty round socket and its slot's edge, so the
	-- row reads as part of the bar. Plain without the art.)
	extra.back = extra:CreateTexture(nil, "BACKGROUND")
	if UI.HasArt("gamepad-actionbar-circleslot-blank-normal") then
		extra.back:SetAtlas("gamepad-actionbar-circleslot-blank-normal")
	else
		UI.Fill(extra.back, C.box)
	end
	extra.back:SetSize(EXTRA, EXTRA)
	extra.back:SetPoint("TOP")
	-- (The round socket as a frame of its own: the mark sits on it, not on the whole cell with
	-- its key under it. The author, 11 Dec 2:33 PM: the gold ring sat below the socket.)
	extra.socket = CreateFrame("Frame", nil, extra)
	extra.socket:SetSize(EXTRA, EXTRA)
	extra.socket:SetPoint("TOP")
	extra.icon = extra:CreateTexture(nil, "ARTWORK")
	extra.icon:SetAllPoints(extra.back)
	UI.Round(extra, extra.icon, extra.back)
	if UI.HasArt("gamepad-actionbar-circleslot-border-normal") then
		extra.border = extra:CreateTexture(nil, "OVERLAY")
		extra.border:SetAtlas("gamepad-actionbar-circleslot-border-normal")
		extra.border:SetAllPoints(extra.back)
		extra.border:SetAlpha(0.8)
	end
	extra.key = UI.Text(extra, "GameFontHighlightSmall", C.text)
	extra.key.keySize = EXTRA_KEY
	extra.key:SetPoint("BOTTOM", 0, 0)
	return extra
end

-- The row of buttons that aren't on the bar: each shows what a tap does on the layer shown.
local function ShowExtras()
	local list = Extras()
	local lifted = UI.Bar.lifted
	local fit, columns, rows = ExtrasFit(#list)
	overlay.extras.fit = fit
	overlay.extras:SetSize(math.max(EXTRA_TITLE_WIDTH, (columns * EXTRA_STEP - 8 + 2 * EXTRA_EDGE) * fit),
		UI.FRAME.top + rows * EXTRA_TAG_ROOM + (rows * EXTRA_HIGH + EXTRA_EDGE) * fit)
	for index, spot in ipairs(list) do
		local extra = overlay.extraList[index] or MakeExtra(overlay.extras, index)
		overlay.extraList[index] = extra
		LayExtra(extra, index, fit, columns, rows)
		extra.spot, extra.socket.spot = spot, spot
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
local DOUBLE_TAP_SIDE = { LTLT = "LT", RTRT = "RT" }
-- Whether a layer's buttons are on screen now: the trigger bars always, the Button bar's
-- place holds the shoulder layer held (and the row off the bar follows the layer shown); a
-- Double Tap set held is on its trigger's bar, in that set's place.
local function OnScreen(layer, spot)
	if not ns.IN_BAR[spot] then
		return layer == state.layer
	end
	local side = DOUBLE_TAP_SIDE[state.layer]
	if side and (layer == state.layer or layer == side) then
		return layer == state.layer
	end
	if DOUBLE_TAP_SIDE[layer] then
		return false
	end
	return TRIGGER_LAYER[layer] or layer == ((TRIGGER_LAYER[state.layer] or side) and "" or state.layer)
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
			return extra.socket
		end
	end
	return nil
end

local function Text(own)
	if own and own.text then
		return own.text -- (a flyout or a set, moved slot to slot)
	end
	return ns.ActionText(own and (own.combat or own.idle or own.hold) or nil)
end
local function Icon(own)
	if not own then
		return nil
	end
	-- (A flyout or a set moved slot to slot has no action of FamiliarPad's: its picture as the game's.)
	return own.combat or own.idle or own.hold or (own.icon and { kind = "game", texture = own.icon }) or nil
end

-- What the mark keeps clear of: every button on screen, the box, its tab, the prompt line, and for a bar
-- button the row off the bar (UI/QuickMark.lua, promises 3 and 4).
local function Blocks(target, extra)
	local list, seen = { overlay.banner, overlay.tab }, {}
	if not extra then
		table.insert(list, overlay.extras)
	end
	if overlay.host:IsShown() then
		table.insert(list, overlay.host)
	end
	for layer in pairs(ns.LAYER_NAME) do
		for _, entry in ipairs(ns.SPOTS) do
			local frame = SlotFrame(layer, entry.spot)
			if frame and frame ~= target and not seen[frame] then
				seen[frame] = true
				table.insert(list, frame)
			end
		end
	end
	return list
end

local function Mark(layer, spot, kind, text, own)
	local slot = layer and SlotFrame(layer, spot) or nil
	if not slot then
		if overlay.extras.glow then
			overlay.extras.glow:Hide()
		end
		if overlay.banner.glow then
			overlay.banner.glow:Show()
		end
		UI.QuickMark.Hide()
		return
	end
	local extra = not ns.IN_BAR[spot]
	-- (The glow where the button selected is: the row off the bar, or the box.)
	if overlay.extras.glow then
		overlay.extras.glow:SetShown(extra)
	end
	if overlay.banner.glow then
		overlay.banner.glow:SetShown(not extra)
	end
	UI.QuickMark.Show(slot, { kind = kind, text = text, action = own and Icon(own) or nil,
		blocks = Blocks(slot, extra), inside = extra and overlay.extras or nil })
end

-- The mark for what is going on: the button chosen for, the one selected, or the one just changed.
local function MarkNow()
	local choosing, sel, changed = state.choosing, state.sel, state.changed
	if choosing then
		Mark(choosing.layer, choosing.spot, "choosing", "Choosing")
	elseif sel then
		local kind = sel.loose and "from" or sel.own and "hand" or "selected"
		Mark(sel.layer, sel.spot, kind, sel.loose and "From Here" or sel.own and "In Hand" or "Selected", sel.own)
	elseif changed then
		Mark(changed.layer, changed.spot, "changed", "Changed")
	else
		Mark(nil)
	end
end

-- Where the flyout goes: over the bar (under it, if there is more room there), its pointer on
-- the button, made smaller as a whole if the room is less than its size. The bar and the
-- banner are never covered.
local POINTER = 14
-- (Room at the top of the screen: 24. The box is hidden while Choose Action is open: its title
-- already names the button, the author 11 Dec 2:40 PM: "doesn't know why it's there".)
local function BannerRoom()
	return 24
end
local function PlaceFlyout()
	local choosing = state and state.choosing
	if not choosing then
		return
	end
	local host, box = overlay.host, UI.Bar and UI.Bar.Box and UI.Bar.Box()
	-- (Its prompts' tab hangs under it: the two together are what must fit, and the pointer starts
	-- under the tab when the flyout is over the bar.)
	local tab = overlay.flyTab:IsShown() and overlay.flyTab:GetHeight() or 0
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
	local over, under = screenH - math.max(top, targetTop or top) - BannerRoom() - POINTER, bottom - 56 - POINTER
	local above = over >= under or not ns.IN_BAR[choosing.spot]
	local room = math.max(above and over or under, 120)
	-- (As many rows of actions as the room holds at full size, from four up to twice the first height;
	-- a short room shows fewer rows and scrolls rather than drawing everything smaller.)
	if overlay.flyout:SetRows(UI.FlyoutRowsFor(math.min(room, screenH - 16) - tab)) then
		overlay.flyout:Show()
	end
	local width, height = UI.FlyoutSize(overlay.flyout.items.rows)
	-- (UI/Fit.lua's rule, "quick.flyout": the room over or under the bar, and the screen less 8 a side.)
	local scale = UI.Fit(host, "quick.flyout", width, height + tab, { most = { screenW - 16, room } })
	host:ClearAllPoints()
	local x = math.max(8, math.min(screenW - 8 - width * scale, aim - width * scale / 2))
	if above then
		host:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / scale, (math.max(top, targetTop or top) + POINTER) / scale + tab)
	else
		host:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, (bottom - POINTER) / scale)
	end
	overlay.flyout:Point((aim - x) / scale, above, above and tab or 0)
	overlay.above = above
end
Quick.PlaceFlyout = PlaceFlyout

-- (Double Tap, Core/DoubleTap.lua: while a switch is On the line names its sets too, reached as
-- in play: tap the trigger, then hold it. Board DoubleTap, 4.)
local function WithDoubleTap(list)
	local lt, rt = ns.DoubleTapOn("LT"), ns.DoubleTapOn("RT")
	if not (lt or rt) then
		return list
	end
	local with = {}
	for index, hint in ipairs(list) do
		with[index] = hint
	end
	table.insert(with, { lt and rt and "doubletap" or lt and "ltlt" or "rtrt", "Double Tap: More Sets" })
	return with
end
Quick.WithDoubleTap = WithDoubleTap

local function Draw()
	local choosing, sel = state.choosing, state.sel
	-- (What is in hand has left its slot, as in the game: UI/Bar.lua draws it empty. The game's own
	-- face action too: it is an action like any other, the author 11 Dec.)
	UI.Bar.lifted = not choosing and sel and sel.own and not sel.loose and sel or nil
	UI.Bar.Quick(choosing and choosing.layer or state.layer)
	ShowExtras()
	overlay.host:SetShown(choosing ~= nil)
	overlay.banner:SetShown(choosing == nil)
	if choosing then
		PlaceBanner(true)
		overlay.flyout:Show()
		FlyHints(overlay.flyout.hints)
		PlaceFlyout()
	else
		overlay.flyTab:Hide()
		overlay.flyout:Hide()
		TabHints(WithDoubleTap(state.carry and HINTS_CARRY
			or sel and (sel.own and HINTS_HAND or HINTS_EMPTY) or HINTS_PICK))
		PlaceBanner(false)
	end
	MarkNow()
end

-- The game's own face action on a bare face button, as an action to hold (Jump, Interact, Inspect,
-- Back), or nil. (Interact belongs out of a fight too: it goes on as the list puts it on.)
local function GameOwn(layer, spot)
	local shows = ns.ButtonAction(layer, spot)
	if not (shows and shows.kind == "game") or ns.GetBind(layer, spot) and ns.GetBind(layer, spot).combat then
		return nil
	end
	local action = { kind = "command", name = shows.name }
	if not (ns.ValidAction(action) and ns.CanFireCommand and ns.CanFireCommand(shows.name)) then
		return nil
	end
	local which = "combat"
	for _, entry in ipairs(ns.SPECIAL_ACTIONS or {}) do
		if ns.SameAction(entry.action, action) then
			which = entry.which == "idle" and ns.db.idleButtons and "idle" or "combat"
		end
	end
	return { [which] = action }
end

-- A button pressed with nothing in hand: it is selected, and what is on it is in hand.
--   the player's own action: it moves (its slot is empty meanwhile, as in the game);
--   FamiliarPad's default (Target Nearest Friend on LB): it moves too, the default taken off;
--   the game's own face action (Jump, Interact, Inspect, Back): it moves too, its button drawn
--     empty meanwhile, the game's button left with nothing once it lands (the author, 11 Dec);
--   a flyout or a set in the crossbar slot: it moves slot to slot, as the game moves it.
-- What a button holds that can be picked up or taken off: { layer, spot, own, and raw (the game's
-- crossbar slot), default (FamiliarPad's default targeting) or game (the game's own face action) }.
-- own is nil on an empty button. (Your Buttons' Unbind takes the same: Quick.UnbindButton.)
local function Holding(layer, spot)
	-- (In a form whose bar covers this set: the form's own slot, as the game's Bind has it.
	-- Spec "Forms and stances in v1".)
	local formSlot = ns.FormSlot and ns.FormSlot(layer, spot)
	if formSlot then
		local sel = { layer = layer, spot = spot, form = true }
		if ns.API.HasAction(formSlot) then
			local kind, id = GetActionInfo(formSlot)
			local action = (kind == "spell" or kind == "item") and { kind = kind, id = id } or nil
			sel.own, sel.raw = { slot = formSlot, combat = action, text = action and ns.ActionText(action) or "The game's action" }, true
		end
		return sel
	end
	local own, fixed = ns.ButtonOwn(layer, spot)
	local sel = { layer = layer, spot = spot, own = own }
	local shows = ns.ButtonAction(layer, spot)
	if not own and fixed and ns.CrossbarSlot(layer, spot) then
		local slot = ns.CrossbarSlot(layer, spot)
		local kind, id = GetActionInfo(slot)
		local name = kind == "flyout" and GetFlyoutInfo and GetFlyoutInfo(id) or nil
		-- (Its picture for the box and the mark: the slot's own, else a flyout's from the spellbook.)
		local icon = ns.API.GetActionTexture(slot) or (kind == "flyout" and ns.FlyoutIcon(id)) or nil
		sel.own, sel.raw = { slot = slot, text = name or "The game's action", icon = icon }, true
	elseif not own and shows and shows.default then
		sel.own, sel.default = { combat = { kind = shows.kind, name = shows.name, id = shows.id } }, true
	elseif not own and GameOwn(layer, spot) then
		sel.own, sel.game = GameOwn(layer, spot), true
	end
	return sel
end
-- Takes what a button holds off it: the game's face action goes off as a default does, the game's
-- slot is emptied, FamiliarPad's default goes off, an own bind is cleared. The words for it.
local function TakeOff(sel)
	if sel.game then
		-- (the author, 10 Dec: Back couldn't be taken off {right}. Off now, as a default is.)
		ns.SetGameFaceOff(sel.spot, true)
	elseif sel.raw then
		ClearCursor()
		PickupAction(sel.own.slot)
		ClearCursor()
	elseif sel.default then
		ns.DefaultOff(sel.layer, sel.spot, true)
	elseif not sel.loose then
		ns.SetButton(sel.layer, sel.spot, nil)
	end
	return Text(sel.own)
end
-- (Keybindings › Your Buttons, Square: the same as Quick Bind's Unbind on that button.) The words
-- for what came off, or nil when the button held nothing.
function Quick.UnbindButton(layer, spot)
	if spot == "menu" or not ns.CanBind(layer, spot) then
		return nil
	end
	local sel = Holding(layer, spot)
	if not sel.own then
		return nil
	end
	local text = TakeOff(sel)
	ns.Log("ui", "unbind %s: %s", ns.BindName(layer, spot), tostring(text))
	return text
end

local function Select(layer, spot)
	if spot == "menu" or not ns.CanBind(layer, spot) then
		return
	end
	local sel = Holding(layer, spot)
	local own = sel.own
	local shows = not sel.form and ns.ButtonAction(layer, spot) or nil -- (a form's empty slot is empty)
	state.sel, state.changed = sel, nil
	local keys = ns.BindKeys(layer, spot)
	-- (The game's own sounds, board QuickBindLook d: pick up, put down, Unbind, Put Back.)
	UI.Sound(sel.own and "choose" or "move")
	if sel.own then
		SayHand(Text(sel.own), keys, Icon(sel.own),
			sel.game and "The game's own: put on another button, it moves there" or nil, sel.own)
	else
		-- (What the game itself has on a shoulder layer's button, while FamiliarPad's Targeting is off.)
		local game = not shows and ns.SHOULDER_SPOT[layer] and not ns.GetBind(layer, spot) and ns.GameLayerAction
			and not ns.OwnTargeting() and ns.GameLayerAction(layer, spot) or nil
		Say(("%s: %s"):format(keys, game and game.text or ns.ActionText(shows)),
			(shows or game) and "The game's own action. {top} Choose Action puts something else here."
			or "{top} Choose Action to put something on it.", shows, game)
	end
	ns.Log("ui", "quick bind: select %s (%s)", ns.BindName(layer, spot), sel.own and Text(sel.own) or "nothing to move")
	Draw()
end

-- What is in hand goes back under a button, if it has none: the empty one first selected.
local function Settle()
	local sel = state and state.sel
	if sel and sel.loose and sel.own then
		ns.BindsTogether(function()
			ns.SetButton(sel.layer, sel.spot, sel.own)
			if sel.undoDefault then
				ns.DefaultOff(sel.undoDefault.layer, sel.undoDefault.spot, false)
			end
		end)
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
		UI.Sound("close")
		Settle()
		state.sel = nil
		SayPick()
		Draw()
		return
	end
	local there, fixed = ns.ButtonOwn(layer, spot)
	-- (A bare face button with the game's own action: that comes into hand, as any action does,
	-- and the game's button is set off, so it never comes back by itself. The author, 11 Dec.)
	local game = not there and not fixed and GameOwn(layer, spot)
	there = there or game or nil
	local keys = ns.BindKeys(layer, spot)
	local formTo = ns.FormSlot and ns.FormSlot(layer, spot)
	if sel.raw or fixed or formTo then
		-- (A flyout or a set: the game's own slots swap, as its Edit Action Bars does it. Both
		-- buttons need a crossbar slot. In a form, its bar's own slots: spec "Forms and stances".)
		local to = formTo or ns.CrossbarSlot(layer, spot)
		if formTo and not sel.raw and sel.own and sel.own.combat and not InCombatLockdown() then
			-- (One of FamiliarPad's own actions onto the form's slot: it lands there, as the
			-- spellbook's Bind puts it, and leaves where it came from.)
			if ns.PlaceInSlot(formTo, sel.own.combat) then
				if not sel.loose then
					TakeOff(sel)
				end
				ns.Log("ui", "quick bind: %s to %s, the form's slot %d", Text(sel.own), ns.BindName(layer, spot), formTo)
				UI.Sound("tab")
				SayPick(("%s is on %s now."):format(Text(sel.own), keys))
				state.sel, state.changed = nil, { layer = layer, spot = spot }
				Draw()
				return
			end
		end
		local from = sel.raw and sel.own.slot or (not sel.loose and not sel.game and not sel.default and ns.CrossbarSlot(sel.layer, sel.spot))
		if not (to and from) or InCombatLockdown() then
			SayHand(Text(sel.own), ns.BindKeys(sel.layer, sel.spot), Icon(sel.own),
				sel.raw and "It only goes on a button of the bar" or "That button holds something of the game's that only swaps with a bar button")
			return
		end
		ClearCursor()
		PickupAction(from)
		PlaceAction(to)
		if GetCursorInfo() then
			PlaceAction(from)
		end
		ClearCursor()
		ns.Log("ui", "quick bind: %s to %s, slot to slot", Text(sel.own), ns.BindName(layer, spot))
		UI.Sound("tab")
		SayPick(("%s is on %s now."):format(Text(sel.own), keys))
		state.sel, state.changed = nil, { layer = layer, spot = spot }
		Draw()
		return
	end
	ns.BindsTogether(function()
		if sel.default then
			ns.DefaultOff(sel.layer, sel.spot, true)
		elseif sel.game then
			ns.SetGameFaceOff(sel.spot, true) -- (it moves: the game's button is left with nothing)
		elseif not sel.loose then
			ns.SetButton(sel.layer, sel.spot, nil)
		end
		if game then
			ns.SetGameFaceOff(spot, true)
		end
		ns.SetButton(layer, spot, sel.own)
	end)
	ns.Log("ui", "quick bind: %s to %s", Text(sel.own), ns.BindName(layer, spot))
	UI.Sound("tab")
	if there then
		-- (As the game: stay holding, now the action that was there.)
		SayHand(Text(there), nil, Icon(there), ("%s is on %s now"):format(Text(sel.own), keys), there)
		-- (A default leaves no empty button behind it: on Cancel what was pushed out goes back on
		-- this button, and the default is back on its own.)
		if sel.default then
			state.sel = { layer = layer, spot = spot, own = there, loose = true,
				undoDefault = { layer = sel.layer, spot = sel.spot } }
		else
			state.sel = { layer = sel.layer, spot = sel.spot, own = there, loose = true }
		end
	else
		SayPick(("%s is on %s now."):format(Text(sel.own), keys))
		state.sel, state.changed = nil, { layer = layer, spot = spot }
	end
	Draw()
end

local function Unbind()
	local sel = state.sel
	if not sel.own then
		return -- (nothing on it)
	end
	TakeOff(sel)
	ns.Log("ui", "quick bind: unbind %s", Text(sel.own))
	UI.Sound("off")
	SayPick(("%s: %s. It is off the bar."):format(Text(sel.own), UNBIND))
	state.sel, state.changed = nil, not sel.loose and { layer = sel.layer, spot = sel.spot } or nil
	Draw()
end

local function Cancel()
	UI.Sound("close")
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
local FLYOUT_WHERE = "A flyout goes on {dpad}, or on a button with {lt} or {rt} held"
local function SayCarry(entry, note)
	if entry.flyout then
		Say(entry.text, note and (note .. ".") or "", nil, entry.icon and { texture = entry.icon } or nil, BIND_TITLE, BIND_HOW)
	else
		SayHand(entry.text, nil, entry.action, note)
	end
end
Quick.SayCarry = SayCarry

-- A spellbook flyout in hand: it goes into the button's crossbar slot, as the game's own Bind puts
-- it, since only the game's bar button opens a flyout (Core/Press.lua). A button with no slot (the
-- bare face buttons, the shoulders, the sticks) can't take it: the box says where it goes.
local function LandFlyout(layer, spot, entry)
	local slot = ns.CrossbarSlot(layer, spot)
	-- (Flyouts Open as Rings On: a button with no slot takes the flyout's ring, Core/RingSources.lua.)
	local ring = not slot and ns.db.flyoutRings and ns.FlyoutRingOf and ns.FlyoutRingOf(entry.flyout.id)
	if ring and not InCombatLockdown() then
		local action = { kind = "ring", name = ring }
		ns.BindsTogether(function()
			ns.SetBind(layer, spot, "combat", action)
		end)
		ns.Log("ui", "quick bind: flyout %s on %s as a ring, from the spellbook", entry.text, ns.BindName(layer, spot))
		UI.Sound("tab")
		Quick.LeaveOnRelease()
		return
	end
	if not slot or InCombatLockdown() then
		SayCarry(entry, FLYOUT_WHERE)
		return
	end
	local placed
	ns.BindsTogether(function()
		local bind = ns.GetBind(layer, spot)
		if bind and bind.combat then
			ns.SetBind(layer, spot, "combat", nil) -- (FamiliarPad's own In Combat action there goes off)
		end
		placed = ns.PlaceFlyout(slot, entry.flyout)
	end)
	if not placed then
		SayCarry(entry, "The game didn't take it on that button")
		return
	end
	ns.Log("ui", "quick bind: flyout %s on %s, from the spellbook", entry.text, ns.BindName(layer, spot))
	UI.Sound("tab")
	Quick.LeaveOnRelease()
end

local function LandCarry(layer, spot)
	local entry = state.carry
	if spot == "menu" or not ns.CanBind(layer, spot) then
		return
	end
	if entry.flyout then
		LandFlyout(layer, spot, entry)
		return
	end
	-- (In a form whose bar covers this set: into the form's own slot. Spec "Forms and stances".)
	local formSlot = ns.FormSlot and ns.FormSlot(layer, spot)
	if formSlot then
		if InCombatLockdown() or not ns.PlaceInSlot(formSlot, entry.action) then
			SayHand(entry.text, nil, entry.action, "Only a spell, an item or a macro goes on your form's bar, out of a fight")
			return
		end
		ns.Log("ui", "quick bind: %s on %s, the form's slot %d", entry.text, ns.BindName(layer, spot), formSlot)
		UI.Sound("tab")
		Quick.LeaveOnRelease()
		return
	end
	local _, fixed = ns.ButtonOwn(layer, spot)
	if fixed then
		SayHand(entry.text, nil, entry.action, "That button holds something of the game's that FamiliarPad can't move: press another")
		return
	end
	-- (A special action that belongs out of a fight, Mount, goes on as Out of Combat; with Out
	-- of Combat Buttons off, Keybindings › Config, as In Combat, or it would do nothing.)
	local which = entry.which == "idle" and not ns.db.idleButtons and "combat" or entry.which or "combat"
	ns.BindsTogether(function()
		ns.SetBind(layer, spot, which, entry.action)
		ns.PlacedOn(entry.action, { layer = layer, spot = spot, which = which })
	end)
	ns.Log("ui", "quick bind: %s on %s (%s), from the list", entry.text, ns.BindName(layer, spot), which)
	UI.Sound("tab")
	Quick.LeaveOnRelease()
end

-- A button is known (now, or when a lone shoulder is let go: UI.BindPress). Every button places
-- or selects, bare Cross, Square, Triangle and Circle too (the author, 11 Dec 1:17 PM: "I can't bind
-- anything to the X default set"; holds to place "annoy"): with something in hand it lands there
-- (on the button it came from: put back), else that button is selected.
local function Press(layer, spot)
	if not state or state.leaving then
		return -- (a lone shoulder let go while leaving: nothing more lands)
	end
	local sel = state.sel
	if state.carry then
		LandCarry(layer, spot)
	elseif sel and sel.own then
		Land(layer, spot)
	elseif sel and layer == "" and spot == "right" then
		-- (An empty button selected, nothing in hand: bare Circle goes back, to nothing selected.
		-- The author, 11 Dec 3:01 PM. Pressed again, it selects Circle's own button.)
		UI.Sound("close")
		state.sel = nil
		SayPick()
		Draw()
	elseif sel and layer == "" and spot == "top" then
		-- (An empty button selected, the box saying Edit Action Bars: bare Triangle is Choose
		-- Action for it. The author, 11 Dec 1:59 PM: "I think that is a good flow".)
		Choose(sel.layer, sel.spot)
	else
		Select(layer, spot)
	end
end

-- Options ({menu}): the commands no button has any more, in the window's one choice list (menu
-- mode, rule 9). Nothing selected: {menu} closes at once, as before.
-- The spell in hand that can have Start Attack (Core/StartAttack.lua), by name, or nil.
local function HandSpell()
	local action = state.carry and state.carry.action or (state.sel and state.sel.own and Icon(state.sel.own))
	local spell = action and ns.StartAttackSpell(action)
	local fits, name = false, nil
	if spell then
		fits, name = ns.StartAttackFits(spell.id)
	end
	return fits and name or nil
end
Quick.HandSpell = HandSpell
local function StartAttackLabel(name)
	return "Start Attack: " .. (ns.StartAttackOn(name) and "On" or "Off")
end

local function OptionsList()
	local sel, choices = state.sel, {}
	local spell = HandSpell()
	-- (Start Attack, per spell: a switch after Put Back while a spell that can have it is in hand.
	-- The author, 12 Dec 12:47 AM: "when you're holding the spell and you hit options".)
	local attack = spell and { "startattack", StartAttackLabel(spell), stay = true } or nil
	if state.carry then
		table.insert(choices, { "back", "Back to the List" })
		table.insert(choices, attack)
	elseif sel and sel.own then
		table.insert(choices, { "unbind", UNBIND })
		table.insert(choices, { "putback", "Put Back" })
		table.insert(choices, attack)
		table.insert(choices, { "choose", "Choose Action" })
	elseif sel then
		table.insert(choices, { "choose", "Choose Action" })
	end
	table.insert(choices, { "close", "Close" })
	return {
		label = "Options", kind = "choice", menu = true, choices = choices,
		parent = overlay, frame = overlay.banner, anchor = overlay.banner,
		hints = function(list)
			TabHints(list)
		end,
		get = function() return nil end,
		set = function(what, entry)
			if not state then
				return
			end
			if what == "startattack" then
				local name = HandSpell()
				if name then
					ns.SetStartAttack(name, not ns.StartAttackOn(name))
					if entry then
						entry[2] = StartAttackLabel(name)
					end
				end
			elseif what == "unbind" then
				Unbind()
			elseif what == "putback" then
				Cancel()
			elseif what == "choose" then
				Choose(state.sel.layer, state.sel.spot)
			elseif what == "back" then
				Quick.Leave()
			elseif what == "close" then
				-- (From the list: FamiliarPad's window stays shut, as Close does everywhere.)
				Quick.Leave(state.carry ~= nil)
			end
		end,
		closed = function()
			if state then
				Draw()
			end
		end,
	}
end
local function Options()
	if not state.sel and not state.carry then
		Quick.Leave()
		return
	end
	UI.OpenChoiceList(OptionsList())
	ns.Log("ui", "quick bind: options")
end
Quick.Options = Options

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
-- (The Advanced view's Button rules, for the button chosen for: in FamiliarPad's window.)
function host:Rules(layer, spot)
	Quick.Leave(true)
	UI.Open("Keybindings", "All Actions")
	UI.EditRules(layer, spot, UI.CurrentPage())
end

function Quick.Pad(spot)
	if not state or state.leaving then
		return -- (leaving once every button is up: a press now is eaten)
	end
	ns.Log("input", "quick bind %s", spot)
	if state.choosing then
		if not overlay.flyout:OnPad(spot) and spot == "menu" then
			Quick.Leave()
			return
		end
		if state and state.choosing then
			FlyHints(overlay.flyout.hints)
			PlaceFlyout()
		end
		return
	end
	-- (Options open: it takes every press; {menu} again shuts it.)
	if UI.ChoiceListParent() == overlay then
		if spot == "menu" then
			UI.CloseChoiceList()
			Draw()
		else
			UI.ChoiceListPad(spot)
		end
		return
	end
	if spot == "menu" then
		Options()
		return
	end
	-- (The buttons held pick the layer; a shoulder by itself waits to be let go: UI.BindPress.)
	UI.BindPress(spot, Press)
end

-- Leaving with buttons still down (an action from the list just placed, R2 + Square): Quick Bind
-- stays, eating their presses and releases, until every one is up, as the game's Edit Action Bars
-- waits for the release. Else the press that placed it reached FamiliarPad's button too, and the
-- window that came back took R2's release, so the bar stayed on R2 (the author's log, 11 Dec 7:58 AM).
local LEAVE_WAIT = 3 -- (seconds at most)
local function AnyHeld()
	local pad = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	for _, down in pairs(pad and pad.buttons or {}) do
		if down == true then
			return true
		end
	end
	return false
end
function Quick.LeaveOnRelease()
	if not state then
		return
	end
	if not AnyHeld() then
		Quick.Leave()
		return
	end
	state.leaving = GetTime()
	ns.Log("ui", "quick bind: leaving once every button is up")
end

-- The layer shown follows the buttons held, as the bar does in play.
function Quick.Update()
	if state and state.leaving then
		if not AnyHeld() or GetTime() - state.leaving > LEAVE_WAIT then
			Quick.Leave()
		end
		return
	end
	if not state or state.choosing then
		return
	end
	local layer = UI.HeldLayer()
	if layer ~= state.layer then
		state.layer = layer
		state.changed = nil
		-- (A Double Tap set held with nothing picked: the box names it, board DoubleTap 4.)
		if ns.DoubleTapLayer(layer) and not state.sel and not state.carry then
			SayPick("Set: " .. ns.LayerTitle(layer) .. ".")
			state.saidSet = true
		elseif state.saidSet then
			state.saidSet = nil
			if not state.sel and not state.carry then
				SayPick()
			end
		end
		UI.Bar.Quick(layer)
		ShowExtras()
		MarkNow() -- (the mark shows only while its button is on screen)
	end
end

local function Make()
	overlay = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(overlay) -- (the window's text sizes: redesign group 4)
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
	banner:SetPoint("CENTER", 0, 110)
	banner:SetSize(BANNER_WIDTH, 104)
	UI.Background(banner, C.window)
	-- (The window's own dress: the game's metal frame and its gold glow, the glow's round corners
	-- on the frame's round corners. The author, 11 Dec 1:58 PM: the glow round a square box showed round
	-- corners outside it; 2:02 PM: he wants the glow, so the box wears the frame the glow is for.)
	UI.GameFrame(banner)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		banner.glow = banner:CreateTexture(nil, "BACKGROUND", nil, -8)
		banner.glow:SetAtlas("gamepad-uiframemetal-focus")
		-- (Close round the frame: the author, 11 Dec 2:08 PM, at the window's 26 / 24 out the gap
		-- between the glow and the box was "so exaggerated".)
		banner.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		banner.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
	end
	-- (The game's title in its yellow in the frame's title band, as the window's: on a frame over
	-- the frame's art, which hid it under the band. The author's screenshot, 2:08 PM.)
	local band = CreateFrame("Frame", nil, banner)
	band:SetAllPoints()
	band:SetFrameLevel(banner:GetFrameLevel() + 25)
	local tag = UI.BandTitle(UI.Text(band, "GameFontNormalLarge", C.title))
	tag:SetPoint("CENTER", banner, "TOP", 0, -UI.FRAME.top / 2)
	tag:SetText(EDIT_TITLE)
	overlay.tag = tag
	-- (Where the words start: under the band. Not drawn: the band is the line.)
	overlay.rule = banner:CreateTexture(nil, "BACKGROUND")
	overlay.rule:SetPoint("TOPLEFT", 16, -UI.FRAME.top - 4)
	overlay.rule:SetSize(BANNER_WIDTH - 32, 1)
	overlay.rule:SetAlpha(0)
	-- (What is selected or in hand, as its picture, in the spellbook's frame as About's.)
	overlay.hand = banner:CreateTexture(nil, "ARTWORK")
	overlay.hand:SetSize(HAND, HAND)
	overlay.hand:SetPoint("TOPLEFT", overlay.rule, "BOTTOMLEFT", HAND_LEFT, -BODY_GAP - HAND_TOP)
	UI.IconFrame(overlay.hand)
	overlay.hand:Hide()
	if overlay.hand.frame then
		overlay.hand.frame:Hide()
	end
	overlay.how = UI.Text(banner, "GameFontHighlightSmall", C.muted)
	overlay.how:SetPoint("TOPLEFT", overlay.rule, "BOTTOMLEFT", 0, -BODY_GAP)
	overlay.how:SetWidth(BANNER_WIDTH - 32)
	overlay.how:SetJustifyH("LEFT")
	overlay.how:SetWordWrap(false)
	overlay.how:Hide()
	overlay.title = UI.Text(banner, "GameFontNormalLarge", C.text)
	overlay.attack = UI.AttackChip(banner, ATTACK_CHIP)
	overlay.title.keySize = 22
	overlay.title:SetPoint("TOPLEFT", overlay.rule, "BOTTOMLEFT", 0, -BODY_GAP)
	overlay.title:SetWidth(BANNER_WIDTH - 32)
	overlay.title:SetJustifyH("LEFT")
	overlay.title:SetWordWrap(false)
	overlay.sub = UI.Text(banner, "GameFontHighlightSmall", C.muted)
	overlay.sub.keySize = 16
	overlay.sub:SetPoint("TOPLEFT", overlay.title, "BOTTOMLEFT", 0, -6)
	overlay.sub:SetWidth(BANNER_WIDTH - 32)
	overlay.sub:SetJustifyH("LEFT")
	overlay.sub:SetWordWrap(true) -- (two lines rather than cut: the box grows)
	overlay.banner = banner
	overlay.parts = {}

	-- The box's tab: the game's hint row hung from its BOTTOMLEFT (promptedbindingfooter.lua 7419447).
	overlay.tab = UI.HintRow.New(overlay, "quick.tab")
	overlay.tab:SetPoint("TOPLEFT", banner, "BOTTOMLEFT", 0, 0)
	overlay.hints = overlay.tab.texts

	-- The buttons the bar has no slot for, in the corner over the hints.
	local extras = CreateFrame("Frame", nil, overlay)
	UI.Name(extras, "quick.extras")
	extras:SetPoint("BOTTOMRIGHT", -EXTRA_RIGHT, 56)
	UI.Background(extras, C.window)
	-- (The window's dress, as the box: the game's metal frame, its name in the title band. The
	-- gold glow only while the button selected is in here: then it leaves the box, so the glow
	-- always says where you are. The author, 11 Dec 2:31 PM.)
	UI.GameFrame(extras)
	if UI.HasArt("gamepad-uiframemetal-focus") then
		extras.glow = extras:CreateTexture(nil, "BACKGROUND", nil, -8)
		extras.glow:SetAtlas("gamepad-uiframemetal-focus")
		extras.glow:SetPoint("TOPLEFT", -UI.GLOW_OUT.x, UI.GLOW_OUT.y)
		extras.glow:SetPoint("BOTTOMRIGHT", UI.GLOW_OUT.x, -UI.GLOW_OUT.y)
		extras.glow:Hide()
	end
	local band = CreateFrame("Frame", nil, extras)
	band:SetAllPoints()
	band:SetFrameLevel(extras:GetFrameLevel() + 25)
	local label = UI.BandTitle(UI.Text(band, "GameFontNormal", C.title))
	label:SetPoint("CENTER", extras, "TOP", 0, -UI.FRAME.top / 2)
	label:SetText("Not on the Bar")
	extras.label = label
	extras:SetSize(300, UI.FRAME.top + EXTRA_TAG_ROOM + EXTRA_HIGH + EXTRA_EDGE)
	overlay.extras, overlay.extraList = extras, {}

	-- The flyout, over the lit bar: a frame of its own, so it can be made smaller as a whole.
	local hostFrame = CreateFrame("Frame", nil, ns.Layer)
	UI.Sized(hostFrame) -- (the window's text sizes: redesign group 4)
	UI.Name(hostFrame, "quick.flyout")
	hostFrame:SetFrameStrata("FULLSCREEN")
	hostFrame:SetSize(UI.FlyoutSize())
	hostFrame:Hide()
	UI.AddRoot(hostFrame)
	overlay.host = hostFrame
	overlay.flyout = UI.Flyout(host, hostFrame)
	-- Choose Action's tab: the same row, hung from the flyout's BOTTOMLEFT, as wide as it.
	overlay.flyTab = UI.HintRow.New(hostFrame, "quick.flytab")
	overlay.flyTab:SetPoint("TOPLEFT", hostFrame, "BOTTOMLEFT", 0, 0)
	overlay.flyTab.padlineOverhang = true -- (it hangs under the flyout on purpose, as the game's legend under its box)

	overlay:SetScript("OnGamePadButtonDown", function(self, key)
		UI.PassKey(self, false)
		Quick.Pad(UI.KeySpot(key))
	end)
	overlay:EnableKeyboard(true)
	overlay:SetScript("OnKeyDown", function(self, key)
		local escape = key == "ESCAPE"
		UI.PassKey(self, not escape)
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
-- spot }: Choose Action for that button and nothing else; how.back: the page of FamiliarPad's
-- window to show again after (Keybindings › All Actions if none); how.slot, with how.choose: the flyout
-- picks for a place that is not the button's bind (UI.Flyout's Aim).
-- (Gamepad mode off and a fight refuse it in the owner, Core/Lifecycle.lua: part.Screen.)
local EnterNow, LeaveNow, screen
local closed -- (how it last closed: { back, after } for the window's return)
function Quick.Enter(how)
	return ns.Timed("quick bind: open", screen.Open, how)
end
function EnterNow(how)
	if state then
		return false
	end
	if not (UI.Bar and UI.Bar.Box and UI.Bar.Box()) then
		return false
	end
	if not overlay then
		Make()
		UI.FitWatch(overlay, function() -- (a new resolution or UI scale while it shows)
			if state then
				Draw()
			end
		end)
	end
	state = { layer = UI.HeldLayer(), carry = how and how.carry or nil, back = how and how.back or nil,
		once = how and how.choose and true or nil, slot = how and how.choose and how.slot or nil }
	UI.BindCancel()
	overlay:Show()
	-- (Asked of the pad itself, as FamiliarPad's window does for a layer held: UI.HeldLayer.)
	state.ticker = part.Ticker(0.05, Quick.Update)
	if state.carry then
		SayCarry(state.carry, state.carry.flyout and FLYOUT_WHERE or "Hold {lt}, {rt}, {lb} or {rb} first for that set")
	else
		SayPick()
	end
	Draw()
	if how and how.choose then
		Choose(how.choose.layer, how.choose.spot)
	elseif how and how.select then
		Select(how.select.layer, how.select.spot) -- (Your Buttons' {top}: that button picked)
	end
	ns.Log("ui", "quick bind: open%s", state.carry and (" with " .. tostring(state.carry.text) .. " in hand") or "")
	return true
end

-- quiet: FamiliarPad's window stays shut (Close from a list, a fight).
function Quick.Leave(quiet)
	return ns.Timed("quick bind: close", screen.Close, quiet and "quiet" or nil)
end
function LeaveNow(why)
	if not state then
		return
	end
	closed = { back = state.back }
	if UI.ChoiceListParent() == overlay then
		UI.CloseChoiceList()
	end
	state.ticker:Cancel()
	Settle() -- (what is in hand with no button under it goes back: nothing is lost)
	state = nil
	UI.Bar.lifted = nil
	UI.BindCancel()
	UI.QuickMark.Hide()
	UI.Bar.Quick(nil)
	overlay.flyout:Hide()
	overlay.host:Hide()
	overlay:Hide()
	ns.Log("ui", "quick bind: closed")
	if UI.GameBind then
		UI.GameBind.Refresh() -- (the spellbook under it: its two keys are FamiliarPad's again)
	end
	if why == "fight" then
		ns.Print("Quick Bind closed: a fight started.")
	end
end

-- The window it hid comes back (the owner calls this only after a close that isn't quiet).
local function Reopen()
	local back = closed and closed.back
	if not UI.Open then
		return
	end
	if back and back.section and back.tab and not back.hidden then
		UI.Open(back.section, back.tab)
	else
		UI.Open("Keybindings", "All Actions")
		if back then
			UI.ShowPage(back)
		end
	end
end

-- The owner refuses it with Gamepad mode off or in a fight, closes it as a fight starts (the event
-- comes before the lockdown: the pad is the player's at once) and with Gamepad mode off.
screen = part.Screen({ name = "Quick Bind", Open = EnterNow, Close = LeaveNow, IsOpen = Quick.IsOpen,
	overWindow = "reopen", Reopen = Reopen })

part.Command("bind", function()
	Quick.Enter()
end, "Quick Bind: move and change buttons on your real bar")
