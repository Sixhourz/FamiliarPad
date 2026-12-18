-- Minimap Settings (from Interface › Game Tools): the game's own Minimap Settings with the controller (the author, 12 Dec 8:58 AM:
-- "There's like a minimap settings button WoW Forever has. Is there really no way we can just put
-- that in ours?").
--
-- The game's Start wheel entry (gamepadradial.lua 786, RADIAL_LABEL_TRACKING) opens the minimap's
-- tracking menu, MinimapCluster.Tracking.Button:OpenMenu(). That menu answers only a real mouse
-- press, and opening or writing into the game's menus from an add-on taints them (GAME_FACTS, "The
-- game's menus"). Its contents are the game's tracking list, which any add-on reads and sets with
-- plain calls (camelot minimap: blizzard_minimap/mainline/minimap.lua 5612558, MiniMapTrackingButton
-- SetupMenu): C_Minimap.GetNumTrackingTypes / GetTrackingInfo (name, texture, active) /
-- GetTrackingFilter (filterID, spellID), and C_Minimap.SetTracking(index, on). The game lists a type
-- when MinimapConstants.OPTIONAL_FILTERS marks it or it is a tracking spell (Find Herbs). So this
-- page is that list as switches, in the game's order and words, plus the zoom its {rstick} does
-- there (Minimap:SetZoom), Zoom first (the author, 13 Dec). The game's own two that sit in its Options too (trivial and account
-- quests) are left to the game: its menu writes them into Settings as well.
-- The Main Menu's Minimap Settings slice opens the menu by the minimap instead (UI/MinimapMenu.lua,
-- the author 12 Dec 4:44 PM CT: the game's menu one to one); this page stays on Interface › Game Tools.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode; /fpad minimap says the off line with it off.)
local part = ns.Part("MinimapPage")
local UI = ns.UI

