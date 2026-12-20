-- Peek Map (UI/PeekMap.lua): a see-through map of the zone while its special action's button is held.
--  1. Held, it shows on the press; let go, it is gone on the next look. A press with no button down is a toggle.
--  2. It binds no key and takes no pad button.
--  3. In Combat the same.
--  4. Nothing is called on the game's world map.
--  5. The arrow sits where the game's position puts it; the zone's tiles and explored parts are laid out
--     as the game lays them.
--  6. Hidden, nothing runs.
--  7. Off with Gamepad mode off.
--  8. The layout check at every screen, every size, with the longest names.
-- Plus: your corpse, the world map's quests, the followed one in gold, Show Quests Off; no map art: "No map here".

local WATCHED, OTHER, FOLLOWED, DONE = 101, 102, 103, 104

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
end

function Run(ns)
	local UI = ns.UI
	local Peek = UI.PeekMap
	ns.db.welcomed = true
	SlashCmdList.FAMILIARPAD("debug")

	-- The game's answers the stand-in doesn't give by itself: quests on the map, the watch list, the
	-- followed quest, an explored piece.
	MOCK.questTitles[WATCHED] = "Wolves Across the Border"
	MOCK.questTitles[OTHER] = "Not Watched"
	MOCK.questTitles[FOLLOWED] = "The Fargodeep Mine"
	MOCK.questTitles[DONE] = "Kobold Candles"
	local onMap = {
		{ questID = WATCHED, x = 0.4, y = 0.6 }, { questID = OTHER, x = 0.5, y = 0.5 },
		{ questID = FOLLOWED, x = 0.3, y = 0.8 }, { questID = DONE, x = 0.6, y = 0.3 },
	}
	local watches = { WATCHED, FOLLOWED, DONE }
	C_QuestLog.GetQuestsOnMap = function() return onMap end
	C_QuestLog.GetNumQuestWatches = function() return #watches end
	C_QuestLog.GetQuestIDForQuestWatchIndex = function(index) return watches[index] end
	C_QuestLog.IsComplete = function(id) return id == DONE end
	C_SuperTrack.GetSuperTrackedQuestID = function() return FOLLOWED end
	C_MapExplorationInfo = { GetExploredMapTextures = function()
		return { { textureWidth = 300, textureHeight = 100, offsetX = 200, offsetY = 50, isShownByMouseOver = false,
			fileDataIDs = { 9001, 9002 } } }
	end }
	-- (Every call on the world map counted: promise 4.)
	local mapCalls = 0
	WorldMapFrame = setmetatable({}, { __index = function() mapCalls = mapCalls + 1; return function() end end })

	MOCK.map = 1429 -- (Elwynn Forest's uiMapID)
	MOCK.mapNames[1429] = "Elwynn Forest"
	MOCK.position = { 0.5, 0.25 }
	MOCK.facing = 1

	local SQUARE = 3
	MOCK.padState = MOCK.padState or {}
	MOCK.padState.buttons = MOCK.padState.buttons or {}
	local function Pad(down)
		MOCK.padState.buttons[SQUARE] = down or false
	end
	local function Keys()
		local list = {}
		for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PAD4", "PADDUP", "PADDDOWN", "PADLSHOULDER", "PADRSHOULDER" }) do
			list[key] = GetBindingAction(key)
		end
		return list
	end

	-- Pure parts.
	local x, y = Peek.TileSpot(6, 4, 256, 256)
	equal(x .. "," .. y, "256,256", "tile 6 of 4 a row: second row, second column")
	local pieces = Peek.ExploredTiles({ textureWidth = 300, textureHeight = 100, offsetX = 200, offsetY = 50,
		fileDataIDs = { 9001, 9002 } }, 256, 256)
	equal(#pieces, 2, "an explored piece 300 wide: two tiles")
	equal(pieces[2].x .. "," .. pieces[2].width .. "," .. pieces[2].right, "456,44,0.6875", "its last tile: 44 wide of a 64 file, as the game's")
	equal(pieces[1].bottom, 100 / 128, "100 tall of a 128 file")
	equal(Peek.ShortName("Hunting the Riverpaw Gnolls"), "Hunting the Riverpaw Gnolls", "a usual name whole (seen cut to two words in the game, 16 Dec)")
	equal(Peek.ShortName("Kobold Candles"), "Kobold Candles", "a short one whole")

	-- Which quests: the world map's rule (QuestDataProvider.lua ShouldShowQuest, 1.60.1.71427).
	do
		local was = { C_QuestLog.GetQuestsOnMap, C_QuestLog.IsQuestTask, C_QuestLog.GetNextWaypointForMap, rawget(_G, "HaveQuestData") }
		C_QuestLog.GetQuestsOnMap = function()
			return { { questID = 1, x = 0.1, y = 0.1 }, { questID = 2, x = 0.2, y = 0.2, isMapIndicatorQuest = true },
				{ questID = 3, x = 0.3, y = 0.3 }, { questID = 4, x = 0.4, y = 0.4 } }
		end
		C_QuestLog.IsQuestTask = function(id) return id == 3 end
		HaveQuestData = function(id) return id ~= 4 end
		C_QuestLog.GetNextWaypointForMap = function(id) if id == 9 then return 0.9, 0.8 end end
		local ids = {}
		for _, quest in ipairs(Peek.QuestsShown(1429, 9)) do
			table.insert(ids, quest.questID)
		end
		equal(table.concat(ids, ","), "1,9", "the world map's set: no map indicator, bonus objective or quest without data; the followed one's waypoint added")
		C_QuestLog.GetQuestsOnMap, C_QuestLog.IsQuestTask, C_QuestLog.GetNextWaypointForMap, HaveQuestData = was[1], was[2], was[3], was[4]
	end
	equal(Peek.ShortName("The Very Long Name of a Quest That Goes On"), "The Very Long Name of a Quest...", "a very long one cut at a word, with ...")

	-- 1, 2. Held.
	local before = Keys()
	Pad(true)
	SlashCmdList.FAMILIARPAD("peek")
	local frame = Peek.Frame()
	check(Peek.IsShown(), "held: it shows on the press")
	equal(frame.title:GetText(), "Elwynn Forest", "the zone's name on top")
	for key, action in pairs(Keys()) do
		equal(action, before[key], "held: " .. key .. " keeps its bind")
	end
	-- 5. The art and the arrow.
	local tiles = 0
	for _, region in ipairs({ frame:GetChildren() }) do
		for _, tex in ipairs({ region:GetRegions() }) do
			if tex:IsShown() and tex.GetTexture and tex:GetTexture() == 1429 * 100 + 1 then
				tiles = tiles + 1
			end
		end
	end
	equal(tiles, 1, "the zone's first tile drawn from the game's own art")
	local width, height = frame:GetSize()
	equal(math.floor(height + 0.5), 420, "Medium: 420 tall on the design screen")
	equal(math.floor(width + 0.5), math.floor(420 * 1002 / 668 + 0.5), "as wide as the map's own shape")
	check(frame.arrow:IsShown(), "your arrow shows")
	local _, _, _, ax, ay = frame.arrow:GetPoint(1)
	equal(math.floor(ax + 0.5) .. "," .. math.floor(ay + 0.5), math.floor(0.5 * width + 0.5) .. "," .. math.floor(-0.25 * height + 0.5), "the arrow where the game's position is")
	-- Quests: the watched ones only, the followed one in gold.
	equal(Peek.questsShown, 4, "every quest the world map shows, tracked or not (an untracked turn-in seen missing in the game, 18 Dec)")
	local atlases = {}
	for _, region in ipairs({ frame:GetChildren() }) do
		for _, tex in ipairs({ region:GetRegions() }) do
			if tex:IsShown() and tex.GetAtlas and tex:GetAtlas() then
				atlases[tex:GetAtlas()] = (atlases[tex:GetAtlas()] or 0) + 1
			end
		end
	end
	equal(atlases[Peek.QUEST], 3, "three quests on the game's round back")
	equal(atlases[Peek.QUEST_FOLLOWED], 1, "the followed one on the game's followed back")
	equal(atlases["Quest-In-Progress-Icon-yellow"], 2, "the two in progress show the game's dots")
	equal(atlases["Quest-In-Progress-Icon-Brown"], 1, "the followed one shows the game's brown dots")
	equal(atlases["UI-QuestIcon-TurnIn-Normal"], 1, "the complete one shows the game's turn-in mark")
	-- The followed quest's area: the world map's own blob frame, its look, the followed quest only.
	check(frame.blob and frame.blob.kind == "QuestPOIFrame", "the area is the game's own blob frame")
	equal(frame.blob.look.SetFillTexture, Peek.BLOB_FILL, "drawn with the world map's blob fill")
	check(not Peek.blobQuest, "the game's Quest Objectives setting off: no area, as on the world map")
	-- The arrow follows every frame, not only on the 0.1 s look.
	MOCK.position = { 0.6, 0.25 }
	MOCK.facing = 2
	Peek.Tick(nil, 0.016)
	_, _, _, ax = frame.arrow:GetPoint(1)
	equal(math.floor(ax + 0.5), math.floor(0.6 * width + 0.5), "the arrow moves on the next frame, before the 0.1 s look")
	-- Your corpse: the world map's own pin where the game puts it, only while you have one on this map
	-- (DeathMapDataProvider, 1.60.1.71427).
	check(not frame.corpse:IsShown(), "alive: no corpse mark")
	local corpseMap
	C_DeathInfo = { GetCorpseMapPosition = function(mapID)
		if mapID == corpseMap then
			return { GetXY = function() return 0.7, 0.4 end }
		end
	end }
	corpseMap = 1429
	Peek.Tick(nil, 0.2)
	check(frame.corpse:IsShown(), "dead: your corpse shows")
	equal(frame.corpse:GetTexture(), "Interface\\Minimap\\POIIcons", "drawn with the world map's corpse pin")
	local _, _, _, cx, cy = frame.corpse:GetPoint(1)
	equal(math.floor(cx + 0.5) .. "," .. math.floor(cy + 0.5), math.floor(0.7 * width + 0.5) .. "," .. math.floor(-0.4 * height + 0.5), "the corpse where the game's position is")
	corpseMap = 1430
	Peek.Tick(nil, 0.2)
	check(not frame.corpse:IsShown(), "a corpse on another map: not on this one")
	C_DeathInfo = nil
	MOCK.position = { 0.5, 0.25 }
	Peek.Tick(nil, 0.2)
	check(Peek.IsShown(), "still held: still shown")
	Pad(false)
	Peek.Tick(nil, 0.2)
	check(not Peek.IsShown(), "let go: gone on the next look")

	-- Bound: the Peek Map's own button closes it, even with another button still down (seen in the
	-- game, 16 Dec: it stayed open until every button was up).
	ns.SetBind("", "left", "combat", { kind = "special", name = "PEEKMAP" })
	local LEFT = C_GamePad.ButtonBindingToIndex(ns.SPOT.left.key) + 1
	MOCK.padState.buttons[LEFT] = true
	Pad(true)
	SlashCmdList.FAMILIARPAD("peek")
	check(Peek.IsShown(), "bound: it shows on the press")
	MOCK.padState.buttons[LEFT] = false
	Peek.Tick(nil, 0.2)
	check(not Peek.IsShown(), "bound: its button let go, gone while another is still down")
	Pad(false)
	ns.SetBind("", "left", "combat", nil)

	-- A toggle: no button down.
	SlashCmdList.FAMILIARPAD("peek")
	Peek.Tick(nil, 0.2)
	check(Peek.IsShown(), "no button down at the press: it stays")
	SlashCmdList.FAMILIARPAD("peek")
	check(not Peek.IsShown(), "and the next press hides it")

	-- The followed quest's area, with the game's setting on (the author, 17 Dec: "the blue splotches
	-- only for the focused quest").
	MOCK.cvars.questPOI = true
	MOCK.questBlobs[FOLLOWED], MOCK.questBlobs[WATCHED] = true, true
	Pad(true)
	SlashCmdList.FAMILIARPAD("peek")
	equal(Peek.blobQuest, FOLLOWED, "the followed quest's area is drawn")
	check(frame.blob.drawn[FOLLOWED] and not frame.blob.drawn[WATCHED], "its area only, not another tracked quest's")
	equal(frame.blob.mapID, 1429, "on the zone's map")
	check(frame.blob:IsShown(), "and shown")
	Pad(false)
	Peek.Tick(nil, 0.2)
	Peek.Settings().quests = false
	Pad(true)
	SlashCmdList.FAMILIARPAD("peek")
	check(not Peek.blobQuest and not frame.blob:IsShown(), "Show Quests Off: no area either")
	Pad(false)
	Peek.Tick(nil, 0.2)
	Peek.Settings().quests = true
	MOCK.cvars.questPOI = nil

	-- Live Preview: shown with no button held, it stays until the preview ends; a press meanwhile does nothing.
	check(Peek.Preview(true) == frame and Peek.Previewing(), "the preview shows it")
	Peek.Tick(nil, 0.2)
	Peek.Tick(nil, 0.2)
	check(Peek.IsShown(), "the preview: no button holds it, it stays")
	SlashCmdList.FAMILIARPAD("peek")
	check(Peek.IsShown(), "a press during the preview doesn't hide it")
	Peek.Preview(false)
	check(not Peek.IsShown(), "the preview done: gone")
	check(frame:GetScript("OnUpdate") == nil, "and nothing runs")

	-- 3. In Combat.
	MOCK.EnterCombat()
	Pad(true)
	SlashCmdList.FAMILIARPAD("peek")
	check(Peek.IsShown(), "In Combat: it shows")
	Pad(false)
	Peek.Tick(nil, 0.2)
	check(not Peek.IsShown(), "In Combat: let go, gone")
	MOCK.LeaveCombat()

	-- Show Quests Off.
	Peek.Settings().quests = false
	Pad(true)
	SlashCmdList.FAMILIARPAD("peek")
	equal(Peek.questsShown, 0, "Show Quests Off: no quest marks")
	Pad(false)
	Peek.Tick(nil, 0.2)
	Peek.Settings().quests = true

	-- No map art here.
	MOCK.noMapArt[1429] = true
	Pad(true)
	SlashCmdList.FAMILIARPAD("peek")
	equal(frame.note:GetText(), "No map here", "no map art: says so")
	Pad(false)
	Peek.Tick(nil, 0.2)
	MOCK.noMapArt[1429] = nil

	-- 6. Hidden, nothing runs.
	check(frame:GetScript("OnUpdate") == nil, "hidden: no OnUpdate")

	-- 4.
	equal(mapCalls, 0, "nothing called on the game's world map")

	-- 8. Every screen, every size, the longest names.
	MOCK.mapNames[1429] = "The Longest Zone Name The Game Could Have"
	MOCK.questTitles[WATCHED] = "A Very Long Quest Title That Goes On And On"
	for _, size in ipairs(Peek.SIZES) do
		Peek.Settings().size = size[1]
		for _, screen in ipairs(MOCK.SCREENS) do
			MOCK.uiParentSize = { screen[1], screen[2] }
			Pad(true)
			SlashCmdList.FAMILIARPAD("peek")
			MOCK.Flush()
			MOCK.ResolveLayout()
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(frame))) do
				check(false, ("Peek Map %s at %dx%d: %s"):format(size[2], screen[1], screen[2], problem.text))
			end
			for _, problem in ipairs(UI.FitProblems(frame)) do
				check(false, ("Peek Map %s at %dx%d: %s"):format(size[2], screen[1], screen[2], problem.text))
			end
			Pad(false)
			Peek.Tick(nil, 0.2)
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	Peek.Settings().size = "medium"

	-- 7. Gamepad mode off.
	Pad(true)
	SlashCmdList.FAMILIARPAD("peek")
	MOCK.GamepadMode(false)
	check(not Peek.IsShown(), "Gamepad mode off: gone")
	SlashCmdList.FAMILIARPAD("peek")
	check(not Peek.IsShown(), "and /fpad peek shows nothing while off")
	MOCK.GamepadMode(true)
	Pad(false)
	C_MapExplorationInfo = nil -- (the stand-in has none: put back as it was)
end
