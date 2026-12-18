-- The pieces Edit Mode (UI/EditMode.lua) can move: FamiliarPad's own (its bar, its rings) and the
-- game's (Player Frame, Target Frame, Minimap...). Every place is the piece's middle, counted
-- from the middle of the screen in the screen's own units, as the game's Edit Mode counts.
--
-- FamiliarPad's pieces keep their place in FamiliarPadDB.layout and can also be sized, shown only in
-- or out of a fight, hidden and locked.
--
-- The game's pieces are moved where the game's Edit Mode keeps them: in the game's own layout
-- (C_EditMode.GetLayouts / SaveLayouts), so they stay put with FamiliarPad turned off and the
-- game's Edit Mode shows the same places. When the layout in use is one of the game's
-- presets (which can't be changed), FamiliarPad saves a copy named "FamiliarPad" and uses that, as
-- the game asks for a new layout when a preset is changed. FamiliarPad never calls the game's
-- Edit Mode window's own functions (that would taint it); only C_EditMode. Size and the
-- game's other piece settings stay in the game's Edit Mode.

local _, ns = ...

ns.defaults.layout = {
	ring = nil, -- { x, y }: where rings open; nil = the middle of the screen
	ringScale = 1,
	mainMenu = nil, -- { x, y }: where the Main Menu opens, its own place (the author, 11 Dec); nil = the middle
	mainMenuScale = 1,
	locked = {}, -- piece id -> true: Edit Mode won't pick it up
	snap = true, -- Edit Mode lines pieces up with each other and the middle of the screen
	grid = false, -- Show Grid: lines across the screen while Edit Mode is open (the author, 8 Dec)
	gridSize = 40, -- the grid's spacing, in screen units; with Snap on, pieces snap to it too
	speed = "normal", -- Move Speed: how fast {lstick} slides a piece ("slow", "normal", "fast")
	prompts = true, -- Edit Mode's head and prompts shown ({lb} hides and shows them, board EditModeLook)
	window = 1, -- Window Size: FamiliarPad's window, as a share of its own size (it still fits the screen)
}

local LAYOUT_NAME = "FamiliarPad"
local OLD_LAYOUT_NAME = "Padline" -- (the add-on's name before FamiliarPad: OLD_NAME_OK)

local function UIParentMiddle()
	local width, height = UIParent:GetWidth(), UIParent:GetHeight()
	return width / 2, height / 2
end

-- A frame's middle, from the middle of the screen, in UIParent's units.
function ns.MiddleOf(frame)
	local x, y = frame:GetCenter()
	if not x then
		return 0, 0
	end
	local ratio = (frame:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
	local cx, cy = UIParentMiddle()
	return x * ratio - cx, y * ratio - cy
end

-- A hidden frame's middle (the Target Frame with no target), worked out from its one anchor: the game
-- doesn't lay a hidden frame out again (Controller Forever, its Edit Layout: "a box hung on it stays where it
-- was"), so its own middle may be from before it was last moved. A shown frame's is ns.MiddleOf.
local SIDE = { TOPLEFT = { -1, 1 }, TOP = { 0, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { -1, 0 }, CENTER = { 0, 0 },
	RIGHT = { 1, 0 }, BOTTOMLEFT = { -1, -1 }, BOTTOM = { 0, -1 }, BOTTOMRIGHT = { 1, -1 } }
function ns.AnchoredMiddle(frame)
	if frame:IsVisible() or frame:GetNumPoints() ~= 1 then
		return ns.MiddleOf(frame)
	end
	local point, rel, relPoint, x, y = frame:GetPoint(1)
	rel = rel or UIParent
	local base = UIParent:GetEffectiveScale() or 1
	local ratio = (frame:GetEffectiveScale() or 1) / base
	local rx, ry, rw, rh
	if rel == UIParent then
		rx, ry, rw, rh = 0, 0, UIParent:GetWidth(), UIParent:GetHeight()
	elseif rel.GetCenter and rel:GetCenter() then
		local relRatio = (rel:GetEffectiveScale() or 1) / base
		rx, ry = ns.MiddleOf(rel)
		rw, rh = rel:GetWidth() * relRatio, rel:GetHeight() * relRatio
	else
		return ns.MiddleOf(frame)
	end
	local at, own = SIDE[relPoint or point], SIDE[point]
	if not (at and own) then
		return ns.MiddleOf(frame)
	end
	local w, h = frame:GetWidth() * ratio, frame:GetHeight() * ratio
	return rx + at[1] * rw / 2 + (x or 0) * ratio - own[1] * w / 2, ry + at[2] * rh / 2 + (y or 0) * ratio - own[2] * h / 2
end

local function Round(value)
	return math.floor(value + 0.5)
end

-- A piece: { id, name, own, Frame() the frame or nil, size = { w, h } when there's no frame to
-- measure, Get() x, y, Set(x, y), Reset(), scale = { get, set } (own only), show = { get, set }
-- (own only), Hide() (own only), rows = { { label, get, change(by), shown() }, ... } (own only: rows of its
-- own in Edit Mode's Settings) }.
ns.PIECES = {}

local function Own(piece)
	piece.own = true
	table.insert(ns.PIECES, piece)
	return piece
end
ns.OwnPiece = Own -- (a piece made in its own file: the Interact Prompt, UI/InteractPrompt.lua)

-- FamiliarPad's bar: the middle of the bar; nil = its start place, bottom middle.
Own({
	id = "bar", name = "FamiliarPad Bar",
	Frame = function() return ns.UI and ns.UI.Bar and ns.UI.Bar.root end,
	-- (Its box takes in the {lb} and {rb} buttons over the bar too: the author, 14 Dec, saw them stand
	-- outside it.)
	Reach = function() return ns.UI.Bar.Reach() end,
	Get = function(piece)
		local frame = piece:Frame()
		return ns.MiddleOf(frame)
	end,
	Set = function(_, x, y)
		ns.db.bar.at = { x = Round(x), y = Round(y) }
		ns.UI.Bar.Place()
	end,
	Reset = function()
		ns.db.bar.at = nil
		ns.db.bar.scale = ns.defaults.bar.scale
		ns.db.bar.when = "always"
		ns.UI.Bar.Place()
	end,
	-- (Its place, size and Show, kept with each layout: Core/Layouts.lua.)
	Remember = function()
		return { at = ns.db.bar.at, scale = ns.db.bar.scale, when = ns.db.bar.when }
	end,
	Restore = function(before)
		ns.db.bar.at, ns.db.bar.scale = before.at, before.scale or ns.defaults.bar.scale
		ns.db.bar.when = before.when or "always"
		ns.UI.Bar.Place()
	end,
	scale = {
		get = function() return ns.db.bar.scale end,
		set = function(value) ns.db.bar.scale = value ns.UI.Bar.Place() end,
	},
	show = {
		-- (Always, In Combat or Out of Combat; never hidden: Bar.Wanted.)
		get = function() return ns.db.bar.when or "always" end,
		set = function(value)
			if value ~= "never" then
				ns.db.bar.when = value
			end
			ns.UI.Bar.Place()
		end,
	},
})

-- Where a ring opens and its size: the Main Menu has its own (the game's look, Core/MainMenu.lua;
-- The author, 11 Dec: "its own Edit Mode piece"), every other ring the rings' one.
function ns.RingPlace(ring)
	local layout = ns.db.layout
	if ring and ring.look and ring.look.game then
		return layout.mainMenu, layout.mainMenuScale or 1
	end
	return layout.ring, layout.ringScale or 1
end

-- Rings: where every ring opens. Rings only show while held, so Edit Mode holds one open where
-- they open, at their size, as a live preview (UI.RingDemo), under the piece's box.
Own({
	id = "ring", name = "Ring", size = { 300, 300 },
	-- (Its box is the wheel the preview shows, at the rings' size: the author saw the wheel spill past a
	-- 300 box, 11 Dec. Edit Mode board EditModeRings.)
	Size = function()
		local UI, scale = ns.UI, ns.db.layout.ringScale or 1
		local from = UI.RingDemoSource and UI.RingDemoSource("ring")
		local count = from and from.slices and #from.slices or 0
		if count == 0 or not UI.WheelRadius then
			return 300 * scale, 300 * scale
		end
		local across = 2 * UI.WheelRadius(count) + 8
		return across * scale, across * scale
	end,
	Preview = function(on) return ns.UI.RingDemo(on, false, "ring") end,
	Frame = function() return nil end,
	Get = function()
		local at = ns.db.layout.ring
		return at and at.x or 0, at and at.y or 0
	end,
	Set = function(_, x, y)
		ns.db.layout.ring = { x = Round(x), y = Round(y) }
		ns.PlaceRings()
	end,
	Reset = function()
		ns.db.layout.ring = nil
		ns.db.layout.ringScale = 1
		ns.PlaceRings()
	end,
	Remember = function()
		return { at = ns.db.layout.ring, scale = ns.db.layout.ringScale }
	end,
	Restore = function(before)
		ns.db.layout.ring, ns.db.layout.ringScale = before.at, before.scale or 1
		ns.PlaceRings()
	end,
	scale = {
		get = function() return ns.db.layout.ringScale end,
		set = function(value) ns.db.layout.ringScale = value ns.PlaceRings() end,
	},
})

-- The Main Menu: a piece of its own (the author, 11 Dec), with the Main Menu itself held open under its
-- box while Edit Mode shows, as a live preview, so its place and size are seen as they will be.
local function MainMenuRing()
	return ns.rings and ns.MainMenu and ns.rings[ns.MainMenu.ID]
end
Own({
	id = "mainmenu", name = "Main Menu",
	InUse = function() return MainMenuRing() ~= nil end,
	Frame = function() return nil end,
	Size = function()
		local ring, scale = MainMenuRing(), ns.db.layout.mainMenuScale or 1
		local width = ring and ring.frame and ring.frame:GetWidth() or 0
		local height = ring and ring.frame and ring.frame:GetHeight() or 0
		if width <= 0 or height <= 0 then
			width, height = 488, 636 -- (UI.GAME_RING: 2 x (radius + 4), with the bands above and below)
		end
		return width * scale, height * scale
	end,
	Preview = function(on) return ns.UI.RingDemo(on, false, "mainmenu") end,
	Get = function()
		local at = ns.db.layout.mainMenu
		return at and at.x or 0, at and at.y or 0
	end,
	Set = function(_, x, y)
		ns.db.layout.mainMenu = { x = Round(x), y = Round(y) }
		ns.PlaceRings()
	end,
	Reset = function()
		ns.db.layout.mainMenu, ns.db.layout.mainMenuScale = nil, 1
		ns.PlaceRings()
	end,
	Remember = function()
		return { at = ns.db.layout.mainMenu, scale = ns.db.layout.mainMenuScale }
	end,
	Restore = function(before)
		ns.db.layout.mainMenu, ns.db.layout.mainMenuScale = before.at, before.scale
		ns.PlaceRings()
	end,
	scale = {
		min = 0.6, max = 1.4,
		get = function() return ns.db.layout.mainMenuScale or 1 end,
		set = function(value) ns.db.layout.mainMenuScale = value ns.PlaceRings() end,
	},
})

-- The Chat Button (Hide Chat, Core/ChatHide/Engine.lua): Forever Chat Toggle's floating button, placed
-- here instead of dragged. Its place starts where Forever Chat Toggle's did: 280 left and 180 below
-- the middle. Scale replaces its Button Size. Only while Hide Chat runs (not with Forever Chat Toggle on).
local function ChatButtonPlace()
	if ns.ChatHide and ns.ChatHide.PlaceButton then ns.ChatHide.PlaceButton() end
end
Own({
	id = "chatbutton", name = "Chat Button",
	InUse = function() return ns.ChatHide ~= nil and ns.ChatHide.Running ~= nil and ns.ChatHide.Running() end,
	Frame = function() return ns.ChatHide and ns.ChatHide.button end,
	-- (The button is 36 square; Edit Mode's box is as wide as its name, so the name stays inside it.)
	Size = function()
		local scale = ns.db.chatHide.scale or 1
		return math.max(36 * scale, 104), math.max(36 * scale, 36)
	end,
	Get = function()
		local at = ns.db.chatHide.at
		return at and at.x or ns.ChatHide.DEFAULT_X, at and at.y or ns.ChatHide.DEFAULT_Y
	end,
	Set = function(_, x, y)
		ns.db.chatHide.at = { x = Round(x), y = Round(y) }
		ChatButtonPlace()
	end,
	Reset = function()
		ns.db.chatHide.at, ns.db.chatHide.scale = nil, 1
		ChatButtonPlace()
	end,
	Remember = function()
		return { at = ns.db.chatHide.at, scale = ns.db.chatHide.scale }
	end,
	Restore = function(before)
		ns.db.chatHide.at, ns.db.chatHide.scale = before.at, before.scale
		ChatButtonPlace()
	end,
	scale = {
		min = 0.7, max = 1.8,
		get = function() return ns.db.chatHide.scale or 1 end,
		set = function(value) ns.db.chatHide.scale = value ChatButtonPlace() end,
	},
})

-- The Activity Feed (Hide Chat's loot, money and experience rows, Core/ChatHide/Feed.lua; the author,
-- 12 Dec: "I don't think it's possible to move that section"): its box is the feed's rows, and while
-- it is picked a sample of them fades in (Feed.Preview). Its place starts at the chat window's bottom
-- left, where Forever Chat Toggle put it. Only while Hide Chat runs.
local function FeedPlace()
	if ns.ChatHide and ns.ChatHide.Feed and ns.ChatHide.Feed.Place then ns.ChatHide.Feed.Place() end
end
Own({
	id = "feed", name = "Activity Feed",
	InUse = function() return ns.ChatHide ~= nil and ns.ChatHide.Running ~= nil and ns.ChatHide.Running() end,
	Frame = function() return ns.ChatHide and ns.ChatHide.Feed and ns.ChatHide.Feed.holder end,
	Preview = function(on) return ns.ChatHide.Feed.Preview(on) end,
	Size = function()
		local width, tall = ns.ChatHide.Feed.Size()
		local scale = ns.db.chatHide.feedScale or 1
		return width * scale, tall * scale
	end,
	Get = function()
		local at = ns.db.chatHide.feedAt
		if at then return at.x, at.y end
		return ns.ChatHide.Feed.StartMiddle()
	end,
	Set = function(_, x, y)
		ns.db.chatHide.feedAt = { x = Round(x), y = Round(y) }
		FeedPlace()
	end,
	Reset = function()
		ns.db.chatHide.feedAt, ns.db.chatHide.feedScale = nil, 1
		FeedPlace()
	end,
	Remember = function()
		return { at = ns.db.chatHide.feedAt, scale = ns.db.chatHide.feedScale }
	end,
	Restore = function(before)
		ns.db.chatHide.feedAt, ns.db.chatHide.feedScale = before.at, before.scale
		FeedPlace()
	end,
	scale = {
		min = 0.7, max = 1.5,
		get = function() return ns.db.chatHide.feedScale or 1 end,
		set = function(value) ns.db.chatHide.feedScale = value FeedPlace() end,
	},
})

-- The bags (the game's own, UI/GameBags.lua): Edit Mode draws a box their size where they open, and
-- while it is picked a sample of the bag fades in under it (the game's bag is never opened: rule 11).
-- Moving them makes Interface › Bags › Position "Where Edit Mode Puts It"; sizing is its Size.
Own({
	id = "bags", name = "Bags",
	Frame = function() return nil end,
	Preview = function(on) return ns.UI.GameBags.Sample(on) end,
	Size = function() return ns.UI.GameBags.Size() end,
	Get = function() return ns.UI.GameBags.Spot() end,
	Set = function(_, x, y)
		ns.db.bags.at = { x = Round(x), y = Round(y) }
		ns.db.bags.where = "edit"
		ns.UI.GameBags.Place()
	end,
	Reset = function()
		ns.db.bags.where, ns.db.bags.at, ns.db.bags.scale = "bottomright", nil, 1
		ns.UI.GameBags.Place()
	end,
	-- (What Edit Mode puts back when it is left without saving.)
	Remember = function()
		return { where = ns.db.bags.where, at = ns.db.bags.at, scale = ns.db.bags.scale }
	end,
	Restore = function(before)
		ns.db.bags.where, ns.db.bags.at, ns.db.bags.scale = before.where, before.at, before.scale
		ns.UI.GameBags.Place()
	end,
	scale = {
		min = 0.7, max = 1.5,
		get = function() return ns.db.bags.scale end,
		set = function(value) ns.db.bags.scale = value ns.UI.GameBags.Place() end,
	},
})

-- The game's pieces that are hidden with nothing to show but are always Edit Mode pieces (the author, 16 Dec:
-- the Target Frame and its Target of Target were missing): listed even while hidden, and while picked a
-- sample of FamiliarPad's own shows in the game frame's place (UI/UnitSamples.lua). The game's own Edit Mode
-- shows the Target Frame by targeting the player (its "Target and Focus" tick), which an add-on can't do.
-- piece.sample names the kind ("target"), for Edit Mode's pickers; Preview and Follow are the hooks.
local SAMPLED = { TargetFrame = "target" }

local function Sampled(piece)
	local frame = piece.Frame()
	local named = frame and frame.GetName and frame:GetName()
	local kind = named and SAMPLED[named]
	if not kind then
		return
	end
	piece.sample = kind
	piece.Preview = function(on)
		local f = piece:Frame()
		local x, y = 0, 0
		if f then
			x, y = piece:Get()
		end
		return ns.UI.UnitSamples.Target(on, f, x, y)
	end
	piece.Follow = function(x, y)
		ns.UI.UnitSamples.Follow(piece:Frame(), x, y)
	end
end

-- The game's pieces, by the frame's name and the game's own name for it (HUD_EDIT_MODE_*).
local GAME = {
	{ "player", "PlayerFrame", "HUD_EDIT_MODE_PLAYER_FRAME_LABEL", "Player Frame" },
	{ "target", "TargetFrame", "HUD_EDIT_MODE_TARGET_FRAME_LABEL", "Target Frame" },
	{ "focus", "FocusFrame", "HUD_EDIT_MODE_FOCUS_FRAME_LABEL", "Focus Frame" },
	{ "party", "PartyFrame", "HUD_EDIT_MODE_PARTY_FRAMES_LABEL", "Party Frames" },
	{ "castbar", "PlayerCastingBarFrame", "HUD_EDIT_MODE_CAST_BAR_LABEL", "Cast Bar" },
	{ "minimap", "MinimapCluster", "HUD_EDIT_MODE_MINIMAP_LABEL", "Minimap" },
	{ "quests", "ObjectiveTrackerFrame", "HUD_EDIT_MODE_OBJECTIVE_TRACKER_LABEL", "Objective Tracker" },
	{ "chat", "ChatFrame1", "HUD_EDIT_MODE_CHAT_FRAME_LABEL", "Chat Frame" },
	-- The Cooldown Manager's four (the author, 8 Dec, missing). They are pieces of the game's Edit Mode
	-- (Enum.EditModeSystem.CooldownViewer, editmodesystemtemplates.xml) and show here only when
	-- the game has made them (its Cooldown Manager turned on).
	{ "essential", "EssentialCooldownViewer", "HUD_EDIT_MODE_COOLDOWN_VIEWER_ESSENTIAL_LABEL", "Essential Cooldowns" },
	{ "utility", "UtilityCooldownViewer", "HUD_EDIT_MODE_COOLDOWN_VIEWER_UTILITY_LABEL", "Utility Cooldowns" },
	{ "bufficons", "BuffIconCooldownViewer", "HUD_EDIT_MODE_COOLDOWN_VIEWER_BUFF_ICON_LABEL", "Tracked Buffs" },
	{ "buffbars", "BuffBarCooldownViewer", "HUD_EDIT_MODE_COOLDOWN_VIEWER_BUFF_BAR_LABEL", "Tracked Bars" },
}

-- A game piece's size (the author, 8 Dec: "FamiliarPad can't resize the elements?"): its own size setting
-- in the game's Edit Mode, the one WoW's Edit Mode shows as a slider in percent. Ranges and the
-- way a value is kept come from the game itself (EditModeSettingDisplayInfoManager,
-- editmodesettingdisplayinfo.lua). Which setting is the piece's size, by system:
local SIZE_SETTING = { ActionBar = "IconSize", CastBar = "BarSize", UnitFrame = "FrameSize", AuraFrame = "IconSize",
	CooldownViewer = "IconSize", SwingTimer = "Scale", EncounterEvents = "OverallSize" } -- the rest: "Size"

local function SystemName(system)
	for name, value in pairs(Enum.EditModeSystem or {}) do
		if value == system then
			return name
		end
	end
end

-- The setting and the game's display info for a frame's size, or nil (no size in the game).
local function SizeSetting(frame)
	local manager = _G.EditModeSettingDisplayInfoManager
	local name = frame and frame.system ~= nil and SystemName(frame.system)
	if not (name and manager and manager.displayInfoMap and manager.displayInfoMap[frame.system]) then
		return nil
	end
	local settings = Enum["EditMode" .. name .. "Setting"]
	local setting = settings and settings[SIZE_SETTING[name] or "Size"]
	local info = setting ~= nil and manager.displayInfoMap[frame.system][setting]
	local slider = Enum.EditModeSettingDisplayType and Enum.EditModeSettingDisplayType.Slider
	if not (info and info.type == slider and info.stepSize and info.minValue and info.maxValue) then
		return nil
	end
	return setting, info
end

-- The layout in use (presets first, then the saved ones, as the game counts them).
local function ActiveLayout()
	if not (C_EditMode and C_EditMode.GetLayouts) then
		return nil
	end
	local saved = C_EditMode.GetLayouts()
	local presets = _G.EditModePresetLayoutManager and _G.EditModePresetLayoutManager:GetCopyOfPresetLayouts() or {}
	if saved.activeLayout <= #presets then
		return presets[saved.activeLayout]
	end
	return saved.layouts[saved.activeLayout - #presets]
end

-- The piece's size now, in percent, as the game's Edit Mode shows it.
local function SizeNow(frame, setting, info)
	local layout = ActiveLayout()
	for _, system in ipairs(layout and layout.systems or {}) do
		if system.system == frame.system and system.systemIndex == frame.systemIndex then
			for _, each in ipairs(system.settings or {}) do
				if each.setting == setting then
					return info:ConvertValueForDisplay(each.value)
				end
			end
		end
	end
	return math.max(info.minValue, math.min(info.maxValue, 100))
end

-- A piece the game sizes by width and height, not by one size (the author, 8 Dec: "Chat in edit mode
-- isn't resizable"): the Chat Frame. The game keeps each as two settings, hundreds and the
-- rest (editmodesettingdisplayinfo.lua: isCompositeNumberSetting, shown as one slider in
-- pixels, Width 250 to 800 and Height 120 to 800). The lower setting number is the width.
local function DimSettings(frame)
	local manager = _G.EditModeSettingDisplayInfoManager
	local map = frame and frame.system ~= nil and manager and manager.displayInfoMap and manager.displayInfoMap[frame.system]
	local list = {}
	for _, info in pairs(map or {}) do
		if type(info) == "table" and info.isCompositeNumberSetting and info.minValue and info.maxValue
			and info.compositeNumberHundredsSetting ~= nil and info.compositeNumberTensAndOnesSetting ~= nil then
			table.insert(list, info)
		end
	end
	if #list ~= 2 then
		return nil
	end
	table.sort(list, function(a, b) return (a.setting or 0) < (b.setting or 0) end)
	return list
end

-- A composite setting's value in the layout in use (hundreds * 100 + the rest), or nil.
local function DimNow(frame, info)
	local layout = ActiveLayout()
	for _, system in ipairs(layout and layout.systems or {}) do
		if system.system == frame.system and system.systemIndex == frame.systemIndex then
			local hundreds, rest
			for _, each in ipairs(system.settings or {}) do
				if each.setting == info.compositeNumberHundredsSetting then hundreds = each.value end
				if each.setting == info.compositeNumberTensAndOnesSetting then rest = each.value end
			end
			if hundreds and rest then
				return hundreds * 100 + rest
			end
		end
	end
end

-- A game piece's frame is moved (and sized) only while Edit Mode is open, to show the change,
-- and then saved into the game's layout; Put Back puts its own anchors and scale back. The
-- size shows by the frame's scale; the game draws it its own way once the layout is next applied.
local function GamePiece(id, name, Frame)
	local piece = {
		id = id, game = true, name = name, Frame = Frame,
		Get = function(piece) return ns.AnchoredMiddle(piece:Frame()) end,
		Set = function(piece, x, y)
			local frame = piece:Frame()
			local scale = frame:GetScale() or 1
			frame:ClearAllPoints()
			frame:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
		end,
	}
	Sampled(piece)
	local setting, info = SizeSetting(Frame())
	if setting ~= nil then
		local start -- { frame scale, percent } when this Edit Mode visit first touched the size
		local function Start()
			if not start then
				local frame = piece:Frame()
				start = { frame:GetScale() or 1, SizeNow(frame, setting, info) }
				start[3] = start[2]
			end
			return start
		end
		piece.scale = {
			min = info.minValue / 100, max = info.maxValue / 100, step = info.stepSize / 100,
			get = function() return Start()[3] / 100 end,
			set = function(value)
				local s = Start()
				local percent = math.floor(value * 100 / info.stepSize + 0.5) * info.stepSize
				s[3] = math.max(info.minValue, math.min(info.maxValue, percent))
				piece:Frame():SetScale(s[1] * s[3] / s[2])
			end,
			-- For the save: the setting and the value the game keeps, or nil if unchanged.
			Saved = function()
				if start and start[3] ~= start[2] then
					return setting, info:ConvertValue(start[3], false)
				end
			end,
			Forget = function() start = nil end,
		}
	end
	local dims = setting == nil and DimSettings(Frame())
	if dims then
		local start -- { { before, now }, { before, now } } once this visit touched the size
		local NAMES, STEP = { "Width", "Height" }, 10
		local function Start()
			if not start then
				local frame = piece:Frame()
				local width = DimNow(frame, dims[1]) or math.floor(frame:GetWidth() + 0.5)
				local height = DimNow(frame, dims[2]) or math.floor(frame:GetHeight() + 0.5)
				start = { { width, width }, { height, height }, frameSize = { frame:GetWidth(), frame:GetHeight() } }
			end
			return start
		end
		piece.dims = { step = STEP }
		for index, info in ipairs(dims) do
			piece.dims[index] = {
				label = NAMES[index], min = info.minValue, max = info.maxValue,
				get = function() return Start()[index][2] end,
				set = function(value)
					local s = Start()
					s[index][2] = math.max(info.minValue, math.min(info.maxValue, math.floor(value + 0.5)))
					local frame = piece:Frame()
					if index == 1 then
						frame:SetWidth(s.frameSize[1] * s[1][2] / s[1][1])
					else
						frame:SetHeight(s.frameSize[2] * s[2][2] / s[2][1])
					end
				end,
			}
		end
		-- For the save: { { setting, value }, ... } as the game keeps them, or nil if unchanged.
		piece.dims.Saved = function()
			if not start or (start[1][1] == start[1][2] and start[2][1] == start[2][2]) then
				return nil
			end
			local list = {}
			for index, info in ipairs(dims) do
				local value = start[index][2]
				table.insert(list, { info.compositeNumberHundredsSetting, math.floor(value / 100) })
				table.insert(list, { info.compositeNumberTensAndOnesSetting, value % 100 })
			end
			return list
		end
		piece.dims.Forget = function() start = nil end
	end
	return piece
end
local FIXED = {}
for _, entry in ipairs(GAME) do
	local global, label, fallback = entry[2], entry[3], entry[4]
	table.insert(FIXED, GamePiece(entry[1], type(_G[label]) == "string" and _G[label] or fallback,
		function() return _G[global] end))
end

-- The game's own list of its Edit Mode pieces (the author, 8 Dec: the XP and reputation bars and the
-- Damage Meter were missing): every frame Blizzard_EditMode registered
-- (EditModeManagerFrame.registeredSystemFrames, each with .system, .systemIndex and its own name,
-- .systemNameString), read only. Shown here as the game's Edit Mode shows them: a piece that is
-- on the screen, or one whose Show box in the game's Edit Mode is ticked even while it shows
-- nothing (the Damage Meter out of a fight, the second status bar). A piece FamiliarPad has made
-- see-through (the game's controller bar, under FamiliarPad's) isn't one: FamiliarPad Bar moves it.
local SHOW_SETTING = { DamageMeter = "ShowDamageMeter", SecondaryStatusTrackingBarContainer = "ShowStatusTrackingBar2" }
local ALWAYS = { MainStatusTrackingBarContainer = true }
local fromGame = {}

local function ShowTicked(frame)
	local key = frame.GetName and SHOW_SETTING[frame:GetName() or ""]
	local setting = key and Enum.EditModeAccountSetting and Enum.EditModeAccountSetting[key]
	if not (setting and C_EditMode and C_EditMode.GetAccountSettings) then
		return false
	end
	for _, each in ipairs(C_EditMode.GetAccountSettings() or {}) do
		if each.setting == setting then
			return each.value == 1
		end
	end
	return false
end

-- Whether a game frame is on the screen. The game's PartyFrame stays shown with no party: only its member
-- frames hide (blizzard_unitframe/shared/partyframe.lua 7557038, InitializePartyMemberFrames, each
-- MemberFrame1..4 SetShown(ShouldShow())). So it shows only while a member frame does; seen 17 Dec, its box
-- came with Party Frames unticked and no party.
local MEMBERS = { PartyFrame = { "MemberFrame1", "MemberFrame2", "MemberFrame3", "MemberFrame4" } }
local function OnScreen(frame)
	if not (frame:IsShown() and (frame:GetAlpha() or 1) > 0) then
		return false
	end
	local members = MEMBERS[frame.GetName and frame:GetName() or ""]
	if not members then
		return true
	end
	for _, key in ipairs(members) do
		local member = frame[key]
		if type(member) == "table" and member.IsShown and member:IsShown() then
			return true
		end
	end
	return false
end
ns.GameFrameOnScreen = OnScreen

local function GamePieces()
	local manager = ns.Game.EditMode()
	local frames = manager and manager.registeredSystemFrames
	if type(frames) ~= "table" or #frames == 0 then
		return FIXED
	end
	local list = {}
	for _, frame in ipairs(frames) do
		local named = frame.GetName and frame:GetName()
		local on = OnScreen(frame)
		-- (While it shows, as in the game; a piece in one of the Edit Mode panel's groups also while
		-- hidden, when ticked there: Core/PieceGroups.lua. The Target Frame's tick starts on, as its
		-- sample stands in for it: SAMPLED.)
		local item = ns.PieceItemOfFrame and ns.PieceItemOfFrame(frame)
		local wanted = on or ALWAYS[named] or (item and ns.PieceTicked(item.key))
			or (not item and (SAMPLED[named] or ShowTicked(frame)))
		if frame ~= ns.Game.Bar() and wanted then
			local name = frame.systemNameString
			if type(name) == "string" and frame.addSystemIndexToName and frame.systemIndex then
				name = name:format(frame.systemIndex)
			end
			local id = ("game.%s.%s"):format(tostring(frame.system), tostring(frame.systemIndex or 0))
			fromGame[frame] = fromGame[frame] or GamePiece(id, type(name) == "string" and name or (named or id),
				function() return frame end)
			table.insert(list, fromGame[frame])
		end
	end
	return list
end
ns.GamePieces = GamePieces

-- Every frame the game's Edit Mode registered (read only), or none.
function ns.GameSystemFrames()
	local manager = ns.Game.EditMode()
	local frames = manager and manager.registeredSystemFrames
	return type(frames) == "table" and frames or {}
end

function ns.Piece(id)
	for _, piece in ipairs(ns.PIECES) do
		if piece.id == id then
			return piece
		end
	end
	for _, piece in ipairs(GamePieces()) do
		if piece.id == id then
			return piece
		end
	end
end

-- The pieces there are now: own ones always, game ones whose frame exists and is one of the
-- game's Edit Mode pieces (it has .system). The ring only once there's a ring.
function ns.PiecesInUse()
	local list = {}
	for _, piece in ipairs(ns.PIECES) do
		local frame = piece:Frame()
		if piece.own then
			if (piece.id ~= "ring" or next(ns.rings or {})) and (not piece.InUse or piece.InUse())
				and (not ns.PieceTicked or ns.PieceTicked(ns.OwnPieceKey(piece), true)) then
				table.insert(list, piece)
			end
		end
	end
	for _, piece in ipairs(GamePieces()) do
		local frame = piece:Frame()
		local item = frame and ns.PieceItemOfFrame and ns.PieceItemOfFrame(frame)
		if frame and frame.system ~= nil and (not item or OnScreen(frame) or ns.PieceTicked(item.key)) then
			table.insert(list, piece)
		end
	end
	return list
end

-- Where rings open: the place and size Edit Mode gave them. Out of a fight only.
function ns.PlaceRings()
	if InCombatLockdown() then
		return
	end
	for _, ring in pairs(ns.rings or {}) do
		local at, scale = ns.RingPlace(ring)
		if ring.frame then
			ring.frame:SetScale(scale)
			ring.frame:ClearAllPoints()
			ring.frame:SetPoint("CENTER", UIParent, "CENTER", (at and at.x or 0) / scale, (at and at.y or 0) / scale)
		end
	end
	-- (A live preview held open, Edit Mode's or Rings look's, follows.)
	if ns.UI and ns.UI.RingDemoPlace then
		ns.UI.RingDemoPlace()
	end
end

-- Saving the game's pieces into the game's own layout. moves = { { frame, x, y[, setting, value[, pairs]] }, ... }
-- (setting and value: the piece's new size, as the game keeps it).
-- Returns the layout's name, or nil and why not.
local function CopyOf(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in pairs(value) do
		copy[key] = CopyOf(inner)
	end
	return copy
end

function ns.SaveGameLayout(moves)
	if #moves == 0 then
		return nil, "nothing moved"
	end
	if InCombatLockdown() then
		return nil, "in combat"
	end
	if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts) then
		return nil, "no C_EditMode"
	end
	local saved = C_EditMode.GetLayouts()
	local presets = _G.EditModePresetLayoutManager and _G.EditModePresetLayoutManager:GetCopyOfPresetLayouts() or {}
	local active = saved.activeLayout
	local layout, added
	if active <= #presets then
		-- A preset: save a copy of it as "FamiliarPad" (or use the one saved before) and switch to it.
		for index, other in ipairs(saved.layouts) do
			if other.layoutName == LAYOUT_NAME then
				layout, active = other, #presets + index
			end
		end
		-- (The add-on's old name, before FamiliarPad: the author's copy is taken over and renamed, never
		-- copied again. Saved below with the moves.)
		if not layout then
			for index, other in ipairs(saved.layouts) do
				if other.layoutName == OLD_LAYOUT_NAME then
					layout, active = other, #presets + index
					other.layoutName = LAYOUT_NAME
					ns.Log("ui", "Edit Mode: the layout %s is now %s", OLD_LAYOUT_NAME, LAYOUT_NAME)
				end
			end
		end
		if not layout then
			layout = CopyOf(presets[active])
			if not layout then
				return nil, "no preset " .. tostring(active)
			end
			-- The game keeps at most 5 layouts of a kind and drops a sixth account one without a word
			-- (the author's game, 18 Dec: five were saved, the copy never was, and the preset came back
			-- at the next login). An account copy if there's room, else one for this character.
			local most = Constants and Constants.EditModeConsts and Constants.EditModeConsts.EditModeMaxLayoutsPerType or 5
			local account, character = Enum.EditModeLayoutType.Account, Enum.EditModeLayoutType.Character
			local counts, at = { [account] = 0, [character] = 0 }, 1
			for index, other in ipairs(saved.layouts) do
				counts[other.layoutType] = (counts[other.layoutType] or 0) + 1
				if other.layoutType == account then
					at = index + 1 -- (the game keeps account layouts before character ones)
				end
			end
			if counts[account] < most then
				layout.layoutType = account
			elseif counts[character] < most then
				layout.layoutType, at = character, #saved.layouts + 1
			else
				local text = ns.GameText("HUD_EDIT_MODE_ERROR_MAX_ACCOUNT_LAYOUTS", "You can only have %d account layouts.")
				return nil, (text:gsub("%%d", tostring(most), 1))
			end
			layout.layoutName = LAYOUT_NAME
			table.insert(saved.layouts, at, layout)
			active = #presets + at
			added = active
		end
	else
		layout = saved.layouts[active - #presets]
	end
	if not layout then
		return nil, "no layout " .. tostring(active)
	end
	local count = 0
	for _, move in ipairs(moves) do
		local frame = move[1]
		for _, system in ipairs(layout.systems or {}) do
			if system.system == frame.system and system.systemIndex == frame.systemIndex then
				-- The game sets these offsets on the frame itself, so they are in the frame's own scale.
				local scale = frame:GetScale() or 1
				system.anchorInfo = { point = "CENTER", relativeTo = "UIParent", relativePoint = "CENTER",
					offsetX = Round(move[2] / scale), offsetY = Round(move[3] / scale) }
				system.isInDefaultPosition = false
				-- Its size: each setting's value as the game keeps it (move[4] and move[5], and for
				-- a piece with a width and a height the pairs in move[6]).
				local sizes = {}
				if move[4] ~= nil then
					table.insert(sizes, { move[4], move[5] })
				end
				for _, pair in ipairs(move[6] or {}) do
					table.insert(sizes, pair)
				end
				for _, pair in ipairs(sizes) do
					system.settings = system.settings or {}
					local found
					for _, each in ipairs(system.settings) do
						if each.setting == pair[1] then
							each.value, found = pair[2], true
						end
					end
					if not found then
						table.insert(system.settings, { setting = pair[1], value = pair[2] })
					end
				end
				count = count + 1
			end
		end
	end
	-- The game's Edit Mode saves the presets and the saved layouts together, presets first.
	local all = { activeLayout = active, layouts = CopyOf(presets) }
	for _, other in ipairs(saved.layouts) do
		table.insert(all.layouts, other)
	end
	C_EditMode.SaveLayouts(all)
	if added and C_EditMode.OnLayoutAdded then
		C_EditMode.OnLayoutAdded(added, true, false)
	end
	-- (And used: OnLayoutAdded's activate left the old one in use in the game, 17 Dec; SetActiveLayout
	-- is the game's own switch, as in Core/Layouts.lua New.)
	if (added or saved.activeLayout ~= active) and C_EditMode.SetActiveLayout then
		C_EditMode.SetActiveLayout(active)
	end
	ns.Log("ui", "edit: " .. "saved %d game piece(s) into layout %s", count, layout.layoutName or tostring(active))
	return layout.layoutName or LAYOUT_NAME
end