local MAX_TYPES = 24 -- (rows made once; the ones past the game's list stay hidden)

-- The game's tracking types it shows in its menu, by index: { index, name, active } or nil.
local function Shown(index)
	local map = C_Minimap
	if not (map and map.GetNumTrackingTypes and map.GetTrackingInfo) or index > (map.GetNumTrackingTypes() or 0) then
		return nil
	end
	local info = map.GetTrackingInfo(index)
	local filter = map.GetTrackingFilter and map.GetTrackingFilter(index)
	if type(info) ~= "table" or not info.name then
		return nil
	end
	local optional = rawget(_G, "MinimapConstants") and MinimapConstants.OPTIONAL_FILTERS
	local id = type(filter) == "table" and filter.filterID
	if type(filter) == "table" and not filter.spellID then
		if type(optional) ~= "table" or not optional[id] then
			return nil -- (always-on, conditional, or one the game's Options also owns)
		end
	end
	info.index = index
	info.spellID = info.spellID or (type(filter) == "table" and filter.spellID) or nil
	return info
end
ns.MinimapTracking = Shown

-- The game's menu order (blizzard_minimap mainline minimap.lua 5612558, MiniMapTrackingButton
-- SetupMenu): a hunter's own tracking first (subType 1, HUNTER_TRACKING), then the townsfolk
-- (subType 2), then the rest; in each, by index, a low-priority spell (Track Warboards) last.
-- The pictures it puts beside them: the profession atlases for Find Fish, Minerals and Herbs.
local LOW_PRIORITY = { [261764] = true }
ns.MINIMAP_TRACKING_ATLAS = {
	[43308] = "Professions_Tracking_Fish", [2580] = "Professions_Tracking_Ore", [8388] = "Professions_Tracking_Ore",
	[2383] = "Professions_Tracking_Herb", [8387] = "Professions_Tracking_Herb", [122026] = "WildBattlePetCapturable",
}
function ns.MinimapTrackingList()
	local list = {}
	local map = C_Minimap
	local count = map and map.GetNumTrackingTypes and map.GetNumTrackingTypes() or 0
	local hunter = select(2, UnitClass("player")) == "HUNTER"
	for index = 1, count do
		local info = Shown(index)
		if info then
			info.group = (hunter and info.subType == 1) and 1 or info.subType == 2 and 2 or 3
			info.low = LOW_PRIORITY[info.spellID] and 1 or 0
			table.insert(list, info)
		end
	end
	table.sort(list, function(a, b)
		if a.group ~= b.group then
			return a.group < b.group
		elseif a.low ~= b.low then
			return a.low < b.low
		end
		return a.index < b.index
	end)
	return list
end

local function TypeRow(position)
	local function At()
		return ns.MinimapTrackingList()[position]
	end
	return {
		label = "Tracking", kind = "toggle",
		Label = function()
			local info = At()
			return info and info.name or "Tracking"
		end,
		shown = function() return At() ~= nil end,
		get = function()
			local info = At()
			return info and info.active and true or false
		end,
		set = function(value)
			local info = At()
			if not info then
				return
			end
			C_Minimap.SetTracking(info.index, value and true or false)
			ns.Log("ui", "minimap tracking: %s %s", tostring(info.name), value and "on" or "off")
		end,
		about = "The game's own minimap tracking, as its Minimap Settings has it: what the minimap marks. The game keeps it.",
		watchWords = "the minimap's marks",
	}
end

local function ZoomLevels()
	local map = rawget(_G, "Minimap")
	return map and map.GetZoomLevels and map:GetZoomLevels() or 6
end

-- (Interface has ten tabs and more overflow the tab row at 1280 wide, so this opens from a row on
-- Interface › Game Tools, as Chat Rules opens from Chat, and from the Main Menu's slice.)
UI.MinimapPage = UI.AddPage({
	section = "Interface",
	tab = "Minimap Settings", hidden = true, settings = true, back = UI.CombatToolsPage,
	title = "Minimap Settings",
	sub = "The game's own minimap tracking and zoom.",
	-- Live Preview ({r3}): the Peek Map rows show Peek Map itself, at its place, size and opacity, while
	-- one is picked; the other rows ring the minimap they change.
	live = {
		side = "left",
		overlap = true, -- (Peek Map in the Middle leaves no room above it: UI/Shell.lua)
		note = "Live: the minimap shows its tracking and zoom as you change them; on a Peek Map row, Peek Map shows as it will when its button is held.",
		Target = function(row)
			local Peek = UI.PeekMap
			if row == nil then
				return Peek.Previewing() and Peek.Frame() or rawget(_G, "Minimap")
			end
			if row.peek then
				return Peek.Preview(true)
			end
			Peek.Preview(false)
			return rawget(_G, "Minimap")
		end,
		Stop = function() UI.PeekMap.Preview(false) end,
		Watch = function(row)
			if not row then
				return nil
			end
			if row.peek then
				local frame = UI.PeekMap.Previewing() and UI.PeekMap.Frame()
				return frame or nil, row.watchWords or "Peek Map"
			end
			local map = rawget(_G, "Minimap")
			return map and map:IsShown() and map or nil, row.watchWords or "the minimap"
		end,
		noPreview = function(row)
			if row and row.peek and not UI.PeekMap.Previewing() then
				return "Peek Map can't show now."
			end
			local map = rawget(_G, "Minimap")
			if row and not row.peek and not (map and map:IsShown()) then
				return "the minimap is hidden."
			end
			return nil
		end,
	},
	Build = function(page, frame)
		local rows = {}
		for index = 1, MAX_TYPES do
			table.insert(rows, TypeRow(index))
		end
		UI.StandardPage(page, frame, {
			{
				{ ns.GameText("MINIMAP_LABEL", "Minimap"), {
					{ label = ns.GameText("ZOOM", "Zoom"), watchWords = "the minimap's zoom", kind = "slider", min = 0, max = ZoomLevels() - 1, step = 1,
						get = function()
							local map = rawget(_G, "Minimap")
							return map and map.GetZoom and map:GetZoom() or 0
						end,
						set = function(value)
							local map = rawget(_G, "Minimap")
							if map and map.SetZoom then
								map:SetZoom(value)
								ns.Log("ui", "minimap zoom = %s", tostring(value))
							end
						end,
						about = "How close the minimap is, as its own + and - or {rstick} in the game's Minimap Settings. 0 is farthest out." },
				}, game = true },
				{ "Add-on Buttons", {
					{ label = "Add-on Buttons", kind = "toggle", watchWords = "the Add-on Buttons button by the minimap", default = ns.defaults.addonButtons.on,
						get = function() return ns.db.addonButtons.on end,
						set = function(value)
							ns.db.addonButtons.on = value and true or false
							UI.AddonButtons.Gather()
						end,
						about = "On: other add-ons' minimap buttons go into one box, behind one button that shows how many.\nOpen it: click it, Minimap Settings, or the special action (In Combat too).\nIn it: {dpad} moves, {bottom} clicks, {left} right-clicks.\nOff: each goes back where its add-on put it." },
					{ label = "Place", kind = "choice", watchWords = "the Add-on Buttons button by the minimap", default = ns.defaults.addonButtons.place, width = 200,
						choices = (function()
							local list = {}
							for _, entry in ipairs(UI.AddonButtons.PLACES) do
								table.insert(list, { entry[1], entry[2] })
							end
							return list
						end)(),
						shown = function() return ns.db.addonButtons.on end,
						get = function() return ns.db.addonButtons.place end,
						set = function(value)
							ns.db.addonButtons.place = value
							UI.AddonButtons.Place()
						end,
						about = "Where the Add-on Buttons button sits round the minimap." },
				} },
				{ "Peek Map", (function()
					local Peek = UI.PeekMap
					local function Choices(list)
						local out = {}
						for _, entry in ipairs(list) do
							table.insert(out, { entry[1], entry[2] })
						end
						return out
					end
					local function Set(key)
						return function(value)
							Peek.Settings()[key] = value
							ns.Log("ui", "peek map %s = %s", key, tostring(value))
							Peek.Refresh()
						end
					end
					local function Get(key)
						return function() return Peek.Settings()[key] end
					end
					return {
						{ label = "Peek Map Size", peek = true, watchWords = "Peek Map's size", kind = "choice", default = ns.defaults.peekMap.size, width = 200,
							choices = Choices(Peek.SIZES), get = Get("size"), set = Set("size"),
							about = "How big Peek Map shows while its special action's button is held." },
						{ label = "Peek Map Opacity", peek = true, watchWords = "Peek Map's see-through", kind = "slider", min = 0.25, max = 1, step = 0.05,
							format = function(value) return ("%d%%"):format(math.floor(value * 100 + 0.5)) end,
							default = ns.defaults.peekMap.opacity, get = Get("opacity"), set = Set("opacity"),
							about = "How much of the game shows through the map: 100% is solid. Its marks and names stay solid." },
						{ label = "Peek Map Place", peek = true, watchWords = "where Peek Map shows", kind = "choice", default = ns.defaults.peekMap.place, width = 200,
							choices = Choices(Peek.PLACES), get = Get("place"), set = Set("place"),
							about = "Where on the screen Peek Map shows." },
						{ label = "Show Quests", peek = true, watchWords = "Peek Map's quests", kind = "toggle", default = ns.defaults.peekMap.quests,
							get = Get("quests"), set = Set("quests"),
							about = "On: the quests the world map shows, tracked or not, each with a short name; the one you follow in gold, with its area (the world map's blue) where the game has one." },
					}
				end)() },
			},
			{
				{ ns.GameText("TRACKING", "Tracking"), rows, game = true },
			},
		})
		-- (The game's list changes as you learn a tracking spell: the window reads every row again as
		-- the page shows, and this lays the shown ones out again.)
		frame:HookScript("OnShow", function()
			if UI.Select and page.selected then
				UI.Select(page, page.selected)
			end
		end)
	end,
})

function UI.OpenMinimapPage()
	UI.Open("Interface", "Game Tools")
	if ns.ScreenIsOpen("Window") then
		UI.MinimapPage.back = UI.CombatToolsPage
		UI.ShowPage(UI.MinimapPage)
	end
end

part.Command("minimap", function(rest)
	if rest == "page" or not UI.MinimapMenu then
		UI.OpenMinimapPage()
	elseif rest == "point" then
		UI.MinimapMenu.Point()
	else
		UI.MinimapMenu.Open()
	end
end, "opens Minimap Settings by the minimap: the game's tracking and zoom; /fpad minimap page: the page; /fpad minimap point: Point at Minimap")
