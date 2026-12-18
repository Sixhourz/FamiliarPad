-- Rings: hold a button, point the stick, let go. The secure part is MiniPie's (the author's own
-- addon, Core/Secure.lua there), trimmed to the controller: each ring has a hidden secure
-- button; a pad button bound to a ring clicks it ("pad"); its wrapped snippet opens the ring
-- on the press and, on the release, reads the stick (GetGamePadState) and returns "sN" so the
-- game's secure button performs slice N's action. Letting go in the middle picks nothing.
--
-- A ring: { id, name, built = true for FamiliarPad's own, slices = { action, ... } } where each
-- action is a FamiliarPad action (spell, item, macro, pet). FamiliarPad's own rings are made from
-- what the character knows (UI/RingSources.lua) each time the spellbook or bags change, out
-- of a fight. A bind may be { kind = "ring", name = id }.
--
-- Slice math (the same in the snippet and in ns.SliceAt, so the highlight always matches the
-- pick): slice N sits at (N - 1) * 2pi / count clockwise from the top.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. Its secure frames stay on UIParent, as every secure frame.)
local part = ns.Part("Rings")

-- remember: Remember Last Pick, letting go in the middle casts the slice picked last time. Off,
-- as Forever's own rings (their pick clears on hide) and ConsolePort's Sticky Selection.
-- castOn: when a ring casts. "stick": when the stick comes back to the middle, as the game's own
-- rings do (the author, 8 Dec); "button": when the button that opened it is let go.
ns.defaults.rings = { stickMin = 0.45, stick = "Right", remember = false, castOn = "stick", walk = true }
ns.charDefaults.rings = {} -- the player's own rings, by id: { name, slices = { action } }
-- Each ring's own options (any ring, FamiliarPad's too), by id: { stick = "Right" | "Left",
-- remember = "on" | "off" }; a missing one follows Every Ring (ns.db.rings).
ns.charDefaults.ringOptions = {}
-- My Account rings (the author, 11 Dec 9:18 AM CT: rings every character shares), in FamiliarPadDB: the same
-- shape, ids "acct<n>" so no character's ring is ever overwritten. Their options travel with them;
-- binds stay each character's own.
ns.defaults.accountRings = {}
ns.defaults.accountRingOptions = {}
ns.RING_MAX = 12 -- slices in one ring, at most

-- Where a ring of the player's own is kept: this character's, or My Account's.
local function IsAccount(id)
	return type(id) == "string" and id:find("^acct%d+$") ~= nil
end
ns.IsAccountRing = IsAccount
local function Stores(id)
	if IsAccount(id) then
		return ns.db.accountRings, ns.db.accountRingOptions
	end
	return ns.char.rings, ns.char.ringOptions
end
-- The player's own ring by id ({ name, slices }), either place, or nil.
function ns.OwnRing(id)
	if id == nil or not ns.char then
		return nil
	end
	local rings = Stores(id)
	return rings and rings[id] or nil
end
-- A ring's own options ({ stick, remember }), or nil.
function ns.RingOwnOptions(id)
	if id == nil or not ns.char then
		return nil
	end
	local _, options = Stores(id)
	return options and options[id] or nil
end

ns.rings = {} -- every ring in use, by id
ns.RING_ORDER = {}
local sources = {} -- id -> { name, Make() returns the slices }

