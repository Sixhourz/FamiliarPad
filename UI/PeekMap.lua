-- Peek Map (the author, 16 Dec 11:29 PM CT, card "Which way should FamiliarPad build Peek Map?": "Own
-- see-through map"; design doc https://claude.ai/artifact/4GBxwXweD83Mzy7WPdHPuR).
--
-- Hold the special action's button: a see-through map of the zone you're in shows over the game while you
-- keep walking; let go and it is gone. It is FamiliarPad's own frame, drawn from the game's own map art,
-- as Controller Forever's Hold for Map is (3.9.69, ControllerForever_WalkMap.lua: read for facts only). The
-- game's world map is never opened, moved or faded (rule 11): opened in Gamepad mode it takes the pad
-- (WorldMapMixin focus, SmartNavigation), so the character would stop. Improved Forever's peek (MIT) fades
-- the game's map instead; that way was the card's other option.
--
-- What it draws, all read-only from the game:
--   the zone's art         C_Map.GetMapArtLayers / GetMapArtLayerTextures (the world map's own tiles)
--   the explored parts     C_MapExplorationInfo.GetExploredMapTextures, laid out as the game's
--                          MapExplorationDataProvider does (blizzard_sharedmapdataproviders, 1.60.1.71427)
--   your arrow             C_Map.GetPlayerMapPosition + GetPlayerFacing, the minimap's arrow atlas
--   your party             C_Map.GetPlayerMapPosition("partyN"), the game's party blip
--   your map pin           C_Map.GetUserWaypoint, the game's Waypoint-MapPin atlases
--   your corpse            C_DeathInfo.GetCorpseMapPosition, the world map's own corpse pin (CorpsePinTemplate,
--                          blizzard_sharedmapdataproviders DeathMapDataProvider, 1.60.1.71427)
--   quests                 the world map's own set (Peek.QuestsShown: C_QuestLog.GetQuestsOnMap, tracked or not,
--                          and the followed quest's next waypoint), with the game's own quest
--                          mark (dots in progress, "?" complete) and the name; the one you follow
--                          (C_SuperTrack) on the followed mark, in gold. Show Quests: Off leaves them out.
--   the followed quest's   the world map's own blob frame (CreateFrame("QuestPOIFrame"), FrameAPIBlob), set as
--   area                   its QuestBlobPinMixin sets it (blizzard_sharedmapdataproviders QuestBlobDataProvider,
--                          1.60.1.71427): the blue area where the quest's objectives are, the followed quest
--                          only, and only with the game's own Quest Objectives setting (questPOI) on.
--
-- Live Preview (Minimap Settings' Peek Map rows, R3): Peek.Preview(true) shows it as it will look, at its
-- place, size and opacity, until the row is left; nothing is held then and no button closes it.
--
-- How it is held: the press runs "/fpad peek" (In Combat too: a plain frame of FamiliarPad's, nothing
-- protected). The Peek Map bind's own button is watched; the map goes when it is up (the pad's own state,
-- C_GamePad.GetDeviceMappedState), whatever else is held. A press that came with no
-- button down (a keyboard, or a button whose layer has a Hold, so the action fires on the release) is a
-- toggle instead: the next one hides it.
--
-- Promises (design doc, "Peek Map spec"):
--  1. Held, it shows on the press; let go, it is gone on the next look (0.1 s). Nothing stays on screen.
--  2. It binds no key and takes no pad button: the sticks and every button keep what they do.
--  3. It works In Combat the same as out of one.
--  4. It never calls anything on the game's world map (WorldMapFrame).
--  5. The arrow is where the game's position puts it on the drawn map.
--  6. Hidden, nothing runs; shown, the arrow every frame, the rest every 0.1 s (the art only on a new zone).
--  7. Off with Gamepad mode off (its part).
--  8. It fits the screen at every size (UI.Fit "peekmap"), with the longest names.
-- Held by tests/test_peekmap.lua.

local _, ns = ...
local UI = ns.UI

