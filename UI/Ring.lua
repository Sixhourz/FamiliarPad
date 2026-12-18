-- What a ring looks like: a wheel like WoW Forever's own (UI/Wheel.lua: dark fill, bronze rim,
-- hub and dividers), its slices in the game's round crossbar slots, the one the stick points at
-- bigger and lit, and its name in the hub. A plain frame over the ring's secure frame (Core/Rings.lua): it shows and hides
-- with it and never touches anything protected. Its OnUpdate runs only while a ring is open.
-- Rings › Look sets how it looks (ns.db.ringLook): what the middle says, how dark the
-- background is, how the pick shows, a rumble on each new pick, a sound when a slice is cast,
-- and a fade in as it opens. Its size and where it opens are Edit Mode's (ns.db.layout).

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. Off, a rumble under way is stopped at once.)
local part = ns.Part("RingLook")
local UI = ns.UI

ns.defaults.ringLook = {
	centre = "both", -- "both" (the ring's name, then the pick's), "pick" (only the pick's), "none"
	back = 0.85, -- how dark the wheel's fill is (its alpha)
	highlight = "both", -- "both" (bigger and lit), "lit", "grow"
	rumble = "light", -- "off", "light", "strong": a short rumble on each new pick
	sound = false, -- a click when a slice is cast
	open = 0.1, -- the fade in, in seconds (0: none)
	tips = true, -- the lit slice's tooltip beside the wheel (UI/TargetTooltip.lua)
	tipDelay = 0.05, -- seconds before it shows (the author, 12 Dec: "a very small delay, smaller than now"; was 0.25)
}
local RUMBLE = { light = 0.25, strong = 0.6 }

-- A saved file from before the wheel (8 Dec): its Background was the old plain circle's 60%,
-- which leaves the wheel's fill too thin to stand off the world: it starts at the wheel's own.
-- The old Start menu restyle's switch goes with it.
ns.OnLoad = ns.OnLoad or {}
table.insert(ns.OnLoad, function()
	local look = ns.db.ringLook
	if not look.wheel then
		look.wheel = true
		if look.back == 0.6 then
			look.back = ns.defaults.ringLook.back
		end
		look.startLook = nil
	end
end)

local function Look(key)
	return ns.db and ns.db.ringLook and ns.db.ringLook[key]
end

-- A short rumble (C_GamePad.SetVibration, then StopVibration a moment later).
function UI.RingRumble()
	local strength = RUMBLE[Look("rumble")]
	if not strength or not (C_GamePad and C_GamePad.SetVibration) then
		return
	end
	pcall(C_GamePad.SetVibration, "Low", strength)
	part.After(0.08, function()
		if C_GamePad.StopVibration then pcall(C_GamePad.StopVibration) end
	end)
end

function part.Disable()
	if C_GamePad and C_GamePad.StopVibration then
		pcall(C_GamePad.StopVibration)
	end
end

local SLOT, GROW, GAP = 44, 1.2, 10

-- How far from the middle the slices sit: far enough that neighbours never touch, and that the
-- hub has room for a name.
function UI.RingRadius(count)
	return math.max(110, count * (SLOT * GROW + GAP) / (2 * math.pi))
end
-- The wheel's outer edge, for slices sitting that far out.
function UI.WheelRadius(count)
	return UI.RingRadius(count) / UI.WHEEL.icons
end

local function Aim(ring)
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local stick = state and state.sticks and state.sticks[ns.RingStick(ns.RingOption(ring.id, "stick"))]
	if stick and (stick.len or 0) >= ns.db.rings.stickMin then
		return stick.x, stick.y
	end
end

local function CentreText(display, action)
	local centre = Look("centre")
	if centre == "none" then
		return ""
	elseif action then
		-- (A My Account ring's slice this character can't use: greyed, and the middle says so.)
		local missing = display.unknown and display.unknown[action]
		return ns.ActionText(action) .. (missing and ("\n" .. missing) or "")
	elseif centre == "pick" then
		return ""
	end
	return display.ring.name
end

-- How many rings are open now (the Target Tooltip stays hidden meanwhile).
local open = 0
function ns.RingOpen()
	return open > 0
end

local function Point(display, elapsed)
	local ring = display.ring
	if display.fade then
		display.fade = display.fade + (elapsed or 0)
		local time = Look("open") or 0
		display:SetAlpha(time > 0 and math.min(1, display.fade / time) or 1)
		if display.fade >= time then
			display.fade = nil
		end
	end
	if display.walked then -- (Debug on: how far the walking stick was out, and how fast the character went)
		local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
		local walk = state and state.sticks and state.sticks[ns.RingStick(ns.RingOption(ring.id, "stick") == "Left" and "Right" or "Left")]
		-- (The speed can be a secret number, in a fight: the author's error of 11 Dec 8:37 AM, 417 times.
		-- Then it is left out.)
		local speed = GetUnitSpeed and GetUnitSpeed("player") or 0
		if ns.Secret(speed) then
			speed = nil
		end
		display.pushed = math.max(display.pushed, walk and walk.len or 0)
		display.walked = speed and math.max(display.walked, speed) or display.walked
		-- (The slowest while the walking stick was well out, and when: a stop shows here.)
		if speed and walk and (walk.len or 0) > 0.5 and (not display.slowest or speed < display.slowest) then
			display.slowest, display.slowestAt = speed, GetTime() - (display.openedAt or GetTime())
		end
	end
	local count = #display.used
	local dx, dy = Aim(ring)
	local at = dx and count > 0 and ns.SliceAt(dx, dy, count, display.at or nil) or nil
	-- (The live preview's ring: a slice stays picked while the stick is at rest.)
	if not at and display.demo and count > 0 then
		at = math.min(display.demo, count)
	end
	-- (Cast on Stick Release: let go of the stick, the spot pointed last stays lit until the cast.)
	if not at and display.at and ns.db.rings.castOn == "stick" then
		return
	end
	if at == display.at then
		return
	end
	if at and display.at ~= false then
		UI.RingRumble()
		if display.game then
			UI.Sound("radialPick")
		end
	end
	display.at = at
	if UI.TargetTooltip then
		local count = #display.used
		UI.TargetTooltip.Slice(display, at and display.used[at], at and math.sin(ns.SliceAngle(at, count)) >= 0)
	end
	-- (What is lit is what the release picks: out of a fight the secure pick reads this, so a
	-- stick moved inside one quarter, which sends no key, can't leave the pick on a neighbour.
	-- The author hit the wrong slice on the Main Menu, 11 Dec.)
	if ring.frame and not InCombatLockdown() then
		ring.frame:SetAttribute("padline-lit", at or nil)
	end
	if display.game then
		return UI.GameRingPick(display, at)
	end
	local highlight = Look("highlight")
	for index, slot in ipairs(display.slots) do
		local on = index == at
		local grow = on and highlight ~= "lit"
		local lit = on and highlight ~= "grow"
		if not (slot.words and slot.words:IsShown()) then -- (words keep their width: UI.SliceWords)
			slot:SetSize(grow and SLOT * GROW or SLOT, grow and SLOT * GROW or SLOT)
		end
		slot.border:SetAtlas(lit and "gamepad-actionbar-circleslot-border-selected" or "gamepad-actionbar-circleslot-border-normal")
		UI.SliceWordsLit(slot, on)
	end
	display.wheel:Light(at and highlight ~= "grow" and at or nil)
	display.name:SetText(CentreText(display, at and display.used[at]))
end

local function MakeSlot(display)
	local slot = CreateFrame("Frame", nil, display)
	UI.Name(slot, "ring.slot", "overlay")
	slot.icon = slot:CreateTexture(nil, "ARTWORK")
	slot.icon:SetPoint("TOPLEFT", 4, -4)
	slot.icon:SetPoint("BOTTOMRIGHT", -4, 4)
	slot.mask = UI.Round(slot, slot.icon)
	slot.border = slot:CreateTexture(nil, "OVERLAY")
	slot.border:SetAllPoints()
	slot.border:SetAtlas("gamepad-actionbar-circleslot-border-normal")
	slot.count = UI.Text(slot, "NumberFontNormalSmall")
	slot.count:SetPoint("BOTTOMRIGHT", -2, 2)
	return slot
end

-- A quick chat phrase shows its words in its slice, not a picture: the words are what it says
-- (a page of letter icons all looked alike). The words take the slot's place, no round border,
-- as wide as the gap between neighbours, two lines at most; lit, they turn gold. Any ring:
-- a chat slice in a ring of spells shows its words too. Returns true when words show.
local WORDS_WHITE, WORDS_GOLD = { 1, 1, 1 }, UI.COLOR.gold
function UI.SliceWords(slot, action, radius, count, font)
	local chat = action ~= nil and action.kind == "chat"
	if chat and not slot.words then
		slot.words = slot:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
		slot.words:SetPoint("CENTER")
		slot.words:SetWordWrap(true)
		slot.words:SetMaxLines(2)
		slot.words:SetJustifyH("CENTER")
	end
	if slot.words then
		slot.words:SetShown(chat)
	end
	slot.icon:SetShown(not chat)
	slot.border:SetShown(not chat)
	if chat then
		-- (The chord to a neighbour at the slices' radius, less a margin for the dividers.)
		local across = count > 1 and 2 * radius * math.sin(math.pi / count) or 2 * radius
		local wide = math.floor(math.min(across, 2 * radius) * 0.85)
		slot.words:SetWidth(wide)
		-- (The slot is as wide as its words, so they stay inside it; as tall as before.)
		slot:SetWidth(wide)
		slot.words:SetText(ns.ActionText(action) or "") -- (plain: a FontString's own SetText)
		UI.SliceWordsLit(slot, false)
	end
	return chat
end
function UI.SliceWordsLit(slot, lit)
	if slot.words and slot.words:IsShown() then
		local color = lit and WORDS_GOLD or WORDS_WHITE
		slot.words:SetTextColor(color[1], color[2], color[3], 1)
	end
end

-- The Main Menu ring's look (Core/MainMenu.lua; the author, 11 Dec 11:15 PM CT: "should look slightly
-- different to indicate significance"; 11:38 PM CT: "fine if it deviates from the original design
-- so it's obvious it's FamiliarPad's"). FamiliarPad's wheel, bigger than any other ring, each entry the
-- game's own radial icon drawn bare with its name under it, always shown (other rings show only
-- the picked one's name); the picked entry's name large in the hub; above the rim, in a band of
-- its own, the game's banner with the title, the page dots and L1 / R1; under the wheel the
-- game's D-pad strip. Names and icons are the display's own regions, so the layout check holds
-- every name against every other. The frame keeps one size for every page (it is the ring's
-- secure frame, sized out of a fight); a page change only redraws what is on it, and may come in
-- a fight.
UI.GAME_RING = {
	radius = 240, -- the wheel's outer edge (an ordinary ring of twelve is about 185)
	band = 74, -- above the rim: the banner; below it: the D-pad strip
	at = 0.72, -- where an entry (icon and name together) sits, as a part of the radius
	icon = 36,
	gap = 2, -- between an icon and its name
	lines = 2, -- a name wraps to two lines at most ("FamiliarPad Edit Mode", "Quest & Maps")
}
local G = UI.GAME_RING

-- The radial sounds (the game's wheel's own, soundkitconstants at 1.60.1), on FamiliarPad's motion
-- and sound setting like every other sound of FamiliarPad's.
UI.SOUNDS.radialOpen = { "UI_GAMEPAD_RADIAL_OPEN", 370991 }
UI.SOUNDS.radialClose = { "UI_GAMEPAD_RADIAL_CLOSE", 371001 }
UI.SOUNDS.radialPick = { "UI_GAMEPAD_RADIAL_HIGHLIGHT", 370996 }
UI.SOUNDS.radialPage = { "UI_GAMEPAD_RADIAL_TAB_OVER", 370999 }
UI.SOUNDS.radialEmotes = { "UI_GAMEPAD_RADIAL_EMOTES_OPEN", 371000 }

-- How wide a name may be: the space between two neighbours where the entries sit, less a gap.
local function NameWidth(count)
	local across = count > 1 and 2 * G.at * G.radius * math.sin(math.pi / count) or 2 * G.radius * G.at
	return math.floor(math.min(120, across - 4))
end

local function Entry(display)
	local entry = {}
	entry.icon = display:CreateTexture(nil, "ARTWORK")
	UI.Name(entry.icon, "ring.entry.icon")
	entry.icon:SetSize(G.icon, G.icon)
	entry.name = UI.Text(display, "GameFontHighlightSmall")
	UI.Name(entry.name, "ring.entry.name")
	entry.name:SetWordWrap(true)
	entry.name:SetMaxLines(G.lines)
	entry.name:SetJustifyH("CENTER")
	return entry
end

local function MakeGameParts(display)
	display.game = true
	display.entries = {}
	-- The banner: the game's own (gamepad-radial-menu-toptext), the title on it, the page dots under.
	display.banner = display:CreateTexture(nil, "BACKGROUND", nil, 1)
	UI.Name(display.banner, "ring.banner")
	display.banner:SetAtlas("gamepad-radial-menu-toptext")
	display.banner:SetSize(420, 64)
	display.banner:SetPoint("TOP", 0, -2)
	display.title = UI.Text(display, "GameFontNormalLarge", UI.COLOR.gold)
	UI.Name(display.title, "ring.title")
	display.title:SetPoint("TOP", display.banner, "TOP", 0, -8)
	display.dots = {}
	for dot = 1, 3 do
		local texture = display:CreateTexture(nil, "ARTWORK")
		UI.Name(texture, "ring.dot")
		texture:SetSize(15, 15)
		texture:SetPoint("TOP", display.banner, "TOP", (dot - 2) * 20, -40)
		display.dots[dot] = texture
	end
	display.prev = UI.Text(display, "GameFontHighlight")
	UI.Name(display.prev, "ring.prev")
	-- (L1 / R1 either side of the title, not of the dots: in the author's game, 11 Dec, the title stood
	-- taller and wider than the mock's and ran under them. Tied to its ends, they clear it at any size.)
	display.prev:SetPoint("RIGHT", display.title, "LEFT", -10, 0)
	display.prev:SetText("{lb}")
	display.next = UI.Text(display, "GameFontHighlight")
	UI.Name(display.next, "ring.next")
	display.next:SetPoint("LEFT", display.title, "RIGHT", 10, 0)
	display.next:SetText("{rb}")
	-- The D-pad strip: the game's own (gamepad-radial-menu-bottomtext), Up and Down on it.
	display.strip = display:CreateTexture(nil, "BACKGROUND", nil, 1)
	UI.Name(display.strip, "ring.strip")
	display.strip:SetAtlas("gamepad-radial-menu-bottomtext")
	display.strip:SetSize(342, 66)
	display.strip:SetPoint("BOTTOM", 0, 2)
	display.up = UI.Text(display, "GameFontHighlight")
	UI.Name(display.up, "ring.up")
	display.up:SetPoint("RIGHT", display.strip, "CENTER", -12, 0)
	display.down = UI.Text(display, "GameFontHighlight")
	UI.Name(display.down, "ring.down")
	display.down:SetPoint("LEFT", display.strip, "CENTER", 12, 0)
	-- The hub: the picked entry's name, large; with nothing picked, the stick that picks.
	display.name:SetFontObject("GameFontNormalLarge")
	display.note = UI.Text(display, "GameFontDisableSmall")
	UI.Name(display.note, "ring.note")
	display.note:SetPoint("TOP", display.name, "BOTTOM", 0, -4)
	display.note:SetWordWrap(true)
	display.note:SetMaxLines(2)
end

local function Stick(ring)
	return ns.RingOption(ring.id, "stick") == "Left" and "{lstick}" or "{rstick}"
end

-- Whether an entry can act now: it has a press, and nothing says no (View Buffs with no buff or
-- debuff to view, as the game's wheel greys it). Read each time the hub or a pick is drawn.
-- Why it can't be used now: a word, or a function that says it (View Objectives).
function UI.GameRingWhy(action)
	local why = action.unusable
	if type(why) == "function" then
		local ok, text = pcall(why)
		why = ok and text or nil
	end
	return why
end

function UI.GameRingUsable(action)
	if not action.macro then
		return false
	end
	if action.usable then
		local ok, yes = pcall(action.usable)
		return ok and yes and true or false
	end
	return true
end

-- The hub and the names for the entry picked (nil: none).
function UI.GameRingPick(display, at)
	local ring = display.ring
	for index, entry in ipairs(display.entries) do
		if index <= #display.used then
			local action = display.used[index]
			local ok = UI.GameRingUsable(action)
			local color = not ok and UI.COLOR.muted or index == at and UI.COLOR.gold or UI.COLOR.text
			entry.name:SetTextColor(color[1], color[2], color[3], 1)
			entry.icon:SetAlpha(index == at and 1 or ok and 0.85 or 0.5)
			entry.icon:SetDesaturated(not ok)
		end
	end
	display.wheel:Light(at)
	local action = at and display.used[at]
	if action then
		display.name:SetText(action.Text and action.Text() or action.text)
		display.note:SetText(not action.macro and (action.missing or "") or not UI.GameRingUsable(action) and (UI.GameRingWhy(action) or "") or "")
	else
		display.name:SetText(Stick(ring))
		display.note:SetText("")
	end
end

-- Draws one page: its entries round the wheel, the banner's title and dots, the strip's words.
local function ShowPage(display, page)
	local ring = display.ring
	local slices = ring.pages and ring.pages[page] or {}
	local count = #slices
	local extra = page == #(ring.pages or {})
	display.page = page
	display.used = slices
	-- (Its fill as every ring's, Background's darkness, a little of the world showing through as
	-- the game's own wheel: the author, 11 Dec 2:13 PM, "this goes for all rings". It was solid from his
	-- earlier screenshots of the bar and a nameplate showing through; the hub stays dark.)
	display.wheel:Set(G.radius, count, Look("back") or 0.85)
	local width = NameWidth(count)
	for index, action in ipairs(slices) do
		local entry = display.entries[index] or Entry(display)
		display.entries[index] = entry
		local angle = ns.SliceAngle(index, count)
		local x, y = G.at * G.radius * math.sin(angle), G.at * G.radius * math.cos(angle)
		entry.name:SetWidth(width)
		-- (A name that changes, Hide Chat / Show Chat, is read as the page draws: Core/MainMenu.lua.)
		entry.name:SetText(action.Text and action.Text() or action.text)
		entry.icon:ClearAllPoints()
		entry.name:ClearAllPoints()
		if action.words then
			-- (The Emotes page: names alone, as the game's.)
			entry.icon:Hide()
			entry.name:SetPoint("CENTER", display, "CENTER", x, y)
		else
			-- (Icon and name together, centred on their place: a name of one line or two. The icon
			-- keeps its own shape inside its square, as the game draws it: the author saw them squeezed,
			-- the Game Menu's "?" most, 11 Dec.)
			local tall = G.icon + G.gap + entry.name:GetStringHeight()
			local top = y + tall / 2
			entry.icon:SetAtlas(action.atlas)
			UI.FitAtlas(entry.icon, action.atlas, G.icon)
			entry.icon:SetPoint("CENTER", display, "CENTER", x, top - G.icon / 2)
			entry.icon:Show()
			entry.name:SetPoint("TOP", display, "CENTER", x, top - G.icon - G.gap)
		end
		entry.name:Show()
	end
	for index = count + 1, #display.entries do
		display.entries[index].icon:Hide()
		display.entries[index].name:Hide()
	end
	-- The banner: the ring's name, the Emotes page's own; three dots and L1 / R1 on the main pages.
	display.title:SetText(extra and (ring.pages[page].title or "") or ring.name)
	local pages = #ring.pages - 1
	for dot, texture in ipairs(display.dots) do
		texture:SetAtlas(dot == page and "gamepad-radialgamemenu-cursorbg-neutral" or "gamepad-radialgamemenu-cursorbg-inactive")
		texture:SetShown(not extra and dot <= pages)
	end
	display.prev:SetShown(not extra)
	display.next:SetShown(not extra)
	display.down:ClearAllPoints()
	if extra then
		display.up:SetText("")
		display.down:SetPoint("CENTER", display.strip, "CENTER", 0, 0)
		display.down:SetText("{right} " .. (ring.pages.back or ""))
	else
		display.down:SetPoint("LEFT", display.strip, "CENTER", 12, 0)
		display.up:SetText("{up} " .. (ring.pages[#ring.pages].title or ""))
		display.down:SetText("{down} " .. (ring.pages.down or ""))
	end
	display.name:SetWidth(math.floor(2 * G.radius * UI.WHEEL.hubIn * 0.9))
	display.note:SetWidth(math.floor(2 * G.radius * UI.WHEEL.hubIn * 0.9))
	display.at = false
	UI.GameRingPick(display, nil)
end

-- Lays the ring out (out of a fight): its frame's one size, and the page it opens on.
function UI.GameRingLayout(ring, display)
	if not display.game then
		MakeGameParts(display)
		ring.frame:HookScript("OnAttributeChanged", function(_, name, value)
			if name == "page" and value and display.game and value ~= display.page then
				local extra = value == #(ring.pages or {})
				UI.Sound(extra and "radialEmotes" or "radialPage")
				ShowPage(display, value)
				-- (The page fades in, out of a fight: UI.Lively.)
				UI.FadeIn(display, UI.MOTION.page)
			end
		end)
	end
	local outer = G.radius + 4
	ring.frame:SetSize(2 * outer, 2 * (outer + G.band))
	display.page = nil
	ShowPage(display, ring.frame:GetAttribute("page") or ring.pages.first or 1)
end

-- What a picked slice sends, for the log: its press's first line, and the game's button it clicks,
-- there or missing (the author's log of 11 Dec named only the choice).
function UI.SendsText(action)
	local first = action.macro and tostring(action.macro):match("^[^\n]*") or "nothing"
	local target = action.target
	return (" · sends %s%s"):format(first, target and (" · %s %s"):format(target, _G[target] and "there" or "missing") or "")
end

-- A word in the lower middle of the screen for a few seconds (Game Menu: "{bottom} Game Menu");
-- nil takes it away. Plain, no clicks.
local notice
function UI.Notice(text)
	if not notice then
		notice = CreateFrame("Frame", nil, ns.Layer)
		notice:SetFrameStrata("DIALOG")
		notice:SetSize(400, 40)
		notice:SetPoint("CENTER", UIParent, "CENTER", 0, -160)
		notice.back = notice:CreateTexture(nil, "BACKGROUND")
		notice.back:SetAllPoints()
		notice.back:SetColorTexture(0, 0, 0, 0.7)
		notice.text = UI.Text(notice, "GameFontNormalLarge", UI.COLOR.text)
		UI.Name(notice.text, "notice.text")
		notice.text:SetPoint("CENTER")
	end
	notice.text:SetText(text or "")
	notice:SetWidth(math.max(200, (notice.text:GetStringWidth() or 0) + 48))
	notice:SetShown(text ~= nil)
	return notice
end

-- Places the slices of a ring (called by Core/Rings.lua whenever they change, out of a fight).
function UI.RingLayout(ring)
	local display = ring.display
	if not display then
		display = CreateFrame("Frame", nil, ring.frame)
		UI.Sized(display) -- (the middle's name at the window's sizes; redesign group 4)
		UI.Name(display, "ring")
		display:SetAllPoints()
		display.ring = ring
		display.slots = {}
		display.wheel = UI.Wheel(display)
		display.name = UI.Text(display, "GameFontNormal", UI.COLOR.gold)
		display.name:SetPoint("CENTER")
		display.name:SetWordWrap(true)
		display.name:SetMaxLines(4)
		ring.display = display
		ring.frame:HookScript("OnShow", function()
			-- (Gamepad mode off closes every root of FamiliarPad's, this one too, UI/Shell.lua: it
			-- shows again with its ring. It was left hidden, so rings opened unseen after that.)
			display:Show()
			open = open + 1
			if UI.TargetTooltip then UI.TargetTooltip.Hide() end -- (never over a ring)
			if display.game then
				UI.Sound("radialOpen")
			end
			display.at = false
			if not InCombatLockdown() then
				ring.frame:SetAttribute("padline-lit", nil)
			end
			display.fade = (Look("open") or 0) > 0 and 0 or nil
			display:SetAlpha(display.fade and 0 or 1)
			display.wheel.fill:SetAlpha(Look("back") or 0.85)
			Point(display, 0)
			display:SetScript("OnUpdate", Point)
			if ns.RingCamera and ring.id then ns.RingCamera(true, ring) end
			ns.Log("ring", "open %s", ring.name)
			ns.Send("RING_OPENED", ring.id) -- (First Steps 5 watches for the Main Menu: Core/FirstSteps.lua)
			-- (the author, 9 Dec: the character stops while a ring is open. With Cast On: Stick
			-- Release nothing of FamiliarPad's takes the walking stick, so what the game has is
			-- written down: the next log shows what holds it.)
			if ns.Logging("ring") then
				local frame, keys = ring.frame, {}
				for _, key in ipairs({ "PADLSTICKUP", "PADLSTICKDOWN", "PADLSTICKLEFT", "PADLSTICKRIGHT", "PADRSTICKUP" }) do
					table.insert(keys, key .. "=" .. tostring(GetBindingAction and GetBindingAction(key, true) or "?"))
				end
				ns.Log("ring", "open: cast on %s · aim %s · ring takes sticks=%s · camera speeds %s / %s · moving %.1f · %s",
					tostring(ns.db.rings.castOn), tostring(ns.RingOption(ring.id, "stick")),
					tostring(frame.IsGamePadStickEnabled and frame:IsGamePadStickEnabled()),
					tostring(GetCVar("GamePadCameraYawSpeed")), tostring(GetCVar("GamePadCameraPitchSpeed")),
					(function()
						local speed = GetUnitSpeed and GetUnitSpeed("player") or -1
						return ns.Secret(speed) and -1 or speed
					end)(), table.concat(keys, " "))
				display.walked, display.pushed, display.openedAt = 0, 0, GetTime()
				-- (What the stick hold kept while open, and the direction keys that still came.)
				display.heldBefore = {}
				for name, count in pairs(ns.stickHeld or {}) do display.heldBefore[name] = count end
				display.keysBefore = ns.stickKeys or 0
			end
		end)
		ring.frame:HookScript("OnHide", function()
			display:SetScript("OnUpdate", nil)
			open = math.max(0, open - 1)
			if UI.TargetTooltip then UI.TargetTooltip.SliceHide() end
			if open == 0 and UI.TargetTooltip then UI.TargetTooltip.Refresh() end
			if display.game then
				UI.Sound("radialClose")
			end
			if ns.RingCamera then ns.RingCamera(false) end
			local picked = ring.frame:GetAttribute("picked")
			if picked and display.used[picked] and Look("sound") and PlaySound then
				PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856)
			end
			local action = picked and display.used[picked]
			if ring.frame:GetAttribute("cancelled") then
				-- (Circle closed it, nothing picked: the game's own close sound.)
				if not display.game then
					UI.Sound("radialClose")
				end
				ns.Log("ring", "close %s: cancelled (Circle)", ring.name)
			else
				ns.Log("ring", "close %s: %s%s", ring.name, action and ns.ActionText(action) or "nothing", action and UI.SendsText(action) or "")
			end
			if display.walked then
				local held, was = ns.stickHeld or {}, display.heldBefore or {}
				local function Kept(name) return (held[name] or 0) - (was[name] or 0) end
				ns.Log("ring", "while open: walking stick out up to %.2f, speed up to %.1f, slowest with it well out %s · kept: left %d, movement %d, right %d, camera %d · direction keys %d (a stick out with speed 0: the character was held)",
					display.pushed, display.walked,
					display.slowest and ("%.1f at %.1f s"):format(display.slowest, display.slowestAt or 0) or "never well out",
					Kept("Left"), Kept("Movement"), Kept("Right"), Kept("Camera"), (ns.stickKeys or 0) - (display.keysBefore or 0))
				display.walked, display.pushed, display.slowest, display.slowestAt = nil, nil, nil, nil
			end
		end)
		UI.AddRoot(display, true)
	end
	if ring.look and ring.look.game and ring.pages then
		return UI.GameRingLayout(ring, display)
	end
	-- Only slices the game can act on (the same ones Core/Rings.lua gave the button).
	display.used = {}
	for _, action in ipairs(ring.slices) do
		if ns.SliceAttributes(action) then
			table.insert(display.used, action)
		end
	end
	local count = #display.used
	local radius, outer = UI.RingRadius(count), UI.WheelRadius(count)
	ring.frame:SetSize(2 * outer + 8, 2 * outer + 8)
	display.wheel:Set(outer, count, Look("back"))
	-- (The name sits in the hub: as wide as fits across it.)
	-- (An empty ring has no slices round it: its name and Empty may use the wheel's width.
	-- The author saw "Healthstones and Soulstones: empty" cut in a hub-wide middle, 10 Dec.)
	display.name:SetWidth(math.floor(2 * outer * (count > 0 and UI.WHEEL.hubIn or UI.WHEEL.icons) * 0.9))
	-- (Your own rings: a slice this character can't use is greyed, never dropped.)
	local known = ring.own and ns.KnownSpells and ns.KnownSpells() or nil
	display.unknown = {}
	for index, action in ipairs(display.used) do
		local slot = display.slots[index] or MakeSlot(display)
		display.slots[index] = slot
		local angle = ns.SliceAngle(index, count)
		slot:ClearAllPoints()
		slot:SetPoint("CENTER", radius * math.sin(angle), radius * math.cos(angle))
		slot:SetSize(SLOT, SLOT)
		slot.icon:SetTexture(UI.ActionIcon(action))
		UI.SliceWords(slot, action, radius, count)
		local missing = known ~= nil and ns.SliceMissing(action, known) or nil
		display.unknown[action] = missing
		slot.icon:SetDesaturated(missing ~= nil)
		slot.icon:SetAlpha(missing and 0.5 or 1)
		local items = action.kind == "item" and C_Item.GetItemCount(action.id) or 0
		slot.count:SetText(items > 1 and items or "")
		-- (The form or stance you are in now: the game's round glow behind it, Core/RingSources.lua.)
		local current = action.form and GetShapeshiftForm and GetShapeshiftForm() == action.form
		if current and not slot.current then
			slot.current = slot:CreateTexture(nil, "BACKGROUND")
			slot.current:SetAtlas("gamepad-actionbar-fx-circglw")
			slot.current:SetPoint("CENTER")
		end
		if slot.current then
			slot.current:SetSize(SLOT * 1.5, SLOT * 1.5)
			slot.current:SetShown(current and true or false)
		end
		slot:Show()
	end
	for index = count + 1, #display.slots do
		display.slots[index]:Hide()
	end
	display.name:SetText(count > 0 and CentreText(display) or (ring.name .. "\nEmpty"))
end

-- Live preview (UI/Live.lua, Edit Mode): a ring held open where it opens, at its size, while
-- Rings › Look or Edit Mode shows. which: "ring" (the default), the first ring with
-- slices; "mainmenu", the Main Menu, which has its own place and size. Drawn by the same code on
-- a plain frame (a real ring opens only from its button, in secure code): the stick picks,
-- nothing is cast. One preview for each.
local demos = {}
local function Place(demo)
	local at, scale = ns.RingPlace(demo)
	demo.frame:SetScale(scale)
	demo.frame:ClearAllPoints()
	demo.frame:SetPoint("CENTER", UIParent, "CENTER", (at and at.x or 0) / scale, (at and at.y or 0) / scale)
end
-- The ring a preview shows: the Main Menu itself, or the ring with the most slices, the first by
-- name among equals (the same one each time; never the Main Menu: it has a look and a place of its own).
-- "spells" (the first launch's Rings page, UI/SetupPages.lua: "many spells on one button"): the ring of
-- spells with the most slices (a class's ready-made one: Blessings, Seals, Forms, Demons, a flyout's),
-- else one made here from the player's own known spells, for the picture only (never saved, no button),
-- else nil.
local SPELLS_MOST = 8
local function SpellRing()
	local from
	for _, ring in pairs(ns.rings or {}) do
		local count = ring.slices and #ring.slices or 0
		local spells = count >= 2 and not (ring.look and ring.look.game)
			and not (ns.MainMenu and ring.id == ns.MainMenu.ID)
		for _, slice in ipairs(spells and ring.slices or {}) do
			if slice.kind ~= "spell" then
				spells = false
			end
		end
		local most = from and #from.slices or 0
		if spells and (count > most or (count == most and tostring(ring.id) < tostring(from.id))) then
			from = ring
		end
	end
	if from then
		return from, "class"
	end
	local names = {}
	for name in pairs(ns.KnownSpells and ns.KnownSpells() or {}) do
		table.insert(names, name)
	end
	if #names < 2 then
		return nil
	end
	table.sort(names)
	local known, slices = ns.KnownSpells(), {}
	for index = 1, math.min(SPELLS_MOST, #names) do
		table.insert(slices, { kind = "spell", id = known[names[index]], name = names[index] })
	end
	return { id = "show.spells", name = "Your Spells", slices = slices }, "made"
end
function UI.RingDemoSource(which)
	if which == "mainmenu" then
		return ns.MainMenu and ns.rings and ns.rings[ns.MainMenu.ID]
	end
	if which == "spells" then
		return SpellRing()
	end
	local from
	for _, ring in pairs(ns.rings or {}) do
		local count = ring.slices and #ring.slices or 0
		local most = from and #from.slices or 0
		local own = not (ring.look and ring.look.game)
		if own and (count > most or (count > 0 and count == most and tostring(ring.id) < tostring(from.id))) then
			from = ring
		end
	end
	return from
end

function UI.RingDemo(on, replay, which)
	which = which or "ring"
	local demo = demos[which]
	if not on then
		if demo then
			demo.frame:Hide()
		end
		return nil
	end
	local from = UI.RingDemoSource(which)
	if not from then
		return nil
	end
	if not demo then
		demo = { frame = CreateFrame("Frame", nil, ns.Layer) }
		demo.frame:SetFrameStrata("MEDIUM")
		demo.frame:Hide()
		demos[which] = demo
	end
	demo.id, demo.name, demo.slices = from.id, from.name, from.slices
	demo.look, demo.pages = from.look, from.pages
	UI.RingLayout(demo)
	demo.display.demo = 2
	Place(demo)
	if replay or not demo.frame:IsShown() then
		demo.frame:Hide()
		demo.frame:Show()
	else
		demo.display.at = false -- (drawn afresh on the next frame)
	end
	return demo.frame
end
function UI.RingDemoFrame(which)
	local demo = demos[which or "ring"]
	return demo and demo.frame:IsShown() and demo.frame or nil
end
-- Edit Mode moved or sized it: the previews shown go where it opens now.
function UI.RingDemoPlace()
	for _, demo in pairs(demos) do
		if demo.frame:IsShown() then
			Place(demo)
		end
	end
end