local CLICK = [[
	local ring = self:GetFrameRef("ring")
	if button == "cancel" then
		if down and OPEN[self] then
			OPEN[self] = nil
			ring:Hide()
		end
		return false
	end
	if down then
		for other in pairs(OPEN) do
			if other ~= self then
				OPEN[other] = nil
				other:GetFrameRef("ring"):Hide()
			end
		end
		ring:SetAttribute("picked", nil)
		ring:Show()
		OPEN[self] = true
		return false
	end
	if not OPEN[self] then
		return false
	end
	OPEN[self] = nil
	local count = self:GetAttribute("slices") or 0
	local slice
	local state = GetGamePadState()
	local stick = state and state.sticks and state.sticks[self:GetAttribute("padline-stick") or control:GetAttribute("stick") or 2]
	if count > 0 and stick and (stick.len or 0) >= (control:GetAttribute("stickmin") or 0.45) then
		local angle = math.atan2(stick.x, stick.y)
		if angle < 0 then
			angle = angle + 2 * math.pi
		end
		slice = math.floor(angle * count / (2 * math.pi) + 0.5) % count + 1
	end
	local remember = self:GetAttribute("padline-remember")
	if remember then
		remember = remember == "on"
	else
		remember = control:GetAttribute("remember")
	end
	if slice then
		ring:SetAttribute("lastpick", slice)
	elseif remember and (ring:GetAttribute("lastpick") or 0) <= count then
		slice = ring:GetAttribute("lastpick")
	end
	ring:SetAttribute("picked", slice)
	ring:Hide()
	if not slice then
		return false
	end
	return "s" .. (slice + (self:GetAttribute("padline-offset") or 0))
]]

local header = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
local made = 0
header:Execute("OPEN = newtable()")

-- The slice the stick points at. With current (the slice lit now), it stays until the stick is
-- ns.SLICE_HOLD degrees past its edge, so a stick resting on a border doesn't flicker between
-- two (the secure pick does the same: Core/Press.lua STICK).
ns.SLICE_HOLD = 5
function ns.SliceAt(dx, dy, count, current)
	local angle = math.atan2(dx, dy)
	if angle < 0 then
		angle = angle + 2 * math.pi
	end
	local at = angle * count / (2 * math.pi)
	if current and current >= 1 and current <= count then
		local off = (at - (current - 1)) % count
		if off > count / 2 then
			off = off - count
		end
		if math.abs(off) <= 0.5 + ns.SLICE_HOLD * count / 360 then
			return current
		end
	end
	return math.floor(at + 0.5) % count + 1
end

function ns.SliceAngle(index, count)
	return (index - 1) * 2 * math.pi / count
end

-- A ring's own option, or Every Ring's: "stick" ("Right" / "Left") or "remember" (true / false).
function ns.RingOption(id, key)
	local own = ns.RingOwnOptions(id)
	local value = own and own[key]
	if key == "remember" then
		if value == "on" or value == "off" then
			return value == "on"
		end
		return ns.db.rings.remember
	end
	return value or ns.db.rings[key]
end

-- Which stick aims: the game's "Right" stick by its own mapping, else stick 2. wanted: "Right"
-- or "Left", Every Ring's when left out.
function ns.RingStick(wanted)
	wanted = wanted or ns.db.rings.stick
	local index = wanted == "Left" and 1 or 2
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	if state and state.stickCount and C_GamePad.StickIndexToConfigName then
		for i = 1, state.stickCount do
			if C_GamePad.StickIndexToConfigName(i - 1) == wanted then
				index = i
				break
			end
		end
	end
	return index
end

-- Cast on Stick Release needs the sticks' directions as keys, which the game makes only with its
-- setting GamePadStickAxisButtons on (off by default). FamiliarPad turns it on while that choice is
-- in use, keeps what it was, and puts it back when the choice changes or FamiliarPad is off.
local STICK_KEYS = { "PADRSTICKUP", "PADRSTICKRIGHT", "PADRSTICKDOWN", "PADRSTICKLEFT",
	"PADLSTICKUP", "PADLSTICKRIGHT", "PADLSTICKDOWN", "PADLSTICKLEFT" }
function ns.RingStickKeys()
	if ns.db.rings.castOn ~= "stick" or not part.on then
		return {}
	end
	return STICK_KEYS