local Peek = {}
UI.PeekMap = Peek
local part = ns.Part("PeekMap")

ns.defaults.peekMap = { size = "medium", opacity = 0.75, place = "CENTER", quests = true }

-- Its height on the design screen (1229 x 768), by size; its width is the map's own shape.
Peek.SIZES = { { "small", "Small", 300 }, { "medium", "Medium", 420 }, { "large", "Large", 540 } }
Peek.PLACES = {
	{ "CENTER", "Middle" }, { "TOPLEFT", "Top Left" }, { "TOPRIGHT", "Top Right" },
	{ "BOTTOMLEFT", "Bottom Left" }, { "BOTTOMRIGHT", "Bottom Right" },
}
local MARGIN = 40 -- (from the screen's edge, placed at one)
local LOOK = 0.1 -- (seconds between looks while shown)
local NAME_MOST = 32 -- (a quest's name, letters at most: room for nearly every title whole)
local NO_MAP_TIME = 2

-- The game's own art (atlas tables 1.60.1.71427: UiTextureAtlasMember).
Peek.ARROW = "UI-HUD-Minimap-Arrow-Player"
Peek.PARTY = "playerpartyblip"
Peek.PIN = "Waypoint-MapPin-Untracked"
Peek.PIN_TRACKED = "Waypoint-MapPin-Tracked"
-- The world map's corpse pin (DeathMapDataProvider.xml CorpsePinTemplate, 1.60.1.71427): this piece of
-- the minimap's POI icons, 24 x 24.
Peek.CORPSE = "Interface\\Minimap\\POIIcons"
Peek.CORPSE_COORDS = { 0.56640625, 0.6328125, 0.001953125, 0.03515625 }
Peek.QUEST = "ui-questpoi-questnumber"
Peek.QUEST_FOLLOWED = "ui-questpoi-questnumber-supertracked"
Peek.QUEST_DONE = "UI-QuestIcon-TurnIn-Normal"
-- (The game's own quest mark, Blizzard_POIButton/POIButton.lua 1.60.1.71427: the round back
-- UI-QuestPoi-QuestNumber, -SuperTracked when followed, with the in-progress dots on top, brown when
-- followed; a complete quest shows the turn-in "?" on the same back. Atlases 2549, 2669, 1575; 32 x 32.)
Peek.QUEST_DOTS = "Quest-In-Progress-Icon-yellow"
Peek.QUEST_DOTS_FOLLOWED = "Quest-In-Progress-Icon-Brown"
local QUEST_SIZE = 24
-- The world map's quest area look (QuestBlobPinMixin:OnLoad, 1.60.1.71427).
Peek.BLOB_FILL = "Interface\\WorldMap\\UI-QuestBlob-Inside"
Peek.BLOB_BORDER = "Interface\\WorldMap\\UI-QuestBlob-Outside"

local frame, art, marks
local shownMap -- (the map whose art is drawn)
local held -- (the pad's buttons down at the press, or false for a toggle)
local previewing -- (shown by Live Preview: no button holds it)
local blobKey -- (what the quest area was drawn for: map, quest)
local since = 0
local pool = { tiles = {}, explored = {}, party = {}, quests = {} }

local function Settings()
	if not ns.db then
		return ns.defaults.peekMap
	end
	if type(ns.db.peekMap) ~= "table" then
		ns.db.peekMap = {}
	end
	local db = ns.db.peekMap
	for key, value in pairs(ns.defaults.peekMap) do
		if db[key] == nil then
			db[key] = value
		end
	end
	return db
end
Peek.Settings = Settings

local function Height()
	local size = Settings().size
	for _, entry in ipairs(Peek.SIZES) do
		if entry[1] == size then
			return entry[3]
		end
	end
	return Peek.SIZES[2][3]
end

-- The map to show: the one the game says you're on.
local function MapID()
	return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil
end

local function Pooled(list, index, make)
	local item = list[index]
	if not item then
		item = make()
		list[index] = item
	end
	item:Show()
	return item
end

local function HideFrom(list, first)
	for index = first, #list do
		list[index]:Hide()
	end
end

local function Build()
	if frame then
		return
	end
	frame = CreateFrame("Frame", nil, ns.Layer)
	frame:SetFrameStrata("HIGH")
	frame:EnableMouse(false)
	frame:SetClipsChildren(true)
	frame:Hide()
	art = CreateFrame("Frame", nil, frame)
	art:SetAllPoints(frame)
	-- (The followed quest's area, over the art and under the marks; it fades with the art.)
	-- (Unseen in the game whether an add-on may make one: if the game refuses, Peek Map goes on without it.)
	local ok, blob = pcall(CreateFrame, "QuestPOIFrame", nil, art)
	if ok and blob and blob.DrawBlob then
		blob:SetAllPoints(art)
		blob:SetFillTexture(Peek.BLOB_FILL)
		blob:SetBorderTexture(Peek.BLOB_BORDER)
		blob:SetFillAlpha(128)
		blob:SetBorderAlpha(192)
		blob:SetBorderScalar(1.0)
		blob:EnableMouse(false)
		frame.blob = blob
	else
		ns.Log("error", "peek map: no quest area frame (%s)", tostring(blob))
	end
	marks = CreateFrame("Frame", nil, frame)
	marks:SetAllPoints(frame)
	marks:SetFrameLevel(art:GetFrameLevel() + 5)
	frame.title = UI.Text(marks, "GameFontNormalLarge")
	frame.title:SetPoint("TOP", frame, "TOP", 0, -8)
	frame.title:SetShadowColor(0, 0, 0, 1)
	frame.title:SetShadowOffset(1, -1)
	frame.note = UI.Text(marks, "GameFontHighlight")
	frame.note:SetPoint("CENTER")
	frame.arrow = marks:CreateTexture(nil, "OVERLAY", nil, 7)
	frame.arrow:SetAtlas(Peek.ARROW)
	frame.arrow:SetSize(22, 22)
	frame.pin = marks:CreateTexture(nil, "OVERLAY", nil, 5)
	frame.pin:SetSize(24, 24)
	frame.corpse = marks:CreateTexture(nil, "OVERLAY", nil, 6)
	frame.corpse:SetTexture(Peek.CORPSE)
	frame.corpse:SetTexCoord(unpack(Peek.CORPSE_COORDS))
	frame.corpse:SetSize(24, 24)
	frame.corpse:Hide()
	frame.layout = { scale = 1, width = 0, height = 0 }
end

-- (Pure, tested.) Where tile `index` of a layer goes, in the layer's own pixels: x, y from its top left,
-- for a layer `cols` tiles wide.
function Peek.TileSpot(index, cols, tileWidth, tileHeight)
	local col = (index - 1) % cols
	local row = math.floor((index - 1) / cols)
	return col * tileWidth, row * tileHeight
end

-- (Pure, tested.) An explored piece's tiles, as the game's MapExplorationDataProvider lays them: each
-- { file, x, y, width, height, right, bottom } in the layer's pixels (right / bottom: the texture's
-- share used, its file being a power of two).
function Peek.ExploredTiles(info, tileWidth, tileHeight)
	local wide = math.ceil(info.textureWidth / tileWidth)
	local tall = math.ceil(info.textureHeight / tileHeight)
	local list = {}
	local function Part(whole, tile, last)
		if not last then
			return tile, tile
		end
		local pixels = whole % tile
		if pixels == 0 then
			pixels = tile
		end
		local file = 16
		while file < pixels do
			file = file * 2
		end
		return pixels, file
	end
	for j = 1, tall do
		local h, fileH = Part(info.textureHeight, tileHeight, j == tall)
		for k = 1, wide do
			local w, fileW = Part(info.textureWidth, tileWidth, k == wide)
			table.insert(list, {
				file = info.fileDataIDs and info.fileDataIDs[(j - 1) * wide + k],
				x = info.offsetX + tileWidth * (k - 1), y = info.offsetY + tileHeight * (j - 1),
				width = w, height = h, right = w / fileW, bottom = h / fileH,
			})
		end
	end
	return list
end

-- (Pure, tested.) A quest's name, whole unless very long, then cut at a word's end with "...".
function Peek.ShortName(name)
	if type(name) ~= "string" or name == "" then
		return ""
	end
	if #name <= NAME_MOST then
		return name
	end
	local cut = name:sub(1, NAME_MOST)
	local word = cut:match("^(.*%S)%s+%S*$")
	return (word or cut) .. "..."
end

-- The zone's art and explored parts, drawn once a zone. False: the game has no map art here.
local function DrawArt(mapID)
	local layers = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(mapID)
	local layer = layers and layers[1]
	if not layer or not layer.layerWidth or layer.layerWidth <= 0 then
		HideFrom(pool.tiles, 1)
		HideFrom(pool.explored, 1)
		return false
	end
	local height = Height()
	local scale = height / layer.layerHeight
	local width = layer.layerWidth * scale
	frame:SetSize(width, height)
	frame.layout = { scale = scale, width = width, height = height }
	local cols = math.ceil(layer.layerWidth / layer.tileWidth)
	local files = C_Map.GetMapArtLayerTextures and C_Map.GetMapArtLayerTextures(mapID, 1) or {}
	for index, file in ipairs(files) do
		local tile = Pooled(pool.tiles, index, function() return art:CreateTexture(nil, "BACKGROUND") end)
		local x, y = Peek.TileSpot(index, cols, layer.tileWidth, layer.tileHeight)
		tile:SetTexture(file)
		tile:SetTexCoord(0, 1, 0, 1)
		tile:SetSize(layer.tileWidth * scale, layer.tileHeight * scale)
		tile:ClearAllPoints()
		tile:SetPoint("TOPLEFT", art, "TOPLEFT", x * scale, -y * scale)
	end
	HideFrom(pool.tiles, #files + 1)
	local count = 0
	local explore = rawget(_G, "C_MapExplorationInfo")
	local list = explore and explore.GetExploredMapTextures and explore.GetExploredMapTextures(mapID) or {}
	for _, info in ipairs(list) do
		if not info.isShownByMouseOver then
			for _, piece in ipairs(Peek.ExploredTiles(info, layer.tileWidth, layer.tileHeight)) do
				count = count + 1
				local tex = Pooled(pool.explored, count, function() return art:CreateTexture(nil, "ARTWORK") end)
				tex:SetTexture(piece.file)
				tex:SetTexCoord(0, piece.right, 0, piece.bottom)
				tex:SetSize(piece.width * scale, piece.height * scale)
				tex:ClearAllPoints()
				tex:SetPoint("TOPLEFT", art, "TOPLEFT", piece.x * scale, -piece.y * scale)
			end
		end
	end
	HideFrom(pool.explored, count + 1)
	local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
	frame.title:SetText(info and info.name or "")
	return true
end

-- Where a spot from 0 to 1 on the map is on the drawn map, from its top left.
local function Spot(x, y)
	local layout = frame.layout
	return x * layout.width, -y * layout.height
end
Peek.Spot = function(x, y)
	return Spot(x, y)
end

local function Place(texture, x, y)
	texture:ClearAllPoints()
	texture:SetPoint("CENTER", marks, "TOPLEFT", Spot(x, y))
end

-- The followed quest's area, as the world map's blob draws it: drawn again only when the map, the quest
-- or a setting changed (a blob is a costly draw). Nothing where the game has no area for it.
local function DrawBlob(mapID)
	local followed = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID()
	local on = mapID and mapID > 0 and Settings().quests and followed and followed > 0
		and GetCVarBool and GetCVarBool("questPOI")
	local key = on and (mapID .. ":" .. followed .. ":" .. Settings().size) or "none"
	if key == blobKey then
		return
	end
	blobKey = key
	local blob = frame.blob
	if not blob then
		return
	end
	blob:DrawNone()
	if not on then
		blob:Hide()
		Peek.blobQuest = nil
		return
	end
	blob:Show()
	blob:SetMapID(mapID)
	blob:DrawBlob(followed, true)
	Peek.blobQuest = followed
end

-- (Tested.) The quests the world map shows on this map, the same rule (the author, 18 Dec, card "Which
-- quests should Peek Map show?": "Same as the world map"; Blizzard_SharedMapDataProviders
-- QuestDataProvider.lua, 1.60.1.71427, RefreshAllData and ShouldShowQuest): every quest the game lists for
-- the map, tracked or not, but a map indicator, a bonus objective (a task that isn't a world quest) or one
-- the game has no data for yet; then the followed quest's next waypoint on this map when its objective is
-- elsewhere. Each { questID, x, y }. Show Quests Off: none.
function Peek.QuestsShown(mapID, followed)
	local out, seen = {}, {}
	local log = C_QuestLog
	if not (Settings().quests and log and mapID and mapID > 0) then
		return out
	end
	local haveData = rawget(_G, "HaveQuestData")
	local function Add(questID, x, y)
		if not (questID and x and y) or seen[questID] then
			return
		end
		if log.IsQuestTask and log.IsQuestTask(questID) and not (log.IsWorldQuest and log.IsWorldQuest(questID)) then
			return
		end
		if haveData and not haveData(questID) then
			return
		end
		seen[questID] = true
		table.insert(out, { questID = questID, x = x, y = y })
	end
	for _, quest in ipairs(log.GetQuestsOnMap and log.GetQuestsOnMap(mapID) or {}) do
		if not quest.isMapIndicatorQuest then
			Add(quest.questID, quest.x, quest.y)
		end
	end
	if followed and followed > 0 and not seen[followed] and log.GetNextWaypointForMap then
		local x, y = log.GetNextWaypointForMap(followed, mapID)
		Add(followed, x, y)
	end
	return out
end

local function DrawQuests(mapID)
	DrawBlob(mapID)
	local count = 0
	local followed = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID()
	for _, quest in ipairs(Peek.QuestsShown(mapID, followed)) do
		count = count + 1
		local mark = Pooled(pool.quests, count, function()
			local m = marks:CreateTexture(nil, "OVERLAY", nil, 3)
			m:SetSize(QUEST_SIZE, QUEST_SIZE)
			m.icon = marks:CreateTexture(nil, "OVERLAY", nil, 4)
			m.icon:SetSize(QUEST_SIZE, QUEST_SIZE)
			m.icon:SetPoint("CENTER", m, "CENTER")
			m.name = UI.Text(marks, "GameFontNormalSmall")
			m.name:SetShadowColor(0, 0, 0, 1)
			m.name:SetShadowOffset(1, -1)
			return m
		end)
		local done = C_QuestLog.IsComplete and C_QuestLog.IsComplete(quest.questID)
		local isFollowed = quest.questID == followed
		mark:SetAtlas(isFollowed and Peek.QUEST_FOLLOWED or Peek.QUEST)
		mark.icon:SetAtlas(done and Peek.QUEST_DONE or isFollowed and Peek.QUEST_DOTS_FOLLOWED or Peek.QUEST_DOTS)
		mark.icon:Show()
		Place(mark, quest.x, quest.y)
		mark.name:Show()
		mark.name:SetText(Peek.ShortName(C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(quest.questID)))
		if quest.questID == followed then
			mark.name:SetTextColor(1, 0.82, 0)
		else
			mark.name:SetTextColor(0.95, 0.9, 0.78)
		end
		mark.name:ClearAllPoints()
		mark.name:SetPoint("LEFT", mark, "RIGHT", 2, 0)
	end
	for index = count + 1, #pool.quests do
		pool.quests[index]:Hide()
		pool.quests[index].name:Hide()
		pool.quests[index].icon:Hide()
	end
	Peek.questsShown = count
end

-- Your arrow, every frame while shown: its place and facing change as you walk and turn, and a look
-- every 0.1 s made it step behind you (seen in the game, 16 Dec). One position call and two writes.
function Peek.MoveArrow()
	if not (frame and Peek.hasArt and shownMap) then
		return
	end
	local spot = C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(shownMap, "player")
	local x, y = spot and (spot.x or (spot.GetXY and select(1, spot:GetXY()))), spot and (spot.y or (spot.GetXY and select(2, spot:GetXY())))
	if x and y then
		frame.arrow:Show()
		Place(frame.arrow, x, y)
		frame.arrow:SetRotation(GetPlayerFacing and GetPlayerFacing() or 0)
		Peek.arrowAt = { x, y }
	else
		frame.arrow:Hide()
		Peek.arrowAt = nil
	end
end

-- One look: the marks that move, and the art again on a new zone.
local function Look()
	local mapID = MapID()
	if mapID ~= shownMap then
		shownMap = mapID
		Peek.hasArt = mapID ~= nil and DrawArt(mapID) or false
		if not Peek.hasArt then
			HideFrom(pool.tiles, 1)
			HideFrom(pool.explored, 1)
			frame:SetSize(260, 60)
			frame.layout = { scale = 1, width = 260, height = 60 }
			frame.title:SetText("")
			frame.note:SetText("No map here")
			Peek.noMapAt = GetTime()
		else
			frame.note:SetText("")
		end
		UI.Fit(frame, "peekmap", frame.layout.width, frame.layout.height)
		Peek.Anchor()
	end
	if not Peek.hasArt then
		frame.arrow:Hide()
		frame.pin:Hide()
		frame.corpse:Hide()
		HideFrom(pool.party, 1)
		DrawQuests(-1)
		return
	end
	Peek.MoveArrow()
	local count = 0
	for index = 1, 4 do
		local unit = "party" .. index
		local at = UnitExists and UnitExists(unit) and C_Map.GetPlayerMapPosition(mapID, unit)
		if at and at.x then
			count = count + 1
			local dot = Pooled(pool.party, count, function()
				local d = marks:CreateTexture(nil, "OVERLAY", nil, 4)
				d:SetAtlas(Peek.PARTY)
				d:SetSize(16, 16)
				return d
			end)
			Place(dot, at.x, at.y)
		end
	end
	HideFrom(pool.party, count + 1)
	local pin = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
	if pin and pin.uiMapID == mapID and pin.position then
		local px = pin.position.x or (pin.position.GetXY and select(1, pin.position:GetXY()))
		local py = pin.position.y or (pin.position.GetXY and select(2, pin.position:GetXY()))
		local tracked = C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint and C_SuperTrack.IsSuperTrackingUserWaypoint()
		frame.pin:SetAtlas(tracked and Peek.PIN_TRACKED or Peek.PIN)
		frame.pin:Show()
		Place(frame.pin, px, py)
	else
		frame.pin:Hide()
	end
	-- (Your corpse, where the world map draws it: only while you have one on this map.)
	local corpse = C_DeathInfo and C_DeathInfo.GetCorpseMapPosition and C_DeathInfo.GetCorpseMapPosition(mapID)
	if corpse then
		local cx = corpse.x or (corpse.GetXY and select(1, corpse:GetXY()))
		local cy = corpse.y or (corpse.GetXY and select(2, corpse:GetXY()))
		frame.corpse:Show()
		Place(frame.corpse, cx, cy)
	else
		frame.corpse:Hide()
	end
	DrawQuests(mapID)
end

function Peek.Anchor()
	if not frame then
		return
	end
	local place = Settings().place
	local x = place:find("LEFT") and MARGIN or place:find("RIGHT") and -MARGIN or 0
	local y = place:find("TOP") and -MARGIN or place:find("BOTTOM") and MARGIN or 0
	local scale = frame:GetScale() or 1
	frame:ClearAllPoints()
	frame:SetPoint(place, UIParent, place, x / scale, y / scale)
	art:SetAlpha(Settings().opacity)
end

-- The pad button that opened it: the Peek Map bind's button, if it is down now (seen in the game,
-- 16 Dec: watching every button down at the press kept it open while another was still held). If
-- the bind's button is not down but others are (a press the bind list doesn't know), those; none
-- down (typed, or a keyboard key) = false, a toggle.
function Peek.OpeningButton()
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local down = state and state.buttons
	if not down then
		return false
	end
	if ns.Binds and ns.BIND_LAYERS and C_GamePad.ButtonBindingToIndex then
		for _, layer in ipairs(ns.BIND_LAYERS) do
			for spot, bind in pairs(ns.Binds()[layer] or {}) do
				for _, which in ipairs(ns.WHICH or {}) do
					local action = bind[which]
					local entry = ns.SPOT[spot]
					if action and action.kind == "special" and action.name == "PEEKMAP" and entry then
						local index = C_GamePad.ButtonBindingToIndex(entry.key)
						if index and down[index + 1] then
							return { [index + 1] = true }
						end
					end
				end
			end
		end
	end
	local list = false
	for index, isDown in pairs(down) do
		if isDown then
			list = list or {}
			list[index] = true
		end
	end
	return list
end

-- Whether any of the buttons down at the press is still down.
local function StillHeld()
	if previewing or not held then
		return true
	end
	local state = C_GamePad and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	local down = state and state.buttons
	if not down then
		return false
	end
	for index in pairs(held) do
		if down[index] then
			return true
		end
	end
	return false
end

local function OnUpdate(_, elapsed)
	since = since + elapsed
	if since < LOOK then
		Peek.MoveArrow()
		return
	end
	since = 0
	if not StillHeld() then
		Peek.Hide("let go")
		return
	end
	if not previewing and not Peek.hasArt and Peek.noMapAt and GetTime() - Peek.noMapAt >= NO_MAP_TIME then
		Peek.Hide("no map")
		return
	end
	Look()
end

function Peek.IsShown()
	return frame ~= nil and frame:IsShown()
end

function Peek.Show()
	if not part.on then
		return
	end
	Build()
	held = Peek.OpeningButton()
	shownMap = false
	blobKey = nil
	since = 0
	frame:SetScript("OnUpdate", OnUpdate)
	frame:Show()
	Look()
	ns.Log("ui", "peek map: shown (%s), map %s", held and "held" or "toggle", tostring(shownMap))
end

function Peek.Hide(why)
	if not frame or not frame:IsShown() then
		return
	end
	frame:SetScript("OnUpdate", nil)
	frame:Hide()
	held = nil
	previewing = nil
	ns.Log("ui", "peek map: hidden (%s)", why or "?")
end

-- The press: shows it; a toggle's second press hides it.
function Peek.Press()
	if previewing then
		return
	end
	if Peek.IsShown() and held == false then
		Peek.Hide("pressed again")
	elseif not Peek.IsShown() then
		Peek.Show()
	end
end

-- Live Preview (Minimap Settings' Peek Map rows): on, it shows as the press would and stays, held by
-- nothing, until the preview ends; off, it goes. A real press meanwhile can't come (the window has the pad).
function Peek.Preview(on)
	if on then
		if not part.on then
			return nil
		end
		if not previewing then
			Peek.Hide("preview")
			Peek.Show()
			held = false
			previewing = true
			ns.Log("ui", "peek map: preview")
		end
		return frame
	end
	if previewing then
		Peek.Hide("preview done")
	end
	return nil
end

function Peek.Previewing()
	return previewing == true and Peek.IsShown()
end

-- After a setting changed: drawn again on the next look.
function Peek.Refresh()
	shownMap = false
	blobKey = nil
	if Peek.IsShown() then
		Look()
	end
end

-- The test's door to the frame.
function Peek.Frame()
	return frame
end
Peek.Tick = OnUpdate

part.Disable = function()
	Peek.Hide("off")
end

part.Command("peek", function()
	Peek.Press()
end, "Peek Map: a see-through map of your zone while its button is held (a second /fpad peek hides it when typed)")
