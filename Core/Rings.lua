-- Rings: hold a button, point the stick, let go. The secure part is MiniPie's (the author's own
-- addon, Core/Secure.lua there), trimmed to the controller: each ring has a hidden secure
-- button; a pad button bound to a ring clicks it ("pad"); its wrapped snippet opens the ring
-- on the press and, on the release, reads the stick (GetGamePadState) and returns "sN" so the
-- game's secure button performs slice N's action. Letting go in the middle picks nothing.
--
-- A ring: { id, name, built = true for Padline's own, slices = { action, ... } } where each
-- action is a Padline action (spell, item, macro, pet). Padline's own rings are made from
-- what the character knows (UI/RingSources.lua) each time the spellbook or bags change, out
-- of a fight. A bind may be { kind = "ring", name = id }.
--
-- Slice math (the same in the snippet and in ns.SliceAt, so the highlight always matches the
-- pick): slice N sits at (N - 1) * 2pi / count clockwise from the top.

local _, ns = ...

-- remember: Remember Last Pick, letting go in the middle casts the slice picked last time. Off,
-- as Forever's own rings (their pick clears on hide) and ConsolePort's Sticky Selection.
ns.defaults.rings = { stickMin = 0.45, stick = "Right", remember = false }
ns.charDefaults.rings = {} -- the player's own rings, by id: { name, slices = { action } }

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
	local stick = state and state.sticks and state.sticks[control:GetAttribute("stick") or 2]
	if count > 0 and stick and (stick.len or 0) >= (control:GetAttribute("stickmin") or 0.45) then
		local angle = math.atan2(stick.x, stick.y)
		if angle < 0 then
			angle = angle + 2 * math.pi
		end
		slice = math.floor(angle * count / (2 * math.pi) + 0.5) % count + 1
	end
	if slice then
		ring:SetAttribute("lastpick", slice)
	elseif control:GetAttribute("remember") and (ring:GetAttribute("lastpick") or 0) <= count then
		slice = ring:GetAttribute("lastpick")
	end
	ring:SetAttribute("picked", slice)
	ring:Hide()
	if not slice then
		return false
	end
	return "s" .. slice
]]

local header = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
local made = 0
header:Execute("OPEN = newtable()")

function ns.SliceAt(dx, dy, count)
	local angle = math.atan2(dx, dy)
	if angle < 0 then
		angle = angle + 2 * math.pi
	end
	return math.floor(angle * count / (2 * math.pi) + 0.5) % count + 1
end

function ns.SliceAngle(index, count)
	return (index - 1) * 2 * math.pi / count
end

-- Which stick aims: the game's "Right" stick by its own mapping, else stick 2.
function ns.RingStick()
	local wanted = ns.db.rings.stick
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

-- A slice's attributes for the game's secure button: "type" becomes "typerelease", which
-- the game's press-and-hold path runs on the release whatever "cast on key down" says.
local function Attributes(action)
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
	end
end
ns.SliceAttributes = Attributes

local function MakeSecure(ring)
	made = made + 1
	local index = made
	ring.frame = CreateFrame("Frame", nil, UIParent, "SecureFrameTemplate")
	ring.frame:SetPoint("CENTER")
	if ns.PlaceRings then ns.PlaceRings() end -- where Edit Mode put rings (Core/Pieces.lua)
	ring.frame:SetSize(300, 300)
	ring.frame:SetFrameStrata("DIALOG")
	ring.frame:Hide()
	-- (Like the game's own binding buttons: no size or place, only key bindings click it.)
	ring.button = CreateFrame("Button", "PadlineRing" .. index, UIParent, "SecureActionButtonTemplate")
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
	local count = 0
	for _, action in ipairs(ring.slices) do
		local attributes = Attributes(action)
		if attributes then
			count = count + 1
			for key, value in pairs(attributes) do
				local name = "*" .. (key == "type" and "typerelease" or key) .. "-s" .. count
				button:SetAttribute(name, value)
				table.insert(ring.attributes, name)
			end
		end
	end
	button:SetAttribute("slices", count)
	if ns.UI.RingLayout then
		ns.UI.RingLayout(ring)
	end
end

-- A ring of Padline's own: name and a function giving its slices now.
function ns.AddRingSource(id, name, Make, about)
	sources[id] = { name = name, Make = Make, about = about }
	table.insert(ns.RING_ORDER, id)
end

local pending
-- Makes every ring's slices again (spellbook, bags, pet changed). Out of a fight only.
function ns.RebuildRings(why)
	if InCombatLockdown() then
		pending = why or "change"
		return false
	end
	header:SetAttribute("stick", ns.RingStick())
	header:SetAttribute("stickmin", ns.db.rings.stickMin)
	header:SetAttribute("remember", ns.db.rings.remember)
	for id, own in pairs(ns.char.rings) do
		if not sources[id] then
			ns.AddRingSource(id, own.name, function() return own.slices end)
			sources[id].own = true
		end
	end
	for _, id in ipairs(ns.RING_ORDER) do
		local source = sources[id]
		local ring = ns.rings[id]
		if not ring then
			ring = { id = id, name = source.name, about = source.about, own = source.own }
			ns.rings[id] = ring
			MakeSecure(ring)
		end
		ring.slices = source.Make() or {}
		Apply(ring)
	end
	ns.Log("ring", "rings made again (%s)", why or "login")
	ns.Send("RINGS_CHANGED")
	return true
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

ns.On("PLAYER_LOGIN", function() ns.RebuildRings("login") end)
ns.On("PLAYER_REGEN_ENABLED", function()
	if pending then
		local why = pending
		pending = nil
		ns.RebuildRings("after the fight: " .. why)
	end
end)
ns.On("PLAYER_ENTERING_WORLD", function() ns.CloseRings() end)
for _, event in ipairs({ "SPELLS_CHANGED", "BAG_UPDATE_DELAYED", "UNIT_PET", "PET_BAR_UPDATE", "LEARNED_SPELL_IN_TAB" }) do
	ns.On(event, function(_, unit)
		if event ~= "UNIT_PET" or unit == "player" then
			ns.RebuildRings(event)
		end
	end)
end