end
-- (Held through the ledger, Core/Ledger.lua: the game's value goes back when it is let go, and with
-- Gamepad mode off.)
local STICK_SETTING = "GamePadStickAxisButtons"
function ns.ApplyStickButtons(why)
	local wanted = ns.db.rings.castOn == "stick" and part.on
	local held = ns.Holds("ring sticks", STICK_SETTING)
	if wanted and (not held or GetCVar(STICK_SETTING) ~= "1" or not ns.stickButtonsSet) then
		-- (The game loads a kept "1" without acting on it: the stick's directions are no keys
		-- until the setting is set again. ConsolePort found the same, its issue 208. So once
		-- a session it is set off and on.)
		if not ns.stickButtonsSet then
			ns.Hold("ring sticks", STICK_SETTING, "0")
		end
		ns.stickButtonsSet = true
		ns.Hold("ring sticks", STICK_SETTING, "1")
		ns.Log("ring", "stick directions on as keys (%s)", why or "")
	elseif not wanted and held then
		ns.Release("ring sticks", STICK_SETTING)
		ns.Log("ring", "stick directions given back (%s)", why or "")
	end
end
part.On("PLAYER_LOGIN", function() ns.ApplyStickButtons("login") end)
-- (Gamepad mode on again: the stick's directions as keys again, if Cast on Stick Release is in use.
-- Off: given back, and a ring open then closed (its release goes to the game now, so its snippet never
-- closes it): the stick hold let go at once, the ring's secure frame out of a fight (in one, the keys are
-- still FamiliarPad's until its end, so the release closes it itself; after it, closed if still off).)
function part.Enable()
	ns.ApplyStickButtons("Gamepad mode")
end
function part.Disable()
	ns.ApplyStickButtons("Gamepad mode")
	if ns.RingCamera then
		ns.RingCamera(false)
	end
	if InCombatLockdown() then
		ns.WhenSafe("rings: closed at Gamepad mode off", function()
			if not part.on then
				ns.CloseRings()
			end
		end, { kind = "secure" })
	elseif ns.CloseRings then
		ns.CloseRings()
	end
end

-- A slice's attributes for the game's secure button: "type" becomes "typerelease", which
-- the game's press-and-hold path runs on the release whatever "cast on key down" says.
local function Attributes(action)
	-- (Ground Spells, Core/Ground.lua: a ground spell or thrown item in one press.)
	local ground = ns.GroundMacro and ns.GroundMacro(action)
	if ground then
		return { type = "macro", macrotext = ground }
	end
	local attack = ns.AttackMacro and ns.AttackMacro(action) -- (Start Attack, Core/StartAttack.lua)
	if attack then
		return { type = "macro", macrotext = attack }
	end
	if action.kind == "spell" then
		return { type = "spell", spell = action.name or action.id }
	elseif action.kind == "item" then
		return { type = "item", item = "item:" .. action.id }
	elseif action.kind == "macro" then
		return { type = "macro", macro = action.name }
	elseif action.kind == "pet" then
		return { type = "pet", action = action.id }
	elseif action.kind == "marker" then
		return { type = "raidtarget", action = "set", marker = action.id }
	elseif action.kind == "chat" then
		return { type = "macro", macrotext = action.text }
	elseif action.kind == "toy" then
		return { type = "toy", toy = action.id }
	elseif action.kind == "special" then
		local text = ns.SpecialMacro and ns.SpecialMacro(action.name)
		return text and { type = "macro", macrotext = text } or nil
	elseif action.kind == "menu" then
		-- (The Main Menu ring's places, Core/MainMenu.lua: the press made there.)
		return action.macro and { type = "macro", macrotext = action.macro } or nil
	end
end
ns.SliceAttributes = Attributes

-- A ring's frame takes no stick (out of a fight only: the frame is secure). A frame that takes
-- sticks takes both, so it stopped the walking (the author, 11 Dec: the log said "ring takes
-- sticks=true" with Cast On: Stick Release; a script for the sticks set after turning them off
-- seems to turn them on again). The picking is read from the pad (UI/Ring.lua), and what the
-- sticks do meanwhile is held by ns.StickHold (ns.RingCamera, below).
function ns.RingTakeStick(ring)
	local frame = ring.frame
	if not (frame and frame.EnableGamePadStick) or InCombatLockdown() then
		return
	end
	frame:SetScript("OnGamePadStick", nil)
	frame:EnableGamePadStick(false)
end

-- The camera held still: the game's two stick speeds (GamePadCameraYawSpeed,
-- GamePadCameraPitchSpeed) set to 0, and put back when nobody holds it any more. What they
-- were is kept by the ledger (Core/Ledger.lua), so a reload in the middle still puts them back (at login).
-- who: "ring" (a ring open with Cast On: Stick Release) or "aim" (targeting by direction,
-- Core/Aim.lua); the camera goes back when the last of them lets go.
local CAMERA = { "GamePadCameraYawSpeed", "GamePadCameraPitchSpeed" }
local holding = {}
function ns.CameraHold(who, on)
	holding[who] = on and true or nil
	if next(holding) then
		if ns.Holds("camera", CAMERA[1]) then
			return
		end
		for _, name in ipairs(CAMERA) do
			ns.Hold("camera", name, "0")
			-- (Controller Forever's notes say this game takes nothing under 0.1 for these two.
			-- Where a 0 isn't kept, the least it takes: the camera barely turns.)
			if tonumber(GetCVar(name) or "") ~= 0 then
				ns.Hold("camera", name, "0.1")
			end
		end
	else
		for _, name in ipairs(CAMERA) do
			ns.Release("camera", name)
		end
	end
end
-- While a ring is open (any ring, the Main Menu and Live Preview's too; either Cast On): the
-- aiming stick doesn't turn the camera or walk you (the author, 11 Dec: "it's fine if the wheel takes
-- my right stick"), and the other one walks, unless Rings look › Walk While a Ring Is Open is off
-- (ns.db.rings.walk), when you hold still. The stick's own events and direction keys still go on.
function ns.RingCamera(open, ring)
	if not open then
		ns.StickHold("ring", nil)
		return
	end
	local left = ring and ns.RingOption(ring.id, "stick") == "Left"
	local walk = ns.db.rings.walk ~= false
	ns.StickHold("ring", {
		Camera = not left or not walk or nil, -- (aiming with the left stick: the right one is the camera's)
		Movement = left or not walk or nil,
	})
end
-- (A camera speed set aside by an older build, while a ring was open: given back at login.)
part.On("PLAYER_LOGIN", function() ns.CameraHold("ring", false) end)

local function MakeSecure(ring)
	made = made + 1
	local index = made
	ring.frame = CreateFrame("Frame", nil, UIParent, "SecureFrameTemplate")
	ring.frame:SetPoint("CENTER")
	if ns.PlaceRings then ns.PlaceRings() end -- where Edit Mode put rings (Core/Pieces.lua)
	ring.frame:SetSize(300, 300)
	ring.frame:SetFrameStrata("DIALOG")
	-- While the ring shows, the stick that aims must not turn the camera (the author, 8 Dec). With
	-- Cast On: Button Release the ring's frame takes that stick, as the game's own ring does
	-- (its axis listener, blizzard_gamepadsharedutility inputaxisbinding.lua). With Cast On:
	-- Stick Release it must not: the stick's directions have to reach the game as keys, which
	-- is what casts (Core/Press.lua), and a frame that takes the stick keeps them (the ring
	-- stayed open on its slice, 8 Dec). There the camera is held still another way: its two
	-- stick speeds are 0 while a ring is open (ns.RingCamera, from UI/Ring.lua).
	ns.RingTakeStick(ring)
	ring.frame:Hide()
	-- (Like the game's own binding buttons: no size or place, only key bindings click it.)
	ring.button = CreateFrame("Button", "FamiliarPadRing" .. index, UIParent, "SecureActionButtonTemplate")
	ring.button:RegisterForClicks("AnyUp", "AnyDown")
	ring.button:SetAttribute("pressAndHoldAction", true)
	SecureHandlerSetFrameRef(ring.button, "ring", ring.frame)
	header:WrapScript(ring.button, "OnClick", CLICK)
	ring.attributes = {}
end

-- The ring's slices onto its secure button. Out of a fight only.
local function Apply(ring)
	local button = ring.button
	for _, name in ipairs(ring.attributes) do
		button:SetAttribute(name, nil)
	end
	wipe(ring.attributes)
	local function Put(at, action)
		local attributes = action and Attributes(action)
		for key, value in pairs(attributes or {}) do
			local name = "*" .. (key == "type" and "typerelease" or key) .. "-s" .. at
			button:SetAttribute(name, value)
			table.insert(ring.attributes, name)
		end
		return attributes
	end
	local count = 0
	if ring.pages then
		-- A ring with pages (the Main Menu ring, Core/MainMenu.lua): every page's spots one after
		-- another, each page its own size; page n's size and where its spots start are kept on
		-- the button (padline-count<n>, padline-offset<n>), and the page shown sets "slices" and
		-- "padline-offset", which the press snippet reads. Its last page is the extra one D-pad
		-- Up opens.
		local at = 0
		for page, slices in ipairs(ring.pages) do
			button:SetAttribute("padline-count" .. page, #slices)
			button:SetAttribute("padline-offset" .. page, at)
			table.insert(ring.attributes, "padline-count" .. page)
			table.insert(ring.attributes, "padline-offset" .. page)
			for place = 1, #slices do
				Put(at + place, slices[place])
			end
			at = at + #slices
		end
		local first = ns.MainMenu.FIRST
		count = #ring.pages[first]
		button:SetAttribute("padline-first", first)
		button:SetAttribute("padline-page", first)
		button:SetAttribute("padline-offset", button:GetAttribute("padline-offset" .. first))
		button:SetAttribute("padline-pages", #ring.pages - 1)
		button:SetAttribute("padline-extra", #ring.pages)
		-- (It stays open once let go only where the stick's coming back picks: Cast On: Stick
		-- Release, the game's own way. With Button Release it is held like any ring.)
		button:SetAttribute("padline-sticky", ns.db.rings.castOn == "stick" or nil)
		button:SetAttribute("padline-down", ns.CommandMacro("SITORSTAND"))
		if ring.frame then
			ring.frame:SetAttribute("page", first)
		end
	else
		for _, name in ipairs({ "padline-first", "padline-page", "padline-offset", "padline-pages", "padline-extra", "padline-sticky", "padline-down" }) do
			button:SetAttribute(name, nil)
		end
		for _, action in ipairs(ring.slices) do
			if Put(count + 1, action) then
				count = count + 1
			end
		end
	end
	button:SetAttribute("slices", count)
	-- This ring's own options (the snippets fall back to Every Ring's on the header).
	local options = ns.RingOwnOptions(ring.id) or {}
	button:SetAttribute("padline-stick", options.stick and ns.RingStick(options.stick) or nil)
	button:SetAttribute("padline-remember", options.remember)
	if ns.UI.RingLayout then
		ns.UI.RingLayout(ring)
	end
end

-- A ring of FamiliarPad's own: name and a function giving its slices now.
-- look (optional): { game = true } draws it as the Main Menu ring (UI/Ring.lua), atlas its
-- picture where a bind shows it.
function ns.AddRingSource(id, name, Make, about, look)
	sources[id] = { name = name, Make = Make, about = about, look = look }
	table.insert(ns.RING_ORDER, id)
end

-- Makes every ring's slices again (spellbook, bags, pet changed). Out of a fight only: in one, once
-- it ends (ns.WhenSafe, Core/Safe.lua), with the newest reason.
ns.SafeSlot("rings rebuild", { kind = "secure" })
function ns.RebuildRings(why)
	if InCombatLockdown() then
		local after = "after the fight: " .. (why or "change")
		ns.WhenSafe("rings rebuild", function() ns.RebuildRings(after) end, { kind = "secure" })
		return false
	end
	header:SetAttribute("stick", ns.RingStick())
	header:SetAttribute("stickmin", ns.db.rings.stickMin)
	header:SetAttribute("remember", ns.db.rings.remember)
	-- The player's own rings, read from the saved file each time (a profile can swap the table).
	local owned = {}
	for _, rings in ipairs({ ns.char.rings, ns.db.accountRings or {} }) do
		for id in pairs(rings) do
			table.insert(owned, id)
		end
	end
	table.sort(owned, function(a, b) return tostring(a) < tostring(b) end)
	for _, id in ipairs(owned) do
		if not sources[id] then
			ns.AddRingSource(id, ns.OwnRing(id).name, function()
				local own = ns.OwnRing(id)
				return own and own.slices or {}
			end)
			sources[id].own = true
		end
	end
	-- (The spellbook's flyouts, each a ring of its own: Core/RingSources.lua.)
	if ns.AddFlyoutSources then
		ns.AddFlyoutSources()
	end
	-- An own ring that's gone (deleted, or not in this profile) leaves the list; its secure
	-- button stays (the game can't remove one) but holds nothing.
	for index = #ns.RING_ORDER, 1, -1 do
		local id = ns.RING_ORDER[index]
		if sources[id].own and not ns.OwnRing(id) then
			table.remove(ns.RING_ORDER, index)
			sources[id] = nil
			local ring = ns.rings[id]
			if ring then
				ring.slices = {}
				Apply(ring)
				ring.frame:Hide()
				ns.rings[id] = nil
				ns.gone = ns.gone or {}
				ns.gone[id] = ring
			end
		end
	end
	for _, id in ipairs(ns.RING_ORDER) do
		local source = sources[id]
		local ring = ns.rings[id] or (ns.gone and ns.gone[id])
		if ns.gone then
			ns.gone[id] = nil
		end
		if not ring then
			ring = { id = id, about = source.about, own = source.own, look = source.look }
			MakeSecure(ring)
		end
		ns.rings[id] = ring
		ring.name = source.own and ns.OwnRing(id).name
			or (type(source.name) == "function" and source.name() or source.name)
		local slices, pages = source.Make()
		ring.slices, ring.pages = slices or {}, pages
		Apply(ring)
		ns.RingTakeStick(ring)
	end
	ns.Log("ring", "rings made again (%s)", why or "login")
	ns.Send("RINGS_CHANGED")
	return true
end

-- Editing the player's own rings (the Rings page). Each change is saved, then the rings are
-- made again (after the fight if one is on; the saved file changes at once).
-- Whether a ring is offered in the lists (the Rings page, Choose Action's Rings tab). The player's own
-- rings always are. One of FamiliarPad's is when it holds something, when it is meant to be bound before
-- it fills (look.always: Quest Items), when it is the character's class's (look.classes: a hunter's Pet
-- Actions with no pet out), or when it is on a button now (so it can be seen and changed). Not another
-- class's empty ring (the author, 14 Dec: a paladin saw Stance Bar, Demons, Pet Actions and
-- Healthstones, all empty, as noise). map: a ns.BoundMap() already asked for.
function ns.RingListed(id, map)
	local ring = ns.rings and ns.rings[id]
	if not ring or (ring.look and ring.look.hidden) then
		return false
	end
	if ns.IsOwnRing(id) or #ring.slices > 0 then
		return true
	end
	local look = ring.look or {}
	local _, class = UnitClass("player")
	if look.always or (look.classes and look.classes[class or ""]) then
		return true
	end
	return ns.Places ~= nil and ns.Places({ kind = "ring", name = id }, map) ~= nil
end

function ns.IsOwnRing(id)
	return ns.OwnRing(id) ~= nil
end

-- Two actions are the same thing: the same spell, item or toy by id, else by name.
local function SameAction(a, b)
	if not (a and b and a.kind == b.kind) then
		return false
	end
	if a.id ~= nil or b.id ~= nil then
		return a.id == b.id
	end
	return a.name == b.name
end
ns.SameAction = SameAction

local function Changed(why)
	ns.RebuildRings(why)
	return true
end

-- A free id in a place ("own<n>" this character's, "acct<n>" My Account's).
local function FreeId(account)
	local number, id = 1, nil
	repeat
		id = (account and "acct" or "own") .. number
		number = number + 1
	until not ns.char.rings[id] and not ns.db.accountRings[id] and not ns.rings[id]
	return id
end
-- A name no ring of that place has yet: the name itself, else "name 2", "name 3"...
local function FreeName(name, rings)
	local used = {}
	for _, own in pairs(rings) do
		used[own.name] = true
	end
	if not used[name] then
		return name
	end
	local n = 2
	while used[name .. " " .. n] do
		n = n + 1
	end
	return name .. " " .. n
end
local function Copy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, each in pairs(value) do
		copy[key] = Copy(each)
	end
	return copy
end

-- A new empty ring, "Ring 1", "Ring 2"..., this character's or (account) My Account's; returns its id.
function ns.NewRing(name, account)
	local id = FreeId(account)
	local rings = Stores(id)
	if not name then
		local used = {}
		for _, own in pairs(rings) do
			used[own.name] = true
		end
		local n = 1
		while used["Ring " .. n] do
			n = n + 1
		end
		name = "Ring " .. n
	end
	rings[id] = { name = name, slices = {} }
	Changed("new ring")
	return id
end

-- Every bind of this character (every spec) from one ring to another (nil: off).
local function Rebind(from, to)
	for group in pairs(ns.char.binds) do
		for _, layer in ipairs(ns.BIND_LAYERS) do
			for spot, bind in pairs(ns.Binds(group)[layer]) do
				for _, which in ipairs(ns.WHICH) do
					local action = bind[which]
					if action and action.kind == "ring" and action.name == from then
						ns.SetBind(layer, spot, which, to and { kind = "ring", name = to } or nil, group)
					end
				end
			end
		end
	end
	-- (Every character's shared binds of it too: Core/Shared.lua.)
	if ns.SharedRebindRing then
		ns.SharedRebindRing(from, to)
	end
end

-- A ring copied into the other place (or `account` when given): its name, slices and options.
-- Any ring may be copied, FamiliarPad's too (what it holds now). Returns the new id.
function ns.CopyRing(id, account)
	local from = ns.OwnRing(id) or ns.rings[id]
	if not from then
		return nil
	end
	if account == nil then
		account = not IsAccount(id)
	end
	local to = FreeId(account)
	local rings, options = Stores(to)
	rings[to] = { name = FreeName(from.name, rings), slices = Copy(from.slices or {}) }
	options[to] = Copy(ns.RingOwnOptions(id))
	Changed("ring copied")
	return to
end

-- A ring of your own moved to the other place: this character's binds go with it, every spec.
-- (Another character's bind to a My Account ring moved here no longer finds it.) Returns the new id.
function ns.MoveRing(id)
	if not ns.IsOwnRing(id) then
		return nil
	end
	local account = not IsAccount(id)
	local from = ns.OwnRing(id)
	local to = FreeId(account)
	local rings, options = Stores(to)
	rings[to] = { name = FreeName(from.name, rings), slices = Copy(from.slices) }
	options[to] = Copy(ns.RingOwnOptions(id))
	local oldRings, oldOptions = Stores(id)
	oldRings[id], oldOptions[id] = nil, nil
	Changed("ring moved")
	Rebind(id, to)
	return to
end

-- Takes a ring away, and off every button that opened it (every spec's binds).
function ns.DeleteRing(id)
	if not ns.IsOwnRing(id) then
		return false
	end
	local rings, options = Stores(id)
	rings[id], options[id] = nil, nil
	Rebind(id, nil)
	return Changed("ring deleted")
end

function ns.RenameRing(id, name)
	if not ns.IsOwnRing(id) or type(name) ~= "string" or not name:match("%S") then
		return false
	end
	ns.OwnRing(id).name = name:match("^%s*(.-)%s*$"):sub(1, 32)
	return Changed("ring renamed")
end

function ns.ClearRing(id)
	if not ns.IsOwnRing(id) then
		return false
	end
	wipe(ns.OwnRing(id).slices)
	return Changed("ring cleared")
end

-- Where an action is in a ring (its spot), or nil.
function ns.RingSpotOf(id, action)
	local ring = ns.OwnRing(id) or ns.rings[id]
	for index, slice in ipairs(ring and ring.slices or {}) do
		if SameAction(slice, action) then
			return index
		end
	end
end

-- Puts an action in spot n (n past the last spot adds it at the end). An action already in
-- the ring moves there. Returns the spot, or nil and why.
function ns.SetRingSlice(id, index, action)
	if not ns.IsOwnRing(id) then
		return nil, "not yours"
	end
	local slices = ns.OwnRing(id).slices
	local copy = { kind = action.kind, id = action.id, name = action.name, text = action.text }
	if copy.kind == "spell" and not copy.name and C_Spell then
		-- (A spell in a ring is cast by name, so its highest rank: the same as FamiliarPad's rings.)
		local info = C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(copy.id)
		copy.name = C_Spell.GetSpellName and C_Spell.GetSpellName(copy.id) or info and info.name
	end
	local already = ns.RingSpotOf(id, action)
	if already then
		table.remove(slices, already)
		if already < index then
			index = index - 1
		end
	elseif index > #slices and #slices >= ns.RING_MAX then
		return nil, "full"
	end
	if index > #slices then
		table.insert(slices, copy)
		index = #slices
	elseif already then
		table.insert(slices, index, copy)
	else
		slices[index] = copy
	end
	Changed("ring slice")
	return index
end

function ns.RemoveRingSlice(id, index)
	if not ns.IsOwnRing(id) or not ns.OwnRing(id).slices[index] then
		return false
	end
	table.remove(ns.OwnRing(id).slices, index)
	return Changed("ring slice removed")
end

-- Adds an action to the first free spot, or takes it out if it's there. Returns "added" or
-- "removed" and the spot, or nil and why.
function ns.ToggleRingAction(id, action)
	local at = ns.RingSpotOf(id, action)
	if at and ns.IsOwnRing(id) then
		ns.RemoveRingSlice(id, at)
		return "removed", at
	end
	local spot, why = ns.SetRingSlice(id, math.huge, action)
	if not spot then
		return nil, why
	end
	return "added", spot
end

-- One option of one ring: key "stick" ("Right" / "Left") or "remember" ("on" / "off"); nil
-- follows Every Ring.
function ns.SetRingOption(id, key, value)
	local _, store = Stores(id)
	local options = store[id] or {}
	options[key] = value
	store[id] = next(options) and options or nil
	return Changed("ring option " .. key)
end

-- Whether this character can use a slice: a spell it knows, an item it has, a toy it owns. A
-- My Account ring on a character that can't is greyed there with "Not known", never changed.
-- known: ns.KnownSpells(), when the caller has it already.
function ns.SliceKnown(action, known)
	if type(action) ~= "table" then
		return false
	end
	if action.kind == "spell" then
		known = known or ns.KnownSpells()
		if action.name and known[action.name] then
			return true
		end
		if action.id and C_SpellBook and C_SpellBook.IsSpellKnown then
			return C_SpellBook.IsSpellKnown(action.id) == true
		end
		return false
	elseif action.kind == "item" then
		return (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(action.id) or 0) > 0
	elseif action.kind == "toy" then
		return not PlayerHasToy or PlayerHasToy(action.id) == true
	end
	return true
end

-- What a ring of your own says on a slice this character can't use: "Not known" (a spell, a toy),
-- "None in your bags" (an item), or nil when it can. The ring itself and the ring editor both use it.
function ns.SliceMissing(action, known)
	if ns.SliceKnown(action, known) then
		return nil
	end
	return action.kind == "item" and "None in your bags" or "Not known"
end

-- The ring button a bind clicks, by ring id.
function ns.RingButtonName(id)
	local ring = ns.rings[id]
	return ring and ring.button:GetName()
end

-- Closes an open ring without acting (a loading screen can swallow the release).
function ns.CloseRings()
	if InCombatLockdown() then
		return
	end
	for _, ring in pairs(ns.rings) do
		ring.frame:Hide()
	end
	header:Execute("wipe(OPEN)")
end

part.On("PLAYER_LOGIN", function() ns.RebuildRings("login") end)
part.On("PLAYER_ENTERING_WORLD", function() ns.CloseRings() end)
for _, event in ipairs({ "SPELLS_CHANGED", "BAG_UPDATE_DELAYED", "UNIT_PET", "PET_BAR_UPDATE" }) do
	part.On(event, function(_, unit)
		if event ~= "UNIT_PET" or unit == "player" then
			ns.RebuildRings(event)
		end
	end)
end
