-- A small stand-in for the WoW Forever client, copied from Hitlist (the author's own addon) and grown for FamiliarPad.
-- Frames remember what they're told; the game state (bags, bank, instance, target, loot,
-- item cache) lives in MOCK and the tests change it, then fire events with MOCK.Fire.
-- It can't draw anything, so layout and looks still need checking in game.

MOCK = {
	now = 1000,
	printed = {},   -- chat lines
	sounds = {},    -- sound kit IDs played
	timers = {},    -- { at = time, fn = function }
	frames = {},    -- frames with registered events, in creation order
	bags = {},      -- item ID -> count in bags
	bank = {},      -- item ID -> count in the bank
	equipped = {},  -- item ID -> true
	cached = {},    -- item ID -> true once the client has the item's details
	requested = {}, -- item IDs asked for with RequestLoadItemDataByID
	instance = nil, -- { name, type, id } while in an instance
	units = {},     -- unit -> GUID
	level = 27,
	lootSlots = {}, -- slot -> item link
	rollLinks = {}, -- roll ID -> item link
	rollNames = {}, -- roll ID -> item name
	menu = nil,     -- the last context menu: { title, buttons = { { text, fn } } }
	shift = false,  -- modifier keys held down
	alt = false,
	ctrl = false,
	class = "HUNTER",
	itemTypes = {},   -- item ID -> { type, subtype, equip slot, class ID, subclass ID }
	npcDisplays = {}, -- NPC ID -> the display ID its model reports once loaded
	models = {},      -- models asked to load a creature, waiting for MOCK.LoadModels
	modelFor = {},    -- NPC ID -> the last model asked to load it
	skills = {},      -- profession skill line -> your skill in it, for professions you have
	race = 6,         -- your race ID: 6 is Tauren, 1 Human
	questsDone = {},  -- quest ID -> true once turned in
	questLog = {},    -- quest ID -> true (ready to hand in) or false, for quests in your log
	spells = {},      -- spell ID -> { name, icon }, for the spells the game knows
	known = {},       -- spell ID -> true for the spells you know
	noPins = {},      -- map ID -> true for maps that can't take a map pin
	waypoint = nil,   -- the map pin you set: { uiMapID, x, y }
	superTracked = false,
	-- FileDataIDs the client doesn't have: setting one as a texture fails, like a missing file.
	missingFiles = {},
	-- The atlases C_Texture.GetAtlasInfo knows: name -> its file and where it is on it.
	loadedAddOns = {},
	atlasInfo = {
		-- (Home's checks, UI/Pages/Home.lua: the game's tick and warning)
		["common-icon-checkmark"] = { file = 3487944, width = 25, height = 25, leftTexCoord = 0.000488281, rightTexCoord = 0.125488, topTexCoord = 0.504883, bottomTexCoord = 0.754883 },
		["services-icon-warning"] = { file = 1146909, width = 42, height = 37, leftTexCoord = 0.000976562, rightTexCoord = 0.0419922, topTexCoord = 0.961914, bottomTexCoord = 0.998047 },
		["ui-hud-unitframe-target-portraiton-boss-rare-silver-winged-c60"] = {
			file = 8244541, width = 110, height = 89,
			leftTexCoord = 0.44, rightTexCoord = 0.87, topTexCoord = 0.4, bottomTexCoord = 0.75,
		},
		-- The look pass's pictures (UI/Look.lua), from the game's atlas tables at 1.60.1.71309
		-- (UiTextureAtlasMember and UiTextureAtlas): a test that takes one away sees the plain look.
		["gamepad-uiframemetal-focus"] = { file = 6227333, width = 392, height = 265, leftTexCoord = 0.50293, rightTexCoord = 0.885742, topTexCoord = 0.288086, bottomTexCoord = 0.546875 },
		["options_innerframe"] = { file = 1318750, width = 886, height = 618, leftTexCoord = 0.000976562, rightTexCoord = 0.866211, topTexCoord = 0.146484, bottomTexCoord = 0.75 },
		["uiframe-activetab-left"] = { file = 4707839, width = 35, height = 42, leftTexCoord = 0.015625, rightTexCoord = 0.5625, topTexCoord = 0.496094, bottomTexCoord = 0.660156 },
		["_uiframe-activetab-center"] = { file = 4707839, width = 1, height = 42, leftTexCoord = 0, rightTexCoord = 0.015625, topTexCoord = 0.00390625, bottomTexCoord = 0.167969 },
		["gamepad-smartnavcursor-panel-tab1-selected-glow"] = { file = 6227333, width = 126, height = 57, leftTexCoord = 0.209961, rightTexCoord = 0.333008, topTexCoord = 0.916992, bottomTexCoord = 0.972656 },
		["uiframe-activetab-right"] = { file = 4707839, width = 37, height = 42, leftTexCoord = 0.015625, rightTexCoord = 0.59375, topTexCoord = 0.324219, bottomTexCoord = 0.488281 },
		["options_tab_left"] = { file = 1318750, width = 7, height = 23, leftTexCoord = 0.592773, rightTexCoord = 0.599609, topTexCoord = 0.0507812, bottomTexCoord = 0.0732422 },
		["options_tab_middle"] = { file = 1318750, width = 1, height = 23, leftTexCoord = 0.589844, rightTexCoord = 0.59082, topTexCoord = 0.0234375, bottomTexCoord = 0.0458984 },
		["options_tab_right"] = { file = 1318750, width = 7, height = 23, leftTexCoord = 0.592773, rightTexCoord = 0.599609, topTexCoord = 0.102539, bottomTexCoord = 0.125 },
		["options_tab_active_left"] = { file = 1318750, width = 7, height = 26, leftTexCoord = 0.592773, rightTexCoord = 0.599609, topTexCoord = 0.0234375, bottomTexCoord = 0.0488281 },
		["options_tab_active_middle"] = { file = 1318750, width = 1, height = 26, leftTexCoord = 0.589844, rightTexCoord = 0.59082, topTexCoord = 0.0478516, bottomTexCoord = 0.0732422 },
		["options_tab_active_right"] = { file = 1318750, width = 7, height = 26, leftTexCoord = 0.592773, rightTexCoord = 0.599609, topTexCoord = 0.0751953, bottomTexCoord = 0.100586 },
		["options_listexpand_left"] = { file = 4571485, width = 12, height = 26, leftTexCoord = 0.0078125, rightTexCoord = 0.101562, topTexCoord = 0.65625, bottomTexCoord = 0.859375 },
		["_options_listexpand_middle"] = { file = 4571485, width = 1, height = 26, leftTexCoord = 0, rightTexCoord = 0.0078125, topTexCoord = 0.21875, bottomTexCoord = 0.421875 },
		["options_listexpand_right"] = { file = 4571485, width = 28, height = 26, leftTexCoord = 0.0078125, rightTexCoord = 0.226562, topTexCoord = 0.4375, bottomTexCoord = 0.640625 },
		["options_listexpand_right_expanded"] = { file = 4571485, width = 28, height = 26, leftTexCoord = 0.242188, rightTexCoord = 0.460938, topTexCoord = 0.4375, bottomTexCoord = 0.640625 },
		["options_list_active"] = { file = 1318750, width = 187, height = 21, leftTexCoord = 0.589844, rightTexCoord = 0.772461, topTexCoord = 0.000976562, bottomTexCoord = 0.0214844 },
		["options_horizontaldivider"] = { file = 1318750, width = 630, height = 1, leftTexCoord = 0.000976562, rightTexCoord = 0.616211, topTexCoord = 0.143555, bottomTexCoord = 0.144531 },
		["spellbook-item-iconframe"] = { file = 5506565, width = 138, height = 131, leftTexCoord = 0.854492, rightTexCoord = 0.989258, topTexCoord = 0.136719, bottomTexCoord = 0.264648 },
		["spellbook-item-spellicon-mask"] = { file = 5899876, width = 64, height = 64, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 },
		-- The spellbook item's backplate and the Settings category list (1.60.1.71346, UiTextureAtlasMember).
		["spellbook-item-backplate"] = { file = 5506565, width = 256, height = 64, leftTexCoord = 0.311523, rightTexCoord = 0.561523, topTexCoord = 0.305664, bottomTexCoord = 0.368164 },
		["options_categoryheader_1"] = { file = 1318750, width = 199, height = 144, leftTexCoord = 0.000976562, rightTexCoord = 0.195312, topTexCoord = 0.000976562, bottomTexCoord = 0.141602 },
		["options_list_hover"] = { file = 1318750, width = 187, height = 21, leftTexCoord = 0.774414, rightTexCoord = 0.957031, topTexCoord = 0.000976562, bottomTexCoord = 0.0214844 },
		-- The choice list's look (UI/Rows.lua): the game's diamond frame glow and its dropdown mark, 1.60.1.71346.
		["gamepad-uiframediamondmetal-focus-small"] = { file = 6227333, width = 55, height = 55, leftTexCoord = 0.394531, rightTexCoord = 0.448242, topTexCoord = 0.586914, bottomTexCoord = 0.640625 },
		["common-dropdown-icon-radialtick-yellow"] = { file = 5390329, width = 18, height = 18, leftTexCoord = 0.138672, rightTexCoord = 0.173828, topTexCoord = 0.449219, bottomTexCoord = 0.519531 },
		-- Quick Bind's mark (UI/QuickMark.lua): the game's action bar art at 1.60.1.71309.
		["gamepad-actionbar-circleslot-border-selected"] = { file = 8261942, width = 80, height = 80, leftTexCoord = 0.44873, rightTexCoord = 0.487793, topTexCoord = 0.375977, bottomTexCoord = 0.454102 },
		["gamepad-actionbar-squareslot-border-selected"] = { file = 8261942, width = 80, height = 80, leftTexCoord = 0.44873, rightTexCoord = 0.487793, topTexCoord = 0.456055, bottomTexCoord = 0.53418 },
		["gamepad-actionbar-circleslot-blank-normal"] = { file = 8261942, width = 64, height = 64, leftTexCoord = 0.44873, rightTexCoord = 0.47998, topTexCoord = 0.665039, bottomTexCoord = 0.727539 },
		["gamepad-actionbar-circleslot-border-normal"] = { file = 8261942, width = 64, height = 64, leftTexCoord = 0.498535, rightTexCoord = 0.529785, topTexCoord = 0.000977, bottomTexCoord = 0.063477 },
		["gamepad-actionbar-squareslot-border-normal"] = { file = 8261942, width = 64, height = 64, leftTexCoord = 0.53, rightTexCoord = 0.56, topTexCoord = 0.0, bottomTexCoord = 0.06 },
		["gamepad-actionbar-squareslot-border-hover"] = { file = 8261942, width = 64, height = 64, leftTexCoord = 0.56, rightTexCoord = 0.59, topTexCoord = 0.0, bottomTexCoord = 0.06 },
		["gamepad-actionbar-squareslot-dropshadow"] = { file = 8261942, width = 88, height = 88, leftTexCoord = 0.59, rightTexCoord = 0.63, topTexCoord = 0.0, bottomTexCoord = 0.08 },
		["gamepad-actionbar-slot-bg-empty"] = { file = 8261942, width = 38, height = 38, leftTexCoord = 0.63, rightTexCoord = 0.65, topTexCoord = 0.0, bottomTexCoord = 0.04 },
		["gamepad-actionbar-fx-circglw"] = { file = 7050712, width = 72, height = 72 }, -- (the -c60 glow and focus art is not in the game: the author's check, 11 Dec)
		["gamepad-actionbar-fx-squareglw"] = { file = 7050712, width = 74, height = 74 },
		["gamepad-actionbar-focus-bg-circ"] = { file = 7050712, width = 64, height = 64 },
		["gamepad-actionbar-focus-bg-square"] = { file = 7050712, width = 64, height = 64 },
		-- The slider (UI.Slider): MinimalSliderWithSteppersTemplate's pieces, atlas 1973 at 1.60.1.71346.
		["Minimal_SliderBar_Button"] = { file = 4567914, width = 20, height = 19, leftTexCoord = 0.03125, rightTexCoord = 0.65625, topTexCoord = 0.15625, bottomTexCoord = 0.304688 },
		["Minimal_SliderBar_Button_Left"] = { file = 4567914, width = 11, height = 19, leftTexCoord = 0.03125, rightTexCoord = 0.375, topTexCoord = 0.320312, bottomTexCoord = 0.46875 },
		["Minimal_SliderBar_Button_Right"] = { file = 4567914, width = 9, height = 18, leftTexCoord = 0.03125, rightTexCoord = 0.3125, topTexCoord = 0.632812, bottomTexCoord = 0.773438 },
		["Minimal_SliderBar_Left"] = { file = 4567914, width = 11, height = 17, leftTexCoord = 0.4375, rightTexCoord = 0.78125, topTexCoord = 0.320312, bottomTexCoord = 0.453125 },
		["Minimal_SliderBar_Right"] = { file = 4567914, width = 11, height = 17, leftTexCoord = 0.03125, rightTexCoord = 0.375, topTexCoord = 0.484375, bottomTexCoord = 0.617188 },
		["_Minimal_SliderBar_Middle"] = { file = 4567914, width = 1, height = 17, leftTexCoord = 0, rightTexCoord = 0.03125, topTexCoord = 0.0078125, bottomTexCoord = 0.140625 },
	},
	SECRET = setmetatable({}, { __tostring = function() return "secret" end }),
}
local M = MOCK

function M.Link(itemID, name, suffix)
	return ("|cff0070dd|Hitem:%d::::::%s::27:::::|h[%s]|h|r"):format(itemID, suffix or "", name or ("item " .. itemID))
end

---------------------------------------------------------------------------
-- Lua and utility globals the client provides

function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function strsplit(delimiter, text)
	local parts = {}
	for part in (text .. delimiter):gmatch("(.-)" .. delimiter:gsub("%p", "%%%0")) do
		table.insert(parts, part)
	end
	return unpack(parts)
end
format = string.format
function print(...)
	local parts = {}
	for i = 1, select("#", ...) do
		parts[i] = tostring(select(i, ...))
	end
	table.insert(M.printed, table.concat(parts, " "))
end
function GetTime() return M.now end
function date() return "2026-10-10 12:00:00" end
-- The stack from a level up, as the game's debugstack gives it ("Learn.lua:124: in ...").
function debugstack(start) return debug.traceback("", (start or 1) + 1) end
function GetBuildInfo() return "1.60.1", "70291", "Oct 1 2026", 16001 end
-- Add-ons' details and memory: MOCK.memory, in kilobytes.
M.memory = 17000
C_AddOns = {}
function C_AddOns.GetAddOnMetadata(_, field) return field == "Version" and "0.8.0" or nil end
-- (other add-ons the test says are on: M.loadedAddOns[name] = true)
function C_AddOns.IsAddOnLoaded(name) return M.loadedAddOns[name] == true end
function UpdateAddOnMemoryUsage() end
function GetAddOnMemoryUsage() return M.memory end
function time() return 1790000000 + math.floor(M.now) end
function issecretvalue(value) return value == M.SECRET end
function PlaySound(kit) table.insert(M.sounds, kit) end
SOUNDKIT = { IG_QUEST_LIST_COMPLETE = 878, UI_EPICLOOT_TOAST = 31578, RAID_WARNING = 8959,
	-- (the look pass's, from soundkitconstants at 1.60.1)
	SCROLLBAR_STEP = 229883, IG_CHARACTER_INFO_TAB = 841, IG_MAINMENU_OPTION = 852, IG_MAINMENU_OPTION_CHECKBOX_ON = 856,
	IG_MAINMENU_OPTION_CHECKBOX_OFF = 857, IG_MAINMENU_OPEN = 850, IG_MAINMENU_CLOSE = 851 }
-- Milliseconds, for timings: MOCK.now in seconds, and a millisecond more each time it's asked,
-- so whatever is timed takes a little.
M.profileCalls = 0
function debugprofilestop()
	M.profileCalls = M.profileCalls + 1
	return M.now * 1000 + M.profileCalls
end
-- The game's taskbar icon flashing: MOCK.flashed counts them.
M.flashed = 0
function FlashClientIcon() M.flashed = M.flashed + 1 end

function hooksecurefunc(target, name, hook)
	if type(target) == "string" then
		target, name, hook = _G, target, name
	end
	local original = target[name]
	target[name] = function(...)
		local results = { original(...) }
		hook(...)
		return unpack(results)
	end
end

C_Timer = {}
function C_Timer.After(delay, fn)
	table.insert(M.timers, { at = M.now + delay, fn = fn })
end
-- A timer that runs every so many seconds until its handle's Cancel.
function C_Timer.NewTicker(delay, fn)
	local handle = { cancelled = false }
	function handle.Cancel(self) self.cancelled = true end
	local function Tick()
		if not handle.cancelled then
			fn(handle)
			C_Timer.After(delay, Tick)
		end
	end
	C_Timer.After(delay, Tick)
	return handle
end
-- A timer that can be called off: its handle's Cancel stops it running.
function C_Timer.NewTimer(delay, fn)
	local handle = { cancelled = false }
	function handle.Cancel(self) self.cancelled = true end
	function handle.IsCancelled(self) return self.cancelled end
	C_Timer.After(delay, function()
		if not handle.cancelled then
			fn(handle)
		end
	end)
	return handle
end

-- Runs every timer that's due, including ones those timers start for right now.
function M.Flush()
	local ran = true
	while ran do
		ran = false
		for i, timer in ipairs(M.timers) do
			if timer.at <= M.now then
				table.remove(M.timers, i)
				timer.fn()
				ran = true
				break
			end
		end
	end
end

function M.Advance(seconds)
	M.now = M.now + seconds
	M.Flush()
end

function M.Fire(event, ...)
	for _, frame in ipairs(M.frames) do
		if frame.events[event] and frame.scripts.OnEvent then
			frame.scripts.OnEvent(frame, event, ...)
		end
	end
end

function M.Printed()
	return table.concat(M.printed, "\n")
end

function M.ClearPrinted()
	wipe(M.printed)
	wipe(M.sounds)
end

---------------------------------------------------------------------------
-- Regions: textures and font strings

local Region = {}
Region.__index = Region

-- How many frames, textures (lines and masks too) and font strings have been made, for the
-- tests that check a screen is drawn from pools and not made afresh: MOCK.created.
M.created = { frames = 0, textures = 0, fontStrings = 0 }

local function NewRegion(kind, parent)
	if kind == "FontString" then
		M.created.fontStrings = M.created.fontStrings + 1
	else
		M.created.textures = M.created.textures + 1
	end
	return setmetatable({ kind = kind, parent = parent, shown = true, points = {}, alpha = 1 }, Region)
end


-- The client refuses an anchor that would make a loop (a region anchored to one that's
-- anchored to it, however far round): "Cannot anchor to a region dependent on it".
local function DependsOn(region, on, seen)
	if region == on then
		return true
	end
	if type(region) ~= "table" or not region.points then
		return false
	end
	seen = seen or {}
	if seen[region] then
		return false
	end
	seen[region] = true
	for _, args in pairs(region.points) do
		local relative = type(args) == "table" and args[1]
		if type(relative) == "table" and DependsOn(relative, on, seen) then
			return true
		end
	end
	return region.allPointsTo ~= nil and DependsOn(region.allPointsTo, on, seen)
end
local function CheckAnchor(self, relative)
	if type(relative) == "table" and relative.points and DependsOn(relative, self) then
		error("Action[SetPoint] failed because[Cannot anchor to a region dependent on it]", 3)
	end
end
function Region:Show() self.shown = true end
function Region:Hide() self.shown = false end
function Region:SetShown(shown) self.shown = shown and true or false end
function Region:IsShown() return self.shown end
function Region:SetPoint(point, relative, ...) CheckAnchor(self, relative) self.points[point] = { relative, ... } end
function Region:ClearAllPoints() self.points = {} end
function Region:SetAllPoints(relativeTo) self.points.ALL = true self.allPointsTo = relativeTo end
function Region:GetParent() return self.parent end
function Region:SetSize(width, height) self.width, self.height = width, height end
function Region:SetWidth(width) self.width = width end
function Region:SetHeight(height) self.height = height end
function Region:SetAlpha(alpha) self.alpha = alpha end
function Region:GetAlpha() return self.alpha end
function Region:SetText(text) self.text = text end
function Region:GetText() return self.text end
function Region:SetTextColor(r, g, b) self.color = { r, g, b } end
function Region:GetTextColor() return unpack(self.color or { 1, 1, 1 }) end
function Region:SetFontObject(font) self.font, self.fontSize = font, nil end -- (the object's own size again)
-- A size of its own (SetFont), as the client keeps it until the next SetFontObject.
function Region:SetFont(file, height, flags) self.fontFile, self.fontSize, self.fontFlags = file, height, flags end
function Region:SetJustifyH(justify) self.justify = justify end
function Region:SetJustifyV(justify) self.justifyV = justify end
function Region:SetWordWrap(wrap) self.wrap = wrap end
function Region:SetSpacing(spacing) self.spacing = spacing end
function Region:SetMaxLines(lines) self.maxLines = lines end
-- Like the client, SetTexture says whether the file exists; a missing one changes nothing.
function Region:SetTexture(texture)
	if type(texture) == "number" and M.missingFiles[texture] then
		return false
	end
	self.texture, self.atlas = texture, nil
	return true
end
function Region:GetTextureFileID() return self.texture and 1 or nil end
function Region:GetTexture() return self.texture end
function Region:GetAtlas() return self.atlas end
function Region:GetTexCoord()
	local c = self.texCoord or { 0, 1, 0, 1 }
	return unpack(c)
end
function Region:IsDesaturated() return self.desaturated == true end
function Region:GetVertexColor()
	local c = self.vertexColor or { 1, 1, 1 }
	return c[1], c[2], c[3], 1
end
function Region:SetGradient(orientation, from, to) self.gradient = { orientation, from, to } end
function Region:SetHorizTile() end
function Region:SetVertTile() end
function Region:SetAtlas(atlas) self.atlas, self.texture = atlas, nil end
function Region:SetColorTexture(r, g, b, a) self.colorTexture = { r, g, b, a } end
function Region:SetSnapToPixelGrid(snap) self.snapToPixelGrid = snap end
function Region:SetTexelSnappingBias(bias) self.texelSnappingBias = bias end
function Region:SetTexCoord(...) self.texCoord = { ... } end
function Region:SetRotation(radians) self.rotation = radians end
function Region:SetTextureSliceMargins(left, top, right, bottom) self.sliceMargins = { left, top, right, bottom } end
function Region:SetDesaturated(desaturated) self.desaturated = desaturated end
function Region:GetEffectiveScale() return (M.uiScale or 1) * M.OwnScale(self.parent) end
function Region:SetVertexColor(r, g, b) self.vertexColor = { r, g, b } end
function Region:SetBlendMode(mode) self.blendMode = mode end
function Region:SetShadowColor(r, g, b, a) self.shadowColor = { r, g, b, a } end
function Region:SetShadowOffset(x, y) self.shadowOffset = { x, y } end
function Region:AddMaskTexture(mask) self.mask = mask end
-- Lines (frame:CreateLine): where they start and end, as anchors, and how thick.
function Region:SetStartPoint(point, relativeTo, x, y) self.startPoint = { point, relativeTo, x, y } end
function Region:SetEndPoint(point, relativeTo, x, y) self.endPoint = { point, relativeTo, x, y } end
function Region:SetThickness(thickness) self.thickness = thickness end
function Region:SetDrawLayer(layer, sublevel) self.drawLayer, self.subLevel = layer, sublevel end
-- 6 pixels a letter (a letter, not a byte: "›" is one). Colour codes take no room, an inline
-- texture (|T...|t) about as much as two letters, and an inline atlas (|A:name:height:width|a)
-- the width it asks for.
local function Letters(text)
	text = tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "TT"):gsub("|A.-|a", "")
	return #(text:gsub("[\128-\191]", ""))
end
local function Atlases(text)
	local width, height = 0, 0
	for tall, wide in tostring(text or ""):gmatch("|A:[^:|]*:(%d+):(%d+)") do
		width, height = width + tonumber(wide), math.max(height, tonumber(tall))
	end
	return width, height
end
-- The font's file, height and flags: a size set with SetFont, else by the font object it was
-- made from (the game's: GameFontHighlight 12, ...Small 10, ...Large 16, ...Huge 20).
local FONT_HEIGHT = { Small = 10, Large = 16, Huge = 20 }
local function FontHeight(object)
	if object and object.fontSize then
		return object.fontSize
	end
	local font = tostring(object and object.font or "")
	for word, height in pairs(FONT_HEIGHT) do
		if font:find(word, 1, true) then
			return height
		end
	end
	return 12
end
-- A letter is as wide as the game's Friz Quadrata draws a capitalised name: 0.56 of the font's
-- height (the author's screenshot of Moving, 12 Dec: "Movement Face Angle Combat" at 16 is about
-- 243 wide). Every test measures at that width since 12 Dec (it was 0.5, which hid overlaps the
-- author then saw); MOCK.letterWidth sets another.
local function TextWidth(text, height) return Letters(text) * (height or 12) * (M.letterWidth or 0.56) + (Atlases(text)) end
local function LineHeight(text, plain)
	local _, tall = Atlases(text)
	return math.max(plain, tall)
end
function Region:GetStringWidth() return TextWidth(self.text, FontHeight(self)) end
-- Wrapped text: a line as tall as the font (or the tallest picture in it), as many lines as
-- the width it's given takes.
function Region:GetStringHeight()
	return LineHeight(self.text, FontHeight(self)) * math.max(1, math.ceil(self:GetStringWidth() / (self.width or 200)))
end
function Region:GetFont()
	return self.fontFile or "Fonts\\FRIZQT__.TTF", FontHeight(self), self.fontFlags or ""
end

---------------------------------------------------------------------------
-- Frames

local Frame = {}
Frame.__index = Frame

local function Visible(frame)
	while frame do
		if not frame.shown then
			return false
		end
		frame = frame.parent
	end
	return true
end

function Frame:SetScript(script, fn) self.scripts[script] = fn end
function Frame:GetScript(script) return self.scripts[script] end
function Frame:SetID(id) self.id = id end
function Frame:GetID() return self.id or 0 end
function Frame:HookScript(script, fn)
	local original = self.scripts[script]
	self.scripts[script] = function(...)
		if original then
			original(...)
		end
		fn(...)
	end
end
function Frame:RegisterEvent(event) self.events[event] = true end
function Frame:UnregisterEvent(event) self.events[event] = nil end
function Frame:UnregisterAllEvents() self.events = {} end
function Frame:Show()
	local wasShown = self.shown
	self.shown = true
	if not wasShown and self.scripts.OnShow then
		self.scripts.OnShow(self)
	end
end
function Frame:Hide()
	local wasShown = self.shown
	self.shown = false
	if wasShown and self.scripts.OnHide then
		self.scripts.OnHide(self)
	end
end
function Frame:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Frame:IsShown() return self.shown end
function Frame:IsVisible() return Visible(self) end
function Region:IsVisible() return Visible(self) end
function Frame:GetName()
	if self.forbidden then
		error("calling 'GetName' on bad self (Attempt to access forbidden object from code tainted by an AddOn)", 2)
	end
	return self.name
end
-- A forbidden frame (the game's own protected UI, MOCK: frame.forbidden = true): any method but
-- IsForbidden errors for add-on code; here GetName does, as Start Immersion met it (12 Dec).
function Frame:IsForbidden() return self.forbidden == true end
function Frame:GetParent() return self.parent end
function Frame:SetParent(parent)
	if self.parent and self.parent.children then
		for i, child in ipairs(self.parent.children) do
			if child == self then
				table.remove(self.parent.children, i)
				break
			end
		end
	end
	self.parent = parent
	if parent and parent.children then
		table.insert(parent.children, self)
	end
end
function Frame:GetObjectType() return self.kind end
function Frame:SetPoint(point, relative, ...)
	CheckAnchor(self, relative)
	if not self.points[point] then
		self.pointOrder = self.pointOrder or {}
		table.insert(self.pointOrder, point)
	end
	self.points[point] = { relative, ... }
end
-- GetPoint(n) gives the nth anchor as it was set (point, relativeTo, relativePoint, x, y).
function Frame:GetPoint(index)
	local point = self.pointOrder and self.pointOrder[index or 1]
	local args = point and self.points[point]
	if not args then
		return "CENTER", nil, "CENTER", self.x or 0, self.y or 0
	end
	if type(args[1]) == "number" then
		return point, self.parent, point, args[1], args[2]
	end
	return point, args[1], args[2] or point, args[3] or 0, args[4] or 0
end
function Frame:GetNumPoints() return self.pointOrder and #self.pointOrder or 0 end
function Frame:ClearAllPoints() self.points = {} self.pointOrder = nil end
function Frame:SetAllPoints(relativeTo) self.points.ALL = true self.allPointsTo = relativeTo end
function Frame:SetSize(width, height) self.width, self.height = width, height end
function Frame:SetWidth(width) self.width = width end
function Frame:SetHeight(height) self.height = height end
function Frame:GetWidth() return self.width or 0 end
function Frame:GetSize() return self.width or 0, self.height or 0 end
function Frame:GetHeight() return self.height or 0 end
function Frame:GetCenter() return 100, 100 end
-- (A frame's own scale times its parents', like the client; UIParent carries the UI scale.)
local function OwnScale(object)
	local scale = 1
	while object and object ~= UIParent do
		scale = scale * (object.scale or 1)
		object = object.parent
	end
	return scale
end
M.OwnScale = OwnScale
-- (The scale an object's coordinates are in: a texture or text is in its frame's.)
function M.UnitScale(object)
	if getmetatable(object) == Region then
		return OwnScale(object.parent)
	end
	return OwnScale(object)
end
function Frame:GetEffectiveScale() return (M.uiScale or 1) * OwnScale(self) end
function Frame:SetFrameStrata(strata) self.strata = strata end
function Frame:GetFrameStrata() return self.strata or "MEDIUM" end
function Frame:SetFrameLevel(level) self.level = level end
function Frame:GetFrameLevel() return self.level or 1 end
function Frame:SetAlpha(alpha) self.alpha = alpha end
function Frame:GetAlpha() return self.alpha or 1 end
-- (A part that ignores its parent's alpha shows even under a see-through parent.)
function Region:SetIgnoreParentAlpha(ignore) self.ignoreParentAlpha = ignore and true or false end
function Region:IsIgnoringParentAlpha() return self.ignoreParentAlpha == true end
function Frame:SetIgnoreParentAlpha(ignore) self.ignoreParentAlpha = ignore and true or false end
function Frame:IsIgnoringParentAlpha() return self.ignoreParentAlpha == true end
function Frame:IsProtected() return self.protected == true, self.protected == true end
function Frame:SetScale(scale) self.scale = scale end
function Frame:GetScale() return self.scale or 1 end
function Frame:EnableMouse(enable) self.mouse = enable end
function Frame:IsMouseEnabled() return self.mouse and true or false end
function Frame:SetHyperlinksEnabled(enabled) self.hyperlinks = enabled end
function Frame:EnableKeyboard(enable) self.keyboard = enable end
function Frame:SetPropagateKeyboardInput(propagate) self.propagate = propagate end
function Frame:SetMovable() end
function Frame:SetResizable() end
function Frame:SetResizeBounds() end
function Frame:SetClampedToScreen() end
function Frame:SetClampRectInsets(left, right, top, bottom) self.clampInsets = { left, right, top, bottom } end
function Frame:SetToplevel() end
function Frame:Raise() self.raised = true end
function Frame:RegisterForDrag() end
function Frame:RegisterForClicks() end
function Frame:StartMoving() self.moving = true end
function Frame:StopMovingOrSizing() self.moving = false end
function Frame:SetHighlightTexture(texture) self.highlight = texture end
function Frame:SetNormalTexture(texture) self.normal = texture end
function Frame:SetPushedTexture(texture) self.pushed = texture end
function Frame:SetDisabledTexture(texture) self.disabledTexture = texture end
function Frame:SetNormalFontObject(font) self.font = font end
function Frame:SetHighlightFontObject() end
function Frame:GetLeft() return 100 end
function Frame:GetTop() return 700 end
function Frame:CreateMaskTexture() return NewRegion("MaskTexture", self) end
-- Player models load a creature when told to; MOCK.LoadModels finishes loading them.
-- MOCK.loadsAtOnce[npc]: the game has that creature already, and (as since build 70205)
-- reports it loaded before SetCreature returns, and goes on giving its display ID even once
-- the model is emptied (as an error in 70205 showed).
M.loadsAtOnce = {}
function Frame:SetCreature(npc)
	self.creature, self.cleared = npc, false
	M.modelFor[npc] = self
	table.insert(M.models, self)
	if M.loadsAtOnce[npc] then
		self.loaded, self.lingering = true, npc
		if self.scripts.OnModelLoaded then
			self.scripts.OnModelLoaded(self)
		end
	end
end
function Frame:GetDisplayInfo()
	if self.lingering then
		return M.npcDisplays[self.lingering] or 0
	end
	return self.loaded and M.npcDisplays[self.creature] or 0
end
function Frame:SetUnit(unit)
	local guid = M.units[unit]
	local npc = guid and tonumber((select(6, strsplit("-", guid))))
	self.creature, self.loaded, self.cleared = npc, npc ~= nil, false
end
function Frame:ClearModel() self.creature, self.loaded, self.cleared = nil, false, true end
-- A dressed model (DressUpModel): what it tried on, which way it faces, how far it's zoomed.
function Frame:TryOn(link) self.triedOn = link end
function Frame:SetFacing(facing) self.facing = facing end
function Frame:SetPortraitZoom(zoom) self.portraitZoom = zoom end
function Frame:SetCamDistanceScale(scale) self.camDistanceScale = scale end
function Frame:SetKeepModelOnHide(keep) self.keepModelOnHide = keep end
function Frame:EnableMouseWheel(enable) self.mouseWheel = enable end
function Frame:SetClipsChildren(clips) self.clipsChildren = clips end
function Frame:CreateTexture() local region = NewRegion("Texture", self) table.insert(self.regions, region) return region end
function Frame:CreateLine() local region = NewRegion("Line", self) table.insert(self.regions, region) return region end
function Frame:CreateFontString(_, _, template) local region = NewRegion("FontString", self) region.font = template table.insert(self.regions, region) return region end
-- Like the client, a disabled button takes no clicks, and gets no OnEnter unless it's told to
-- (SetMotionScriptsWhileDisabled).
function Frame:SetEnabled(enabled) self.enabled = enabled and true or false end
function Frame:IsEnabled() return self.enabled ~= false end
function Frame:Enable() self.enabled = true end
function Frame:Disable() self.enabled = false end
function Frame:SetMotionScriptsWhileDisabled(motion) self.motionWhileDisabled = motion end
function Frame:SetDisabledFontObject(font) self.disabledFont = font end
function Frame:SetPushedTextOffset(x, y) self.pushedTextOffset = { x, y } end
function Frame:Click(button)
	if not self:IsEnabled() then
		return
	end
	if self.kind == "CheckButton" then
		self.checked = not self.checked
	end
	if self.scripts.OnClick then
		self.scripts.OnClick(self, button or "LeftButton")
	end
end
function Frame:Enter()
	if self.scripts.OnEnter and (self:IsEnabled() or self.motionWhileDisabled) then
		self.scripts.OnEnter(self)
	end
end
function Frame:Drag()
	if self.scripts.OnDragStart then self.scripts.OnDragStart(self, "LeftButton") end
	if self.scripts.OnDragStop then self.scripts.OnDragStop(self) end
end
function Frame:Leave() if self.scripts.OnLeave then self.scripts.OnLeave(self) end end
-- Check buttons
function Frame:SetChecked(checked) self.checked = checked and true or false end
function Frame:GetChecked() return self.checked end
-- Edit boxes. Text set by code changes with userInput false, as in the client; MOCK.Type
-- types it, as you would.
function Frame:SetText(text)
	self.text = text
	-- (A multi-line edit box given no height is as tall as its text, as in the game.)
	if self.multiLine and (self.autoHeight or (self.height or 0) == 0) then
		self.autoHeight = true
		local _, lines = tostring(text or ""):gsub("\n", "")
		self.height = 12 * (lines + 1)
	end
	if self.fontString then
		self.fontString.text = text
	end
	if self.scripts.OnTextChanged then
		self.scripts.OnTextChanged(self, false)
	end
end
function M.Type(box, text)
	box.text = text
	if box.scripts.OnTextChanged then
		box.scripts.OnTextChanged(box, true)
	end
end
function Frame:GetText() return self.text end
function Frame:GetTextWidth() return TextWidth(self.text) end
-- A button's words in a font string of its own (SetFontString), as the client has it.
function Frame:SetFontString(fontString)
	self.fontString = fontString
	fontString.text = self.text
end
function Frame:GetFontString() return self.fontString end
function Frame:SetAutoFocus() end
function Frame:SetMultiLine(multiLine) self.multiLine = multiLine end
function Frame:SetMaxLetters(maxLetters) self.maxLetters = maxLetters end
function Frame:SetNumeric(numeric) self.numeric = numeric end
function Frame:SetFontObject(font) self.font = font end
function Frame:HighlightText() self.highlighted = true end
function Frame:SetFocus() self.focused = true end
function Frame:ClearFocus() self.focused = false end
function Frame:HasFocus() return self.focused == true end
function Frame:SetAltArrowKeyMode(mode) self.altArrowKeyMode = mode end
-- The mouse is over a frame when a test says so (MOCK.mouseOver = frame).
function Frame:IsMouseOver() return M.mouseOver == self end
function Frame:PressEnter() if self.scripts.OnEnterPressed then self.scripts.OnEnterPressed(self) end end
-- Scroll frames: they scroll as far as the child is taller than they are.
function Frame:SetScrollChild(child) self.scrollChild = child child.scrollParent = self end
function Frame:GetVerticalScrollRange()
	return math.max((self.scrollChild and self.scrollChild:GetHeight() or 0) - self:GetHeight(), 0)
end
function Frame:UpdateScrollChildRect() end
function Frame:SetVerticalScroll(offset)
	self.verticalScroll = offset
	if self.scripts.OnVerticalScroll then
		self.scripts.OnVerticalScroll(self, offset)
	end
end
function Frame:GetVerticalScroll() return self.verticalScroll or 0 end
-- Secure frames (SecureActionButtonTemplate): their attributes, and what the client won't let
-- an add-on do to one in combat (show, hide or move it, or set its attributes), which stops
-- with ADDON_ACTION_BLOCKED here.
function Frame:SetAttribute(name, value)
	if self.protected and M.combat then
		error("ADDON_ACTION_BLOCKED: SetAttribute", 2)
	end
	self.attributes = self.attributes or {}
	self.attributes[name] = value
	if self.scripts and self.scripts.OnAttributeChanged then
		self.scripts.OnAttributeChanged(self, name, value)
	end
end
function Frame:GetAttribute(name) return self.attributes and self.attributes[name] end
for _, name in ipairs({ "Show", "Hide", "SetPoint", "ClearAllPoints", "SetAllPoints" }) do
	local original = Frame[name]
	Frame[name] = function(self, ...)
		if self.protected and M.combat then
			error("ADDON_ACTION_BLOCKED: " .. name, 2)
		end
		return original(self, ...)
	end
end

-- The client refuses nil for many widget arguments: SetWordWrap(nil) stops with "bad argument
-- #1 to 'SetWordWrap'". tests/widget_api.lua lists them, from Blizzard's documentation, and
-- the mock's regions and frames refuse them the same way.
local function Strict(class, rules)
	for name, method in pairs(class) do
		local arguments = rules[name]
		if type(method) == "function" and arguments then
			class[name] = function(self, ...)
				for index, argument in ipairs(arguments) do
					if argument:sub(-1) == "!" and (select(index, ...)) == nil then
						local usage = table.concat(arguments, ", "):gsub("!", "")
						error(("bad argument #%d to '%s' (Usage: self:%s(%s))"):format(index, name, name, usage), 2)
					end
				end
				return method(self, ...)
			end
		end
	end
end
Strict(Region, WIDGET_API.region)
-- Except an attribute's value: the documentation says it's needed, but nil clears it, as
-- Blizzard's own code does (SecureStateDriver's frame:SetAttribute("statehidden", nil)).
WIDGET_API.frame.SetAttribute = { "attributeName!", "value" }
Strict(Frame, WIDGET_API.frame)

-- The screen, in its own pixels (MOCK.screen = { width, height } to change it).
function GetPhysicalScreenSize()
	local screen = M.screen or { 1920, 1080 }
	return screen[1], screen[2]
end

local TEMPLATES = {}
M.TEMPLATES = TEMPLATES

function CreateFrame(kind, name, parent, templates)
	local frame = setmetatable({
		kind = kind, name = name, parent = parent, shown = true, scripts = {}, events = {},
		points = {}, regions = {}, children = {},
	}, Frame)
	if parent and parent.children then
		table.insert(parent.children, frame)
	end
	table.insert(M.frames, frame)
	M.created.frames = M.created.frames + 1
	for template in (templates or ""):gmatch("[^,%s]+") do
		assert(TEMPLATES[template], "no mock for template " .. template)(frame)
	end
	if name then
		_G[name] = frame
	end
	return frame
end

function TEMPLATES.ButtonFrameTemplate(frame)
	frame.Inset = CreateFrame("Frame", nil, frame)
	frame.CloseButton = CreateFrame("Button", nil, frame)
	frame.CloseButton:SetSize(24, 24) -- (UIPanelCloseButton's, at the top right)
	frame.CloseButton:SetPoint("TOPRIGHT", 4, 5)
	function frame:SetTitle(text) self.title = text end
	function frame:SetPortraitToAsset(texture) self.portrait = texture end
end
function TEMPLATES.InsetFrameTemplate(frame)
	frame.Bg = frame:CreateTexture()
	frame.NineSlice = CreateFrame("Frame", nil, frame)
end
function TEMPLATES.InputBoxTemplate() end
-- BackdropTemplate (Hide Chat's toasts): the backdrop and its colours, kept to look at.
function TEMPLATES.BackdropTemplate(frame)
	function frame:SetBackdrop(backdrop) self.backdrop = backdrop end
	function frame:SetBackdropColor(r, g, b, a) self.backdropColor = { r, g, b, a } end
	function frame:SetBackdropBorderColor(r, g, b, a) self.borderColor = { r, g, b, a } end
end
function TEMPLATES.SearchBoxTemplate(frame)
	frame.text = ""
	frame.Instructions = frame:CreateFontString()
end
function TEMPLATES.MinimalTabTemplate(frame)
	frame.Text = frame:CreateFontString()
	function frame:SetSelected(selected) self.isSelected = selected end
end
-- Blizzard's tab along a window's bottom (PanelTabButtonTemplate, SharedUIPanelTemplates.xml):
-- 32 tall, its plain and active art at each side and across the middle, and its name in Text.
function TEMPLATES.PanelTabButtonTemplate(frame)
	frame:SetSize(10, 32)
	for _, key in ipairs({ "Left", "Right", "Middle", "LeftActive", "RightActive", "MiddleActive" }) do
		frame[key] = frame:CreateTexture()
	end
	frame.Left:SetSize(10, 32)
	frame.Right:SetSize(10, 32)
	frame.Left:SetPoint("TOPLEFT")
	frame.Right:SetPoint("TOPRIGHT")
	frame.Middle:SetPoint("TOPLEFT", frame.Left, "TOPRIGHT")
	frame.Middle:SetPoint("TOPRIGHT", frame.Right, "TOPLEFT")
	frame.Middle:SetHeight(32)
	for _, key in ipairs({ "LeftActive", "RightActive", "MiddleActive" }) do
		frame[key]:SetAllPoints(frame[key:gsub("Active", "")])
		frame[key]:Hide()
	end
	frame.Text = frame:CreateFontString()
	frame.Text:SetPoint("CENTER", 0, 2)
	frame:SetFontString(frame.Text)
end
-- As Blizzard's: as wide as the name, 20 for the sides and the padding given.
function PanelTemplates_TabResize(tab, padding, absoluteSize, minWidth, maxWidth)
	tab.Text:SetWidth(0)
	local width = tab.Text:GetStringWidth() + 20 + (padding or 0)
	minWidth = minWidth or tab.Left:GetWidth() + tab.Right:GetWidth()
	if absoluteSize then
		width = math.max(absoluteSize, minWidth)
	elseif maxWidth and width > maxWidth then
		width = maxWidth
	elseif width < minWidth then
		width = minWidth
	end
	tab.Text:SetWidth(width - 20 - (padding or 0))
	tab:SetWidth(width)
end

-- The Game Menu's button look (mainmenuframetemplates.xml): 200 by 36.
function TEMPLATES.MainMenuFrameButtonTemplate(frame)
	frame:SetSize(200, 36)
end
-- Like Blizzard's UIButtonFitToTextBehaviorMixin: the text's width and 40 pixels.
function TEMPLATES.UIPanelButtonTemplate(frame)
	function frame:SetTextToFit(text)
		self:SetText(text)
		self:SetWidth(self:GetTextWidth() + 40)
	end
end
-- Blizzard's large item button (ItemButtonTemplate.xml), the quest window's reward tiles:
-- an icon, a name frame and the name, and a border shown for some items.
function TEMPLATES.LargeItemButtonTemplate(frame)
	frame:SetSize(147, 41)
	frame.Icon = frame:CreateTexture()
	frame.NameFrame = frame:CreateTexture()
	frame.Name = frame:CreateFontString()
	frame.IconBorder = frame:CreateTexture()
	frame.IconBorder:Hide()
	frame.Count = frame:CreateFontString()
end
function TEMPLATES.UICheckButtonTemplate(frame)
	frame:SetSize(32, 32) -- (as CheckButtonTemplates.xml's)
	frame.Text = frame:CreateFontString()
	frame.Text:SetPoint("LEFT", frame, "RIGHT", -2, 0)
end
function TEMPLATES.ScrollFrameTemplate(frame)
	frame.ScrollBar = CreateFrame("Frame", nil, frame)
	frame.ScrollBar:SetWidth(16)
	function frame.ScrollBar:SetHideIfUnscrollable() end
end
-- Like Blizzard's PanelDragBarMixin: it only stops moving the window if the drag-stop
-- callback returns true.
function TEMPLATES.PanelDragBarTemplate(frame)
	frame.isDragBar = true
	frame.target = frame.parent
	function frame:Init(target) self.target = target end
	function frame:SetOnDragStopCallback(fn) self.onDragStopCallback = fn end
	frame.scripts.OnDragStart = function(self) self.target:StartMoving() end
	frame.scripts.OnDragStop = function(self)
		local continue = true
		if self.onDragStopCallback then
			continue = self.onDragStopCallback(self)
		end
		if continue then
			self.target:StopMovingOrSizing()
		end
	end
end
function ButtonFrameTemplate_HidePortrait(frame) frame.portraitHidden = true end
-- Your macros: MOCK.macroList[index] = { name, icon, body }, the account's from 1 and the
-- character's from 121, as the client numbers them. Like the client, an add-on can't make or
-- change one in combat. Running one, or a macro's text, records its text in MOCK.macros; what
-- you pick up is on MOCK.cursor.
M.macros, M.macroList = {}, {}
local ACCOUNT_MACROS = 120
Constants = { MacroConsts = { MAX_ACCOUNT_MACROS = ACCOUNT_MACROS, MAX_CHARACTER_MACROS = 30 } }
function GetNumMacros()
	local account, character = 0, 0
	for index in pairs(M.macroList) do
		if index > ACCOUNT_MACROS then
			character = character + 1
		else
			account = account + 1
		end
	end
	return account, character
end
function GetMacroIndexByName(name)
	for index, macro in pairs(M.macroList) do
		if macro.name == name then
			return index
		end
	end
	return 0
end
local function MacroIndex(id)
	return type(id) == "string" and GetMacroIndexByName(id) or id
end
function GetMacroInfo(id)
	local macro = M.macroList[MacroIndex(id)]
	if macro then
		return macro.name, macro.icon, macro.body
	end
end
function CreateMacro(name, icon, body, perCharacter)
	if M.combat then
		error("ADDON_ACTION_BLOCKED: CreateMacro", 2)
	end
	local index = perCharacter and ACCOUNT_MACROS + 1 or 1
	while M.macroList[index] do
		index = index + 1
	end
	M.macroList[index] = { name = name, icon = icon, body = body or "", perCharacter = perCharacter }
	return index
end
function EditMacro(id, name, icon, body)
	if M.combat then
		error("ADDON_ACTION_BLOCKED: EditMacro", 2)
	end
	local macro = M.macroList[MacroIndex(id)]
	macro.name, macro.icon, macro.body = name or macro.name, icon or macro.icon, body or macro.body
	M.macroEdits = (M.macroEdits or 0) + 1
	return MacroIndex(id)
end
function PickupMacro(id) M.cursor = { "macro", MacroIndex(id) } end
function RunMacro(id)
	local _, _, body = GetMacroInfo(id)
	table.insert(M.macros, body)
end
-- A secure action button: a left click runs its macro (type "macro": the macro named by its
-- "macro", or else its macrotext) as the client would.
function TEMPLATES.SecureActionButtonTemplate(frame)
	frame.protected = true
	frame.scripts.OnClick = function(self, button)
		if button ~= "RightButton" and (self:GetAttribute("type1") or self:GetAttribute("type")) == "macro" then
			if self:GetAttribute("macro") then
				RunMacro(self:GetAttribute("macro"))
			else
				table.insert(M.macros, self:GetAttribute("macrotext"))
			end
		end
	end
end
function TEMPLATES.PanelResizeButtonTemplate(frame)
	frame:SetSize(16, 16)
	function frame:Init(target) self.target = target end
	function frame:SetOnResizeStoppedCallback(fn) self.onResizeStopped = fn end
end

---------------------------------------------------------------------------
-- Geometry. With MOCK.geometry on (tests/test_layout.lua turns it on), frames and regions
-- work out where they are from their anchors and sizes, as the client does, so GetLeft,
-- GetTop, GetWidth and GetHeight give real numbers: UIParent is MOCK.uiParentSize, and a
-- scroll frame's child sits at its top left, moved up as far as it's scrolled. Font strings
-- with one anchor are as wide as their text (6 pixels a letter) and 12 pixels a line tall.
-- MOCK.ResolveLayout() is the client's layout pass: it runs OnSizeChanged on each frame whose
-- size changed, until none does. With it off, frames only say what they were told, as before:
-- GetWidth is what SetWidth set, and GetLeft is always 100.
-- Scale is left out: everything inside the window shares its scale, so its rectangles agree.

M.geometry = false
M.uiParentSize = { 2560, 1440 }
-- The screens every layout is checked at (the author, 8 Dec: many resolutions, his own too): the
-- game's UIParent size for a screen and UI scale is 768 / scale tall, as wide as the screen's
-- shape. { width, height, what }.
local function Screen(w, h, scale, what)
	local height = 768 / scale
	return { math.floor(height * w / h + 0.5), math.floor(height + 0.5), what }
end
M.SCREENS = {
	Screen(1280, 800, 1.15, "Steam Deck, largest UI scale"),
	Screen(1280, 800, 1.0, "Steam Deck"),
	Screen(1366, 768, 1.0, "small laptop"),
	Screen(1920, 1080, 1.0, "1080p"),
	Screen(1920, 1080, 0.71, "1080p, pixel UI scale"),
	Screen(2560, 1440, 0.64, "1440p at 0.64"),
	Screen(3440, 1440, 0.64, "The author's: 3440x1440 at 0.64"),
	Screen(3440, 1440, 1.0, "ultrawide at 1.0"),
	Screen(5120, 1440, 0.64, "super ultrawide"),
	{ 1280, 800, "1280x800 as units" }, { 1920, 1080, "1920x1080 as units" }, { 3440, 1440, "3440x1440 as units" },
}

local POINT_X = {
	TOPLEFT = 0, LEFT = 0, BOTTOMLEFT = 0, TOP = 0.5, CENTER = 0.5, BOTTOM = 0.5,
	TOPRIGHT = 1, RIGHT = 1, BOTTOMRIGHT = 1,
}
local POINT_Y = {
	TOPLEFT = 1, TOP = 1, TOPRIGHT = 1, LEFT = 0.5, CENTER = 0.5, RIGHT = 0.5,
	BOTTOMLEFT = 0, BOTTOM = 0, BOTTOMRIGHT = 0,
}

local Rect

-- An anchor's stored arguments, as SetPoint takes them: (point), (point, x, y),
-- (point, relativeTo), (point, relativeTo, relativePoint), (point, relativeTo, x, y) or
-- (point, relativeTo, relativePoint, x, y). relativeTo nil or left out is the parent.
local function Anchor(object, point, args)
	local relativeTo, relativePoint, x, y = args[1], point, 0, 0
	if type(args[1]) == "number" then
		relativeTo, x, y = nil, args[1], args[2] or 0
	elseif type(args[2]) == "number" then
		x, y = args[2], args[3] or 0
	elseif args[2] ~= nil or args[3] ~= nil then
		relativePoint = args[2] or point
		x, y = args[3] or 0, args[4] or 0
	end
	if type(relativeTo) == "string" then
		relativeTo = _G[relativeTo]
	end
	return relativeTo or object.parent, relativePoint, x, y
end

local function IsFontString(object)
	return object.kind == "FontString"
end

-- How wide and tall a font string's text is, wrapped at width if it wraps.
-- Lines wrapped text takes at width, as the game wraps it: whole words, a word too long for
-- a line on a line of its own (the author's report, 10 Dec: "Healthstones and Soulstones: empty"
-- needed four lines in a ring's middle that allows three, and was cut; the old count, the
-- text's width over the line's, said two).
local function WrappedLines(text, height, width)
	local lines = 0
	for paragraph in (tostring(text or "") .. "\n"):gmatch("(.-)\n") do
		local used = nil
		for word in paragraph:gmatch("%S+") do
			local wide = TextWidth(word, height)
			if used and used + height / 2 + wide <= width + 0.5 then
				used = used + height / 2 + wide
			else
				lines = lines + (used and 1 or 0)
				used = wide
			end
		end
		lines = lines + 1
	end
	return math.max(1, lines)
end
local function TextSize(object, width)
	local textWidth = TextWidth(object.text, FontHeight(object))
	local lines, needed = 1, 1
	if width and width > 0 and object.wrap ~= false and (textWidth > width or tostring(object.text or ""):find("\n")) then
		lines = WrappedLines(object.text, FontHeight(object), width)
		needed = lines
		if object.maxLines and object.maxLines > 0 then
			lines = math.min(lines, object.maxLines)
		end
	end
	local line = LineHeight(object.text, FontHeight(object))
	local empty = tostring(object.text or "") == ""
	if lines > 1 and tostring(object.text or ""):find("\n") then
		-- (A picture makes only its own line taller, not every line of the text: Moving Style's
		-- About, one {lstick} in the first of six lines.)
		local plain, extra = FontHeight(object), 0
		for paragraph in (tostring(object.text) .. "\n"):gmatch("(.-)\n") do
			extra = extra + math.max(0, LineHeight(paragraph, plain) - plain)
		end
		return textWidth, lines * plain + extra, needed * plain + extra
	end
	return textWidth, empty and 0 or lines * line, empty and 0 or needed * line
end

-- (Wrapped as above, lines past SetMaxLines cut off.)
function Region:GetStringHeight()
	local _, height = TextSize(self, self.width or 200)
	return math.max(height, LineHeight(self.text, FontHeight(self)))
end

-- Where an object is: { left, bottom, width, height }, or nil if nothing places it.
local Place
function Rect(object, seen)
	seen = seen or {}
	if seen[object] then
		return nil -- (anchored in a loop: the client refuses that)
	end
	seen[object] = true
	local box = Place(object, seen)
	seen[object] = nil
	return box
end

function Place(object, seen)
	if object == UIParent then
		return { left = 0, bottom = 0, width = M.uiParentSize[1], height = M.uiParentSize[2] }
	end
	local scrollParent = object.scrollParent
	if scrollParent and scrollParent.scrollChild == object then
		local box = Rect(scrollParent, seen)
		if not box then
			return nil
		end
		local height = object.height or 0
		return {
			left = box.left, width = object.width or 0, height = height,
			bottom = box.bottom + box.height + (scrollParent.verticalScroll or 0) - height,
		}
	end
	if object.points.ALL then
		local target = object.allPointsTo or object.parent
		local box = target and Rect(target, seen)
		return box and { left = box.left, bottom = box.bottom, width = box.width, height = box.height }
	end
	local left, right, centerX, top, bottom, centerY
	for point, args in pairs(object.points) do
		if POINT_X[point] then
			local relativeTo, relativePoint, x, y = Anchor(object, point, args)
			local box = relativeTo and Rect(relativeTo, seen)
			if box then
				-- (Coordinates are in each frame's own units, as in the client: a frame at scale
				-- 0.5 measures the screen twice as wide.)
				local ratio = M.UnitScale(relativeTo) / M.UnitScale(object)
				if ratio ~= 1 then
					box = { left = box.left * ratio, bottom = box.bottom * ratio, width = box.width * ratio,
						height = box.height * ratio }
				end
			end
			if box and POINT_X[relativePoint] then
				local atX = box.left + box.width * POINT_X[relativePoint] + x
				local atY = box.bottom + box.height * POINT_Y[relativePoint] + y
				if POINT_X[point] == 0 then left = atX elseif POINT_X[point] == 1 then right = atX else centerX = atX end
				if POINT_Y[point] == 1 then top = atY elseif POINT_Y[point] == 0 then bottom = atY else centerY = atY end
			end
		end
	end
	-- Like the client, a frame or texture with one anchor across (or down) and no width (or
	-- height) has no rectangle, and nothing anchored to it is placed either. A font string
	-- takes its text's size, none when it's empty: it still has its place, at its anchor, as in
	-- the game (the places' lists anchor each name to its count, empty on most rows, and the
	-- names show).
	local width = object.width
	if left and right then
		width = right - left
	elseif IsFontString(object) and not (width and width > 0) then
		width = TextSize(object)
	elseif not (width and width > 0) then
		return nil
	end
	local height = object.height
	if top and bottom then
		height = top - bottom
	elseif IsFontString(object) and not (height and height > 0) then
		local _, textHeight = TextSize(object, width)
		height = textHeight
	elseif not (height and height > 0) then
		return nil
	end
	left = left or (right and right - width) or (centerX and centerX - width / 2)
	bottom = bottom or (top and top - height) or (centerY and centerY - height / 2)
	if not (left and bottom) then
		return nil
	end
	return { left = left, bottom = bottom, width = width, height = height }
end
M.Rect = Rect

local function Size(object, which)
	if M.geometry then
		local box = Rect(object)
		if box then
			return box[which]
		end
	end
	return object[which] or 0
end

for _, class in ipairs({ Frame, Region }) do
	function class:GetWidth() return Size(self, "width") end
	function class:GetHeight() return Size(self, "height") end
	function class:GetSize() return self:GetWidth(), self:GetHeight() end
	function class:GetLeft()
		local box = M.geometry and Rect(self)
		return box and box.left or (not M.geometry and 100 or nil)
	end
	function class:GetTop()
		local box = M.geometry and Rect(self)
		return box and box.bottom + box.height or (not M.geometry and 700 or nil)
	end
	function class:GetRight()
		local box = M.geometry and Rect(self)
		return box and box.left + box.width or (not M.geometry and 100 + (self.width or 0) or nil)
	end
	function class:GetBottom()
		local box = M.geometry and Rect(self)
		return box and box.bottom or (not M.geometry and 700 - (self.height or 0) or nil)
	end
	function class:GetCenter()
		local box = M.geometry and Rect(self)
		if box then
			return box.left + box.width / 2, box.bottom + box.height / 2
		end
		return 100, 100
	end
end
function Region:GetObjectType() return self.kind end
function Region:GetJustifyH() return self.justify or "CENTER" end
-- Whether a font string's text is cut short: wider than it's let be (or, wrapping, taller).
function Region:IsTruncated()
	if not IsFontString(self) then
		return false
	end
	local textWidth = TextWidth(self.text, FontHeight(self))
	local width = self:GetWidth()
	if self.wrap == false or not M.geometry then
		return width > 0 and textWidth > width + 0.5 and (self.width ~= nil or M.geometry)
	end
	local _, _, needed = TextSize({ text = self.text, wrap = true, font = self.font, fontSize = self.fontSize }, width)
	return self:GetHeight() + 0.5 < needed
end
function Frame:GetChildren() return unpack(self.children) end
function Frame:GetRegions() return unpack(self.regions) end
function Frame:GetNumChildren() return #self.children end

-- The client's layout pass: each frame whose size changed since the last pass hears it.
function M.ResolveLayout()
	if not M.geometry then
		return
	end
	for _ = 1, 10 do
		local changed = false
		for _, frame in ipairs(M.frames) do
			local script = frame.scripts.OnSizeChanged
			if script then
				local box = Rect(frame)
				if box then
					local last = frame.lastSize
					if not last or math.abs(last[1] - box.width) > 0.01 or math.abs(last[2] - box.height) > 0.01 then
						frame.lastSize = { box.width, box.height }
						changed = true
						script(frame, box.width, box.height)
					end
				end
			end
		end
		M.Flush()
		if not changed then
			return
		end
	end
end

UIParent = CreateFrame("Frame", "UIParent")
Minimap = CreateFrame("Frame", "Minimap", UIParent)
Minimap:SetSize(140, 140)
-- The minimap's view: MOCK.minimapRadius yards from its middle to its edge, MOCK.cvars for
-- "rotateMinimap", MOCK.facing which way you face (radians, 0 north, turning left).
M.minimapRadius, M.cvars, M.facing, M.indoors = 200, {}, 0, false
function Minimap:GetZoom() return 0 end
C_Minimap = { GetViewRadius = function() return M.minimapRadius end }
-- The minimap's tracking: MOCK.tracking, each { name, spellID, active }; one spell's at a time.
M.tracking = {
	{ name = "Find Minerals", spellID = 2580, active = false },
	{ name = "Find Herbs", spellID = 2383, active = false },
	{ name = "Find Treasure", spellID = 2481, active = false },
}
function C_Minimap.GetNumTrackingTypes() return #M.tracking end
function C_Minimap.GetTrackingInfo(index)
	local t = M.tracking[index]
	return t and { name = t.name, texture = 0, active = t.active, type = "spell", spellID = t.spellID } or nil
end
function C_Minimap.SetTracking(index, on)
	for i, t in ipairs(M.tracking) do
		if i == index then
			t.active = on
		elseif on then
			t.active = false
		end
	end
end
C_Texture = { GetAtlasInfo = function(atlas) return M.atlasInfo[atlas] end }
function GetCVarBool(name) return M.cvars[name] == true end
function GetPlayerFacing() return M.facing end
function IsIndoors() return M.indoors end
UISpecialFrames = {}
SlashCmdList = {}
M.cursorX = 150
function GetCursorPosition() return M.cursorX, M.cursorY or 100 end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end

function M.LoadModels()
	local pending = M.models
	M.models = {}
	for _, model in ipairs(pending) do
		model.loaded = M.npcDisplays[model.creature] ~= nil
		if model.loaded and model.scripts.OnModelLoaded then
			model.scripts.OnModelLoaded(model)
		end
	end
	M.Flush()
end

function SetPortraitTextureFromCreatureDisplayID(texture, display)
	texture.portraitDisplay = display
	texture.texture = nil
end
function SetPortraitTexture(texture, unit)
	texture.portraitUnit = unit
	texture.texture = nil
end

---------------------------------------------------------------------------
-- Items. IDs 1 to 299999 are real items. The client knows an item's name only once it's
-- cached: MOCK.cached[itemID] = "Name".

local function RealItem(itemID)
	return type(itemID) == "number" and itemID > 0 and itemID < 300000
end

C_Item = {}
-- Item types: MOCK.itemTypes[itemID] = { type, subtype, slot, class ID, subclass ID }; anything
-- else is a ring, which every class can wear.
function C_Item.GetItemInfoInstant(itemID)
	if RealItem(itemID) then
		local info = M.itemTypes[itemID] or { "Armor", "Miscellaneous", "INVTYPE_FINGER", 4, 0 }
		return itemID, info[1], info[2], info[3], 100000 + itemID, info[4], info[5]
	end
end
-- Whether you'd see it worn: anything that goes on but a ring, necklace or trinket.
local UNSEEN = { INVTYPE_FINGER = true, INVTYPE_NECK = true, INVTYPE_TRINKET = true, INVTYPE_NON_EQUIP_IGNORE = true }
function C_Item.IsDressableItemByID(itemID)
	local slot = select(4, C_Item.GetItemInfoInstant(itemID))
	return slot ~= nil and slot ~= "" and not UNSEEN[slot]
end
function C_Item.IsItemDataCachedByID(itemID) return M.cached[itemID] ~= nil end
function C_Item.RequestLoadItemDataByID(itemID) M.requested[itemID] = true end
function C_Item.GetItemNameByID(itemID) return M.cached[itemID] end
-- MOCK.qualities[itemID]: a cached item's quality, when it isn't 3 (rare).
M.qualities = {}
function C_Item.GetItemQualityByID(itemID) return M.cached[itemID] and (M.qualities[itemID] or 3) or nil end
function C_Item.DoesItemExistByID(itemID) return RealItem(itemID) end
function C_Item.GetItemIconByID(itemID) return RealItem(itemID) and 100000 + itemID or nil end
-- MOCK.itemLevels[itemID] = { item level, level to use it }; MOCK.binds[itemID] how it
-- binds (Enum.ItemBind: 1 when picked up, the default, 2 when equipped).
M.itemLevels, M.binds = {}, {}
M.sellPrices = {} -- [itemID] = what a vendor pays for it, in copper
function C_Item.GetItemInfo(itemID)
	if type(itemID) == "string" then
		itemID = tonumber(itemID:match("item:(%d+)")) -- by link
	end
	local name = M.cached[itemID]
	if name then
		local levels = M.itemLevels[itemID] or {}
		return name, M.Link(itemID, name), 2, levels[1], levels[2], nil, nil, nil, nil, nil, M.sellPrices[itemID], nil, nil, M.binds[itemID] or 1
	end
end
-- A suffix's stats: MOCK.linkStats[suffix] = { ITEM_MOD_..._SHORT = value }; an item's own,
-- with no suffix: MOCK.itemStats[itemID].
M.linkStats, M.itemStats = {}, {}
function C_Item.GetItemStats(link)
	local fields = { strsplit(":", link:match("item:([%-%d:]+)")) }
	local suffix = tonumber(fields[7])
	return M.linkStats[suffix] or M.itemStats[tonumber(fields[1])] or {}
end
ITEM_MOD_AGILITY_SHORT, ITEM_MOD_STAMINA_SHORT = "Agility", "Stamina"
-- Item tooltips: MOCK.randomItems[itemID] has the random enchantment line, and
-- MOCK.tooltipLines[itemID] any more lines ("Unique", "Classes: Paladin").
M.randomItems, M.tooltipLines = {}, {}
ITEM_RANDOM_ENCHANT, ITEM_UNIQUE, ITEM_CLASSES_ALLOWED = "<Random enchantment>", "Unique", "Classes: %s"
C_TooltipInfo = {}
function C_TooltipInfo.GetItemByID(itemID)
	local lines = { { leftText = M.cached[itemID] or "" } }
	if M.randomItems[itemID] then
		table.insert(lines, { leftText = ITEM_RANDOM_ENCHANT })
	end
	-- A line is its text, or the game's whole line: { leftText, rightText, leftColor, type, price }.
	for _, text in ipairs(M.tooltipLines[itemID] or {}) do
		table.insert(lines, type(text) == "table" and text or { leftText = text })
	end
	return { lines = lines }
end
function C_TooltipInfo.GetHyperlink(link)
	M.tooltipLink = link
	return C_TooltipInfo.GetItemByID(tonumber(link:match("item:(%d+)")))
end
SELL_PRICE = "Sell Price"
C_CurrencyInfo = {}
function C_CurrencyInfo.GetCoinTextureString(amount) return ("%d copper"):format(amount) end
-- Bags and gear by link, for suffixes: MOCK.bagLinks[bag][slot], MOCK.gearLinks[slot].
M.bagLinks, M.gearLinks = {}, {}
NUM_BAG_SLOTS, INVSLOT_LAST_EQUIPPED = 4, 19
-- Reputations: M.factions[factionID] = { name, reaction (1-8), current, low, high } for the
-- factions the game knows; M.pvpRank your PvP rank.
M.factions = {
	[529] = { "Argent Dawn", 5, 3500, 3000, 9000 },
	[576] = { "Timbermaw Hold", 4, 1200, 0, 3000 },
	[609] = { "Cenarion Circle", 6, 12000, 9000, 21000 },
}
M.pvpRank = 0
C_Reputation = {
	GetWatchedFactionData = function()
		return M.watched and C_Reputation.GetFactionDataByID(M.watched) or nil
	end,
	GetFactionDataByID = function(factionID)
		local faction = M.factions[factionID]
		if not faction then
			return nil
		end
		return {
			factionID = factionID, name = faction[1], reaction = faction[2], currentStanding = faction[3],
			currentReactionThreshold = faction[4], nextReactionThreshold = faction[5],
		}
	end,
}
C_MajorFactions = {
	GetMajorFactionProgressionInfo = function(id)
		return id == 2800 and { renownLevel = M.pvpRank } or nil
	end,
}
for reaction, name in ipairs({ "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }) do
	_G["FACTION_STANDING_LABEL" .. reaction] = name
end

C_Container = C_Container or {}
function C_Container.GetContainerNumSlots(bag) return #(M.bagLinks[bag] or {}) end
function C_Container.GetContainerItemLink(bag, slot) return (M.bagLinks[bag] or {})[slot] end
function GetInventoryItemLink(unit, slot) return unit == "player" and M.gearLinks[slot] or nil end
function GetInventoryItemTexture(unit, slot) return unit == "player" and M.gearLinks[slot] and 134400 or nil end
function GetInventoryItemQuality(unit, slot) return unit == "player" and M.gearLinks[slot] and 2 or nil end
function C_Item.GetItemCount(itemID, includeBank)
	return (M.bags[itemID] or 0) + (includeBank and M.bank[itemID] or 0)
end
function C_Item.IsEquippedItem(itemID) return M.equipped[itemID] == true end
-- Putting something on: MOCK.equips holds each call, { item (a link or an ID), slot }.
M.equips = {}
function C_Item.EquipItemByName(item, slot) table.insert(M.equips, { item, slot }) end

ITEM_QUALITY_COLORS = {}
for quality, rgb in pairs({ [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 } }) do
	ITEM_QUALITY_COLORS[quality] = { r = rgb[1], g = rgb[2], b = rgb[3] }
end

---------------------------------------------------------------------------
-- Where you are and what you target

function GetInstanceInfo()
	local instance = M.instance
	if not instance then
		return "Elwynn Forest", "none", 0, "", 0, 0, false, 0
	end
	return instance.name, instance.type or "party", 1, "Normal", 5, 0, false, instance.id
end
function UnitGUID(unit) return M.units[unit] end
local CLASS_NAMES = { HUNTER = "Hunter", WARRIOR = "Warrior", MAGE = "Mage", PRIEST = "Priest" }
local CLASS_IDS = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }
-- The game's class icons, as places on UI-CharacterCreate-Classes (SharedConstants.lua).
CLASS_ICON_TCOORDS = {
	WARRIOR = { 0, 0.25, 0, 0.25 }, MAGE = { 0.25, 0.49609375, 0, 0.25 }, ROGUE = { 0.49609375, 0.7421875, 0, 0.25 },
	DRUID = { 0.7421875, 0.98828125, 0, 0.25 }, HUNTER = { 0, 0.25, 0.25, 0.5 }, SHAMAN = { 0.25, 0.49609375, 0.25, 0.5 },
	PRIEST = { 0.49609375, 0.7421875, 0.25, 0.5 }, WARLOCK = { 0.7421875, 0.98828125, 0.25, 0.5 }, PALADIN = { 0, 0.25, 0.5, 0.75 },
}
function UnitClass() return CLASS_NAMES[M.class] or M.class, M.class, CLASS_IDS[M.class] end
C_CreatureInfo = C_CreatureInfo or {}
function C_CreatureInfo.GetClassInfo(classID)
	for token, id in pairs(CLASS_IDS) do
		if id == classID then
			return { classFile = token, classID = id, className = CLASS_NAMES[token] or token:sub(1, 1) .. token:sub(2):lower() }
		end
	end
end
local RACES = { "Human", "Orc", "Dwarf", "NightElf", "Scourge", "Tauren", "Gnome", "Troll" }
local HORDE_RACES = { [2] = true, [5] = true, [6] = true, [8] = true }
function UnitRace() return RACES[M.race], RACES[M.race], M.race end
function UnitFactionGroup()
	local faction = HORDE_RACES[M.race] and "Horde" or "Alliance"
	return faction, faction
end
INVTYPE_CLOAK, INVTYPE_FINGER, INVTYPE_CHEST, INVTYPE_WRIST = "Back", "Finger", "Chest", "Wrist"
INVTYPE_WEAPON, INVTYPE_2HWEAPON, INVTYPE_RANGED, INVTYPE_SHIELD = "One-Hand", "Two-Hand", "Ranged", "Off Hand"
INVTYPE_NON_EQUIP_IGNORE = "" -- items that don't go on: quest items, keys
-- Yours, MOCK.level; another unit's, MOCK.unitLevels[unit] if given (it may be MOCK.SECRET),
-- else the same as yours.
M.unitLevels = {}
function UnitLevel(unit)
	if unit ~= "player" and M.unitLevels[unit] ~= nil then
		return M.unitLevels[unit]
	end
	return M.level
end
-- Experience on the bar (Hide Chat's Activity Feed): MOCK.xp.now of MOCK.xp.max.
M.xp = { now = 100, max = 1000 }
function UnitXP() return M.xp.now end
function UnitXPMax() return M.xp.max end
-- Rested experience (MOCK.xp.rested), the top level (MOCK.maxLevel), the watched faction (MOCK.watched,
-- an id in MOCK.factions) and a hunter's pet (MOCK.pet = { now, max }, its level MOCK.unitLevels.pet).
M.maxLevel = 60
function GetXPExhaustion() return M.xp.rested end
function GetMaxPlayerLevel() return M.maxLevel end
function IsXPUserDisabled() return false end
function HasPetUI() return M.pet ~= nil, M.pet ~= nil end
function GetPetExperience()
	if not M.pet then return 0, 0 end
	return M.pet.now, M.pet.max
end
C_SkillInfo = {}
function C_SkillInfo.GetSkillLineInfoByID(id)
	return M.skills[id] and { skillID = id, rank = M.skills[id] } or nil
end

-- The profession window: MOCK.tradeSkill = { skillLine = 165, recipes = { [spell] = learned },
-- linked = true for someone else's } while it's open.
C_TradeSkillUI = {}
function C_TradeSkillUI.GetBaseProfessionInfo()
	return M.tradeSkill and { professionID = M.tradeSkill.skillLine } or nil
end
function C_TradeSkillUI.GetRecipeInfo(spell)
	local learned = M.tradeSkill and M.tradeSkill.recipes[spell]
	if learned ~= nil then
		return { recipeID = spell, learned = learned }
	end
end
function C_TradeSkillUI.IsTradeSkillLinked() return M.tradeSkill ~= nil and M.tradeSkill.linked == true end
function C_TradeSkillUI.IsTradeSkillGuild() return false end
function IsShiftKeyDown() return M.shift end
-- The mouse buttons are up unless a test says one is held: MOCK.held = { LeftButton = true }.
function IsMouseButtonDown(button) return M.held ~= nil and M.held[button or "LeftButton"] == true end
function IsAltKeyDown() return M.alt end
function IsControlKeyDown() return M.ctrl end
function IsModifierKeyDown() return M.shift or M.alt or M.ctrl end
-- The game's modified clicks, as set by default: Shift links in chat.
function IsModifiedClick(action) return action == "CHATLINK" and M.shift == true end

function M.Enter(name, id)
	M.instance = { name = name, id = id }
	M.Fire("PLAYER_ENTERING_WORLD", false, false)
	M.Flush()
end

function M.Leave()
	M.instance = nil
	M.Fire("ZONE_CHANGED_NEW_AREA")
	M.Flush()
end

C_Spell = C_Spell or {}
function C_Spell.GetSpellInfo(spellID)
	if type(spellID) == "string" then
		-- (By name, as the game: the rank it casts by that name, here the highest known id.)
		local best
		for id, spell in pairs(M.spells) do
			if spell[1] == spellID and M.known[id] and (not best or id > best) then
				best = id
			end
		end
		spellID = best
	end
	local spell = spellID and M.spells[spellID]
	return spell and { name = spell[1], iconID = spell[2], spellID = spellID } or nil
end

C_SpellBook = C_SpellBook or {}
function C_SpellBook.IsSpellKnown(spellID) return M.known[spellID] == true end

C_QuestLog = {}
function C_QuestLog.IsQuestFlaggedCompleted(questID) return M.questsDone[questID] == true end
-- Your quest log, for listing it: MOCK.questLogList = { { questID, title }, ... }.
M.questLogList = {}
function C_QuestLog.GetNumQuestLogEntries() return #M.questLogList, #M.questLogList end
function C_QuestLog.GetInfo(index)
	local entry = M.questLogList[index]
	return entry and { questID = entry[1], title = entry[2], isHeader = false } or nil
end
function C_QuestLog.GetLogIndexForQuestID(questID) return M.questLog[questID] ~= nil and 1 or nil end
function C_QuestLog.IsComplete(questID) return M.questLog[questID] == true end
-- Quest links: the game only links a quest in your quest log (MOCK.questLog), and knows a
-- quest's title once it has its details, MOCK.questTitles[questID]; asking for them records it
-- in MOCK.questsRequested (a test then fires QUEST_DATA_LOAD_RESULT).
M.questTitles, M.questsRequested = {}, {}
function GetQuestLink(questID)
	return M.questLog[questID] ~= nil and ("|cffffff00|Hquest:%d:99|h[Logged %d]|h|r"):format(questID, questID) or nil
end
function C_QuestLog.GetTitleForQuestID(questID) return M.questTitles[questID] end
function C_QuestLog.RequestLoadQuestByID(questID) table.insert(M.questsRequested, questID) end

C_Map = {}
-- The map you're on: MOCK.map (none by default), and MOCK.mapParents[map] = the map it's part
-- of, for a cave or a floor inside a zone. Like WoW Forever's own map table (UiMap, build
-- 1.60.1.70009), the zones' maps are parts of Kalimdor (1414) or the Eastern Kingdoms (1415).
M.mapParents = {}
M.continents = { [1414] = "Kalimdor", [1415] = "Eastern Kingdoms" }
for _, map in ipairs({ 1411, 1412, 1413, 1438, 1439, 1440, 1441, 1442, 1443, 1444, 1445, 1446, 1447, 1448,
	1449, 1450, 1451, 1452, 1454, 1456, 1457, 2482, 2524, 2652 }) do
	M.mapParents[map] = 1414
end
for map = 1416, 1437 do
	M.mapParents[map] = 1415
end
for _, map in ipairs({ 1453, 1455, 1458, 2548 }) do
	M.mapParents[map] = 1415
end
M.mapParents[2521] = 947 -- Zephras Isle, on the Azeroth map but neither continent (build 1.60.1.70291)
function C_Map.GetBestMapForUnit(unit) return unit == "player" and M.map or nil end
-- A zone's size in yards: 6000 by 4000 for any map (MOCK.mapSizes[map] for one of its own).
M.mapSizes = {}
function C_Map.GetMapWorldSize(map)
	local size = M.mapSizes[map] or { 6000, 4000 }
	return size[1], size[2]
end
-- MOCK.noMapInfo[map]: a map the game doesn't have, as Forever has none of dungeons' insides.
M.noMapInfo = {}
-- MOCK.mapNames[mapID] names a map (a dungeon's floor, say); else it's "Map <ID>".
M.mapNames = {}
function C_Map.GetMapInfo(mapID)
	if type(mapID) == "number" and mapID > 0 and not M.noMapInfo[mapID] then
		local continent = M.continents[mapID]
		return {
			mapID = mapID, name = continent or M.mapNames[mapID] or "Map " .. mapID, mapType = continent and 2 or 3,
			parentMapID = continent and 947 or M.mapParents[mapID] or 0, flags = 0,
		}
	end
end
-- A zone map's art: one layer of 4 by 3 tiles, as the game's zone maps are, each tile a file
-- numbered after the map (map * 100 + its place, 1 to 12). MOCK.noMapArt[map] has none.
M.noMapArt = {}
function C_Map.GetMapArtLayers(mapID)
	if not M.noMapArt[mapID] then
		return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256, minScale = 1, maxScale = 1, additionalZoomSteps = 0 } }
	end
	return {}
end
function C_Map.GetMapArtLayerTextures(mapID, layer)
	local files = {}
	if not M.noMapArt[mapID] and layer == 1 then
		for index = 1, 12 do
			files[index] = mapID * 100 + index
		end
	end
	return files
end
-- The game's maps of dungeons, under a continent's: none, as Forever has none yet.
-- MOCK.dungeonMaps = { { mapID, name }, ... } gives it some (their art as any map's, above).
M.dungeonMaps = {}
function C_Map.GetMapChildrenInfo(mapID, mapType, allDescendants)
	local found = {}
	if mapType == Enum.UIMapType.Dungeon then
		for _, map in ipairs(M.dungeonMaps) do
			table.insert(found, { mapID = map[1], name = map[2], mapType = mapType, parentMapID = mapID })
		end
	end
	return found
end
function C_Map.GetMapGroupID(mapID) return nil end

-- Blizzard's Vector2D (Blizzard_SharedXML's Vector2D.lua): a point with x and y.
function CreateVector2D(x, y)
	return { x = x, y = y, GetXY = function(self) return self.x, self.y end }
end
-- A place in the world as a spot on a map. A continent's world map (0 the Eastern Kingdoms,
-- 1 Kalimdor) is its continent map (1415, 1414) squashed to 0 to 1, x from the world's Y and
-- y from its X as the game's maps run; asked for a zone's map instead, the spot is on that.
-- MOCK.zoneAt[continent map] is the zone GetMapInfoAtPosition finds, anywhere on it.
local WORLD_CONTINENTS = { [0] = 1415, [1] = 1414 }
M.zoneAt = {}
function C_Map.GetMapPosFromWorldPos(continentID, world, overrideMap)
	local map = overrideMap or WORLD_CONTINENTS[continentID]
	if not map then
		return nil
	end
	local x, y = (20000 - world.y) / 40000, (20000 - world.x) / 40000
	if overrideMap then
		x, y = x * 2 % 1, y * 2 % 1
	end
	return map, CreateVector2D(x, y)
end
function C_Map.GetMapInfoAtPosition(mapID, x, y)
	return M.zoneAt[mapID] and C_Map.GetMapInfo(M.zoneAt[mapID]) or nil
end
-- Moves you to another map, as the game does crossing into another zone.
function M.GoTo(mapID)
	M.map = mapID
	M.Fire("ZONE_CHANGED_NEW_AREA")
	M.Flush()
end
function C_Map.CanSetUserWaypointOnMap(mapID) return not M.noPins[mapID] end
function C_Map.SetUserWaypoint(point) M.waypoint = point end
function C_Map.GetUserWaypoint() return M.waypoint end
function C_Map.ClearUserWaypoint() M.waypoint = nil end
UiMapPoint = {}
function UiMapPoint.CreateFromCoordinates(mapID, x, y) return { uiMapID = mapID, x = x, y = y, position = { x = x, y = y } } end
C_SuperTrack = {}
function C_SuperTrack.SetSuperTrackedUserWaypoint(tracked) M.superTracked = tracked end
function C_SuperTrack.SetSuperTrackedQuestID(questID) M.superTrackedQuest = questID end
function C_SuperTrack.IsSuperTrackingUserWaypoint() return M.superTracked == true end
-- What the marker on screen leads to: the pin while it's tracked, else a quest, if any.
function C_SuperTrack.GetHighestPrioritySuperTrackingType()
	if M.superTracked then
		return Enum.SuperTrackingType.UserWaypoint
	end
	return M.superTrackedQuest and Enum.SuperTrackingType.Quest or nil
end

---------------------------------------------------------------------------
-- The game's own windows. MOCK.opened lists what was opened, in order: "map <uiMapID>",
-- "quest log <quest ID>", "recipe <recipe ID>" (your profession window) or "inspect
-- <recipe ID>" (the recipe viewer). Like the client, none of them open in combat: they're
-- UI panels, which the game won't show for an add-on then (MOCK.blocked counts those).

M.opened = {}
M.blocked = 0
M.combat = false -- whether combat lockdown is on

function InCombatLockdown() return M.combat end

local function Open(what)
	if M.combat then
		M.blocked = M.blocked + 1
	else
		table.insert(M.opened, what)
	end
end

-- Blizzard_WorldMap. The world map is a canvas 1000 by 660 that data providers draw on, as
-- Blizzard's MapCanvasMixin has it: they're told when it shows, when its map changes, and when
-- it zooms (MOCK.ZoomMap).
function OpenWorldMap(mapID)
	Open("map " .. tostring(mapID))
	if not M.combat and mapID then
		WorldMapFrame:SetMapID(mapID)
		WorldMapFrame:Show()
	end
end

function Mixin(object, ...)
	for i = 1, select("#", ...) do
		for key, value in pairs((select(i, ...))) do
			object[key] = value
		end
	end
	return object
end
function CreateFromMixins(...) return Mixin({}, ...) end

MapCanvasDataProviderMixin = {}
function MapCanvasDataProviderMixin:OnAdded(owningMap) self.owningMap = owningMap end
function MapCanvasDataProviderMixin:GetMap() return self.owningMap end
function MapCanvasDataProviderMixin:RemoveAllData() end
function MapCanvasDataProviderMixin:RefreshAllData() end
function MapCanvasDataProviderMixin:OnMapChanged() self:RefreshAllData() end
function MapCanvasDataProviderMixin:OnCanvasScaleChanged() end

WorldMapFrame = CreateFrame("Frame", "WorldMapFrame", UIParent)
WorldMapFrame:Hide()
WorldMapFrame.providers, WorldMapFrame.scale = {}, 1
WorldMapFrame.canvas = CreateFrame("Frame", nil, WorldMapFrame)
WorldMapFrame.canvas:SetSize(1000, 660)
function WorldMapFrame:GetCanvas() return self.canvas end
function WorldMapFrame:GetMapID() return self.mapID end
function WorldMapFrame:GetCanvasScale() return self.scale end
-- The cursor on the map: MOCK.mapCursor = { x, y } from 0 to 1 while it's over the map itself
-- (not a pin), nil when it's elsewhere.
function WorldMapFrame:IsCanvasMouseFocus() return M.mapCursor ~= nil end
function WorldMapFrame:GetNormalizedCursorPosition()
	if M.mapCursor then
		return M.mapCursor[1], M.mapCursor[2]
	end
end
function WorldMapFrame:GetPinFrameLevelsManager()
	return { GetValidFrameLevel = function(_, kind) return kind == "PIN_FRAME_LEVEL_MAP_HIGHLIGHT" and 1200 or 1000 end }
end
-- Blizzard's MapCanvasMixin:AddCanvasClickHandler: a click on the map itself goes to the
-- handlers, highest priority first, until one takes it; MOCK.ClickMap(x, y, button) clicks there.
WorldMapFrame.clickHandlers = {}
function WorldMapFrame:AddCanvasClickHandler(handler, priority)
	table.insert(self.clickHandlers, { handler = handler, priority = priority or 0 })
	table.sort(self.clickHandlers, function(a, b) return a.priority > b.priority end)
end
function M.ClickMap(x, y, button)
	M.mapCursor = { x, y }
	for _, entry in ipairs(WorldMapFrame.clickHandlers) do
		if entry.handler(WorldMapFrame.canvas, button or "LeftButton", x, y) then
			return true
		end
	end
	return false
end
function WorldMapFrame:AddDataProvider(provider)
	self.providers[provider] = true
	provider:OnAdded(self)
end
function WorldMapFrame:SetMapID(mapID)
	self.mapID = mapID
	for provider in pairs(self.providers) do
		provider:OnMapChanged()
	end
end
WorldMapFrame:SetScript("OnShow", function(self)
	for provider in pairs(self.providers) do
		provider:RefreshAllData(true)
	end
end)
function M.ZoomMap(scale)
	WorldMapFrame.scale = scale
	for provider in pairs(WorldMapFrame.providers) do
		provider:OnCanvasScaleChanged()
	end
end
-- Blizzard_UIPanels_Game's quest log, on the map
function QuestMapFrame_OpenToQuestDetails(questID) Open("quest log " .. questID) end
-- Blizzard_FrameXMLUtil
ProfessionsUtil = {}
function ProfessionsUtil.OpenProfessionFrameToRecipe(recipeID)
	Open("recipe " .. recipeID)
	return not M.combat
end
-- The recipe viewer is in Blizzard_Professions, which loads when first needed: in the client
-- Professions is nil until then.
local professionsLoaded = false
function ProfessionsFrame_LoadUI()
	professionsLoaded = true
	return true
end
Professions = {}
function Professions.InspectRecipe(recipeID)
	assert(professionsLoaded, "attempt to index global 'Professions' (a nil value): Blizzard_Professions isn't loaded")
	Open("inspect " .. recipeID)
end

-- Combat starts with PLAYER_REGEN_DISABLED, before the lockdown does, and ends with the
-- lockdown lifted, then PLAYER_REGEN_ENABLED.
function M.EnterCombat()
	M.Fire("PLAYER_REGEN_DISABLED")
	M.combat = true
	M.Flush()
end

function M.LeaveCombat()
	M.combat = false
	M.Fire("PLAYER_REGEN_ENABLED")
	M.Flush()
end

function M.Target(guid)
	M.units.target = guid
	M.Fire("PLAYER_TARGET_CHANGED")
	M.Flush()
end

function M.BossGUID(npcID)
	return ("Creature-0-1-36-1-%d-0000ABCDEF"):format(npcID)
end

-- Creatures around you: MOCK.classifications[unit] ("rare", "rareelite", "elite"; "normal"
-- by default) and the raid markers on units, MOCK.raidTargets[unit].
M.classifications, M.raidTargets = {}, {}
function UnitClassification(unit) return M.classifications[unit] or "normal" end
function UnitExists(unit) return M.units[unit] ~= nil end
-- Who you could attack, and who is in a fight: MOCK.hostile[unit], MOCK.fighting[unit].
M.hostile, M.fighting = {}, {}
function UnitCanAttack(_, unit) return M.hostile[unit] == true end
function UnitAffectingCombat(unit) return M.fighting[unit] == true end
function GetRaidTargetIndex(unit) return M.raidTargets[unit] end
-- Casts: MOCK.casting[unit] = { name, texture, startMS, endMS, notInterruptible, spellID } and
-- MOCK.channeling[unit] the same; MOCK.latency in ms (GetNetStats).
M.casting, M.channeling, M.latency = {}, {}, 0
function UnitCastingInfo(unit)
	local c = M.casting[unit]
	if c then
		return c[1], c[1], c[2], c[3], c[4], false, 1, c[5] or false, c[6]
	end
end
function UnitChannelInfo(unit)
	local c = M.channeling[unit]
	if c then
		return c[1], c[1], c[2], c[3], c[4], false, c[5] or false, c[6]
	end
end
function GetNetStats() return 0, 0, M.latency, M.latency end
function SetRaidTarget(unit, index) M.raidTargets[unit] = index ~= 0 and index or nil end
-- Which add-on set a global (MOCK.globalOwners[name] = add-on): the game's issecurevariable.
M.globalOwners = {}
function issecurevariable(t, name)
	if name == nil then name = t end
	local owner = M.globalOwners[name]
	return owner == nil, owner
end
function IsInInstance()
	return M.instance ~= nil, M.instance and (M.instance.type or "party") or "none"
end

-- A creature's nameplate coming into view, as nameplateN.
M.nameplates = 0
function M.Nameplate(guid, name, classification)
	M.nameplates = M.nameplates + 1
	local unit = "nameplate" .. M.nameplates
	M.units[unit], M.unitNames[unit], M.classifications[unit] = guid, name, classification
	M.Fire("NAME_PLATE_UNIT_ADDED", unit)
	M.Flush()
	return unit
end

-- The minimap's markers for rares and the like: MOCK.vignettes[vignette GUID] = its info
-- ({ vignetteGUID, objectGUID, name, onMinimap, isDead }).
M.vignettes = {}
C_VignetteInfo = {}
function C_VignetteInfo.GetVignettes()
	local list = {}
	for guid in pairs(M.vignettes) do
		table.insert(list, guid)
	end
	table.sort(list)
	return list
end
function C_VignetteInfo.GetVignetteInfo(guid) return M.vignettes[guid] end

---------------------------------------------------------------------------
-- Loot

function GetLootSlotLink(slot) return M.lootSlots[slot] end
function GetNumLootItems() return #M.lootSlots end
-- Where a loot slot's item came from: the corpse's GUID, as MOCK.OpenLoot was given it, or nil
-- (Hitlist then goes by your dead target).
M.lootSources = {}
function GetLootSourceInfo(slot) return M.lootSources[slot] end

-- Units you see, for what Hitlist learns (Core/Learn.lua): MOCK.unitNames[unit] and
-- MOCK.dead[unit]; your spot on the map, MOCK.position = { x, y } from 0 to 1.
M.unitNames, M.dead, M.position = {}, {}, nil
function UnitName(unit) return M.unitNames[unit] end
function UnitIsDead(unit) return M.dead[unit] == true end
function C_Map.GetPlayerMapPosition(map, unit)
	return M.position and unit == "player" and { x = M.position[1], y = M.position[2] } or nil
end

-- A vendor's window: MOCK.OpenVendor(npcID, name, links).
M.vendorLinks = {}
function GetMerchantNumItems() return #M.vendorLinks end
function GetMerchantItemLink(index) return M.vendorLinks[index] end
function M.OpenVendor(npcID, name, links)
	M.units.npc, M.unitNames.npc = M.BossGUID(npcID), name
	M.vendorLinks = links
	M.Fire("MERCHANT_SHOW")
	M.Flush()
end

-- A quest window: MOCK.ShowQuest(event, questID, title, npcID, rewards, choices), event being
-- QUEST_DETAIL (taking it) or QUEST_COMPLETE (handing it in).
M.questWindow = { rewards = {}, choices = {} }
function GetQuestID() return M.questWindow.id or 0 end
function GetTitleText() return M.questWindow.title end
function GetNumQuestRewards() return #M.questWindow.rewards end
function GetNumQuestChoices() return #M.questWindow.choices end
function GetQuestItemLink(kind, index)
	return (kind == "choice" and M.questWindow.choices or M.questWindow.rewards)[index]
end
-- The quest window's rewards: a button for each one you choose between, kept and used again
-- for the next quest, as the client's are.
QuestInfoRewardsFrame = CreateFrame("Frame", "QuestInfoRewardsFrame", UIParent)
QuestInfoRewardsFrame.RewardButtons = {}
function M.ShowQuest(event, questID, title, npcID, rewards, choices)
	M.questWindow = { id = questID, title = title, rewards = rewards or {}, choices = choices or {} }
	M.units.npc, M.unitNames.npc = M.BossGUID(npcID), nil
	local buttons = QuestInfoRewardsFrame.RewardButtons
	for index = 1, math.max(#buttons, #M.questWindow.choices) do
		if not buttons[index] then
			buttons[index] = CreateFrame("Button", nil, QuestInfoRewardsFrame)
			buttons[index]:SetSize(147, 41)
		end
		local button = buttons[index]
		button.type, button.objectType, button.id = "choice", "item", index
		function button.GetID(self) return self.id end
		button:SetShown(index <= #M.questWindow.choices)
	end
	M.Fire(event)
	M.Flush()
end
function GetLootRollItemLink(rollID) return M.rollLinks[rollID] end
function GetLootRollItemInfo(rollID) return 134400, M.rollNames[rollID] end

LootFrame = CreateFrame("Frame", "LootFrame", UIParent)
LootFrame:Hide()
LootFrame.rows = {}
LootFrame.ScrollBox = {}
function LootFrame.ScrollBox.ForEachFrame(_, fn)
	for _, row in ipairs(LootFrame.rows) do
		fn(row)
	end
end

-- Opens the loot window with one row per link; sources, the corpse each came from, by slot.
function M.OpenLoot(links, sources)
	wipe(M.lootSources)
	for slot, guid in pairs(sources or {}) do
		M.lootSources[slot] = guid
	end
	wipe(M.lootSlots)
	wipe(LootFrame.rows)
	for slot, link in ipairs(links) do
		M.lootSlots[slot] = link
		local row = CreateFrame("Button", nil, LootFrame)
		row.slot = slot
		function row.GetSlotIndex(self) return self.slot end
		LootFrame.rows[slot] = row
	end
	LootFrame:Show()
	M.Fire("LOOT_OPENED", false)
	M.Flush()
end

for i = 1, 4 do
	CreateFrame("Frame", "GroupLootFrame" .. i, UIParent):Hide()
end
function GroupLootContainer_AddFrame() end

-- Starts a Need/Greed roll in the first free popup.
function M.StartRoll(rollID, link, name)
	M.rollLinks[rollID], M.rollNames[rollID] = link, name
	for i = 1, 4 do
		local frame = _G["GroupLootFrame" .. i]
		if not frame:IsShown() then
			frame.rollID = rollID
			frame:Show()
			GroupLootContainer_AddFrame(nil, frame)
			break
		end
	end
	M.Fire("START_LOOT_ROLL", rollID, 60)
	M.Flush()
end

---------------------------------------------------------------------------
-- Tooltips: post-calls run whenever a tooltip is set, like the real TooltipDataProcessor.

Enum = {
	TooltipDataType = { Item = 0, Unit = 2 },
	UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6 },
	ItemBind = { None = 0, OnAcquire = 1, OnEquip = 2, OnUse = 3, Quest = 4 },
	SuperTrackingType = { Quest = 0, UserWaypoint = 1, Corpse = 2, Scenario = 3, Content = 4, PartyMember = 5, MapPin = 6, Vignette = 7 },
}
M.postCalls = {}
TooltipDataProcessor = {}
function TooltipDataProcessor.AddTooltipPostCall(dataType, fn)
	M.postCalls[dataType] = M.postCalls[dataType] or {}
	table.insert(M.postCalls[dataType], fn)
end

local Tooltip = {}
Tooltip.__index = Tooltip
function M.NewTooltip(name) return setmetatable({ name = name, lines = {} }, Tooltip) end
function M.RunPostCalls(tooltip, dataType, data)
	for _, fn in ipairs(M.postCalls[dataType] or {}) do
		fn(tooltip, data)
	end
end
function Tooltip:GetName() return self.name end
function Tooltip:SetOwner(owner) self.owner = owner wipe(self.lines) self.unit = nil self.shown = false end
function Tooltip:GetOwner() return self.owner end
function Tooltip:SetText(text) wipe(self.lines) table.insert(self.lines, text) self.itemID = nil end
function Tooltip:AddLine(text) table.insert(self.lines, text) end
function Tooltip:NumLines() return #self.lines end
function Tooltip:AddDoubleLine(left, right) table.insert(self.lines, left .. " | " .. right) end
-- (GameTooltip runs scripts hooked on its showing and hiding, like a frame: the Target Tooltip
-- steps aside while it shows the target.)
function Tooltip:HookScript(script, fn)
	self.scripts = self.scripts or {}
	local original = self.scripts[script]
	self.scripts[script] = function(...)
		if original then original(...) end
		fn(...)
	end
end
function Tooltip:Show()
	local was = self.shown
	self.shown = true
	if not was and self.scripts and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function Tooltip:Hide()
	local was = self.shown
	self.shown = false
	if was and self.scripts and self.scripts.OnHide then self.scripts.OnHide(self) end
end
-- The unit it shows: MOCK.ShowUnitTooltip(unit) (the crosshair on it), GameTooltip:Hide() to let go.
function Tooltip:SetUnit(unit) wipe(self.lines) self.unit = unit table.insert(self.lines, M.unitNames and M.unitNames[unit] or unit) end
function Tooltip:GetUnit() if self.unit then return M.unitNames and M.unitNames[self.unit], self.unit end end
function M.ShowUnitTooltip(unit)
	GameTooltip:SetOwner(UIParent)
	GameTooltip:SetUnit(unit)
	GameTooltip:Show()
	M.Flush()
end
function Tooltip:IsShown() return self.shown end
function Tooltip:SetItemByID(itemID)
	self.itemID = itemID
	M.RunPostCalls(self, Enum.TooltipDataType.Item, { id = itemID })
end
function Tooltip:SetSpellByID(spellID)
	wipe(self.lines)
	self.spellID = spellID
	local spell = M.spells and M.spells[spellID]
	table.insert(self.lines, spell and spell[1] or tostring(spellID))
	-- (A spell's own lines under its name; MOCK.spellNameOnly[id]: the name alone, as Attack's.)
	if not (M.spellNameOnly and M.spellNameOnly[spellID]) then
		table.insert(self.lines, "(the spell's lines)")
	end
	local right = _G[self.name .. "TextRight1"]
	if right then right:SetText("") right:Hide() end -- (the game clears its lines for each new one)
end
function Tooltip:Text() return table.concat(self.lines, "\n") end
GameTooltip = M.NewTooltip("GameTooltip")
GameTooltipTextRight1 = UIParent:CreateFontString(nil, "OVERLAY") -- (the name line's right side)
function GameTooltip_Hide() GameTooltip:Hide() end
-- The game's default tooltip spot (bottom right, above the bags), counted in MOCK.defaultAnchored.
M.defaultAnchored = 0
function GameTooltip_SetDefaultAnchor(tooltip, parent)
	tooltip:SetOwner(parent, "ANCHOR_NONE")
	tooltip:ClearAllPoints()
	tooltip:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -13, 70)
	M.defaultAnchored = M.defaultAnchored + 1
end
-- A tooltip of the add-on's own (GameTooltipTemplate): a frame with GameTooltip's ways, its
-- first lines and its health bar named after it.
function M.TEMPLATES.GameTooltipTemplate(frame)
	frame.lines = {}
	for _, method in ipairs({ "SetOwner", "GetOwner", "SetText", "AddLine", "AddDoubleLine", "SetUnit", "GetUnit", "Text", "SetSpellByID", "SetItemByID" }) do
		frame[method] = Tooltip[method]
	end
	local name = frame.name
	frame.StatusBar = CreateFrame("StatusBar", name and name .. "StatusBar", frame)
	if name then
		_G[name .. "TextLeft1"] = frame:CreateFontString(nil, "ARTWORK")
		_G[name .. "TextRight1"] = frame:CreateFontString(nil, "ARTWORK")
	end
end
-- One unit the same as another (MOCK.units holds each one's GUID); in a vehicle: MOCK.vehicle.
function UnitIsUnit(a, b) return M.units[a] ~= nil and M.units[a] == M.units[b] end
function UnitInVehicle(unit) return unit == "player" and M.vehicle == true end

---------------------------------------------------------------------------
-- Chat links: Shift-clicks go through ChatFrameUtil.InsertLink, whose old name is an alias.

M.inserted = {}
ChatFrameUtil = {}
function ChatFrameUtil.InsertLink(link)
	table.insert(M.inserted, link)
	return false
end
ChatEdit_InsertLink = ChatFrameUtil.InsertLink
-- The chat box: open (MOCK.chatOpen) takes the link where you're typing; shut, OpenChat opens
-- it with the text, recorded in MOCK.chatOpened.
M.chatOpened = {}
function ChatFrameUtil.GetActiveWindow() return M.chatOpen and {} or nil end
function ChatFrameUtil.OpenChat(text) table.insert(M.chatOpened, text) end
function HandleModifiedItemClick(link)
	return M.shift and ChatFrameUtil.InsertLink(link)
end

---------------------------------------------------------------------------
-- Right-click menus: MOCK.menu holds the last one (its first title, every title, and its
-- buttons and radio choices in order); MOCK.ChooseMenu picks one. Like the client's, a
-- button can be turned off (SetEnabled), and then can't be picked, and given a tooltip.

-- A button with entries of its own is a submenu: MOCK.ChooseMenu("Slot", "Neck") opens it and
-- picks in it. Checkboxes are there too, like radios, with whether they're checked.
local function Description(menu, list)
	local description = {}
	function description.CreateTitle(_, text)
		menu.title = menu.title or text
		table.insert(menu.titles, text)
	end
	local function Element(button)
		table.insert(list, button)
		button.buttons = {}
		local element = Description(menu, button.buttons)
		function element.SetEnabled(_, enabled) button.disabled = not enabled end
		function element.SetTooltip(_, tooltip) button.tooltip = tooltip end
		function element.SetResponse(_, response) button.response = response end
		return element
	end
	function description.CreateButton(_, text, fn)
		return Element({ text = text, fn = fn })
	end
	function description.CreateRadio(_, text, isSelected, setSelected, data)
		return Element({ text = text, radio = true, selected = isSelected(data), fn = function() setSelected(data) end })
	end
	function description.CreateCheckbox(_, text, isSelected, setSelected, data)
		return Element({ text = text, checkbox = true, selected = isSelected(data), fn = function() setSelected(data) end })
	end
	function description.CreateDivider() end
	function description.SetTag(_, tag) menu.tag = tag end
	return description
end

local function OpenMenu(owner, generator)
	local menu = { owner = owner, titles = {}, buttons = {} }
	generator(owner, Description(menu, menu.buttons))
	M.menu = menu
	return menu
end

MenuUtil = {}
function MenuUtil.CreateContextMenu(owner, generator)
	OpenMenu(owner, generator)
end
MenuResponse = { Open = 1, Refresh = 2, Close = 3, CloseAll = 4 }

-- Picks an entry by its text; more texts go down through submenus.
function M.ChooseMenu(...)
	local list, path = M.menu and M.menu.buttons or {}, { ... }
	for depth, text in ipairs(path) do
		local found
		for _, button in ipairs(list) do
			if button.text == text and not button.disabled then
				found = button
				break
			end
		end
		if not found then
			return false
		elseif depth == #path then
			found.fn()
			M.Flush()
			return true
		end
		list = found.buttons
	end
	return false
end

-- An entry of the menu by its texts, as M.ChooseMenu finds it: its text, radio or checkbox,
-- selected, disabled, and its own entries.
function M.MenuEntry(...)
	local list, found = M.menu and M.menu.buttons or {}, nil
	for _, text in ipairs({ ... }) do
		found = nil
		for _, button in ipairs(list) do
			if button.text == text then
				found = button
				break
			end
		end
		if not found then
			return nil
		end
		list = found.buttons
	end
	return found
end

-- Blizzard's dropdown buttons (Blizzard_Menu's DropdownButtonMixin): SetupMenu keeps the
-- generator, and a click opens the menu it makes, made again each time as in the client,
-- then tells those registered for OnMenuOpen. MOCK.OpenDropdown(button) does that. The
-- filter style's text (DropdownTextMixin) starts as FILTER, and the button fits it.
FILTER = "Filter"
DropdownButtonMixin = { Event = { OnUpdate = "OnUpdate", OnMenuOpen = "OnMenuOpen", OnMenuClose = "OnMenuClose" } }
local function Dropdown(frame)
	frame.Text = frame:CreateFontString()
	frame.callbacks = {}
	function frame:SetText(text)
		self.text = text
		self.Text:SetText(text)
		self:SetWidth(#text * 7 + 60)
	end
	function frame:GetText() return self.text end
	function frame:RegisterCallback(event, fn, owner)
		table.insert(self.callbacks, { event = event, fn = fn, owner = owner })
	end
	function frame:SetupMenu(generator) self.menuGenerator = generator end
	function frame:GenerateMenu() end
	function frame:SetDefaultCallback(fn) self.defaultCallback = fn end
	function frame:SetIsDefaultCallback(fn) self.isDefaultCallback = fn end
	function frame:CloseMenu() end
	frame:SetHeight(22)
	frame:SetText(FILTER)
end
TEMPLATES.WowStyle1FilterDropdownTemplate = Dropdown

-- The game's prompt in a hint row (inputprompts.xml InputPromptOneIconWithTextTemplate, InputPromptMixin
-- in inputprompts.lua): a 24 glyph, 4, the words; SetPromptText sizes it to them.
function TEMPLATES.InputPromptOneIconWithTextTemplate(frame)
	frame:SetSize(24, 24)
	frame.InputIcon1 = CreateFrame("Frame", nil, frame)
	frame.InputIcon1:SetSize(24, 24)
	frame.InputIcon1:SetPoint("TOPLEFT")
	frame.InputIcons = { frame.InputIcon1 }
	frame.ControlDescText = CreateFrame("Frame", nil, frame)
	frame.ControlDescText:SetPoint("LEFT", frame.InputIcon1, "RIGHT", 4, 0)
	frame.ControlDescText.FontString = frame.ControlDescText:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	function frame:SetPromptInputIconKey(index, key) self.InputIcons[index].mappedButtonKey = key end
	function frame:SetPromptText(text)
		self.ControlDescText.FontString:SetText(text)
		local width = #(text or "") * 7
		self.ControlDescText:SetSize(width, 12)
		self:SetSize(24 + 4 + width, 24)
	end
	function frame:EnablePrompt() self.ControlDescText:SetAlpha(1) end
	function frame:DisablePrompt() self.ControlDescText:SetAlpha(0.5) end
	function frame:EnableOrDisablePrompt(on) if on then self:EnablePrompt() else self:DisablePrompt() end end
end

-- The game's icon picker (IconSelectorPopupFrameTemplate, SharedUIPanelTemplates): its parts
-- that an addon fills in, and its mixin's methods, as in the client. Like the template's
-- method= in the client, its OnShow and OnHide scripts are the mixin's own, bound when the
-- frame is made: setting frame.OnShow afterwards changes nothing (an addon must SetScript).
-- Okay and Cancel call frame:OkayButton_OnClick() and the like when clicked, as its OnLoad does. The icons
-- are MOCK.icons. MOCK.PickIcon(picker, index) clicks one in its grid.
M.icons = { "Interface\\Icons\\INV_Misc_QuestionMark", 134400, 135274, 132089, "Interface\\Icons\\INV_Misc_Note_01" }
IconDataProviderExtraType = { None = 1 }
IconDataProviderMixin = {}
function IconDataProviderMixin:Init() self.released = false end
function IconDataProviderMixin:GetNumIcons() return #M.icons end
function IconDataProviderMixin:GetIconByIndex(index) return M.icons[index] end
function IconDataProviderMixin:GetIndexOfIcon(icon)
	for index, each in ipairs(M.icons) do
		if each == icon then
			return index
		end
	end
end
function IconDataProviderMixin:SetIconTypes() end
function IconDataProviderMixin:Release() self.released = true end
function CreateAndInitFromMixin(mixin, ...)
	local object = Mixin({}, mixin)
	object:Init(...)
	return object
end
function GenerateClosure(fn, ...)
	local bound = { ... }
	return function(...) return fn(unpack(bound), ...) end
end
IconSelectorPopupFrameIconFilterTypes = { All = 1, Spell = 2, Item = 3 }
IconSelectorPopupFrameTemplateMixin = {}
function IconSelectorPopupFrameTemplateMixin:OnShow() self.shownCount = (self.shownCount or 0) + 1 end
function IconSelectorPopupFrameTemplateMixin:OnHide() end
function IconSelectorPopupFrameTemplateMixin:OkayButton_OnClick() self:Hide() end
function IconSelectorPopupFrameTemplateMixin:CancelButton_OnClick() self:Hide() end
function IconSelectorPopupFrameTemplateMixin:SetIconFilter(filter) self.iconFilter = filter end
function IconSelectorPopupFrameTemplateMixin:GetIconByIndex(index) return self.iconDataProvider:GetIconByIndex(index) end
function IconSelectorPopupFrameTemplateMixin:GetIndexOfIcon(icon) return self.iconDataProvider:GetIndexOfIcon(icon) end
function IconSelectorPopupFrameTemplateMixin:GetNumIcons() return self.iconDataProvider:GetNumIcons() end
function IconSelectorPopupFrameTemplateMixin:GetSelectedIndex() return self.IconSelector.selectedIndex end
function IconSelectorPopupFrameTemplateMixin:SetSelectedIconText() end
function TEMPLATES.IconSelectorPopupFrameTemplate(frame)
	Mixin(frame, IconSelectorPopupFrameTemplateMixin)
	frame:SetSize(525, 495)
	local border = CreateFrame("Frame", nil, frame)
	frame.BorderBox = border
	border.EditBoxHeaderText = frame:CreateFontString()
	border.IconSelectorEditBox = CreateFrame("EditBox", nil, border)
	function border.IconSelectorEditBox:OnTextChanged() end
	border.SelectedIconArea = CreateFrame("Frame", nil, border)
	local selected = CreateFrame("Button", nil, border.SelectedIconArea)
	border.SelectedIconArea.SelectedIconButton = selected
	function selected:SetIconTexture(icon) self.icon = icon end
	function selected:GetIconTexture() return self.icon end
	border.OkayButton = CreateFrame("Button", nil, border)
	border.OkayButton:SetScript("OnClick", function() frame:OkayButton_OnClick() end)
	border.CancelButton = CreateFrame("Button", nil, border)
	border.CancelButton:SetScript("OnClick", function() frame:CancelButton_OnClick() end)
	local grid = CreateFrame("Frame", nil, frame)
	frame.IconSelector = grid
	function grid:SetSelectedIndex(index) self.selectedIndex = index end
	function grid:SetSelectedCallback(fn) self.selectedCallback = fn end
	function grid:SetSelectionsDataProvider(get, count) self.getSelection, self.getCount = get, count end
	function grid:ScrollToSelectedIndex() end
	frame:SetScript("OnShow", IconSelectorPopupFrameTemplateMixin.OnShow)
	frame:SetScript("OnHide", IconSelectorPopupFrameTemplateMixin.OnHide)
end
function M.PickIcon(picker, index)
	local grid = picker.IconSelector
	grid.selectedIndex = index
	grid.selectedCallback(index, grid.getSelection(index))
end

function M.OpenDropdown(frame)
	local menu = OpenMenu(frame, frame.menuGenerator)
	for _, callback in ipairs(frame.callbacks) do
		if callback.event == DropdownButtonMixin.Event.OnMenuOpen then
			callback.fn(callback.owner, frame)
		end
	end
	M.Flush()
	return menu
end

---------------------------------------------------------------------------
-- The game's functions refuse nil for arguments they need, like its widgets do:
-- C_Item.IsItemDataCachedByID(nil) stops with "bad argument #1". tests/widget_api.lua lists
-- them, from Blizzard's documentation, and every stand-in above refuses the same. This
-- comes last, once they're all defined.

local function StrictFunction(name, fn, arguments)
	return function(...)
		for index, argument in ipairs(arguments) do
			if argument:sub(-1) == "!" and (select(index, ...)) == nil then
				local usage = table.concat(arguments, ", "):gsub("!", "")
				error(("bad argument #%d to '%s' (Usage: %s(%s))"):format(index, name, name, usage), 2)
			end
		end
		return fn(...)
	end
end

-- Except issecretvalue, which the documentation says needs a value but the client takes nil
-- for: Blizzard's own SecureArray:Insert asks it about an index that's nil by default.
local TAKES_NIL = { issecretvalue = true }

for name, arguments in pairs(WIDGET_API.functions) do
	if TAKES_NIL[name] then
		arguments = {}
	end
	local namespace, method = name:match("^([%w_]+)%.([%w_]+)$")
	local owner, key = _G, name
	if namespace then
		owner, key = _G[namespace], method
	end
	if type(owner) == "table" and type(rawget(owner, key)) == "function" then
		owner[key] = StrictFunction(name, owner[key], arguments)
	end
end

-- The game's Settings API (Blizzard_Settings_Shared), as much as an add-on's own page uses:
-- a vertical category, add-on settings that read and write a key of a saved table, checkboxes
-- and sliders on it, and opening the options to it. MOCK.settingsCategories holds what was
-- registered; MOCK.openedCategory the ID the options opened to; a setting's SetValue calls its
-- callback, as the game's does when you click it.
M.settingsCategories, M.openedCategory = {}, nil
local nextCategory = 100
Settings = { VarType = { Boolean = "boolean", String = "string", Number = "number" } }
function Settings.RegisterVerticalLayoutCategory(name)
	nextCategory = nextCategory + 1
	local category = { name = name, id = nextCategory, controls = {}, settings = {} }
	function category:GetID() return self.id end
	function category:GetName() return self.name end
	return category, {}
end
function Settings.RegisterAddOnSetting(category, variable, key, tbl, varType, name, default)
	assert(type(tbl) == "table", "'variableTbl' argument must be a table.")
	assert(varType == "boolean" or varType == "number" or varType == "string", "a variable type")
	if tbl[key] == nil then
		tbl[key] = default
	end
	local setting = { variable = variable, key = key, tbl = tbl, varType = varType, name = name, default = default }
	function setting:GetValue() return self.tbl[self.key] end
	function setting:SetValue(value)
		self.tbl[self.key] = value
		if self.callback then
			self.callback(self, value)
		end
	end
	function setting:GetName() return self.name end
	function setting:GetVariableType() return self.varType end
	function setting:SetValueChangedCallback(callback) self.callback = callback end
	category.settings[variable] = setting
	return setting
end
function Settings.CreateCheckbox(category, setting, tooltip)
	assert(setting:GetVariableType() == "boolean")
	local control = { kind = "checkbox", setting = setting, tooltip = tooltip }
	table.insert(category.controls, control)
	return control
end
function Settings.CreateSliderOptions(minValue, maxValue, rate)
	local options = { minValue = minValue, maxValue = maxValue, steps = (maxValue - minValue) / rate, formatters = {} }
	function options:SetLabelFormatter(labelType, value) self.formatters[labelType] = value end
	return options
end
function Settings.CreateSlider(category, setting, options, tooltip)
	assert(setting:GetVariableType() == "number" and options ~= nil)
	local control = { kind = "slider", setting = setting, options = options, tooltip = tooltip }
	table.insert(category.controls, control)
	return control
end
function Settings.RegisterAddOnCategory(category)
	table.insert(M.settingsCategories, category)
end
function Settings.OpenToCategory(categoryID)
	assert(not InCombatLockdown(), "the options don't open in combat")
	M.openedCategory = categoryID
end
MinimalSliderWithSteppersMixin = { Label = { Left = 1, Right = 2, Top = 3, Min = 4, Max = 5 } }

---------------------------------------------------------------------------
-- Your character's numbers and talents, for the upgrade finder (Core/UpgradeGame.lua).
-- MOCK.numbers holds what the character sheet would say; MOCK.talents = { [name] = points }.
-- MOCK.hidden = true makes the numbers secret, as the game can in a fight.
M.numbers = {
	str = 92, agi = 40, sta = 146, int = 58, spi = 48, health = 2372, mana = 1415, armor = 2211,
	defense = 170, defenseMore = 1, block = 5.04, dodge = 4.18, parry = 5.04, crit = 4.1, spellCrit = 5.17,
	hit = 4, sp = 119, heal = 119, blockValue = 23, ap = 335, regen = 12, regenCasting = 0,
	-- One school with more spell damage and crit than the rest (the game's numbers for
	-- schools: holy 2, fire 3, nature 4, frost 5, shadow 6, arcane 7); ranged attack power
	-- and crit; and the form a druid would be in (5: Bear Form).
	spBySchool = { [7] = 140 }, spellCritBySchool = { [7] = 8.17 }, rap = 400, rangedCrit = 6.5, form = 5,
}
M.talents = {}
local STAT_KEYS = { "str", "agi", "sta", "int", "spi" }
local function Sheet(key)
	if M.hidden then
		return M.SECRET
	end
	return M.numbers[key]
end
function UnitStat(_, index) return Sheet(STAT_KEYS[index]), Sheet(STAT_KEYS[index]), 0, 0 end
function UnitArmor() return Sheet("armor"), Sheet("armor"), Sheet("armor"), 0, 0 end
function UnitHealthMax() return Sheet("health") end
-- Your health and mana right now: MOCK.vitals, or all of it. (Another unit's health: 900.)
M.vitals = {}
function UnitHealth(unit)
	if unit ~= "player" then
		return 900
	end
	return M.vitals.health or Sheet("health")
end
function UnitPower() return M.vitals.mana or Sheet("mana") end
-- The game's own damage meter, as an addon reads it once a fight is over: MOCK.meter holds
-- sessions (what GetAvailableCombatSessions lists), kinds[session][kind] (a session's
-- sources for a kind of number), spells[session .. ":" .. kind .. ":" .. guid] (a source's
-- spells), current[kind] (the fight going on) and available. In a fight it's secret.
M.meter = { sessions = {}, kinds = {}, spells = {}, available = true }
local NOTHING = { combatSources = {}, totalAmount = 0, maxAmount = 0 }
C_DamageMeter = {
	IsDamageMeterAvailable = function() return M.meter.available, "" end,
	GetAvailableCombatSessions = function() return M.meter.sessions end,
	GetCombatSessionFromID = function(session, kind)
		assert(not M.combat, "the damage meter is secret in a fight")
		return M.meter.kinds[session] and M.meter.kinds[session][kind] or NOTHING
	end,
	GetCombatSessionFromType = function(_, kind)
		assert(not M.combat, "the damage meter is secret in a fight")
		return M.meter.current and M.meter.current[kind] or NOTHING
	end,
	GetCombatSessionSourceFromID = function(session, kind, guid)
		return { combatSpells = M.meter.spells[session .. ":" .. kind .. ":" .. tostring(guid)] or {}, totalAmount = 0, maxAmount = 0 }
	end,
	GetCombatSessionSourceFromType = function(_, kind, guid)
		return { combatSpells = M.meter.spells["current:" .. kind .. ":" .. tostring(guid)] or {}, totalAmount = 0, maxAmount = 0 }
	end,
}
-- The buffs on the player, by name (M.auras): hidden with the rest of the sheet.
M.auras = {}
C_UnitAuras = {
	GetAuraDataByIndex = function(_, index)
		local name = M.auras[index]
		if not name then
			return nil
		end
		return { name = M.hidden and M.SECRET or name }
	end,
}
function UnitPowerMax() return Sheet("mana") end
function UnitDefenseSkill() return Sheet("defense"), Sheet("defenseMore") end
function UnitAttackPower() return Sheet("ap"), 0, 0 end
function GetBlockChance() return Sheet("block") end
function GetDodgeChance() return Sheet("dodge") end
function GetParryChance() return Sheet("parry") end
function GetCritChance() return Sheet("crit") end
local function BySchool(key, school, plain)
	local by = Sheet(key)
	return type(by) == "table" and by[school] or (type(by) == "table" or by == nil) and Sheet(plain) or by
end
function GetSpellCritChance(school) return BySchool("spellCritBySchool", school, "spellCrit") end
function GetHitModifier() return Sheet("hit") end
function GetSpellBonusDamage(school) return BySchool("spBySchool", school, "sp") end
function UnitRangedAttackPower() return Sheet("rap"), 0, 0 end
function GetRangedCritChance() return Sheet("rangedCrit") end
function GetShapeshiftFormID() return Sheet("form") end
function GetSpellBonusHealing() return Sheet("heal") end
function GetShieldBlock() return Sheet("blockValue") end
function GetManaRegen() return Sheet("regen"), Sheet("regenCasting") end
-- Talents the way Forever has them: a trait tree whose nodes' entries name a spell. Each
-- talent in MOCK.talents is one node; its spell's name is the talent's.
C_SpecializationInfo = C_SpecializationInfo or {}
function C_SpecializationInfo.GetActiveSpecGroup() return 1 end
function C_SpecializationInfo.GetCombatConfigIDForSpecGroup() return 700 end
local function TalentNames()
	local names = {}
	for name in pairs(M.talents) do
		names[#names + 1] = name
	end
	table.sort(names)
	return names
end
C_Traits = {}
function C_Traits.GetConfigInfo(config) return config == 700 and { ID = 700, treeIDs = { 9 } } or nil end
function C_Traits.GetTreeNodes(tree)
	local nodes = {}
	for index in ipairs(tree == 9 and TalentNames() or {}) do
		nodes[index] = index
	end
	return nodes
end
function C_Traits.GetNodeInfo(_, node)
	local name = TalentNames()[node]
	return name and { ID = node, activeRank = M.talents[name], maxRanks = 5, entryIDs = { node + 100 } } or nil
end
function C_Traits.GetEntryInfo(_, entry) return { definitionID = entry + 1000 } end
function C_Traits.GetDefinitionInfo(definition) return { spellID = 900000 + definition - 1100 } end
C_Spell = C_Spell or {}
local spellName = C_Spell.GetSpellName
function C_Spell.GetSpellName(spellID)
	if spellID > 900000 and spellID < 900100 then
		return TalentNames()[spellID - 900000]
	end
	if spellName then
		return spellName(spellID)
	end
	return M.spells[spellID] and M.spells[spellID][1] or nil -- (a spell's own name, as the game gives it)
end

-- The game's nameplate code, as far as a nameplate made by an addon meets it (Blizzard_NamePlates,
-- 1.60.1.71346: blizzard_nameplates.lua 1302854 NamePlateDriverMixin's size getters, blizzard_nameplatebase.lua
-- 7271844 NamePlateBaseMixin, blizzard_nameplateunitframe.lua 7271845 NamePlateUnitFrameMixin's explicit
-- values, the Options preview blizzard_settingsdefinitions_frame/nameplates.lua 7406654). Sizes are the
-- stand-in's own (110 x 45 at Size 2, a tenth more each step), not the game's sums.
-- MOCK.HideNamePlateCode(): the game's nameplate code isn't there.
M.namePlateDriverCalls = {}
NamePlateDriverFrame = CreateFrame("Frame", "NamePlateDriverFrame", UIParent)
NamePlateDriverFrame.scriptNamePlates = {}
function NamePlateDriverFrame:GetNamePlateScale(_style)
	local size = tonumber(GetCVar("nameplateSize")) or 2
	return { horizontal = 1 + (size - 2) * 0.1, vertical = 1 + (size - 2) * 0.1, classification = 1 }
end
function NamePlateDriverFrame:GetNamePlateWidth(_style, scale) return 110 * scale.horizontal end
function NamePlateDriverFrame:GetNamePlateHeight(_style, scale) return 45 * scale.vertical end
function NamePlateDriverFrame:RegisterScriptNamePlate(...) table.insert(M.namePlateDriverCalls, { "RegisterScriptNamePlate", ... }) end
function NamePlateDriverFrame:AcquireUnitFrame(...) table.insert(M.namePlateDriverCalls, { "AcquireUnitFrame", ... }) end
CVarCallbackRegistry = {}
function CVarCallbackRegistry:GetCVarNumberOrDefault(cvar) return tonumber(GetCVar(cvar)) end
Enum.NamePlateStyle = { Modern = 0, Thin = 1, Block = 2, Legacy = 3, CastFocus = 4 }
NamePlateBaseMixin = {}
function NamePlateBaseMixin:Init(unitFrameTemplate, driverFrame)
	self.unitFrameTemplate, self.driverFrame = unitFrameTemplate, driverFrame
end
function NamePlateBaseMixin:AcquireUnitFrame()
	self.UnitFrame = self.driverFrame:AcquireUnitFrame(self)
	self.UnitFrame:SetParent(self)
	self.UnitFrame:SetAllPoints(self)
	self.UnitFrame:SetNamePlateFrame(self)
end
function NamePlateBaseMixin:SetUnit(token)
	table.insert(M.namePlateDriverCalls, { "SetUnit", token })
	self.unitToken = self.explicitUnitToken or token
	self:ApplyFrameOptions()
	self.UnitFrame.unit = self.unitToken
end
function NamePlateBaseMixin:ClearUnit()
	self.unitToken = nil
	self.UnitFrame.unit = nil
	self.UnitFrame.cleared = (self.UnitFrame.cleared or 0) + 1
end
function NamePlateBaseMixin:ApplyFrameOptions()
	self.UnitFrame.frameOptions = self.explicitEnemyFrameOptions and "enemy" or "friendly"
end
local TEMPLATES = M.TEMPLATES
function TEMPLATES.NamePlateScriptBaseTemplate() end
function TEMPLATES.NamePlateUnitFrameTemplate(frame)
	frame.name = frame:CreateFontString(nil, "OVERLAY", "SystemFont_NamePlate")
	frame.HealthBarsContainer = CreateFrame("Frame", nil, frame)
	frame.HealthBarsContainer.healthBar = CreateFrame("StatusBar", nil, frame.HealthBarsContainer)
	frame.CastBarsContainer = CreateFrame("Frame", nil, frame)
	frame.CastBarsContainer.castBar = CreateFrame("StatusBar", nil, frame.CastBarsContainer)
	function frame.CastBarsContainer.castBar:SimulateCast(data) self.simulated = data end
	frame.AurasFrame = CreateFrame("Frame", nil, frame)
	function frame.AurasFrame:SetActive(on) self.active = on end
	function frame.AurasFrame:RefreshExplicitAuras() self.refreshed = (self.refreshed or 0) + 1 end
	function frame.AurasFrame:SetExplicitValues(values) self.values = values end
	frame.ClassificationFrame = CreateFrame("Frame", nil, frame)
	function frame.ClassificationFrame:SetExplicitValues(values) self.classification = values.classification end
	function frame:SetNamePlateFrame(plate) self.namePlateFrame = plate end
	function frame:IsPlayer() return self.isPlayer == true end
	function frame:IsFriend() return self.isFriend == true end
	function frame:IsSimplified() return false end
	function frame:SetExplicitValues(values)
		self.explicitIsPlayer, self.explicitIsFriend = values.isPlayer, values.isFriend
		self.explicitIsMinion, self.explicitIsMinusMob = values.isMinion, values.isMinusMob
		self.explicitThreatSituation, self.explicitAggroFlash = values.threatSituation, values.aggroFlash
		self.isPlayer = values.isPlayer == true
		self.isFriend = values.isFriend == true
		if self.UpdateNameOverride then
			self:UpdateNameOverride()
		end
		self.AurasFrame:SetExplicitValues(values)
		self.ClassificationFrame:SetExplicitValues(values)
	end
end
-- The game's priority table and aura order (tableutil.lua, aurautil.lua), as the Options preview fills
-- its made-up auras: here a plain table.
TableUtil = { Constants = { AssociativePriorityTable = true } }
function TableUtil.CreatePriorityTable() return {} end
AuraUtil = {}
function AuraUtil.DefaultAuraCompare(a, b) return a.auraInstanceID < b.auraInstanceID end
function M.HideNamePlateCode()
	NamePlateBaseMixin, NamePlateDriverFrame = nil, nil
end
