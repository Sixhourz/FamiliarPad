-- Hide Chat's Activity Feed, toasts and feed sources (Core/ChatHide): Forever Chat Toggle 0.13.1's
-- own test cases (its tests/verify.py, commit 6c93039) ported case by case with their own words.
-- The cases that drove its Blizzard Settings pages set the saved values straight here; FamiliarPad's
-- pages have their own tests.

local made = {}
local function Global(name, value)
	_G[name] = value
	table.insert(made, name)
	return value
end
local STRINGS = {
	LOOT_ITEM_SELF = 'You receive loot: %s.', LOOT_ITEM_SELF_MULTIPLE = 'You receive loot: %sx%d.',
	LOOT_ITEM_PUSHED_SELF = 'You receive item: %s.', LOOT_ITEM_PUSHED_SELF_MULTIPLE = 'You receive item: %sx%d.',
	LOOT_ITEM_CREATED_SELF = 'You create: %s.', LOOT_ITEM_CREATED_SELF_MULTIPLE = 'You create: %sx%d.',
	LOOT_ITEM = '%s receives loot: %s.',
	YOU_LOOT_MONEY = 'You loot %s', LOOT_MONEY_SPLIT = 'Your share of the loot is %s.',
	GOLD_AMOUNT = '%d Gold', SILVER_AMOUNT = '%d Silver', COPPER_AMOUNT = '%d Copper',
	CURRENCY_GAINED = 'You receive currency: %s.', CURRENCY_GAINED_MULTIPLE = 'You receive currency: %s x%d.',
	FACTION_STANDING_INCREASED = 'Reputation with %s increased by %d.', FACTION_STANDING_DECREASED = 'Reputation with %s decreased by %d.',
	FACTION_STANDING_INCREASED_ACH_BONUS = 'Reputation with %s increased by %d. (+%.1f bonus)', FACTION_STANDING_CHANGED = 'You are now %s with %s.',
	FACTION_STANDING_LABEL5 = 'Friendly',
	SKILL_RANK_UP = 'Your skill in %s has increased to %d.',
	COMBATLOG_HONORGAIN = '%s dies, honorable kill Rank: %s (Estimated Honor Points: %d)',
	COMBATLOG_HONORGAIN_NO_RANK = '%s dies, honorable kill (%d Honor Points)',
	COMBATLOG_HONORAWARD = 'You have been awarded %d honor points.',
	ERR_QUEST_ACCEPTED_S = 'Quest accepted: %s', ERR_QUEST_COMPLETE_S = '%s completed.',
}

