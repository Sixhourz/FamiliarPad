-- Turning binds into presses, without changing anything of the game's until the player changes
-- a button (the author, 8 Dec: first enable overrides nothing; turning FamiliarPad off gives every
-- button back as it was).
--
-- WoW Forever's own controller setup stays as it is: LT and RT are its crossbar modifiers
-- (GAMEPADLEFTMOD / GAMEPADRIGHTMOD in blizzard_gamepad/bindings.xml), the face buttons and
-- D-pad press its crossbar buttons, and the spellbook's Bind fills its crossbar slots. A
-- button whose every layer is only what the crossbar holds needs nothing from FamiliarPad.
--
-- A button the player changes in FamiliarPad (an Out of Combat action, a Hold, a ring, an action
-- on a button the crossbar has no slot for) gets one secure button of its own,
-- FamiliarPadButton<spot number>, and its key is bound to it once, out of a fight. Its wrapped
-- click snippet runs on each press: it reads which triggers are held (GetGamePadState, the
-- way the spec says) and whether there's a fight (PlayerInCombat), and copies that layer's
-- action onto the button, which the game's secure code then fires in the same frame. Nothing
-- is bound again during play.
--
-- A layer of that button that FamiliarPad has nothing for does what the game would: the
-- crossbar slot's action, or for the game's own face buttons (Jump, Interact) a click of the
-- game's own crossbar button.
--
-- Attributes, per layer prefix (n- Button, l- LT, r- RT, lr- LT + RT) and mode:
--   n-combat-type / n-combat-spell / ... , n-idle-..., n-hold-..., n-ring (a ring's button)
--
-- Hold: a layer with a Hold acts on the release (useOnKeyDown off for that press, which the
-- game's secure button reads after the snippet). The press starts the hold clock; the
-- release picks Hold after three counts, else the tap. The clock is a state driver that
-- always says "idle": the snippet sets it to "tick" and the game's driver manager puts it
-- back on its next check (every 0.2 s, SecureStateDriver.lua in Forever 1.60.1); each
-- put-back counts one. Three is about half a second.
--
-- Interact (Core/Interact.lua): X's bare layer with no action of its own, once the player has put
-- a spell in Attack's place, gets n-combat-interact: macro options naming "s" (the pick's macro,
-- n-combat-i-s), "c" (the game's Interact tapped, then the pick: n-combat-i-c), "g" (the game's
-- Interact click, n-combat-g-..., the same attributes as any game button) or "m" (out of a
-- fight: what Lua marked on the button, padline-imark). The snippet picks on the press.
--
-- Interact Prompt (Core/Interact.lua): the chosen face button's bare layer, In Combat and Out of
-- Combat, also gets n-combat-prompt, macro options read first: "p" the game's Interact (n-combat-p-...,
-- as g- above), "c" the game's tap and then the own harmful action (n-combat-pc), "o" the layer's own,
-- "m" out of a fight: what Lua marked (padline-pmark). The button's Hold stays its own.
--
-- Forever's override bars: while the game shows one in place of a layer's bar (its targeting
-- bars while LB or RB is held, its shortcuts, stance or vehicle bar), a taken button's press on
-- that layer goes to that bar's button for the spot, down and up, as the game's own
-- PressActionButton sends it (mainactionbarframe.lua). FamiliarPad's bar shows that bar's buttons
-- meanwhile (UI/Bar.lua), so the button does what it shows.
--
-- Shoulder layers (LB + Button, RB + Button; the author, 8 Dec: "hitting L1/R1 binds it immediately,
-- and doesn't allow binding to the other bars when I hold them down"). A button with an action
-- of FamiliarPad's on a shoulder layer does it while that shoulder is held with no trigger (the
-- pad's own state, as for the triggers), or while the game shows that shoulder's targeting bar
-- (its "hold" can be a toggle: GamepadHudModifierUsesToggle). Its other shoulder layer, and
-- every button FamiliarPad has nothing for, stays the game's targeting button. Letting go of the
-- shoulder after such a press would make the game "tap" (target the nearest friend or enemy,
-- targetlogic.lua EndTargeting, if GamepadTabFriendlyTargetAction / ...Hostile... are on),
-- because the game only knows of presses of its own targeting buttons. So the release of the
-- press clicks that bar's marker button: an up click, which that button answers by marking
-- the modifier used and nothing else (targetactionbars/shared.lua SetButtonHandler). A Hold
-- or a ring there acts on the release and has no later click to give, so the tap can follow.
--
-- Rings: a layer holding a ring opens it on the press; the release reads the stick and copies
-- the picked slice's action from the ring's own button (Core/Rings.lua) onto this one.

local _, ns = ...
-- (The lifecycle, Core/Lifecycle.lua: on with Gamepad mode. Enable takes the keys, Disable gives every
-- key back to the game; with it off, a re-bind asked by another file takes none.)
local part = ns.Part("Press")

ns.defaults.holdTicks = 3 -- clock counts for a Hold: about 0.2 s each
-- Out of Combat Buttons (Keybindings › Config): off, no button uses its Out of Combat action.
-- The actions stay saved. The buttons are written again now, or once the fight is over.
ns.defaults.idleButtons = true
function ns.SetIdleButtons(on)
	ns.db.idleButtons = on and true or false
	ns.ApplyBinds("Out of Combat Buttons " .. (on and "on" or "off"))
end

-- Hold Time (Keybindings › Config): how many clock counts make a Hold. The
-- clock is secure, so a change waits for the fight to end (it is only an attribute).
function ns.SetHoldTicks(ticks)
	ns.db.holdTicks = ticks
	ns.SyncHoldClock()
end

-- Let go early (the author, 12 Dec: "if I'm doing a hold spell, and stop before it finishes, the spell
-- that is also on that slot gets cast afterward"): from the count the hold timer's ring shows at
-- (Hold Timer Delay, UI/HoldTimer.lua) until the Hold's, a release casts nothing. Before the ring,
-- it is the tap as ever. With Hold Timer Off no ring ever shows, so a short press stays a tap.
-- (Controller Forever's Long Press has no such window: its short press is always the tap.)
function ns.HoldEarlyTicks()
	if (ns.db.holdTimer or "both") == "off" then
		return nil
	end
	return math.max(1, ns.db.holdTimerDelay or 2)
end

-- The clock's counts are secure attributes, so a change waits for the fight to end.
function ns.SyncHoldClock()
	if InCombatLockdown() then
		return
	end
	ns.pressClock:SetAttribute("ticks", ns.db.holdTicks)
	ns.pressClock:SetAttribute("earlyticks", ns.HoldEarlyTicks())
end

local PREFIX = { [""] = "n-", LT = "l-", RT = "r-", LTRT = "lr-", LB = "lb-", RB = "rb-", LBRB = "lbrb-",
	LTLT = "ll-", RTRT = "rr-" }
ns.LAYER_ATTRIBUTE = PREFIX
local FIELDS = { "type", "spell", "item", "macro", "macrotext", "action", "marker", "unit",
	"typerelease", "pressAndHoldAction", "tapmacro", "upmacro" }
-- (The last four only for a click of one of the game's own buttons, GameClick below. No
-- "clickbutton": it holds a frame, and a snippet reads a frame from an attribute as nil
-- (restrictedframes.lua HANDLE:GetAttribute), so the copy never arrived. The author's log of 9 Dec:
-- the game's Interact got its press and never its release, so every press was its 0.5 s Hold.)
local SLICE_FIELDS = { type = true, spell = true, item = true, macro = true, macrotext = true, action = true,
	marker = true, unit = true }

local header = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
local clock = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
ns.pressHeader = header
ns.pressClock = clock
header:SetFrameRef("clock", clock)
clock:SetFrameRef("header", header)

local buttons = {} -- by spot
local bound = {} -- the spots bound now
local lastPress -- the last press, while debug is on: { at = ms, what = "LT + A" }

-- @@WRITER@@ (tests/verify.py: no press button's attribute is touched outside these markers but the snippets' own)
-- The one writer of the press buttons' attributes and frame refs (the overseer's step after A, 13 Dec:
-- a re-bind read some 18,700 attributes and wrote some 520, three in four of them the value already there).
-- Every attribute the re-bind's button part writes goes through Set / SetRef, and every one it reads back
-- through Read. During a re-bind (Begin .. Commit) the writes are only noted; Commit makes a game call only
-- for a name whose noted value differs from what this writer last wrote there (kept), so a mode cleared and
-- written again to the same action costs nothing. Outside a re-bind a write goes straight through, the same
-- way. ApplyBindsNow's logic, order and gates are unchanged: only the writing is cheap.
-- ALWAYS_WRITTEN: the names the snippets write themselves, which the writer must never keep (a kept value
-- would go stale at the first press); a re-bind writes the two it resets straight, every time.
-- FamiliarPadDB.dev.fullRebind: forget what was kept and write everything (each noted name is written,
-- nil only over what really holds something).
local NIL = {} -- (a noted nil)
local kept = setmetatable({}, { __mode = "k" }) -- [button] = { [name] = value }
local noted -- [button] = { [name] = value or NIL }, during a re-bind
ns.PRESS_ALWAYS_WRITTEN = { ["padline-pending"] = true, ["padline-tap"] = true }
local function Keep(button)
	local list = kept[button]
	if not list then
		list = {}
		kept[button] = list
	end
	return list
end
local function Write(button, name, value)
	-- (In a fight the game refuses the call: nothing is written and nothing kept, so kept never parts from
	-- what the button holds. Every path is gated out of a fight; this line says one wasn't. The overseer, 13 Dec.)
	if InCombatLockdown() then
		ns.Log("error", "a press button's %s written in a fight: refused, not kept (%s)", tostring(name),
			button.GetName and button:GetName() or "?")
		return false
	end
	local label = name:match("^frameref%-(.+)$")
	if label and value ~= nil then
		SecureHandlerSetFrameRef(button, label, value)
	else
		button:SetAttribute(name, value)
	end
	Keep(button)[name] = value
end
local Track -- (below SetMode's names: which modes' clear must see this name)
local function Set(button, name, value)
	Track(button, name, value)
	if noted then
		local list = noted[button]
		if not list then
			list = {}
			noted[button] = list
		end
		if value == nil then
			list[name] = NIL
		else
			list[name] = value
		end
	elseif Keep(button)[name] ~= value then
		Write(button, name, value)
	end
end
-- (A frame ref is its "frameref-<label>" attribute: the game's SecureHandlerSetFrameRef writes it, and a
-- cleared ref is that attribute set to nil. Kept as the frame itself.)
local function SetRef(button, label, frame)
	Set(button, "frameref-" .. label, frame)
end
local forgetting -- (FamiliarPadDB.dev.fullRebind, for this re-bind: what isn't noted yet is read from the button)
local function Read(button, name)
	local list = noted and noted[button]
	local value = list and list[name]
	if value == nil then
		if forgetting then
			return button:GetAttribute(name)
		end
		local was = kept[button]
		value = was and was[name]
	end
	if value == NIL then
		return nil
	end
	return value
end
local writes, skipped = 0, 0
-- (A re-bind started from inside another, a ring made half-way say, joins it: its Begin and Commit only count,
-- and the outer one's Commit writes both. The overseer, 13 Dec.)
local depth = 0
local function Begin()
	depth = depth + 1
	if depth > 1 then
		return
	end
	noted = {}
	forgetting = ns.db and ns.db.dev and ns.db.dev.fullRebind or nil
end
local function Commit()
	if depth == 0 then
		return
	end
	depth = depth - 1
	if depth > 0 then
		return
	end
	local list = noted
	noted = nil
	if not list then
		return
	end
	local forget = forgetting
	forgetting = nil
	for button, names in pairs(list) do
		local was = Keep(button)
		for name, value in pairs(names) do
			if value == NIL then
				value = nil
			end
			local now = was[name]
			if forget and value == nil then
				now = button:GetAttribute(name)
			end
			if forget and value ~= nil or now ~= value then
				Write(button, name, value)
				writes = writes + 1
			else
				skipped = skipped + 1
			end
		end
	end
end
ns.PressWriter = {
	-- What the writer kept for a button, for the check (Core/Check.lua) and the tests.
	Kept = function(button) return kept[button] end,
	Counts = function() return writes, skipped end,
	-- (For the tests: one write through the writer, as the re-bind makes it.)
	Set = function(button, name, value) Set(button, name, value) end,
}
-- (Each kept name and the attribute it stands for, every press button: the names whose button doesn't hold
-- what was kept. For /fpad check, the self-test and the tests: "Button attributes as written: n of n".)
function ns.PressWriter.Differences()
	local checked, wrong = 0, {}
	for _, button in pairs(buttons) do
		for name, value in pairs(kept[button] or {}) do
			checked = checked + 1
			local real = button:GetAttribute(name)
			local same
			if name:find("^frameref%-") then
				same = (real ~= nil) == (value ~= nil)
			else
				same = real == value
			end
			if not same then
				table.insert(wrong, ("%s %s: kept %s, holds %s"):format(button:GetName() or "?", name, tostring(value), tostring(real)))
			end
		end
	end
	table.sort(wrong)
	return checked, wrong
end
-- @@WRITER END@@

local TICK = [[
	if newstate ~= "idle" then
		return
	end
	local again = false
	local limit = self:GetAttribute("ticks") or 3
	for index = 1, self:GetAttribute("count") or 0 do
		local button = self:GetFrameRef("h" .. index)
		if button:GetAttribute("padline-pending") then
			local ticks = (button:GetAttribute("padline-ticks") or 0) + 1
			button:SetAttribute("padline-ticks", ticks)
			if ticks < limit then
				again = true
			end
		end
	end
	-- (Double Tap, Core/DoubleTap.lua: the wait for the trigger's second press, one count less per
	-- check. Fast is two counts: 0.2 to 0.4 s after the release.)
	local head = self:GetFrameRef("header")
	-- (A mark held only while its trigger is: the pad says it is up, the mark goes, should its
	-- release never have come. Looked at each count while one is up.)
	local mark = head and head:GetAttribute("dtmark")
	if mark then
		local pad = GetGamePadState()
		local pressed = pad and pad.buttons
		local index = head:GetAttribute(mark == "ll-" and "lt" or "rt") or 0
		if pressed and not pressed[index] then
			head:SetAttribute("dtmark", nil)
		else
			again = true
		end
	end
	local wait = head and head:GetAttribute("dtwait")
	if wait then
		local waited = (head:GetAttribute("dtwaitticks") or 0) + 1
		if waited >= (head:GetAttribute("dtticks") or 2) then
			head:SetAttribute("dtwait", nil)
		else
			head:SetAttribute("dtwaitticks", waited)
			again = true
		end
	end
	if again then
		self:SetAttribute("state-padlinehold", "tick")
	end
]]
clock:SetAttribute("_onstate-padlinehold", TICK)

-- (Restricted snippets may not contain the word "function" or curly braces.)
local PRESS = [[
	if self:GetAttribute("padline-done") then
		self:SetAttribute("padline-done", nil)
		self:ClearBindings()
		if not down then
			return false
		end
	end
	if down then
		local state = GetGamePadState()
		local pressed = state and state.buttons
		local lt = pressed and pressed[control:GetAttribute("lt") or 0]
		local rt = pressed and pressed[control:GetAttribute("rt") or 0]
		local p = (lt and rt and "lr-") or (lt and "l-") or (rt and "r-") or "n-"
		-- (Ping on this shoulder's set: its key is the game's ping key while the shoulder is held
		-- alone, so a hold of it opens the ping wheel. ns.ShoulderPing.)
		local pingKey = self:GetAttribute("padline-pingkey")
		if pingKey and not lt and not rt and not (pressed and pressed[control:GetAttribute(self:GetAttribute("padline-pingother") or "lb") or 0]) then
			self:SetBinding(true, pingKey, "TOGGLEPINGLISTENER")
			self:SetAttribute("padline-pingon", pingKey)
		end
		-- (Double Tap, Core/DoubleTap.lua: a trigger tapped, then held, marks its set; the press is
		-- that set's, or nothing. The mark holds only with that trigger alone held. Any press here
		-- ends a wait for the second press, and makes a trigger held now no tap.)
		if control:GetAttribute("dton") then
			local mark = control:GetAttribute("dtmark")
			if mark and ((mark == "ll-" and lt and not rt) or (mark == "rr-" and rt and not lt)) then
				p = mark
			elseif mark then
				control:SetAttribute("dtmark", nil)
			end
			control:SetAttribute("dtwait", nil)
			control:SetAttribute("dtused", true)
		end
		local lb = pressed and pressed[control:GetAttribute("lb") or 0]
		local rb = pressed and pressed[control:GetAttribute("rb") or 0]
		-- (FamiliarPad's own targeting: the shoulders are FamiliarPad's. A shoulder pressed with no
		-- trigger does nothing yet: let go with no other button pressed meanwhile, it is a tap.)
		local targeting = control:GetAttribute("owntargeting")
		local mine = targeting and self:GetAttribute("padline-shoulder")
		self:SetAttribute("padline-tap", nil)
		if mine and p == "n-" and not self:GetFrameRef("n-ring") then
			local other = (mine == "lb" and rb) or (mine == "rb" and lb)
			control:SetAttribute("shoulderused", other and true or nil)
			self:SetAttribute("padline-now", p)
			self:SetAttribute("padline-last", nil)
			self:SetAttribute("padline-tap", true)
			-- (Targeting by direction, Core/Aim.lua: where the aiming stick is now, so the
			-- release can tell a stick pushed since from one held for the camera.)
			local aim = self:GetAttribute("padline-aimstick")
			local at = aim and state and state.sticks and state.sticks[aim]
			self:SetAttribute("padline-aimx", at and at.x or 0)
			self:SetAttribute("padline-aimy", at and at.y or 0)
			self:SetAttribute("padline-ticks", 0)
			self:SetAttribute("useOnKeyDown", false)
			CLEAR
			return
		end
		if targeting and (lb or rb) and not mine then
			control:SetAttribute("shoulderused", true)
		end
		if p == "n-" then
			local shoulder = (lb and rb and "lbrb-") or (lb and "lb-") or (rb and "rb-")
			if shoulder and (targeting or self:GetAttribute(shoulder .. "own")) then
				p = shoulder
			end
		end
		-- (Walk Group Frames, Core/GroupWalk.lua: with its button held, the D-pad of its set steps
		-- over the group's frames as the screen shows them and targets each; the steps were worked
		-- out out of a fight. No place yet: the top-left frame.)
		local wdir = self:GetAttribute("padline-walk")
		local wbtn = wdir and control:GetAttribute("walkbtn")
		if wbtn and pressed and pressed[wbtn] and (p == control:GetAttribute("walkset") or p == control:GetAttribute("walkalso")) then
			local at = control:GetAttribute("walkat")
			local unit
			if at and control:GetAttribute("walkin-" .. at) and UnitExists(at) then
				unit = control:GetAttribute("walk-" .. wdir .. "-" .. at)
			else
				unit = control:GetAttribute("walkfirst")
			end
			CLEAR
			self:SetAttribute("useOnKeyDown", true)
			self:SetAttribute("padline-now", p)
			if unit and UnitExists(unit) then
				control:SetAttribute("walkat", unit)
				self:SetAttribute("type", "macro")
				self:SetAttribute("macrotext", "/target " .. unit)
				self:SetAttribute("padline-last", "walk " .. unit)
			else
				self:SetAttribute("padline-last", "walk: nobody there")
			end
			return
		end
		-- (Healer D-pad, Core/Healer.lua: the bare D-pad in a party moves the pick and does nothing
		-- else: Up / Down through you and party1 to 4, wrapping, skipping empty places; Left you;
		-- Right your focus when it is in the party. A friendly target is let go, an enemy stays; with
		-- Target Who You Pick the pick is targeted.)
		local hdir = self:GetAttribute("padline-heal")
		if hdir and p == "n-" and control:GetAttribute("heal") and PlayerInGroup() == "party" then
			local unit
			if hdir == "left" then
				unit = "player"
			elseif hdir == "right" then
				if UnitExists("focus") and UnitPlayerOrPetInParty("focus") then
					unit = "focus"
				end
			else
				local pick = control:GetAttribute("healpick") or "player"
				local at = 0
				for index = 1, 4 do
					if pick == "party" .. index then
						at = index
					end
				end
				local step = hdir == "down" and 1 or 4
				for _ = 1, 5 do
					at = (at + step) % 5
					local there = at == 0 and "player" or ("party" .. at)
					if UnitExists(there) then
						unit = there
						break
					end
				end
			end
			CLEAR
			self:SetAttribute("useOnKeyDown", true)
			self:SetAttribute("padline-now", p)
			if unit then
				control:SetAttribute("healpick", unit)
				control:SetAttribute("healover", true)
				self:SetAttribute("type", "macro")
				self:SetAttribute("macrotext", control:GetAttribute("healtarget") and ("/target " .. unit) or "/cleartarget [help]")
				self:SetAttribute("padline-last", "pick " .. unit)
			else
				self:SetAttribute("padline-last", "pick: nobody there")
			end
			return
		end
		self:SetAttribute("padline-now", p)
		self:SetAttribute("padline-last", nil)
		OVERRIDE
		local ringButton = self:GetFrameRef(p .. "ring")
		-- (The button's down again while its ring is already open, a held key sent twice:
		-- nothing changes. Opening it again would forget which stick directions are held.)
		if ringButton and ringButton:GetFrameRef("ring"):IsShown() and self:GetAttribute("padline-aimopen") then
			-- (A ring that stays open, the Main Menu ring: pressed again after it was let go, it
			-- closes, as the game's Start closes its own wheel. Core/MainMenu.lua.)
			if ringButton:GetAttribute("padline-sticky") and not self:GetAttribute("padline-held") then
				ringButton:GetFrameRef("ring"):Hide()
				self:SetAttribute("padline-aimopen", nil)
				self:ClearBindings()
				self:SetAttribute("padline-closing", true)
				self:SetAttribute("padline-last", "ring closed")
			end
			return false
		end
		-- (Start Goes Back First, Core/MainMenu.lua: Start with a target is the game's own Back,
		-- as Circle presses it; with none, its ring as ever. In a fight too.)
		local back = self:GetAttribute(p .. "backfirst")
		if back and SecureCmdOptionParse("[@target,exists] back") == "back" then
			CLEAR
			self:SetAttribute("useOnKeyDown", true)
			self:SetAttribute("type", "macro")
			self:SetAttribute("macrotext", back)
			local up = self:GetAttribute(p .. "backup")
			if up then
				self:SetAttribute("typerelease", "macro")
				self:SetAttribute("upmacro", up)
				self:SetAttribute("pressAndHoldAction", true)
			end
			self:SetAttribute("padline-last", "back first: the game's Back")
			return
		end
		if ringButton or self:GetAttribute(p .. "hold-type") then
			self:SetAttribute("useOnKeyDown", false)
			CLEAR
			if ringButton then
				self:SetAttribute("padline-aimopen", true)
				local ring = ringButton:GetFrameRef("ring")
				ring:SetAttribute("picked", nil)
				ring:SetAttribute("cancelled", nil)
				self:SetAttribute("padline-closing", nil)
				-- (A ring with pages, the Main Menu ring: it opens on its first page, that page's
				-- size and place among its spots. Core/Rings.lua.)
				local first = ringButton:GetAttribute("padline-first")
				if first then
					ringButton:SetAttribute("padline-page", first)
					ringButton:SetAttribute("slices", ringButton:GetAttribute("padline-count" .. first))
					ringButton:SetAttribute("padline-offset", ringButton:GetAttribute("padline-offset" .. first))
					ring:SetAttribute("page", first)
				end
				ring:Show()
				-- (A stick already pushed as the ring opens aims at once: its keys went down
				-- before they were this button's, so their release may never be seen here.)
				local aim
				local count = ringButton:GetAttribute("slices") or 0
				local stick = state and state.sticks and state.sticks[ringButton:GetAttribute("padline-stick") or control:GetAttribute("stick") or 2]
				if count > 0 and stick and (stick.len or 0) >= (control:GetAttribute("stickmin") or 0.45) then
					local angle = math.atan2(stick.x, stick.y)
					if angle < 0 then
						angle = angle + 2 * math.pi
					end
					aim = math.floor(angle * count / (2 * math.pi) + 0.5) % count + 1
				end
				self:SetAttribute("padline-aim", aim)
				-- (Cast on Stick Release: the aiming stick's four directions, each on its own
				-- button, FamiliarPadStick1 to 4. Their bindings belong to this button.)
				control:SetAttribute("ringpress", self:GetAttribute("padline-index"))
				local which = ringButton:GetAttribute("padline-stick") or control:GetAttribute("stick") or 2
				for index = 1, 4 do
					self:SetAttribute("padline-sk" .. index, nil)
					local key = control:GetAttribute("stickkey" .. which .. "-" .. index)
					local target = control:GetFrameRef("stick" .. index)
					if key and target then
						self:SetBindingClick(true, key, target, "LeftButton")
					end
				end
				-- (A ring with pages: while it is open L1 / R1 change page, D-pad Up and Down do
				-- its two extras; on every ring Circle closes it. Each a click of FamiliarPadMenuKeys,
				-- bound here, in secure code, and cleared with the stick's keys: no binding from
				-- Lua, so rule 3 holds.)
				self:SetAttribute("padline-held", true)
				local keys = control:GetFrameRef("menukeys")
				for index = 1, 5 do
					local key = control:GetAttribute("menukey" .. index)
					local click = control:GetAttribute("menuclick" .. index)
					if key and keys and (first or click == "back") then
						self:SetBindingClick(true, key, keys, click)
					end
				end
			else
				self:SetAttribute("padline-ticks", 0)
				self:SetAttribute("padline-pending", true)
				control:GetFrameRef("clock"):SetAttribute("state-padlinehold", "tick")
			end
			return
		end
		self:SetAttribute("useOnKeyDown", true)
		local mode = PlayerInCombat() and "combat-" or "idle-"
		if mode == "idle-" and not self:GetAttribute(p .. "idle-type") then
			mode = "combat-"
		end
		COPY(p .. mode)
		INTERACT
		self:SetAttribute("padline-last", p .. mode)
		return
	end
	local pingOn = self:GetAttribute("padline-pingon")
	if pingOn then
		self:ClearBinding(pingOn)
		self:SetAttribute("padline-pingon", nil)
	end
	local p = self:GetAttribute("padline-now")
	if not p or self:GetAttribute("useOnKeyDown") then
		-- (The release of a press that holds one of the game's buttons down: its up, as a macro.)
		local up = self:GetAttribute("upmacro")
		if up then
			self:SetAttribute("upmacro", nil)
			self:SetAttribute("macro", nil)
			self:SetAttribute("macrotext", up)
		end
		return
	end
	if self:GetAttribute("padline-tap") then
		self:SetAttribute("padline-tap", nil)
		local used = control:GetAttribute("shoulderused")
		-- (Targeting by direction: the stick pushed while the shoulder was held picked the
		-- target, so the release is no tap. In a fight nothing can tell the header, so the
		-- stick itself is read here, as Controller Forever does.)
		local aim = self:GetAttribute("padline-aimstick")
		if aim and not used then
			local state = GetGamePadState()
			local at = state and state.sticks and state.sticks[aim]
			if at then
				local dx = (at.x or 0) - (self:GetAttribute("padline-aimx") or 0)
				local dy = (at.y or 0) - (self:GetAttribute("padline-aimy") or 0)
				used = dx * dx + dy * dy > (control:GetAttribute("aimpush") or 0.12)
			end
		end
		if used then
			CLEAR
			self:SetAttribute("padline-last", "held for its layer: no tap")
			return
		end
	end
	local ringButton = self:GetFrameRef(p .. "ring")
	if ringButton then
		self:SetAttribute("padline-held", nil)
		if self:GetAttribute("padline-closing") then
			self:SetAttribute("padline-closing", nil)
			return false
		end
		local ring = ringButton:GetFrameRef("ring")
		local count = ringButton:GetAttribute("slices") or 0
		local slice
		local state = GetGamePadState()
		local stick = state and state.sticks and state.sticks[ringButton:GetAttribute("padline-stick") or control:GetAttribute("stick") or 2]
		local lit = not PlayerInCombat() and ring:GetAttribute("padline-lit")
		if lit and lit <= count then
			slice = lit
		elseif count > 0 and stick and (stick.len or 0) >= (control:GetAttribute("stickmin") or 0.45) then
			local angle = math.atan2(stick.x, stick.y)
			if angle < 0 then
				angle = angle + 2 * math.pi
			end
			slice = math.floor(angle * count / (2 * math.pi) + 0.5) % count + 1
		end
		-- (A ring that stays open: let go with the stick in the middle, it stays, its keys still
		-- bound; the stick coming back picks (STICK), or Circle or this button again closes it.)
		if not slice and ringButton:GetAttribute("padline-sticky") and ring:IsShown() then
			self:SetAttribute("padline-last", "ring stays open")
			return false
		end
		self:ClearBindings()
		local remember = ringButton:GetAttribute("padline-remember")
		if remember then
			remember = remember == "on"
		else
			remember = control:GetAttribute("remember")
		end
		-- (Cast on Stick Release whose release was never seen, the stick back in the middle by
		-- now: the spot it pointed at last.)
		if not slice and (control:GetAttribute("stickkey1-1") or control:GetAttribute("stickkey2-1")) then
			slice = self:GetAttribute("padline-aim")
		end
		if slice then
			ring:SetAttribute("lastpick", slice)
		elseif remember and (ring:GetAttribute("lastpick") or 0) <= count then
			slice = ring:GetAttribute("lastpick")
		end
		ring:SetAttribute("picked", slice)
		ring:Hide()
		self:SetAttribute("padline-aimopen", nil)
		SLICE
		self:SetAttribute("padline-last", slice and ("ring " .. slice) or "ring: nothing")
		return
	end
	self:SetAttribute("padline-pending", nil)
	local ticks = self:GetAttribute("padline-ticks") or 0
	local clock = control:GetFrameRef("clock")
	local held = ticks >= (clock:GetAttribute("ticks") or 3)
	-- (Let go early, the author 12 Dec: once the hold timer shows, the press is a Hold or nothing. A
	-- release after its ring came up and before it filled casts nothing; before the ring, a tap.)
	local early = clock:GetAttribute("earlyticks")
	if not held and early and ticks >= early then
		CLEAR
		self:SetAttribute("padline-last", "hold let go early: nothing")
		return
	end
	local mode = "hold-"
	if not held then
		mode = PlayerInCombat() and "combat-" or "idle-"
		if mode == "idle-" and not self:GetAttribute(p .. "idle-type") then
			mode = "combat-"
		end
	end
	COPY(p .. mode)
	INTERACT
	local tap = self:GetAttribute("tapmacro")
	if tap then
		self:SetAttribute("macrotext", tap)
	end
	self:SetAttribute("typerelease", nil)
	self:SetAttribute("pressAndHoldAction", nil)
	self:SetAttribute("upmacro", nil)
	self:SetAttribute("padline-last", p .. mode)
]]

-- Cast on Stick Release (the game's own rings pick when the stick comes back, the author, 8 Dec): while
-- a ring is open its stick's four directions are bound, each to its own button, FamiliarPadStick1 to
-- 4 (the game's GamePadStickAxisButtons makes them keys). Each one going down or up notes the
-- slice pointed at; the last one coming up, the stick back in the middle, casts it, from that
-- direction's button, and the ring button's own release afterwards does nothing. "Back in the
-- middle" is none of them down, the game's own measure. (It used to be the stick's length under
-- Stick Distance, read as the key came up; but the game lets a direction go at half way, above
-- the default 45%, so the ring stayed open on the picked slice: the author, 8 Dec.)
-- (Why a button each, the author's log of 9 Dec: a button bound to several keys gets ONE release from
-- the game. With the directions and the ring's own button all on one button, the first key let
-- go was its only release: on a diagonal the second direction's never came, so the ring stayed
-- open, and the ring button's own release was lost too, so letting go did nothing.)
-- self here is the direction's button; press is the ring's button, which keeps the state.
local STICK = [[
	local stickKey = self:GetAttribute("padline-dir")
	local press = control:GetFrameRef("press" .. (control:GetAttribute("ringpress") or 0))
	local p = press and press:GetAttribute("padline-now")
	local ringButton = p and press:GetFrameRef(p .. "ring")
	local ring = ringButton and ringButton:GetFrameRef("ring")
	if not ring or not ring:IsShown() then
		if press then
			press:ClearBindings()
		end
		return false
	end
	local count = ringButton:GetAttribute("slices") or 0
	local state = GetGamePadState()
	local stick = state and state.sticks and state.sticks[ringButton:GetAttribute("padline-stick") or control:GetAttribute("stick") or 2]
	local len = stick and stick.len or 0
	press:SetAttribute("padline-sk" .. stickKey, down or nil)
	-- (Out of a fight the slice lit on the screen is the pick: UI/Ring.lua writes it. In a fight,
	-- the stick read at each direction key: on the way back only while it is still half out, as
	-- the game's own wheel reads it, so the spring-back can't move the pick; and a slice holds
	-- until the stick is 5 degrees past its edge, as on the screen: ns.SliceAt.)
	local lit = not PlayerInCombat() and ring:GetAttribute("padline-lit")
	if lit and lit <= count then
		press:SetAttribute("padline-aim", lit)
	elseif count > 0 and len >= (down and 0.15 or 0.5) then
		local angle = math.atan2(stick.x, stick.y)
		if angle < 0 then
			angle = angle + 2 * math.pi
		end
		local at = angle * count / (2 * math.pi)
		local aim = math.floor(at + 0.5) % count + 1
		local now = press:GetAttribute("padline-aim")
		if now and now <= count then
			local off = (at - (now - 1)) % count
			if off > count / 2 then
				off = off - count
			end
			if math.abs(off) <= 0.5 + 5 * count / 360 then
				aim = now
			end
		end
		press:SetAttribute("padline-aim", aim)
	end
	if down then
		return false
	end
	for index = 1, 4 do
		if press:GetAttribute("padline-sk" .. index) then
			return false
		end
	end
	local slice = press:GetAttribute("padline-aim")
	if not slice then
		return false
	end
	ring:SetAttribute("lastpick", slice)
	ring:SetAttribute("picked", slice)
	ring:Hide()
	press:SetAttribute("padline-aimopen", nil)
	press:ClearBindings()
	SLICE
	press:SetAttribute("padline-done", true)
	press:SetAttribute("padline-last", "ring " .. slice .. " (stick)")
	self:SetAttribute("padline-last", "ring " .. slice .. " (stick)")
	return
]]

-- The snippet's copies, one line per attribute (restricted code has no safe loop over a list).
do
	local clear, slice, copy = {}, {}, {}
	for _, field in ipairs(FIELDS) do
		table.insert(clear, ("self:SetAttribute(%q, nil)"):format(field))
		local from = field == "type" and '"*typerelease-s"' or ('"*%s-s"'):format(field)
		if SLICE_FIELDS[field] then
			table.insert(slice, ("self:SetAttribute(%q, at and ringButton:GetAttribute(%s .. at))"):format(field, from))
		else
			table.insert(slice, ("self:SetAttribute(%q, nil)"):format(field))
		end
		table.insert(copy, ("self:SetAttribute(%q, self:GetAttribute(PFX .. %q))"):format(field, field))
	end
	local copyText = table.concat(copy, "\n")
	-- (Interact Prompt, Core/Interact.lua: the prompt's button picks first. "p" the game's
	-- Interact, copied from the layer's p- attributes; "c" the game's tap, then the own action;
	-- "o" (or nothing) the layer's own, as copied above, then the rest below.)
	local interact = [[
		local pcond = self:GetAttribute(PFX .. "prompt")
		local ppick = pcond and SecureCmdOptionParse(pcond)
		if ppick == "m" then
			ppick = self:GetAttribute("padline-pmark") or "o"
		end
		self:SetAttribute("padline-ppick", ppick)
		local icond = self:GetAttribute(PFX .. "interact")
		if ppick == "p" then
			PFX = PFX .. "p-"
			COPYTEXT
			icond = nil
		elseif ppick == "c" and self:GetAttribute(PFX .. "pc") then
			local text = self:GetAttribute(PFX .. "pc")
			CLEAR
			self:SetAttribute("type", "macro")
			self:SetAttribute("macrotext", text)
			icond = nil
		end
		if icond then
			local pick = SecureCmdOptionParse(icond)
			if pick == "m" then
				pick = self:GetAttribute("padline-imark") or "g"
			end
			self:SetAttribute("padline-pick", pick)
			if pick == "g" then
				PFX = PFX .. "g-"
				COPYTEXT
			elseif pick then
				local text = self:GetAttribute(PFX .. "i-" .. pick)
				CLEAR
				self:SetAttribute("type", "macro")
				self:SetAttribute("macrotext", text)
			end
		end
	]]
	interact = interact:gsub("COPYTEXT", function() return copyText end)
	-- (Healer D-pad, Core/Healer.lua: a layer marked as a helpful spell goes to the living friendly
	-- target while no pick took over since (always with Target Who You Pick), else the pick, else
	-- you; a pick no longer there becomes you. Only in a party. An unmarked layer keeps its own.)
	interact = interact .. [[
		if control:GetAttribute("heal") and self:GetAttribute(PFX .. "help") and PlayerInGroup() == "party" then
			local unit
			if control:GetAttribute("healfriend") and (control:GetAttribute("healtarget") or not control:GetAttribute("healover")) then
				unit = "target"
			else
				unit = control:GetAttribute("healpick") or "player"
				if not UnitExists(unit) then
					unit = "player"
					control:SetAttribute("healpick", nil)
				end
			end
			self:SetAttribute("unit", unit)
		end
		-- (Rez Prompt, Core/Rez.lua: out of a fight a layer marked as the class's rez goes to the dead
		-- player Lua picked, while they are still dead.)
		local rez = control:GetAttribute("rezunit")
		if rez and self:GetAttribute(PFX .. "rez") and not PlayerInCombat() and UnitExists(rez) and UnitIsDead(rez) then
			self:SetAttribute("unit", rez)
		end
	]]
	-- While one of Forever's override bars covers this layer (LB or RB held: its targeting bars;
	-- the shortcuts, stance or vehicle bar), the press is that bar's: its button for this spot,
	-- as the game's own PressActionButton would send it (mainactionbarframe.lua).
	local override = [[
		for index = 1, self:GetAttribute(p .. "ovcount") or 0 do
			local gameButton = self:GetFrameRef(p .. "ov" .. index)
			if gameButton and gameButton:IsVisible() then
				local own = self:GetAttribute(p .. "ov" .. index .. "-own")
				if own then
					p = own
					self:SetAttribute("padline-now", p)
					break
				end
				self:SetAttribute("useOnKeyDown", true)
				local PFX = p .. "ov" .. index .. "-"
				COPYTEXT
				self:SetAttribute("padline-last", PFX)
				return
			end
		end
	]]
	override = override:gsub("COPYTEXT", function() return copyText end)
	-- (at: the slice's place among the ring's attributes; a ring with pages keeps every page's,
	-- the page now from padline-offset.)
	table.insert(slice, 1, 'local at = slice and (slice + (ringButton:GetAttribute("padline-offset") or 0))')
	STICK = STICK:gsub("SLICE", function() return table.concat(slice, "\n") end)
	PRESS = PRESS:gsub("OVERRIDE", function() return override end)
	PRESS = PRESS:gsub("INTERACT", function() return interact end)
	PRESS = PRESS:gsub("CLEAR", function() return table.concat(clear, "\n") end)
	PRESS = PRESS:gsub("SLICE", function() return table.concat(slice, "\n") end)
	PRESS = PRESS:gsub("COPY%(p %.%. mode%)", function() return "local PFX = p .. mode\n" .. copyText end)
end

-- Cast on Stick Release's four direction buttons (see STICK): up, right, down, left of the aiming
-- stick, bound only while a ring is open.
for index = 1, 4 do
	local button = CreateFrame("Button", "FamiliarPadStick" .. index, header, "SecureActionButtonTemplate")
	button:RegisterForClicks("AnyDown", "AnyUp")
	button:Hide()
	button:SetAttribute("padline-dir", index)
	button:SetAttribute("useOnKeyDown", false)
	SecureHandlerSetFrameRef(header, "stick" .. index, button)
	SecureHandlerWrapScript(button, "OnClick", header, STICK)
	-- (Watching only: written down so a ring that stays open can be read from the log. held:
	-- directions the secure code still counts as down.)
	button:HookScript("OnClick", function(self, click, down)
		if down then
			ns.stickKeys = (ns.stickKeys or 0) + 1 -- (counted for the ring log: keys that came while a stick was held)
		end
		if ns.Logging("ring") then
			local press = _G["FamiliarPadButton" .. tostring(header:GetAttribute("ringpress"))]
			local held = {}
			for which = 1, 4 do
				if press and press:GetAttribute("padline-sk" .. which) then
					table.insert(held, which)
				end
			end
			ns.Log("ring", "direction %d %s · directions held now: %s · aim %s · %s", index, down and "DOWN" or "up",
				#held > 0 and table.concat(held, " ") or "none", tostring(press and press:GetAttribute("padline-aim")),
				tostring(self:GetAttribute("padline-last")))
		end
	end)
end

-- The Main Menu ring's keys while it is open (Core/MainMenu.lua), as the game's own wheel has them
-- (gamepadradial.lua's binding group): L1 / R1 the page before / after (round), D-pad Up its
-- Emotes page, D-pad Down Sit / Stand, Circle back to the first page from Emotes, else closes.
-- One button, FamiliarPadMenuKeys, clicked with a different mouse button name for each; bound only
-- while the ring is open, by the press snippet, and cleared with it.
ns.MENU_KEYS = { { "PADLSHOULDER", "prev" }, { "PADRSHOULDER", "next" }, { "PADDUP", "up" }, { "PADDDOWN", "down" }, { "PAD2", "back" } }
local MENU = [[
	local press = control:GetFrameRef("press" .. (control:GetAttribute("ringpress") or 0))
	local p = press and press:GetAttribute("padline-now")
	local ringButton = p and press:GetFrameRef(p .. "ring")
	local ring = ringButton and ringButton:GetFrameRef("ring")
	self:SetAttribute("type", nil)
	self:SetAttribute("macrotext", nil)
	if not ring or not ring:IsShown() then
		if press then
			press:ClearBindings()
		end
		return false
	end
	if not down then
		return false
	end
	-- (Any ring: Circle closes it with nothing picked. The author, 11 Dec: "B should close out of a
	-- ring if a player doesn't want to select anything". The ring's own release then casts
	-- nothing; Circle's own action never hears this press, and its release comes here too.)
	if not ringButton:GetAttribute("padline-first") then
		if button ~= "back" then
			return false
		end
		ring:SetAttribute("picked", nil)
		ring:SetAttribute("cancelled", true)
		ring:Hide()
		press:SetAttribute("padline-aimopen", nil)
		if press:GetAttribute("padline-held") then
			press:SetAttribute("padline-closing", true)
		end
		self:SetAttribute("padline-last", "cancelled")
		return false
	end
	local page = ringButton:GetAttribute("padline-page") or 1
	local first = ringButton:GetAttribute("padline-first")
	local main = ringButton:GetAttribute("padline-pages") or 1
	local extra = ringButton:GetAttribute("padline-extra")
	if button == "back" then
		if extra and page == extra then
			page = first
		else
			ring:SetAttribute("picked", nil)
			ring:SetAttribute("cancelled", true)
			ring:Hide()
			press:SetAttribute("padline-aimopen", nil)
			-- (Still held: its release casts nothing. Circle's release, still bound here, clears
			-- the ring's keys.)
			if press:GetAttribute("padline-held") then
				press:SetAttribute("padline-closing", true)
			end
			self:SetAttribute("padline-last", "closed")
			return false
		end
	elseif button == "prev" or button == "next" then
		if extra and page == extra then
			return false
		end
		if button == "next" then
			page = page % main + 1
		else
			page = (page - 2) % main + 1
		end
	elseif button == "up" then
		if not extra then
			return false
		end
		page = extra
	elseif button == "down" then
		local text = ringButton:GetAttribute("padline-down")
		if not text then
			return false
		end
		ring:Hide()
		press:SetAttribute("padline-aimopen", nil)
		press:ClearBindings()
		self:SetAttribute("type", "macro")
		self:SetAttribute("macrotext", text)
		self:SetAttribute("padline-last", "down")
		return
	else
		return false
	end
	ringButton:SetAttribute("padline-page", page)
	ringButton:SetAttribute("slices", ringButton:GetAttribute("padline-count" .. page))
	ringButton:SetAttribute("padline-offset", ringButton:GetAttribute("padline-offset" .. page))
	-- (A page change forgets where the stick pointed on the last page.)
	press:SetAttribute("padline-aim", nil)
	ring:SetAttribute("page", page)
	self:SetAttribute("padline-last", "page " .. page)
	return false
]]
do
	local keys = CreateFrame("Button", "FamiliarPadMenuKeys", header, "SecureActionButtonTemplate")
	keys:RegisterForClicks("AnyDown", "AnyUp")
	keys:Hide()
	keys:SetAttribute("useOnKeyDown", true)
	SecureHandlerSetFrameRef(header, "menukeys", keys)
	SecureHandlerWrapScript(keys, "OnClick", header, MENU)
	for index, key in ipairs(ns.MENU_KEYS) do
		header:SetAttribute("menukey" .. index, key[1])
		header:SetAttribute("menuclick" .. index, key[2])
	end
end

local function Button(spot)
	local button = buttons[spot]
	if not button then
		button = CreateFrame("Button", "FamiliarPadButton" .. ns.SPOT[spot].index, header, "SecureActionButtonTemplate")
		button:RegisterForClicks("AnyDown", "AnyUp")
		button:Hide()
		button:SetAttribute("padline-index", ns.SPOT[spot].index)
		SecureHandlerSetFrameRef(header, "press" .. ns.SPOT[spot].index, button)
		SecureHandlerWrapScript(button, "OnClick", header, PRESS)
		-- (Watching only: a hook can't change what the press does. PRESS says the button went
		-- down or came up, for the bar. The log counts the click that acts: the press, or the
		-- release of a Hold or a ring.)
		button:HookScript("OnClick", function(self, click, down)
			local layer = ns.LAYER_OF_ATTRIBUTE[self:GetAttribute("padline-now") or "n-"]
			ns.Send("PRESS", layer, spot, down and true or false)
			if down ~= (self:GetAttribute("useOnKeyDown") ~= false) then
				return
			end
			if ns.Logging("press") then
				lastPress = { at = debugprofilestop(), what = ns.BindName(layer, spot) }
				local kind = self:GetAttribute("type")
				local value = kind and self:GetAttribute(kind == "macro" and not self:GetAttribute("macro") and "macrotext" or kind)
				ns.Log("press", "%s · %s %s (%s)", lastPress.what, tostring(kind),
					type(value) == "table" and (value.GetName and value:GetName() or "frame") or tostring(value),
					tostring(self:GetAttribute("padline-last")))
			end
		end)
		-- (Watching only: the hold timer, UI/HoldTimer.lua, follows the press clock's own counts. A
		-- press kept for its Hold sets "padline-pending", each count "padline-ticks", the release
		-- clears the pending. CF's Hold Ring watches its press code the same way.)
		button:HookScript("OnAttributeChanged", function(self, name, value)
			if name ~= "padline-pending" and name ~= "padline-ticks" then
				return
			end
			ns.Send("HOLD_CLOCK", spot, ns.LAYER_OF_ATTRIBUTE[self:GetAttribute("padline-now") or "n-"],
				self:GetAttribute("padline-pending") and true or false, self:GetAttribute("padline-ticks") or 0,
				clock:GetAttribute("ticks") or ns.db.holdTicks or 3)
		end)
		buttons[spot] = button
	end
	return button
end
ns.LAYER_OF_ATTRIBUTE = {}
for layer, prefix in pairs(PREFIX) do
	ns.LAYER_OF_ATTRIBUTE[prefix] = layer
end

-- What the game's own setup does on a layer and spot, when FamiliarPad has nothing there: the
-- crossbar slot's action, or a click of the game's own crossbar button (its face buttons with
-- no layer: Jump, Interact and the like). nil if neither.
function ns.GameButton(layer, spot)
	local unit = ns.Game.PageUnit()
	local bars = unit and unit.actionBars
	local bar = bars and ({ [""] = bars.topBar, LT = bars.leftBar, RT = bars.rightBar, LTRT = bars.bottomBar })[layer]
	local index = ns.IN_BAR and ns.IN_BAR[spot]
	return bar and index and bar.GetActionButtonByIndex and bar:GetActionButtonByIndex(index) or nil
end

-- Forever's override bars: the bars the game shows in place of one of its four (the vehicle
-- and stance bars, and the targeting bars while LB or RB is held, and the shortcuts bar). Each
-- sits in the anchor of the bar it covers (pageunit.lua; the stance and vehicle bars move with
-- their settings, GamepadStanceBarOverride and GamepadPossessBarOverride).
local ANCHOR_LAYER = { TopCenteredAnchor = "", LeftCenteredAnchor = "LT", RightCenteredAnchor = "RT",
	BottomCenteredAnchor = "LTRT" }
local PageUnit = ns.Game.PageUnit

function ns.OverrideBars()
	local unit = PageUnit()
	if not unit then
		return {}
	end
	if type(unit.overrideBars) == "table" then
		return unit.overrideBars
	end
	local list, top = {}, unit.TopCenteredAnchor
	for _, bar in ipairs({ top and top.PossessBar or false, top and top.StanceBar or false,
		unit.FriendlyTargetingActionBar or false, unit.HostileTargetingActionBar or false,
		unit.ShortcutsActionBar or false }) do
		if bar then
			table.insert(list, bar)
		end
	end
	return list
end

-- The layer an override bar covers now, or nil (the stance bar with its setting at None).
function ns.OverrideLayer(bar)
	local unit = PageUnit()
	local parent = unit and bar.GetParent and bar:GetParent()
	if not parent then
		return nil
	end
	for key, layer in pairs(ANCHOR_LAYER) do
		if unit[key] == parent then
			return layer
		end
	end
	return nil
end

-- The override bar covering a layer now, or nil. The game hides its own bar for that layer;
-- FamiliarPad's bar shows what the override bar's buttons show (UI/Bar.lua), and its taken buttons
-- press them.
function ns.LayerCover(layer)
	for _, bar in ipairs(ns.OverrideBars()) do
		if bar.IsShown and bar:IsShown() and ns.OverrideLayer(bar) == layer then
			return bar
		end
	end
	return nil
end

-- The game's targeting bar a shoulder layer stands on: LB's is the friendly one and RB's the
-- hostile one, unless the game's setting swaps them (holdbindings.lua GetLeftTargetModifierFlag).
function ns.ShoulderBar(layer)
	local unit = PageUnit()
	if not unit or not ns.SHOULDER_SPOT[layer] then
		return nil
	end
	if layer == "LBRB" then
		-- (Both shoulders: the game's Shortcuts bar, pageunit.lua.)
		return unit.ShortcutsActionBar or nil
	end
	local friendly = layer == "LB"
	if GetCVarBool and GetCVarBool("GamepadSwapTargetModifiers") then
		friendly = not friendly
	end
	return friendly and unit.FriendlyTargetingActionBar or unit.HostileTargetingActionBar or nil
end
-- What the game itself has on a shoulder layer's button until FamiliarPad is given something for
-- it (the author, 9 Dec: those buttons showed nothing but "Game's Targeting"). From the game's own
-- bars (targetactionbars/friendlytargetingactionbar.lua, hostiletargetingactionbar.lua,
-- shortcutsactionbar.lua): name is one of Blizzard's binding names where it has one, said is
-- the text when it hasn't, and the picture is a unit's portrait, an atlas or a file.
local GAME_LAYERS = {
	friendly = {
		bottom = { name = "TARGETSELF", said = "Target Self", unit = "player" },
		left = { name = "TARGETPET", said = "Target Pet", unit = "pet" },
		right = { name = "ASSISTTARGET", said = "Assist Target", unit = "targettarget" },
		top = { said = "Next Target Marker", texture = "Interface\\TargetingFrame\\UI-RaidTargetingIcons", coords = { 0, 0.25, 0, 0.25 } },
		up = { name = "TARGETPARTYMEMBER1", said = "Target Party Member 1", unit = "party1" },
		dright = { name = "TARGETPARTYMEMBER2", said = "Target Party Member 2", unit = "party2" },
		down = { name = "TARGETPARTYMEMBER3", said = "Target Party Member 3", unit = "party3" },
		dleft = { name = "TARGETPARTYMEMBER4", said = "Target Party Member 4", unit = "party4" },
	},
	hostile = {
		bottom = { name = "TARGETLASTHOSTILE", said = "Target Previous Enemy", atlas = "gamepad-targeting-last-hostile" },
		left = { said = "Shoot", mirror = true },
		right = { name = "ASSISTTARGET", said = "Assist Target", unit = "targettarget" },
		top = { said = "Previous Target Marker", texture = "Interface\\TargetingFrame\\UI-RaidTargetingIcons", coords = { 0.75, 1, 0.25, 0.5 } },
	},
	shortcuts = {
		bottom = { name = "TARGETFOCUS", said = "Target Focus", unit = "focus" },
		left = { name = "TOGGLESHEATH", said = "Sheathe/Unsheathe Weapon", texture = "Interface\\Icons\\UI_WarMode" },
		top = { said = "Buffs and Debuffs", atlas = "gamepad-radial-icon-viewbuffs" },
		right = { name = "OPENALLBAGS", said = "Open All Bags", atlas = "gamepad-radial-icon-bags" },
		dleft = { name = "PREVIOUSACTIONPAGE", said = "Previous Action Bar", texture = "Interface\\Icons\\Misc_arrowleft" },
		dright = { name = "NEXTACTIONPAGE", said = "Next Action Bar", texture = "Interface\\Icons\\Misc_arrowright" },
		up = { said = "Quest Tracker", atlas = "gamepad-radial-icon-quests" },
		down = { said = "Chat", texture = "Interface\\Icons\\UI_Chat" },
	},
}
local SWAP_SETTING = { friendly = "GamepadSwapFriendlyTargetActions", hostile = "GamepadSwapHostileTargetActions" }
function ns.GameLayerAction(layer, spot)
	if not ns.SHOULDER_SPOT[layer] then
		return nil
	end
	local which = "shortcuts"
	if layer ~= "LBRB" then
		local friendly = layer == "LB"
		if GetCVarBool and GetCVarBool("GamepadSwapTargetModifiers") then
			friendly = not friendly
		end
		which = friendly and "friendly" or "hostile"
	end
	-- (The game's own setting to swap a targeting bar's left and right face buttons.)
	if SWAP_SETTING[which] and GetCVarBool and GetCVarBool(SWAP_SETTING[which]) and (spot == "left" or spot == "right") then
		spot = spot == "left" and "right" or "left"
	end
	local entry = GAME_LAYERS[which][spot]
	if not entry then
		return nil
	end
	local bar = ns.ShoulderBar(layer)
	return { text = entry.name and _G["BINDING_NAME_" .. entry.name] or entry.said, unit = entry.unit, atlas = entry.atlas,
		texture = entry.texture, coords = entry.coords, button = entry.mirror and bar and ns.OverrideButton(bar, spot) or nil }
end

function ns.ShoulderLayer(bar)
	for layer in pairs(ns.SHOULDER_SPOT) do
		if bar and ns.ShoulderBar(layer) == bar then
			return layer
		end
	end
	return nil
end

-- Whether FamiliarPad has anything of its own for a button on a shoulder layer.
function ns.ShoulderOwn(layer, spot, binds)
	local bind = ns.SHOULDER_SPOT[layer] and (binds or ns.Binds())[layer][spot]
	if ns.SHOULDER_SPOT[layer] and ns.DefaultAction and ns.DefaultAction(layer, spot) then
		return true
	end
	return bind and (bind.combat or bind.idle or bind.hold) and true or false
end

-- An override bar's button for a spot. protected: only a protected one, for the press snippet,
-- which may ask whether a frame shows in a fight only of a protected one (restrictedframes.lua).
function ns.OverrideButton(bar, spot, protected)
	local index = ns.IN_BAR and ns.IN_BAR[spot]
	local button = index and bar.GetActionButtonByIndex and bar:GetActionButtonByIndex(index)
	if button and protected and not (button.IsProtected and button:IsProtected()) then
		return nil
	end
	return button
end

-- Game commands FamiliarPad can fire from its own button: those the game gives a slash command,
-- and Jump and Interact, which are the game's own face buttons (the author: A Jump, X Interact).
ns.COMMAND_MACRO = {
	TARGETNEARESTENEMY = "/targetenemy", TARGETNEARESTFRIEND = "/targetfriend",
	TARGETNEARESTENEMYPLAYER = "/targetenemyplayer", TARGETNEARESTFRIENDPLAYER = "/targetfriendplayer",
	ASSISTTARGET = "/assist", FOCUSTARGET = "/focus", TARGETSELF = "/target player", SITORSTAND = "/sit",
	-- (the author, 8 Dec: "where's the special action for cancel/stop cast?" The game's own two.)
	STOPCASTING = "/stopcasting", STOPATTACK = "/stopattack",
	-- (Auto Run is only a key of the game's: a macro can't run it. On a button with nothing else
	-- its key is bound straight to it, ns.StraightKey; anywhere else the press says why.)
	TOGGLEAUTORUN = "/fpad autorun",
	-- (FamiliarPad's own targeting, Core/Targeting.lua: what Forever's targeting bars do.)
	TARGETPET = "/target pet", TARGETLASTHOSTILE = "/targetlastenemy", TARGETFOCUS = "/target focus",
	TARGETPARTYMEMBER1 = "/target party1", TARGETPARTYMEMBER2 = "/target party2",
	TARGETPARTYMEMBER3 = "/target party3", TARGETPARTYMEMBER4 = "/target party4",
}
-- (And its Back and Inspect: the game's own B and Y. Back stops a cast or a spell waiting for a
-- target, else clears the target; the author missed it in the list, 8 Dec.)
ns.COMMAND_GAME_BUTTON = { JUMP = "bottom", INTERACTTARGET = "left", BACK = "right", INSPECT = "top" }

-- Every other game command (Toggle World Map, Open All Bags, the game's menus...): the game's
-- own menu button, clicked (the map's, the backpack's...): the first of the names this game has.
-- Never script (RunBinding): the game asks before running it and everything after is tainted
-- (the author, 9 Dec). A command with neither isn't offered.
ns.COMMAND_CLICK = {
	TOGGLEWORLDMAP = { "WorldMapMicroButton", "QuestLogMicroButton" }, -- (Forever: one window)
	TOGGLEQUESTLOG = { "QuestLogMicroButton" },
	OPENALLBAGS = { "MainMenuBarBackpackButton" }, TOGGLEBACKPACK = { "MainMenuBarBackpackButton" },
	TOGGLECHARACTER0 = { "CharacterMicroButton" },
	TOGGLESPELLBOOK = { "SpellbookMicroButton", "PlayerSpellsMicroButton" },
	TOGGLETALENTS = { "TalentMicroButton", "PlayerSpellsMicroButton" },
	TOGGLEGAMEMENU = { "MainMenuMicroButton" },
}
function ns.CommandMacro(name)
	if ns.COMMAND_MACRO[name] then
		return ns.COMMAND_MACRO[name]
	end
	return ns.ClickMacro(ns.COMMAND_CLICK[name])
end
-- A click of the first of these buttons this game has, as macro text, or nil.
function ns.ClickMacro(names)
	for _, button in ipairs(names or {}) do
		if _G[button] then
			return "/click " .. button
		end
	end
	return nil
end

-- A shoulder held for something other than its tap (targeting by direction, Core/Aim.lua):
-- its release is then no tap. Out of a fight only; in one the release reads the stick.
function ns.ShoulderUsed()
	if not InCombatLockdown() then
		header:SetAttribute("shoulderused", true)
	end
end

-- The game's keys that need the key itself, its press AND its release (runOnUp), which no button
-- of an add-on can hand on: the game's Auto Run, and its ping key, whose hold opens the ping
-- wheel (blizzard_pingui bindings.xml: C_Ping.TogglePingListener(keystate == "down")). GAME_FACTS,
-- "The game's own L3 and R3". Held list items 7 and 17 (the author, 11 Dec).
local STRAIGHT = { command = { TOGGLEAUTORUN = "TOGGLEAUTORUN" }, special = { PING = "TOGGLEPINGLISTENER" } }
function ns.StraightCommand(action)
	local kinds = action and STRAIGHT[action.kind]
	return kinds and kinds[action.name] or nil
end
-- The command a button's key is bound straight to, or nil: only where nothing else needs that
-- key, since a key bound straight does the same with a trigger or shoulder held. So: its Button
-- action is such a key (In Combat; Out of Combat none or the same), with no Hold and no Button
-- rules, and no other set of that button has anything, of FamiliarPad's or in a crossbar slot (the
-- stick clicks and the paddles, as a rule; never the shoulders, triggers or {menu}).
local NEVER_STRAIGHT = { lb = true, rb = true, menu = true }
function ns.StraightKey(spot, binds)
	if NEVER_STRAIGHT[spot] or (ns.DoubleTapOn and ns.DoubleTapOn() and (spot == "l3" or spot == "r3" or ns.IN_BAR[spot])) then
		return nil
	end
	binds = binds or ns.Binds()
	local bind = binds[""][spot]
	local command = ns.StraightCommand(ns.CombatAction("", spot))
	if not command or (bind and (bind.hold or bind.rules)) then
		return nil
	end
	if bind and bind.idle and ns.db.idleButtons and ns.StraightCommand(bind.idle) ~= command then
		return nil
	end
	for _, layer in ipairs(ns.BIND_LAYERS) do
		if layer ~= "" and ns.CanBind(layer, spot) and ns.LayerLive(layer) then
			local other = binds[layer][spot]
			if (other and (other.combat or other.idle or other.hold)) or ns.CrossbarSlot(layer, spot) or ns.CombatAction(layer, spot) then
				return nil
			end
		end
	end
	return command
end

-- Ping on a shoulder's set (the author's RB + R3, 12 Dec: "holding Ping doesn't open the ping wheel"):
-- a key bound straight to the ping key while that shoulder is held, as Controller Forever's hold
-- pages do (ControllerForever_RuleBar.lua, Ping Wheel: TOGGLEPINGLISTENER on the key while its
-- shoulder is held; never the game's TOGGLEPINGSYSTEM, which took A there). The shoulder's own
-- press binds it in secure code and its release takes it off (PRESS, "padline-pingkey"); with a
-- trigger or the other shoulder held too it binds nothing, so those sets stay FamiliarPad's.
-- Returns the key and its spot, or nil and why not (for the recorder and /fpad check).
function ns.ShoulderPing(layer, binds)
	binds = binds or ns.Binds()
	for _, entry in ipairs(ns.SPOTS) do
		local spot = entry.spot
		if not NEVER_STRAIGHT[spot] and ns.CanBind(layer, spot) then
			local bind = binds[layer] and binds[layer][spot]
			if ns.StraightCommand(ns.CombatAction(layer, spot)) == "TOGGLEPINGLISTENER" then
				if bind and (bind.hold or bind.rules) then
					return nil, spot, "a Hold or a rule on it: the press must wait for the release"
				end
				if bind and bind.idle and ns.db.idleButtons and ns.StraightCommand(bind.idle) ~= "TOGGLEPINGLISTENER" then
					return nil, spot, "something else Out of Combat"
				end
				return entry.key, spot
			end
		end
	end
	return nil
end

function ns.CanFireCommand(name)
	return ns.COMMAND_GAME_BUTTON[name] ~= nil or ns.CommandMacro(name) ~= nil
end

-- A click of one of the game's own buttons (its Jump, Interact, Inspect and Back, or a crossbar
-- button). These buttons act on the down press (mainactionbarframe.lua: Jump runs JUMP
-- down/up, Back acts on down, Interact is a hold handler that needs both: its tap, with the
-- game's Auto Loot, is the release inside 0.5 s). So the press runs "/click <name> LeftButton
-- 1" (the down), and the release runs "/click <name> LeftButton 0" (the up) through the game's
-- press-and-hold path ("typerelease" = macro; the snippet swaps the text in on the release).
-- As Controller Forever does it. (Not the game's "click" action: its button is a frame, which
-- a snippet can't copy: see FIELDS.) A Hold's tap fires on the release, so it sends both at
-- once (tapmacro). A button with no name can't be clicked this way; the game's all have one.
-- The game's own Back, once the game has blocked it: FamiliarPad's own stand-in until a reload.
-- The author's log of 10 Dec: after a vendor, every Circle press was FORBIDDEN SpellStopCasting,
-- SpellStopTargeting and ClearTarget (another add-on's taint in the game's bar buttons, whose
-- click runs the game's Lua). The same three as slash commands run from FamiliarPad's secure button,
-- reading nothing of the game's. Differences from the game's: one press does all three, not the
-- first that applies, and it doesn't land a flight.
ns.OWN_BACK = "/stopspelltarget\n/stopcasting\n/cleartarget"
ns.BACK_CALLS = { SpellStopCasting = true, SpellStopTargeting = true, ClearTarget = true }
local function OwnBack(button, mode, game)
	if not (ns.backBlocked and game and game == ns.GameButton("", "right")) then
		return false
	end
	Set(button, mode .. "type", "macro")
	Set(button, mode .. "macrotext", ns.OWN_BACK)
	return true
end
for _, event in ipairs({ "ADDON_ACTION_FORBIDDEN", "ADDON_ACTION_BLOCKED" }) do
	part.On(event, function(_, addon, call)
		local name = tostring(call or ""):match("^([%w_]+)")
		if ns.backBlocked or not ns.BACK_CALLS[name] then
			return
		end
		ns.backBlocked = tostring(addon or "?")
		ns.Log("bind", "the game's Back was blocked (%s, blamed on %s): FamiliarPad's own Back stands in until /reload",
			tostring(call), ns.backBlocked)
		ns.Print("The game blocked its own Back (it blames %s). {right} does FamiliarPad's own Back until you /reload.",
			ns.backBlocked)
		ns.ApplyBinds("the game's Back blocked")
	end)
end

-- The game's own Back as Circle presses it: the /click of the game's bar button, down then up;
-- FamiliarPad's own stand-in once the game has blocked it. nil: no button to press.
local function BackClicks()
	if ns.backBlocked then
		return ns.OWN_BACK, nil
	end
	local game = ns.GameButton("", "right")
	local name = game and game.GetName and game:GetName()
	if not name then
		return nil
	end
	return "/click " .. name .. " LeftButton 1", "/click " .. name .. " LeftButton 0"
end

local function GameClick(button, mode, game)
	if OwnBack(button, mode, game) then
		return
	end
	local name = game.GetName and game:GetName()
	if not name then
		ns.Log("error", "a game button with no name can't be pressed (%s)", mode)
		return
	end
	local down = "/click " .. name .. " LeftButton 1"
	local up = "/click " .. name .. " LeftButton 0"
	Set(button, mode .. "type", "macro")
	Set(button, mode .. "macrotext", down)
	Set(button, mode .. "typerelease", "macro")
	Set(button, mode .. "upmacro", up)
	Set(button, mode .. "pressAndHoldAction", true)
	Set(button, mode .. "tapmacro", down .. "\n" .. up)
end

-- (Held list item 21, the author 11 Dec: binding hitched. Each re-bind cleared about 53 attributes per mode,
-- 27 modes, 13 buttons: some 18,000 SetAttribute calls, each one an OnAttributeChanged, nearly all of
-- them nil over nil. Only an attribute that holds something is cleared now.)
local function Clear(button, name)
	if Read(button, name) ~= nil then
		Set(button, name, nil)
	end
end
-- The names a mode's clear walks, made once per mode (the same strings every re-bind, no new ones):
-- each field plain, under g- and under p-; Interact's, the Prompt's, Healer D-pad's "help" and Rez
-- Prompt's "rez" marks (written after: Core/Healer.lua, Core/Rez.lua), and the rules' lines.
local modeNames = {}
-- (Which modes' lists hold a name, and per button per mode the names that hold something now: a mode's
-- clear walks only those, not its 64 names. Kept up by every Set.)
local nameModes = {}
local live = setmetatable({}, { __mode = "k" })
local function Live(button, mode)
	local modes = live[button]
	if not modes then
		modes = {}
		live[button] = modes
	end
	local set = modes[mode]
	if not set then
		set = {}
		modes[mode] = set
	end
	return set
end
function ns.PressWriter.Relive()
	wipe(live)
	for button, names in pairs(kept) do
		for name, value in pairs(names) do
			Track(button, name, value)
		end
	end
end
function Track(button, name, value)
	local modes = nameModes[name]
	if modes then
		for index = 1, #modes do
			Live(button, modes[index])[name] = value ~= nil or nil
		end
	end
end
local function ModeNames(mode)
	local names = modeNames[mode]
	if not names then
		names = {}
		for _, field in ipairs(FIELDS) do
			table.insert(names, mode .. field)
			table.insert(names, mode .. "g-" .. field)
			table.insert(names, mode .. "p-" .. field)
		end
		for _, name in ipairs({ "interact", "prompt", "pc", "help", "rez", "i-s", "i-c" }) do
			table.insert(names, mode .. name)
		end
		for index = 1, ns.RULES_MAX do
			table.insert(names, mode .. "i-r" .. index)
		end
		modeNames[mode] = names
		-- (A mode met for the first time: what its names already hold, on every button, joins its set.)
		for _, name in ipairs(names) do
			nameModes[name] = nameModes[name] or {}
			table.insert(nameModes[name], mode)
		end
		for _, button in pairs(buttons) do
			for _, name in ipairs(names) do
				if Read(button, name) ~= nil then
					Live(button, mode)[name] = true
				end
			end
		end
	end
	return names
end
local clearing = {}
local function SetMode(button, mode, action)
	local names = ModeNames(mode)
	if forgetting then
		for index = 1, #names do
			Clear(button, names[index])
		end
	else
		local set = Live(button, mode)
		if next(set) then
			for name in pairs(set) do
				clearing[#clearing + 1] = name
			end
			for index = #clearing, 1, -1 do
				Clear(button, clearing[index])
				clearing[index] = nil
			end
		end
	end
	if not action then
		return
	end
	-- (Ground Spells, Core/Ground.lua: a ground spell or thrown item in one press, as macro text.)
	local ground = ns.GroundMacro and ns.GroundMacro(action)
	if ground then
		Set(button, mode .. "type", "macro")
		Set(button, mode .. "macrotext", ground)
		return
	end
	-- (Start Attack, Core/StartAttack.lua: the cast, then the attack line, as macro text.)
	local attack = ns.AttackMacro and ns.AttackMacro(action)
	if attack then
		Set(button, mode .. "type", "macro")
		Set(button, mode .. "macrotext", attack)
		return
	end
	local kind = action.kind
	if kind == "command" then
		if ns.COMMAND_GAME_BUTTON[action.name] then
			local game = ns.GameButton("", ns.COMMAND_GAME_BUTTON[action.name])
			if game then
				GameClick(button, mode, game)
			end
		elseif ns.CommandMacro(action.name) then
			Set(button, mode .. "type", "macro")
			Set(button, mode .. "macrotext", ns.CommandMacro(action.name))
		else
			ns.Log("error", "command %s can't be run from a button", tostring(action.name))
		end
	elseif kind == "game" then
		GameClick(button, mode, action.button)
	elseif kind == "interact" then
		local game = ns.GameButton("", "left")
		if game then
			GameClick(button, mode, game)
			GameClick(button, mode .. "g-", game)
		end
		-- (Core/Interact.lua: "s" the pick, "c" the game's press and then the pick, "g" above.)
		local after = ns.InteractAfterMacro(game and game.GetName and game:GetName())
		Set(button, mode .. "interact", ns.InteractCondition(after ~= nil))
		Set(button, mode .. "i-s", ns.InteractMacro())
		Set(button, mode .. "i-c", after)
	elseif kind == "spell" then
		Set(button, mode .. "type", "spell")
		Set(button, mode .. "spell", action.name or action.id)
	elseif kind == "item" then
		Set(button, mode .. "type", "item")
		Set(button, mode .. "item", "item:" .. action.id)
	elseif kind == "macro" then
		Set(button, mode .. "type", "macro")
		Set(button, mode .. "macro", action.name)
	elseif kind == "special" then
		local text = ns.SpecialMacro(action.name)
		if text then
			Set(button, mode .. "type", "macro")
			Set(button, mode .. "macrotext", text)
		end
	elseif kind == "action" then
		Set(button, mode .. "type", "action")
		Set(button, mode .. "action", action.slot)
	end
end

-- Button rules (Core/Rules.lua): the rules' macro options go first, then what the layer did
-- without them ("g": its In Combat action, copied under g-; or Interact's own list, after
-- its "something in front of you" check).
local function Rules(button, mode, combat, rules)
	local options = ns.RulesOptions(rules)
	if combat and combat.kind == "interact" then
		-- (What is in front of you stays the game's; then the rules; then Interact's own list.)
		options = "[@softinteract,exists] g; " .. options .. "; " .. Read(button, mode .. "interact")
	else
		SetMode(button, mode .. "g-", combat)
		options = options .. "; g"
	end
	Set(button, mode .. "interact", options)
	for index, rule in ipairs(rules) do
		Set(button, mode .. "i-r" .. index, ns.RuleMacro(rule))
	end
end

-- Whether FamiliarPad needs the spot's key: any layer has something the game's own setup
-- can't do (an Out of Combat action, a Hold, a ring, or FamiliarPad's own In Combat action).
-- X's bare layer when FamiliarPad's Interact stands in for the game's there (Core/Interact.lua).
local function InteractHere(layer, spot)
	return layer == "" and spot == "left" and ns.InteractActive() and not ns.CombatAction(layer, spot)
end
ns.InteractHere = InteractHere

-- Interact Prompt (Core/Interact.lua): the prompt's button's bare layer, In Combat and Out of
-- Combat, gets the macro options (n-combat-prompt), the game's Interact click under p- and, for
-- a harmful spell or item, the game's tap and then that action (n-combat-pc). Its Hold is its own.
local function Prompt(button, prefix, spot)
	local game = ns.GameButton("", "left")
	if not game then
		return
	end
	local gameName = game.GetName and game:GetName()
	for _, mode in ipairs({ "combat-", "idle-" }) do
		local own = mode == "combat-" and ns.CombatAction("", spot) or (ns.db.idleButtons and ns.GetBind("", spot) and ns.GetBind("", spot).idle)
		local after = own and ns.PromptAfterMacro(gameName, own)
		GameClick(button, prefix .. mode .. "p-", game)
		Set(button, prefix .. mode .. "pc", after)
		Set(button, prefix .. mode .. "prompt", ns.PromptCondition(after ~= nil))
	end
end

-- Out of a fight, what the prompt's button does now (Core/Interact.lua's mark): "p" the game's
-- Interact, "o" its own. Never in a fight.
function ns.PromptMarked(mark)
	local spot = ns.PromptSpot and ns.PromptSpot()
	local button = spot and buttons[spot]
	if button and not InCombatLockdown() and Read(button, "padline-pmark") ~= mark then
		Set(button, "padline-pmark", mark)
		ns.Send("PROMPT_MARK", mark)
	end
end

-- Out of a fight, what the game's Interact would do now (Core/Interact.lua's mark): "s" where it
-- would Attack. The press snippet reads it; a fight leaves it be and doesn't read it.
function ns.InteractMarked(mark)
	local button = buttons.left
	if button and not InCombatLockdown() and Read(button, "padline-imark") ~= mark then
		Set(button, "padline-imark", mark)
		ns.Send("INTERACT_MARK", mark)
	end
end

local function Changed(binds, spot)
	if InteractHere("", spot) then
		return true
	end
	-- (Interact Prompt's button: FamiliarPad's, so it can be the game's Interact while the prompt shows.)
	if ns.PromptSpot and ns.PromptSpot() == spot then
		return true
	end
	-- (The game's Back blocked: FamiliarPad's stand-in takes the button.)
	if spot == "right" and ns.backBlocked then
		return true
	end
	-- (The game's own face action taken off: FamiliarPad takes the button, to do nothing there.)
	if ns.GameFaceOff and ns.GameFaceOff(spot) then
		return true
	end
	-- (Double Tap, Core/DoubleTap.lua: the eight bar buttons and both stick clicks, so every press
	-- between a tap and the second press is seen, and a Double Tap set can be pressed.)
	if ns.DoubleTapOn and ns.DoubleTapOn() and ((ns.IN_BAR and ns.IN_BAR[spot]) or spot == "l3" or spot == "r3") then
		return true
	end
	-- (Walk Group Frames, Core/GroupWalk.lua: the D-pad, while its special action is on a button.)
	if ns.GroupWalkTakes and ns.DPAD_DIRS[spot] and ns.GroupWalkTakes() then
		return true
	end
	-- (Healer D-pad, Core/Healer.lua: the D-pad, and every button with a helpful spell on a set.)
	if ns.HealerTakes and ns.HealerTakes() and (ns.DPAD_DIRS[spot] or ns.HealSpot(spot)) then
		return true
	end
	-- (Rez Prompt, Core/Rez.lua: the button that holds the class's rez, so its press can be aimed.)
	if ns.RezSpot and ns.RezSpot(spot) then
		return true
	end
	-- (FamiliarPad's own targeting: both shoulders, and every button with a place on their layers.)
	if ns.OwnTargeting and ns.OwnTargeting() and (spot == "lb" or spot == "rb" or (ns.IN_BAR and ns.IN_BAR[spot])) then
		return true
	end
	for _, layer in ipairs(ns.BIND_LAYERS) do
		local bind = ns.LayerLive(layer) and binds[layer][spot]
		if bind and (bind.idle or bind.hold or bind.rules) then
			return true
		end
		-- (An In Combat spell the crossbar slot holds is the game's own: nothing to take, unless
		-- Ground Spells makes it one press, Core/Ground.lua.)
		local combat = ns.LayerLive(layer) and ns.CombatAction(layer, spot)
		if combat and (combat.kind ~= "action" or (ns.GroundMacro and ns.GroundMacro(combat))
			or (ns.AttackMacro and ns.AttackMacro(combat))) then
			return true
		end
	end
	return false
end
ns.SpotChanged = function(spot) return Changed(ns.Binds(), spot) end
-- A spot's secure button while it is bound (nil when the spot is the game's).
function ns.SpotButton(spot)
	return bound[spot] and buttons[spot] or nil
end

-- The pad's LT and RT, as the game numbers the buttons in GetGamePadState.
local function TriggerIndex(key, fallback)
	local index = C_GamePad and C_GamePad.ButtonBindingToIndex and C_GamePad.ButtonBindingToIndex(key)
	return index and index + 1 or fallback
end

-- FamiliarPad used to make LT and RT the pad's Shift and Ctrl; that is put back as it was.
local function RestoreOldCVars()
	local before = ns.db.cvarsBefore
	if before then
		for name, value in pairs(before) do
			SetCVar(name, value)
		end
		ns.db.cvarsBefore = nil
		ns.Log("bind", "LT and RT given back to the game")
	end
end

-- The ring settings the press snippet reads, kept current when the Rings page changes them.
local function RingSettings()
	if ns.RingStick and not InCombatLockdown() then
		header:SetAttribute("stick", ns.RingStick())
		header:SetAttribute("stickmin", ns.db.rings.stickMin)
		header:SetAttribute("remember", ns.db.rings.remember)
		-- (Cast on Stick Release: each stick's four direction keys, by the stick's number in
		-- GetGamePadState, "stickkey<stick>-<direction>". Only the ring's aiming stick is bound.)
		local keys = ns.RingStickKeys and ns.RingStickKeys() or {}
		for _, wanted in ipairs({ "Right", "Left" }) do
			local which = ns.RingStick(wanted)
			local first = wanted == "Left" and 4 or 0
			for index = 1, 4 do
				header:SetAttribute("stickkey" .. which .. "-" .. index, keys[first + index])
			end
		end
	end
end

-- Which rings had a button when the binds were last applied. A ring made after that (at login
-- the binds are applied before the rings exist) has no ref on its button yet: seen in the author's
-- log of 9 Dec, where the ring's button did nothing until something else re-applied the binds.
local ringsApplied = ""
local function RingsNow()
	local ids = {}
	for id, ring in pairs(ns.rings or {}) do
		if ring.button then
			table.insert(ids, tostring(id))
		end
	end
	table.sort(ids)
	return table.concat(ids, "\n")
end
part.Listen("RINGS_CHANGED", function()
	RingSettings()
	if RingsNow() ~= ringsApplied and ns.ApplyBinds then
		ns.ApplyBinds("rings made")
	end
end)

-- A layer's ring for the press snippet. (A SecureActionButtonTemplate button has no SetFrameRef
-- method, and the game's SecureHandlerSetFrameRef refuses nil, so a cleared ref is a cleared
-- attribute: the snippet's GetFrameRef reads "frameref-<label>".)
local function RingRef(button, prefix, ring)
	if ring and ring.button then
		SetRef(button, prefix .. "ring", ring.button)
	else
		Set(button, "frameref-" .. prefix .. "ring", nil)
	end
end

-- The override bars covering a layer, for the press snippet: a ref to each one's button for
-- this spot, and that button's click under "<prefix>ov<n>-".
local OVERRIDE_MAX = 6
local function OverrideRefs(button, prefix, layer, spot)
	local count = 0
	if layer then
		for _, bar in ipairs(ns.OverrideBars()) do
			local game = ns.OverrideLayer(bar) == layer and ns.OverrideButton(bar, spot, true)
			if game and count < OVERRIDE_MAX then
				count = count + 1
				SetRef(button, prefix .. "ov" .. count, game)
				SetMode(button, prefix .. "ov" .. count .. "-", { kind = "game", button = game })
				-- (A targeting bar whose button FamiliarPad has its own action for: the press is
				-- that shoulder layer's.)
				local shoulder = ns.ShoulderLayer(bar)
				Set(button, prefix .. "ov" .. count .. "-own",
					shoulder and ns.ShoulderOwn(shoulder, spot) and PREFIX[shoulder] or nil)
			end
		end
	end
	for index = count + 1, OVERRIDE_MAX do
		if Read(button, "frameref-" .. prefix .. "ov" .. index) then
			Set(button, "frameref-" .. prefix .. "ov" .. index, nil)
			SetMode(button, prefix .. "ov" .. index .. "-", nil)
			Set(button, prefix .. "ov" .. index .. "-own", nil)
		end
	end
	Set(button, prefix .. "ovcount", count)
end

-- A shoulder layer's press, once it has acted, clicks the game's marker button of that bar on
-- the release: an up click, which only tells the game the shoulder was used (see the top).
-- (Not for a click of a game button, which has its own release.)
local function Consume(button, mode, marker)
	local name = marker and marker.GetName and marker:GetName()
	if name and Read(button, mode .. "type") and not Read(button, mode .. "typerelease") then
		Set(button, mode .. "typerelease", "macro")
		Set(button, mode .. "upmacro", "/click " .. name .. " LeftButton 0")
		Set(button, mode .. "pressAndHoldAction", true)
	end
end

-- Several binds changed as one (a move or a swap in Quick Bind is up to six): the buttons are
-- made again once, when the last is written, not after each. (the author, 9 Dec: lag between picking
-- a spell up and putting it down, worse on a swap.)
local together, waiting = 0, nil
function ns.BindsTogether(fn, ...)
	together = together + 1
	local ok, err = pcall(fn, ...)
	together = together - 1
	if together == 0 and waiting then
		local why = waiting
		waiting = nil
		ns.ApplyBinds(why)
	end
	if not ok then
		error(err, 0)
	end
end

-- {menu} Goes Back First (Core/MainMenu.lua). Start's key: FamiliarPad's button, or out of a fight,
-- while the game has something open, the game's Game Menu key. Only a change rebinds it.
local startKey -- "wheel" or "escape": what Start is bound to now
ns.startWhy = nil
function ns.ApplyStartKey(fight)
	local button = buttons.menu
	if InCombatLockdown() or not (bound.menu and button and part.on and ns.MainMenu and ns.MainMenu.BackFirst()) then
		return
	end
	local why = not fight and ns.MainMenu.SomethingOpen() or nil
	local want = why and "escape" or "wheel"
	ns.startWhy = why
	if want == startKey then
		return
	end
	startKey = want
	if want == "escape" then
		ns.KeyOwner.Command("start", "feature", header, "PADFORWARD", "TOGGLEGAMEMENU")
	else
		ns.KeyOwner.Click("start", "feature", header, "PADFORWARD", button:GetName())
	end
	ns.Log("bind", "Start: %s", why and ("the game's Escape (" .. why .. " open)") or "FamiliarPad's button (the game's Back with a target, else the Main Menu)")
end
function ns.StartKey()
	return startKey
end
local function BackFirst(on)
	local button = buttons.menu
	local active = on and bound.menu and button and ns.MainMenu and ns.MainMenu.BackFirst()
	local down, up
	if active then
		down, up = BackClicks()
	end
	if button then
		Set(button, "n-backfirst", down)
		Set(button, "n-backup", up)
	end
	startKey = active and "wheel" or nil
	if active then
		ns.ApplyStartKey()
	end
end


-- Makes the buttons again from the binds in use. Out of a fight only; in one, it waits.
-- A button of FamiliarPad's whose key it doesn't take now: nothing left on it.
local function Unused(button, spot)
	for _, layer in ipairs(ns.BIND_LAYERS) do
		for _, mode in ipairs({ "combat-", "idle-", "hold-" }) do
			SetMode(button, PREFIX[layer] .. mode, nil)
		end
		RingRef(button, PREFIX[layer], nil)
		OverrideRefs(button, PREFIX[layer], nil, spot)
		Set(button, PREFIX[layer] .. "own", nil)
	end
end
-- The keys bound straight to a game command now (ns.StraightKey), by spot.
local straightKeys = {}
-- How Ping on each shoulder's set works now, for the recorder and /fpad check (ns.PingWays).
local pingWays = {}
function ns.PingWays()
	return pingWays
end
function ns.StraightBound(spot)
	return straightKeys[spot]
end

local stackWaiting
local ApplyBindsNow
local calls = 0 -- (ns.ApplyBinds inside ns.ApplyBinds: only the outermost call tidies up)
function ns.ApplyBinds(why)
	calls = calls + 1
	local results = { pcall(ns.Timed, function() return "re-bind (" .. tostring(why or "change") .. ")" end,
		ApplyBindsNow, why) }
	calls = calls - 1
	-- (A re-bind that stopped on an error writes nothing it noted: what was kept is still what the buttons hold,
	-- and the modes' sets are made again from it.)
	if calls == 0 and noted then
		noted, forgetting, depth = nil, nil, 0
		ns.PressWriter.Relive()
	end
	if not results[1] then
		error(results[2], 0)
	end
	return results[2]
end
function ApplyBindsNow(why)
	-- (Debug on: the re-bind's two halves for the speed line below. The author's 4:32 PM file, 13 Dec: re-binds
	-- 9 ms early and up to 20 ms later, and the memory pair couldn't say where; docs/facts/recorder.md.)
	local timing = ns.Logging("speed") and debugprofilestop
	local started = timing and debugprofilestop()
	if together > 0 then
		waiting = waiting or why or "change"
		return false
	end
	if InCombatLockdown() then
		local after = "after the fight: " .. (why or "change")
		ns.WhenSafe("re-bind", function() ns.ApplyBinds(after) end)
		ns.Log("bind", "rebuild queued until the fight ends (%s)", why or "change")
		return false
	end
	-- (One gate for every re-bind (the author, 12 Dec 12:20 AM: a bind made from the spellbook took the
	-- keys while the spellbook still had the pad; the D-pad and RT cast spells until it closed): while
	-- a game window's set is up on the game's controls stack, FamiliarPad takes no key. It waits, and
	-- the stack's watcher applies it the frame after that set goes (StackLetGo). Letting keys go
	-- (Gamepad mode off, the game's own Bind open) never waits.)
	local taking = part.on and not (ns.GameBindOpen and ns.GameBindOpen())
	if taking and not ns.forceBinds and ns.GameStackBusy() then
		stackWaiting = why or "change"
		ns.Log("bind", "rebuild waits for the game's window to let go of the pad (%s)", stackWaiting)
		ns.WatchStuckSet()
		-- (Only the keys wait: the bar, its marks and the window draw the change now. The author, 12 Dec
		-- 12:56 AM: a spell moved from the spellbook showed on both buttons until it closed.)
		ns.Send("BINDS_DRAWN")
		return false
	end
	stackWaiting = nil
	Begin() -- (the press buttons' attributes: noted from here, written at Commit below)
	RestoreOldCVars()
	-- (ClearBindings and SetBindingClick are only methods of a frame handle inside a snippet;
	-- out here they are the game's global functions.)
	ns.KeyOwner.Clear("press", header)
	header:SetAttribute("lt", TriggerIndex("PADLTRIGGER", 7))
	header:SetAttribute("rt", TriggerIndex("PADRTRIGGER", 8))
	header:SetAttribute("lb", TriggerIndex("PADLSHOULDER", 5))
	header:SetAttribute("rb", TriggerIndex("PADRSHOULDER", 6))
	local targeting = ns.OwnTargeting and ns.OwnTargeting() or false
	header:SetAttribute("owntargeting", targeting or nil)
	header:SetAttribute("shoulderused", nil)
	local aiming = targeting and ns.AimTargeting and ns.AimTargeting()
	header:SetAttribute("aimstick", aiming and ns.RingStick("Right") or nil)
	header:SetAttribute("aimpush", ns.AIM_PUSH)
	RingSettings()
	ringsApplied = RingsNow()
	local binds = ns.Binds()
	wipe(bound)
	wipe(straightKeys)
	local holds = 0
	-- (With the game's Gamepad mode off FamiliarPad takes no button: every key is the game's. The
	-- same while the game's own Bind or Edit Action Bar is open, ns.GameBindOpen: its frame takes
	-- the presses itself and lets them on to the bindings, so a FamiliarPad button would cast too.
	-- The author's 4:32 PM log, 11 Dec.)
	local on = part.on and not (ns.GameBindOpen and ns.GameBindOpen())
	local healing = ns.HealerTakes and ns.HealerTakes() or false
	local walking = ns.GroupWalkTakes and ns.GroupWalkTakes() or false
	for _, entry in ipairs(ns.SPOTS) do
		local spot = entry.spot
		local button = buttons[spot]
		local straight = on and ns.StraightKey(spot, binds)
		if straight then
			-- (The key itself to the game's command, press and release: Auto Run, the ping wheel.)
			ns.KeyOwner.Command("press", "row", header, entry.key, straight)
			bound[spot] = true
			straightKeys[spot] = straight
			if button then
				Unused(button, spot)
			end
		elseif on and Changed(binds, spot) then
			button = Button(spot)
			bound[spot] = true
			button:SetAttribute("padline-pending", nil)
			button:SetAttribute("padline-tap", nil)
			Set(button, "padline-shoulder", targeting and (spot == "lb" or spot == "rb") and spot or nil)
			-- (Only a shoulder that picks by direction, its tap a targeting action, reads the stick
			-- on its release: Core/Aim.lua. Any other shoulder's tap is its tap, the camera turned or not.)
			Set(button, "padline-aimstick", aiming and (spot == "lb" or spot == "rb") and ns.AimPicks
				and ns.AimPicks(spot) and ns.RingStick("Right") or nil)
			Set(button, "padline-heal", healing and ns.DPAD_DIRS[spot] or nil)
			Set(button, "padline-walk", walking and ns.DPAD_DIRS[spot] or nil)
			local anyHold = false
			for _, layer in ipairs(ns.BIND_LAYERS) do
				local prefix = PREFIX[layer]
				-- (A Double Tap set whose switch is Off: nothing on the button for it, Core/DoubleTap.lua.)
				if not ns.LayerLive(layer) then
					for _, mode in ipairs({ "combat-", "idle-", "hold-" }) do
						SetMode(button, prefix .. mode, nil)
					end
					RingRef(button, prefix, nil)
					Set(button, prefix .. "ovcount", nil)
				else
					local bind = binds[layer][spot]
					local combat = ns.CombatAction(layer, spot)
					local shoulderBar = ns.ShoulderBar(layer)
					if InteractHere(layer, spot) then
						combat = { kind = "interact" }
					elseif not combat then
						-- (Nothing of FamiliarPad's In Combat: what the game has there.)
						local game
						if ns.SHOULDER_SPOT[layer] then
							-- (FamiliarPad's own targeting: nothing of the game's on a shoulder layer.)
							game = not targeting and shoulderBar and ns.OverrideButton(shoulderBar, spot, true)
						elseif not (layer == "" and ns.GameFaceOff(spot)) then
							game = ns.GameButton(layer, spot)
						end
						combat = game and { kind = "game", button = game } or nil
						-- (The game's own L3 / R3 on a button FamiliarPad takes for another set: the
						-- same thing as FamiliarPad's, Ping as one press, Auto Run saying why it can't.)
						local face = not combat and layer == "" and not ns.GameFaceOff(spot) and ns.GAME_FACE[spot]
						if face and face.as then
							combat = face.as
						end
					end
					-- (A flyout in the crossbar slot: the game's own button opens it. From any other
					-- button the game's pop-up stops with an error, SpellFlyout.lua:389 calling
					-- the button's TogglePopup: the author, 9 Dec.)
					-- (Flyouts Open as Rings, Keybindings › Config, On at first; the author, 12 Dec: a flyout the
					-- game put there opens as FamiliarPad's ring of its spells, Core/RingSources.lua.)
					local flyoutRing = combat and combat.flyout and ns.FlyoutRingOf and ns.FlyoutRingOf(combat.flyoutID)
					if flyoutRing then
						combat = { kind = "ring", name = flyoutRing }
					elseif combat and combat.flyout then
						local game = ns.GameButton(layer, spot)
						combat = game and { kind = "game", button = game } or combat
					end
					local ring = combat and combat.kind == "ring" and ns.RingButtonName and ns.rings[combat.name]
					SetMode(button, prefix .. "combat-", not ring and combat or nil)
					if bind and bind.rules and not ring then
						Rules(button, prefix .. "combat-", combat, bind.rules)
					end
					-- (Out of Combat Buttons off, Keybindings › Config: every button does its In Combat action.)
					local idle = ns.db.idleButtons and bind and bind.idle
					SetMode(button, prefix .. "idle-", idle and idle.kind ~= "ring" and idle or nil)
					local hold = ns.HoldAction(layer, spot)
					SetMode(button, prefix .. "hold-", hold)
					-- (Healer D-pad: each helpful spell's mark, Core/Healer.lua.)
					if healing then
						Set(button, prefix .. "combat-help", not ring and ns.HealMark(combat) or nil)
						Set(button, prefix .. "idle-help", idle and ns.HealMark(idle) or nil)
						Set(button, prefix .. "hold-help", hold and ns.HealMark(hold) or nil)
					end
					-- (Rez Prompt: the class's rez is marked, Core/Rez.lua.)
					if ns.RezMark then
						Set(button, prefix .. "combat-rez", not ring and ns.RezMark(combat) or nil)
						Set(button, prefix .. "idle-rez", idle and ns.RezMark(idle) or nil)
					end
					anyHold = anyHold or hold ~= nil
					if layer == "" and not ring and ns.PromptSpot and ns.PromptSpot() == spot then
						Prompt(button, prefix, spot)
					end
					RingRef(button, prefix, ring)
					OverrideRefs(button, prefix, layer, spot)
					if ns.SHOULDER_SPOT[layer] then
						Set(button, prefix .. "own", ns.ShoulderOwn(layer, spot, binds) or nil)
						-- (Both shoulders: no marker. Unseen in the game whether a tap follows there.)
						local marker = not targeting and layer ~= "LBRB" and shoulderBar and ns.OverrideButton(shoulderBar, "top")
						for _, mode in ipairs({ "combat-", "idle-" }) do
							Consume(button, prefix .. mode, marker)
						end
					end
				end
			end
			if anyHold then
				holds = holds + 1
				clock:SetFrameRef("h" .. holds, button)
			end
			ns.KeyOwner.Click("press", "row", header, entry.key, button:GetName())
		elseif button then
			Unused(button, spot)
		end
	end
	-- (Ping on a shoulder's set: the shoulder's press binds its key straight while held.)
	wipe(pingWays)
	for layer, spot in pairs({ LB = "lb", RB = "rb" }) do
		local key, at, why = nil, nil, nil
		if on then
			key, at, why = ns.ShoulderPing(layer, binds)
		end
		local button = buttons[spot]
		local mine = button and bound[spot] and not straightKeys[spot]
		if button then
			Set(button, "padline-pingkey", mine and key or nil)
			Set(button, "padline-pingother", spot == "lb" and "rb" or "lb")
		end
		if at then
			pingWays[layer] = mine and key and ("{" .. spot .. "} + {" .. at .. "}: the game's ping key while {" .. spot .. "} is held (its hold opens the ping wheel)")
				or ("{" .. spot .. "} + {" .. at .. "}: one press of /ping, no wheel (" .. (why or "the shoulder isn't FamiliarPad's") .. ")")
			ns.Log("bind", "ping: %s", pingWays[layer])
		end
	end
	-- ({menu} Goes Back First, Core/MainMenu.lua: Start's button does the game's Back with a target;
	-- out of a fight, while the game has something open, Start is its Game Menu key.)
	BackFirst(on)
	-- (Double Tap, Core/DoubleTap.lua: the triggers' own buttons, bound only while a switch is On;
	-- their tap is timed on the Hold's clock too.)
	if ns.DoubleTapApply then
		holds = ns.DoubleTapApply(holds, on)
	end
	-- (Healer D-pad, Core/Healer.lua: the header's switches, the friend watch.)
	if ns.HealerApply then
		ns.HealerApply(on)
	end
	-- (Walk Group Frames, Core/GroupWalk.lua: which button walks, and the steps.)
	if ns.GroupWalkApply then
		ns.GroupWalkApply(on)
	end
	Commit()
	local committed = timing and debugprofilestop()
	clock:SetAttribute("count", holds)
	ns.SyncHoldClock()
	ns.Log("bind", "%d buttons taken from the game (%s)", ns.BoundButtons(), why or "login")
	ns.Send("BINDS_APPLIED")
	if timing then
		local now = debugprofilestop()
		if now - started >= ns.SLOW_MS then
			ns.Log("speed", "re-bind parts (%s): buttons %.1f ms (to the writer's Commit), after %.1f ms (the listeners and the recorder's state)",
				why or "login", committed - started, now - committed)
		end
	end
	return true
end

function ns.BoundButtons()
	local count = 0
	for _ in pairs(bound) do
		count = count + 1
	end
	return count
end

-- At a fight's end, first of all (Core/Safe.lua: keys first, this file's place in the load order): the
-- hold clock synced (Hold Time or the hold timer changed in the fight), then a re-bind asked in it.
ns.SafeSlot("hold clock", { kind = "keys", every = function() ns.SyncHoldClock() end })
ns.SafeSlot("re-bind", { kind = "keys" })

-- The Hold action a layer really gets: none if the layer holds a ring.
function ns.HoldAction(layer, spot)
	local bind = ns.GetBind(layer, spot)
	local hold = bind and bind.hold
	if not hold or hold.kind == "ring" then
		return nil
	end
	local combat = ns.CombatAction(layer, spot)
	if combat and combat.flyout and ns.FlyoutRingOf and ns.FlyoutRingOf(combat.flyoutID) then
		return nil -- (a flyout opening as a ring: a ring has no Hold)
	end
	if (combat and combat.kind == "ring") or (bind.idle and bind.idle.kind == "ring") then
		return nil
	end
	if hold.kind == "command" and not ns.CanFireCommand(hold.name) then
		return nil
	end
	return hold
end

-- The game's own controls stack (GamepadSharedUtility.InputBindingManager, inputbindingmanager.lua
-- 6236301 at 1.60.1). A game window, Edit Mode, the map or a pop-up puts its own set of keys on
-- top (SetOverrideBindingClick on UIParent, priority); when it goes, RemoveSet binds the keys back
-- to the game's own core set, newest of all, so the newest wins over FamiliarPad's: from then on the
-- face buttons and the D-pad pressed the game's empty bar button ("CLICK :LeftButton" in the log)
-- until a reload (the author, 11 Dec 3:20 PM, after Edit Mode closed; the map at 3:08 the same).
-- Controller Forever's way (ControllerForever_Binds.lua: post-hooks on AddBindingSet / RemoveSet /
-- ClearBindings, its binds put back on top once the stack changed): once only the core set is up,
-- FamiliarPad's are set again, the frame after. A game set still up keeps its keys; in a fight it
-- waits for the fight's end (ApplyBinds queues it).
local stackQueued
local function GameStack()
	local manager = ns.Game.Stack()
	return manager and type(manager.RemoveSet) == "function" and manager or nil
end
-- A way out of the gate (the author, 12 Dec ~1:15 AM: in a party, Options on the game's party frames, then
-- Leave Party, and FamiliarPad's buttons never came back; the overseer's call): a set of the game's
-- left up with no window of the game's shown is stuck, not a window with the pad. The gate waits for
-- it STUCK_AFTER seconds at most, then FamiliarPad takes its keys back anyway and says which set.
-- A window shown (the one with the pad, any the game's controls manager counts as shown, a pop-up,
-- Edit Mode, the game's Bind, its HUD mode, its Start wheel) keeps the gate shut as before, however
-- long it stays.
local STUCK_AFTER = 2
-- (A set whose window was seen and has gone: taken back once it has been gone this long, so a
-- window giving way to the next one doesn't let FamiliarPad in between. The author, 12 Dec 8:45 AM: after
-- leaving a party by the drawer the buttons were gone "for a second": that was STUCK_AFTER.)
local GONE_AFTER, LOOK_EVERY = 0.2, 0.1
local busySince, stuckSaid, stuckTimer, windowSeen, goneSince
-- (Which of the game's windows has the pad: Game/Focus.lua.)
local GameWindowUp = ns.Game.WindowUp
ns.GameWindowUp = GameWindowUp

-- Whether a game window's set is up on the game's controls stack (more than its core set).
function ns.GameStackBusy()
	local manager = GameStack()
	if not (manager and manager.IsOnlyCoreBindingSetActive) then
		return false
	end
	local ok, only = pcall(manager.IsOnlyCoreBindingSetActive, manager)
	if not ok or only then
		busySince, stuckSaid, windowSeen, goneSince = nil, nil, nil, nil
		return false
	end
	local now = GetTime()
	busySince = busySince or now
	if GameWindowUp() then
		windowSeen, goneSince = true, nil
		return true
	end
	if windowSeen then
		-- (Its window was up and is gone, its set left behind: no need to wait out the grace.)
		goneSince = goneSince or now
		if now - goneSince < GONE_AFTER then
			return true
		end
	elseif now - busySince < STUCK_AFTER then
		return true
	end
	if not stuckSaid then
		stuckSaid = true
		local top = manager.PeekName and select(2, pcall(manager.PeekName, manager)) or nil
		if windowSeen then
			ns.Log("bind", "gate: the game's set %s is up, its window gone %.1f s: left behind, FamiliarPad takes its keys back",
				tostring(top or "?"), now - goneSince)
		else
			ns.Log("bind", "gate: the game's set %s is up with no window of the game's shown for %.1f s: stuck, FamiliarPad takes its keys back",
				tostring(top or "?"), now - busySince)
		end
	end
	return false
end
-- What only a full re-bind sets right after a game set lets go: a press kept for its Hold whose release
-- went to the window, and a rule's macro edited in the game's macro window meanwhile.
local function NeedsRebuild()
	for _, button in pairs(buttons) do
		if button:GetAttribute("padline-pending") then
			return true
		end
	end
	for name, body in pairs(ns.macroBodies) do
		local index = GetMacroIndexByName and GetMacroIndexByName(name)
		local now = index and index > 0 and select(3, GetMacroInfo(index)) or ""
		if now ~= body then
			return true
		end
	end
	return false
end
local function StackLetGo(how)
	stackQueued = nil
	local manager = GameStack()
	if not (manager and part.on) then
		return
	end
	if ns.GameStackBusy() then
		ns.WatchStuckSet()
		return -- (a game window still has the pad: its set goes later, and this runs then)
	end
	-- (Nothing waiting to change: only the keys the set took are FamiliarPad's again, each claim written
	-- once more, no rebuild. The author's /fpad perf, 18 Dec: each full re-bind here took 15 to 24 ms, more
	-- than a frame, every time chat or a game window closed.)
	if not stackWaiting and ns.KeyOwner.On() and not NeedsRebuild() then
		local timing = ns.Logging("speed") and debugprofilestop
		local started = timing and debugprofilestop()
		local count = ns.KeyOwner.PutBack()
		if count then
			ns.Log("bind", "keys put back, the game's own controls let go: %s (%d keys)", how, count)
			if timing then
				ns.Log("speed", "keys put back (%s) %.1f ms", how, debugprofilestop() - started)
			end
			return
		end
	end
	ns.ApplyBinds("the game's own controls let go: " .. how .. (stackWaiting and (" (and " .. stackWaiting .. ")") or ""))
end
-- While the gate waits, it looks again every LOOK_EVERY seconds: a set left up by a window that went
-- without a word to the stack (no RemoveSet follows) is caught the moment its window goes.
function ns.WatchStuckSet()
	if stuckTimer then
		return
	end
	stuckTimer = true
	part.After(LOOK_EVERY, function()
		stuckTimer = nil
		local manager = GameStack()
		local ok, only = pcall(manager and manager.IsOnlyCoreBindingSetActive or function() return true end, manager)
		if stackWaiting or (ok and not only) then
			StackLetGo("a set left up")
		end
	end)
end

-- /fpad fix: FamiliarPad's buttons back now, past the gate, out of a fight.
part.Command("fix", function()
	if InCombatLockdown() then
		ns.Print("In a fight: FamiliarPad takes its buttons back when it ends.")
		ns.ApplyBinds("/fpad fix")
		return
	end
	ns.forceBinds = true
	local ok = pcall(ns.ApplyBinds, "/fpad fix")
	ns.forceBinds = nil
	ns.Print(ok and "Buttons taken back." or "Couldn't take the buttons back: see /fpad debug.")
end, "takes FamiliarPad's buttons back now, out of a fight")

function ns.WatchGameStack()
	local manager = GameStack()
	if not manager or ns.watchingStack then
		return ns.watchingStack or false
	end
	local function Changed(how)
		return function()
			if not stackQueued then
				stackQueued = how
				part.After(0, function() StackLetGo(how) end)
			end
		end
	end
	part.Hook(manager, "RemoveSet", Changed("a set closed"))
	part.Hook(manager, "ClearBindings", Changed("every set cleared"))
	-- (A set put up starts the stuck clock again: a window just opened is never stuck.)
	if type(manager.AddBindingSet) == "function" then
		part.Hook(manager, "AddBindingSet", function() busySince, stuckSaid, goneSince = nil, nil, nil end)
	end
	-- (The game can also say its HUD is usable with a set still up, inputbindingmanager.lua
	-- fdid 6236301 AssumeCoreBindingsAreUsable: a re-bind waiting on the stack goes then too.)
	if type(manager.AssumeCoreBindingsAreUsable) == "function" then
		part.Hook(manager, "AssumeCoreBindingsAreUsable", Changed("the game's HUD usable"))
	end
	ns.watchingStack = true
	return true
end

-- (At login, and again when Gamepad mode comes on after a login with it off: the hold clock's driver and
-- the stack's watcher, before Enable's first re-bind.)
part.On("PLAYER_LOGIN", function()
	RegisterStateDriver(clock, "padlinehold", "idle")
	ns.Log("bind", "watching the game's own controls stack: %s", ns.WatchGameStack() and "yes" or "no (not there)")
end)
local enabled -- (the first Enable is the login's re-bind)
function part.Enable()
	-- (A look of the stack's that was waiting when Gamepad mode went off was dropped with it: its flags
	-- would keep the next one from ever being asked.)
	stackQueued, stuckTimer = nil, nil
	ns.ApplyBinds(enabled and "Gamepad mode on" or "login")
	enabled = true
end
function part.Disable()
	ns.ApplyBinds(enabled and "Gamepad mode off" or "login")
	enabled = true
end

-- The stance and vehicle bars move to another layer when their settings change.
part.On("CVAR_UPDATE", function(_, name)
	if name == "GamepadStanceBarOverride" or name == "GamepadPossessBarOverride" or name == "GamepadSwapTargetModifiers" then
		ns.ApplyBinds("game's bar setting " .. name)
	end
end)

part.On("ACTIVE_TALENT_GROUP_CHANGED", function()
	ns.ApplyBinds("talent group changed")
end)

-- With debug on: how long from the press to the game sending the cast. A long gap is the
-- game's spell queue or a busy frame, not FamiliarPad.
part.On("UNIT_SPELLCAST_SENT", function(_, unit, _, _, spellID)
	if unit == "player" and lastPress and ns.Logging("cast") then
		ns.Log("cast", "sent %s +%d ms after %s", tostring(spellID), debugprofilestop() - lastPress.at, lastPress.what)
		lastPress = nil
	end
end)