function BeforeLoad()
	CHAT_FRAMES = { "ChatFrame1" }
	NUM_CHAT_WINDOWS = 1
	Global("ChatFrame1", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame1EditBox", CreateFrame("EditBox", nil, UIParent)):Hide()
end

function Run(ns)
	local CH = ns.ChatHide
	local driver = CH.driver
	local db = ns.db.chatHide
	db.chatFadeDuration = 0
	local function tick(s) MOCK.now = MOCK.now + s; driver.scripts.OnUpdate(driver, s) end
	local function cmd(s) CH.Command(s) end
	local function event(e, ...) driver.scripts.OnEvent(driver, e, ...) end
	for name, text in pairs(STRINGS) do Global(name, text) end
	Global("FACTION_BAR_COLORS", { [5] = { r = 0, g = .6, b = .1 } })
	Global("ColorManager", { GetColorDataForItemQuality = function(q) return { r = q / 10, g = .5, b = .5 } end })
	Global("RAID_CLASS_COLORS", { DRUID = { r = 1, g = .49, b = .04 }, MAGE = { r = .25, g = .78, b = .92 } })
	Global("ChatTypeInfo", { WHISPER = { r = .7, g = .1, b = .9 }, GUILD = { r = .1, g = .8, b = .2 } })
	Global("Ambiguate", function(name) return (name:gsub('%-.*$', '')) end)
	Global("GetPlayerInfoByGUID", function(guid) if guid == 'Player-1-MEOWI' then return 'Druid', 'DRUID' elseif guid == 'Player-1-JAINA' then return 'Mage', 'MAGE' end end)
	Global("GetMoney", function() return 123456 end)
	local itemRefs = {}
	Global("SetItemRef", function(link, text, button) itemRefs[#itemRefs + 1] = { link, text, button } end)
	-- (the game's own tables, swapped for this test and put back at its end)
	local swapped = {}
	local function Swap(where, key, value)
		table.insert(swapped, { where, key, where[key] })
		where[key] = value
	end
	local itemQuality = { [2589] = 1, [117] = 0, [3576] = 2, [4540] = 3 }
	local function itemID(link) return tonumber(link:match('item:(%d+)')) end
	Swap(C_Item, "GetItemQualityByID", function(link) return itemQuality[itemID(link)] end)
	Swap(C_Item, "GetItemInfoInstant", function(link) local id = itemID(link); return id, '', '', '', 1000 + id end)
	Swap(_G, "UnitGUID", function() return 'Player-1-ME' end)
	Swap(_G, "UnitName", function() return 'Tester' end)
	Swap(_G, "UnitClass", function() return 'Mage', 'MAGE' end)
	Swap(_G, "UnitFactionGroup", function() return 'Horde' end)
	Swap(C_CurrencyInfo, "GetCoinTextureString", function(c) return c .. ' copper' end)
	Swap(C_CurrencyInfo, "GetCurrencyInfoFromLink", function() return { iconFileID = 4242, quality = 3 } end)
	Swap(C_QuestLog, "GetTitleForQuestID", function(id) return ({ [1001] = 'The Defias Brotherhood', [1002] = 'Collecting Kelp' })[id] end)
	Swap(C_QuestLog, "GetQuestObjectives", function() return { { text = 'Murloc Fin: 0/8', finished = false } } end)
	Swap(C_Reputation, "GetNumFactions", function() return 2 end)
	Swap(C_Reputation, "GetWatchedFactionData", function() return { name = 'Stormwind' } end)
	Swap(C_Reputation, "GetFactionDataByIndex", function(i) return ({ { name = 'Alliance', isHeader = true }, { name = 'Stormwind', reaction = 5, currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 4250 } })[i] end)
	Swap(C_SkillInfo, "GetNumSkillLines", function() return 2 end)
	Swap(C_SkillInfo, "GetSkillLineInfo", function(i) return ({ { name = 'Weapon Skills', isHeader = true }, { name = 'Swords', isHeader = false, skillID = 43, rank = 45, maxRank = 50 } })[i] end)
	Swap(GameTooltip, "SetHyperlink", function(self, link) self.hyperlink = link end)
	local function TipText() return GameTooltip.lines[1] end
	local function Texture(region) return region.texture end
	local function Color(region) return region.color or region.vertexColor or {} end
	local secretOld = issecretvalue

	-- Activity feed: sources push rows where chat would be, only while chat is hidden.
	local F = CH.Feed
	local pad = false
	InputUtil = { IsGamepadUIEnabled = function() return pad end }
	local function fire(e, ...) F.listener.scripts.OnEvent(F.listener, e, ...) end
	local function link(id, name, color) return '|cff' .. (color or 'ffffff') .. '|Hitem:' .. id .. '::::::::10:::::|h[' .. name .. ']|h|r' end
	local cloth, fang, bracers, blade = link(2589, 'Linen Cloth'), link(117, 'Broken Fang', '9d9d9d'), link(3576, 'Leather Bracers', '1eff00'), link(4540, 'Thorn Blade', '0070dd')
	local function live() local n = 0; for _, r in ipairs(F.model.rows) do if not r.out then n = n + 1 end end; return n end
	local function loot(message) fire('CHAT_MSG_LOOT', message); tick(.05) end
	equal(F.holder.points.BOTTOMLEFT and F.holder.points.BOTTOMLEFT[1], ChatFrame1, 'feed sits on the chat window')
	equal(F.Pattern('%1$s gets %2$d (x).'), '^(.+) gets (%d+) %(x%)%.$', 'positional formats and magic characters')
	check(CH.ParseLoot('You receive loot: ' .. cloth .. 'x12.') == cloth and select(3, CH.ParseLoot('You receive loot: ' .. cloth .. 'x12.')) == 12, 'count parsed')
	equal(select(2, CH.ParseLoot('You create: ' .. cloth .. '.')), 'item:2589::::::::10:::::', 'crafted items')
	equal(CH.ParseLoot('Bob receives loot: ' .. cloth .. '.'), nil, 'other players are ignored')
	check(F.Number(1234567) == '1,234,567' or F.Number(1234567) == BreakUpLargeNumbers(1234567), 'thousands separators')
	cmd('show'); tick(.1)
	loot('You receive loot: ' .. cloth .. 'x2.'); equal(#F.model.rows, 0, 'nothing while chat is visible')
	cmd('hide'); tick(.1); check(not ChatFrame1:IsShown(), "hidden")
	loot('You receive loot: ' .. cloth .. 'x2.')
	local row = F.model.rows[1]
	check(live() == 1 and row.count == 2 and row.frame.text:GetText() == cloth and row.frame.count:GetText() == '\195\1512', 'row shows the link and count')
	check(Texture(row.frame.icon) == 3589 and Color(row.frame.border)[1] == .1, 'item icon and quality border')
	loot('You receive loot: ' .. cloth .. '.'); check(live() == 1 and row.count == 3 and row.frame.count:GetText() == '\195\1513', 'repeats merge')
	loot('You receive item: ' .. bracers .. '.'); check(live() == 2 and Color(F.model.rows[2].frame.border)[1] == .2, "pushed items, in their quality")
	db.feed.sources.items.minQuality = 1
	loot('You receive loot: ' .. fang .. '.'); equal(live(), 2, 'below the minimum quality')
	db.feed.sources.items.minQuality = 0
	loot('Bob receives loot: ' .. blade .. '.'); equal(live(), 2, 'other players')
	local secret = 'You receive loot: ' .. blade .. '.'
	issecretvalue = function(v) return v == secret end
	loot(secret); equal(live(), 2, 'secret messages are skipped')
	issecretvalue = secretOld
	MOCK.mouseOver = row.frame; tick(10); equal(live(), 2, 'hovering pauses the timers')
	MOCK.mouseOver = nil; tick(6.1); equal(live(), 0, 'entries expire'); tick(.7); equal(#F.model.rows, 0, 'faded rows are released')
	loot('You receive loot: ' .. blade .. '.')
	local b = F.model.rows[1]
	b.frame.scripts.OnEnter(b.frame); check(GameTooltip.hyperlink == blade and GameTooltip:GetOwner() == b.frame, 'hover shows the item tooltip')
	b.frame.scripts.OnClick(b.frame, 'LeftButton')
	check(#itemRefs == 1 and itemRefs[1][1] == 'item:4540::::::::10:::::' and itemRefs[1][2] == blade, 'click works like the link in chat')
	pad = true; b.frame.scripts.OnClick(b.frame, 'LeftButton'); equal(#itemRefs, 1, 'no Blizzard windows with the controller UI'); pad = false
	b.frame.scripts.OnClick(b.frame, 'RightButton'); tick(.3); equal(#F.model.rows, 0, 'right-click dismisses')
	db.feed.rows = 3
	for i = 1, 5 do fire('CHAT_MSG_LOOT', 'You receive loot: ' .. link(5000 + i, 'Item ' .. i) .. '.') end; tick(.05)
	check(live() == 3 and F.model.rows[#F.model.rows].frame.text:GetText():find('Item 5', 1, true) ~= nil, 'oldest entries make room')
	db.feed.rows = 6
	cmd('show'); tick(.1); tick(.3); equal(#F.model.rows, 0, 'showing chat clears the feed')
	cmd('hide'); fire('CHAT_MSG_LOOT', 'You receive loot: ' .. cloth .. '.'); equal(#F.model.rows, 1, 'loot in the frame chat hides is kept')
	cmd('show'); tick(.1); tick(.3); cmd('hide'); tick(.1)
	MOCK.xp.now, MOCK.xp.max, MOCK.level = 100, 1000, 10
	fire('PLAYER_ENTERING_WORLD')
	MOCK.xp.now = 250; fire('PLAYER_XP_UPDATE', 'player'); tick(.05)
	local x = F.model.rows[1]
	check(x.count == 150 and x.frame.text:GetText() == '+150 XP' and x.frame.count:GetText() == '' and Texture(x.frame.icon) == 'Interface\\Icons\\XP_Icon', 'experience row')
	fire('PLAYER_XP_UPDATE', 'party1'); MOCK.xp.now = 900; fire('PLAYER_XP_UPDATE', 'player'); tick(.05); equal(x.count, 800, 'gains add up')
	MOCK.level, MOCK.xp.now, MOCK.xp.max = 11, 50, 1200; fire('PLAYER_XP_UPDATE', 'player'); tick(.05); equal(x.count, 950, 'a level-up counts the rest of the old bar')
	MOCK.xp.now = 20; fire('PLAYER_XP_UPDATE', 'player'); tick(.05); equal(x.count, 2120, 'the bar wrapped before the level changed')
	MOCK.level, MOCK.xp.max = 12, 1400; fire('PLAYER_XP_UPDATE', 'player'); tick(.05); equal(x.count, 2120, 'no double count when the level catches up')
	db.feed.sources.xp.enabled = false; MOCK.xp.now = 500; fire('PLAYER_XP_UPDATE', 'player'); tick(.05); equal(x.count, 2120, 'a source that is off adds nothing')
	db.feed.sources.xp.enabled = true; MOCK.xp.now = 600; fire('PLAYER_XP_UPDATE', 'player'); tick(.05); equal(x.count, 2220, 'tracking continued while off')
	x.frame.scripts.OnEnter(x.frame); equal(TipText(), 'Experience', 'experience tooltip')
	cmd('show'); tick(.5)
	MOCK.bagLinks = { [0] = { cloth, fang, bracers } }
	cmd('feedtest'); tick(.1); check(#F.model.rows == 0 and F.pending ~= nil, 'samples wait until chat hides')
	cmd('hide'); tick(.1); check(live() == 6 and not F.pending, 'samples: two bag items, money, experience, reputation and a skill')
	MOCK.bagLinks = {}
	db.feed.life = 20; db.feed.sources.items.minQuality = 3
	CH.ResetDefaults()
	check(ns.db.chatHide.feed.life == 6 and ns.db.chatHide.feed.rows == 6 and ns.db.chatHide.feed.sources.items.minQuality == 0 and ns.db.chatHide.feed.sources.xp.enabled == true, 'defaults restore the feed')
	db = ns.db.chatHide
	db.feed.rows = 99; db.feed.sources.items.minQuality = 7; db.feed.sources.xp.enabled = 'yes'; F.InitDB(db)
	check(db.feed.rows == 10 and db.feed.sources.items.minQuality == 0 and db.feed.sources.xp.enabled == true, 'saved feed settings are validated')
	cmd('show'); tick(.4)

	-- Toasts: cards above the chat button for sources with Toast on, only while chat is hidden.
	do
		db.chatFadeDuration = 0
		local T = CH.Toast
		local button = CH.button
		local height = UIParent.GetHeight
		UIParent.GetHeight = function() return 1080 end -- (the stand-in's screen, without its geometry)
		local function cards() local n = 0; for _, r in ipairs(T.model.rows) do if not r.out then n = n + 1 end end; return n end
		local function whisper(text, sender, guid) event('CHAT_MSG_WHISPER', text, sender, '', '', '', '', 0, 0, '', 0, 1, guid); tick(.05) end
		local function newest() return T.model.rows[#T.model.rows] end
		check(db.rules.WHISPER.toast == true and db.rules.BN_WHISPER.toast == true and db.rules.GUILD.toast == false, 'whispers toast by default')
		cmd('show'); tick(.1); whisper('yo :)', 'Meowi-Hillmont', 'Player-1-MEOWI'); equal(#T.model.rows, 0, 'no toasts while chat is visible')
		SettingsPanel = CreateFrame('Frame'); cmd('hide'); tick(.1)
		whisper('busy', 'Meowi-Hillmont', 'Player-1-MEOWI'); check(ChatFrame1:IsShown() and #T.model.rows == 0, 'no toasts while Settings holds chat open')
		SettingsPanel:Hide(); SettingsPanel = nil
		cmd('hide'); tick(.1)
		whisper('yo :)', 'Meowi-Hillmont', 'Player-1-MEOWI')
		local card = newest()
		check(cards() == 1 and card.frame.title:GetText() == 'Meowi' and card.frame.body:GetText() == 'yo :)' and card.frame.label:GetText() == 'Whisper', 'sender, message and channel')
		check((card.frame.borderColor or {})[1] == .7 and Color(card.frame.title)[1] == 1, 'channel-colored border and class-colored name')
		local hp = T.holder.points; check(hp.BOTTOM ~= nil and hp.BOTTOM[1] == button, 'toasts sit above the chat button')
		whisper('want to run Deadmines?', 'Meowi-Hillmont', 'Player-1-MEOWI')
		check(cards() == 1 and card.count == 2 and card.frame.title:GetText() == 'Meowi (2)' and card.frame.body:GetText() == 'want to run Deadmines?', 'same sender updates one toast')
		whisper('hi', 'Tester', 'Player-1-ME'); equal(cards(), 1, 'your own messages do not toast')
		local function guild() event('CHAT_MSG_GUILD', 'anyone need ore?', 'Thrall', '', '', '', '', 0, 0, '', 0, 2, 'Player-1-THRALL'); tick(.05) end
		guild(); equal(cards(), 1, 'guild toasts start off')
		db.rules.GUILD.toast = true
		guild(); check(cards() == 2 and newest().frame.label:GetText() == 'Guild' and Color(newest().frame.title)[2] == .8, 'guild toast in the guild color')
		db.rules.WHISPER.action = 'temporary'
		whisper('still hidden?', 'Jaina-Hillmont', 'Player-1-JAINA')
		check(not ChatFrame1:IsShown() and cards() == 3, 'manual hiding wins over Reveal, so the message toasts')
		cmd('auto'); tick(.3); check(not ChatFrame1:IsShown() and cards() == 3, 'automatic mode keeps chat and toasts as they were')
		whisper('are you there?', 'Jaina-Hillmont', 'Player-1-JAINA'); check(ChatFrame1:IsShown(), 'a Reveal rule opens chat')
		for _, r in ipairs(T.model.rows) do check(r.body ~= 'are you there?', 'a message whose rule reveals chat never toasts') end
		tick(.3); equal(cards(), 0, 'no toast for a revealed message, and open chat clears toasts')
		db.rules.WHISPER.action = 'notify'; tick(3.2); check(not ChatFrame1:IsShown(), 'chat hides again')
		whisper('ping', 'Jaina-Hillmont', 'Player-1-JAINA')
		local j = newest(); equal(Color(j.frame.title)[3], .92, 'mage-colored name')
		j.frame.scripts.OnClick(j.frame, 'LeftButton'); check(ChatFrame1:IsShown(), 'clicking a toast reveals chat')
		tick(.3); equal(cards(), 0, 'toasts clear once chat is open')
		tick(3.1); check(not ChatFrame1:IsShown(), 'chat hides again after the reveal duration')
		whisper('one', 'Meowi-Hillmont', 'Player-1-MEOWI'); local m = newest()
		MOCK.mouseOver = m.frame; tick(20); equal(cards(), 1, 'hovering pauses toasts')
		MOCK.mouseOver = nil; tick(8.1); equal(cards(), 0, 'toasts expire'); tick(.7)
		whisper('two', 'Meowi-Hillmont', 'Player-1-MEOWI'); m = newest()
		m.frame.scripts.OnClick(m.frame, 'RightButton'); tick(.3); equal(#T.model.rows, 0, 'right-click dismisses')
		for i = 1, 5 do whisper('hello', 'Friend' .. i, '') end; equal(cards(), 3, 'at most three toasts')
		cmd('show'); tick(.1); tick(.3); equal(#T.model.rows, 0, "shown chat clears them"); cmd('hide'); tick(.1)
		local function secretValue() return setmetatable({}, { __concat = function() error('joined a secret') end, __index = function() error('read a secret') end }) end
		local text, sender = secretValue(), secretValue()
		issecretvalue = function(v) return v == text or v == sender end
		whisper(text, sender, 'Player-1-MEOWI'); whisper(text, sender, 'Player-1-MEOWI')
		issecretvalue = secretOld
		check(cards() == 2 and newest().frame.body:GetText() == text and newest().frame.title:GetText() == sender, 'secret messages show but never merge')
		cmd('show'); tick(.4); cmd('hide'); tick(.1)
		button.GetCenter = function() return 500, 900 end
		whisper('down here', 'Meowi-Hillmont', 'Player-1-MEOWI')
		check(T.holder.points.TOP ~= nil and T.holder.points.TOP[2] == 'BOTTOM', 'toasts go below a button near the top')
		button.GetCenter = nil
		cmd('show'); tick(.4)
		cmd('toasttest'); tick(.1); check(#T.model.rows == 0 and T.pending ~= nil, 'sample waits for chat to hide')
		cmd('hide'); tick(.1); check(cards() == 1 and newest().frame.title:GetText() == 'Tester' and not T.pending, 'sample toast')
		db.toastLife = 30; db.rules.GUILD.toast = true
		CH.ResetDefaults(); db = ns.db.chatHide
		check(db.toastLife == 8 and db.toastMax == 3 and db.rules.GUILD.toast == false and db.rules.WHISPER.toast == true, 'defaults restore toasts')
		local old = { hidden = true, delay = 3, rules = { WHISPER = { action = 'notify', glow = 'pulse' }, GUILD = { action = 'notify', glow = 'default' } } }
		CH.InitRules(old); check(old.rules.WHISPER.toast == true and old.rules.GUILD.toast == false, 'saved rules from 0.10 get toast defaults')
		cmd('show'); tick(.4)
		UIParent.GetHeight = height
	end

	-- More feed sources: money, currencies, reputation, skills and quests.
	do
		db.chatFadeDuration = 0; db.feed.rows = 10
		local function find(test) for _, r in ipairs(F.model.rows) do if not r.out and test(r) then return r end end end
		local function text(r) return r.frame.text:GetText() end
		cmd('hide'); tick(.1)
		equal(F.Pattern('Reputation with %s increased by %d. (+%.1f bonus)'), '^Reputation with (.+) increased by (%d+)%. %(%+([%d%.,]+) bonus%)$', 'decimal formats')
		check(CH.ParseMoney('1 Gold, 5 Silver, 3 Copper') == 10503 and CH.ParseMoney('42 Copper') == 42 and CH.ParseMoney('a fish') == nil, 'money amounts')
		fire('CHAT_MSG_MONEY', 'You loot 1 Gold, 5 Silver, 3 Copper'); fire('CHAT_MSG_MONEY', 'Your share of the loot is 25 Copper.'); tick(.05)
		local coins = find(function(r) return r.key == 'money' end)
		check(coins and coins.count == 10528 and text(coins) == '10528 copper' and Texture(coins.frame.icon) == 'Interface\\Icons\\INV_Misc_Coin_01', 'looted coins add up')
		fire('QUEST_TURNED_IN', 1001, 500, 300); tick(.05); equal(coins.count, 10828, 'quest reward money joins the money row')
		local done = find(function(r) return r.questID == 1001 end)
		check(done and text(done) == 'The Defias Brotherhood completed.' and done.frame.icon.atlas == 'questturnin', 'turned-in quest')
		coins.frame.scripts.OnEnter(coins.frame); equal(TipText(), 'Money', 'money tooltip')
		fire('CHAT_MSG_CURRENCY', 'You receive currency: |cffffffff|Hcurrency:1166:0|h[Timewarped Badge]|h|r x10.'); tick(.05)
		local badge = find(function(r) return r.linkData == 'currency:1166:0' end)
		check(badge and badge.count == 10 and Texture(badge.frame.icon) == 4242 and badge.frame.count:GetText() == '\195\15110', 'currency row')
		badge.frame.scripts.OnClick(badge.frame, 'LeftButton'); equal(itemRefs[#itemRefs][1], 'currency:1166:0', 'currency clicks work like the chat link')
		fire('CHAT_MSG_COMBAT_FACTION_CHANGE', 'Reputation with Stormwind increased by 250.')
		fire('CHAT_MSG_COMBAT_FACTION_CHANGE', 'Reputation with Stormwind increased by 25. (+2.5 bonus)')
		fire('CHAT_MSG_COMBAT_FACTION_CHANGE', 'Reputation with Defias Brotherhood decreased by 25.'); tick(.05)
		local sw = find(function(r) return r.faction == 'Stormwind' and not r.standing end)
		check(sw and sw.count == 275 and text(sw) == '+275 Stormwind', 'reputation gains add up, bonus lines included')
		local defias = find(function(r) return r.faction == 'Defias Brotherhood' end)
		check(defias and text(defias) == '-25 Defias Brotherhood' and Color(defias.frame.text)[1] == 1, 'losses in red')
		fire('CHAT_MSG_COMBAT_FACTION_CHANGE', 'You are now Friendly with Stormwind.'); tick(.05)
		local friendly = find(function(r) return r.standing end)
		check(friendly and text(friendly) == 'Friendly with Stormwind' and Color(friendly.frame.text)[2] == .6, 'new standing in its color')
		sw.frame.scripts.OnEnter(sw.frame); equal(TipText(), 'Stormwind', 'reputation tooltip')
		local secret = 'Reputation with Stormwind increased by 999.'
		issecretvalue = function(v) return v == secret end; fire('CHAT_MSG_COMBAT_FACTION_CHANGE', secret); issecretvalue = secretOld; tick(.05)
		equal(sw.count, 275, 'secret reputation lines are skipped')
		fire('CHAT_MSG_SKILL', 'Your skill in Swords has increased to 45.'); fire('CHAT_MSG_SKILL', 'Your skill in Swords has increased to 46.'); tick(.05)
		local swords = find(function(r) return r.skill == 'Swords' end)
		check(swords and text(swords) == 'Swords 46' and swords.frame.count:GetText() == '(+2)' and Texture(swords.frame.icon) == 'Interface\\Icons\\INV_Sword_04', 'skill row with its new rank and weapon icon')
		fire('CHAT_MSG_SKILL', 'Your skill in Juggling has increased to 3.'); tick(.05)
		equal(Texture(find(function(r) return r.skill == 'Juggling' end).frame.icon), 'Interface\\Icons\\INV_Misc_Book_11', 'unknown skills get the book icon')
		fire('QUEST_ACCEPTED', 1002); tick(.05)
		local kelp = find(function(r) return r.questID == 1002 and r.accepted end)
		check(kelp and text(kelp) == 'Quest accepted: Collecting Kelp' and kelp.frame.icon.atlas == 'questnormal', 'accepted quest')
		kelp.frame.scripts.OnEnter(kelp.frame); equal(TipText(), 'Collecting Kelp', 'quest tooltip')
		db.feed.sources.quests.show = 'accepted'; fire('QUEST_TURNED_IN', 1002, 0, 0); tick(.05)
		check(not find(function(r) return r.questID == 1002 and not r.accepted end), 'Accepted only hides turn-ins')
		db.feed.sources.quests.show = 'both'
		local function honorLine(n) fire('CHAT_MSG_CURRENCY', 'You receive currency: |cffffffff|Hcurrency:1901:0|h[Honor Points]|h|r x' .. n .. '.') end
		fire('CHAT_MSG_COMBAT_HONOR_GAIN', 'Thrall dies, honorable kill Rank: Warlord (Estimated Honor Points: 9)'); honorLine(9); tick(.05)
		local hon = find(function(r) return r.key == 'honor' end)
		check(hon and hon.count == 9 and text(hon) == '+9 honor' and Texture(hon.frame.icon) == 'Interface\\Icons\\PVPCurrency-Honor-Horde', 'a kill counts once, from its currency line')
		check(not find(function(r) return r.linkData == 'currency:1901:0' end), 'honor does not also show as a currency')
		check(hon.victim == 'Thrall' and hon.rank == 'Warlord', 'kill details for the tooltip')
		honorLine(8); fire('CHAT_MSG_COMBAT_HONOR_GAIN', 'Jaina dies, honorable kill (8 Honor Points)'); tick(.05)
		check(hon.count == 17 and hon.victim == 'Jaina' and hon.rank == '', 'a kill line after its currency line still updates the row')
		hon.frame.scripts.OnEnter(hon.frame); equal(TipText(), 'Honor', 'honor tooltip')
		fire('CHAT_MSG_COMBAT_HONOR_GAIN', 'Defias Bandit dies, dishonorable kill.'); tick(.05); equal(hon.count, 17, 'other honor lines are ignored')
		db.feed.sources.honor.enabled = false; honorLine(5); tick(.05)
		check(hon.count == 17 and find(function(r) return r.linkData == 'currency:1901:0' end), 'with Honor off, honor shows as a currency again')
		db.feed.sources.honor.enabled = true
		for _, id in ipairs({ 'money', 'currency', 'reputation', 'skills', 'honor', 'quests' }) do
			equal(db.feed.sources[id].enabled, true, id .. ' is on at first')
		end
		equal(db.feed.sources.quests.show, 'both', "Quests: Both at first")
		cmd('show'); tick(.1); tick(.3); equal(#F.model.rows, 0, "shown chat clears the feed")
	end

	-- FamiliarPad's look and place (the author, 12 Dec: the feed didn't match FamiliarPad and couldn't
	-- be moved; board ActivityFeed). Each row is the Interact Prompt's plate in text 14, and the feed is
	-- an Edit Mode piece whose sample fades in while it is picked, with chat showing.
	do
		local piece = ns.Piece("feed")
		check(piece ~= nil and piece:InUse(), "the Activity Feed is an Edit Mode piece")
		equal(ns.UI.EditMode.SettingsOf(piece).words, "Interface \226\128\186 Chat", "Square goes to Interface › Chat")
		check(not CH.Hidden(), "chat is showing")
		piece.Preview(true)
		local samples = 0
		for _, r in ipairs(F.model.rows) do if r.sample then samples = samples + 1 end end
		check(samples > 0, "picked: a sample of the enabled sources shows, chat showing or not")
		local row = F.model.rows[1]
		check(row.frame and row.frame.left and row.frame.right and row.frame.middle, "a row is the Interact Prompt's plate")
		equal(select(2, row.frame.text:GetFont()), 14, "in FamiliarPad's text size")
		tick(30)
		local still = 0
		for _, r in ipairs(F.model.rows) do if r.sample and not r.out then still = still + 1 end end
		equal(still, samples, "the sample stays while the piece is picked")
		piece.Preview(false)
		equal(#F.model.rows, 0, "let go: the sample is gone")
		local width, tall = piece.Size()
		equal(width, F.WIDTH, "its box is the feed's width")
		equal(tall, db.feed.rows * F.HEIGHT + (db.feed.rows - 1) * F.GAP, "and as tall as its rows")
		piece:Set(-300, -120)
		equal(F.holder.points.CENTER and F.holder.points.CENTER[3], -300, "moved: it sits where Edit Mode put it")
		local x, y = piece:Get()
		check(x == -300 and y == -120, "and Edit Mode reads it back")
		piece:Reset()
		equal(F.holder.points.BOTTOMLEFT and F.holder.points.BOTTOMLEFT[1], ChatFrame1, "Reset: back on the chat window")
	end

	InputUtil = nil
	GameTooltip:Hide()
	for i = #swapped, 1, -1 do
		local where, key, value = swapped[i][1], swapped[i][2], swapped[i][3]
		where[key] = value
	end
	for _, name in ipairs(made) do _G[name] = nil end
	CHAT_FRAMES, NUM_CHAT_WINDOWS = nil, nil
end
