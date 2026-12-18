-- Special actions: the two every class uses that the game gives no binding FamiliarPad can fire.
-- Summon Random Favorite Mount (the Mount Journal's own button: C_MountJournal.SummonByID(0))
-- and Eat / Drink (the best food or drink in your bags). Each is a macro FamiliarPad writes onto
-- the button; Eat / Drink is written again when the bags change, out of a fight.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode. /fpad autorun says the off line with it off.)
local part = ns.Part("Specials")

local CONSUMABLE = Enum and Enum.ItemClass and Enum.ItemClass.Consumable or 0
local FOOD = Enum and Enum.ItemConsumableSubclass and Enum.ItemConsumableSubclass.Fooddrink or 5

-- The food or drink to use: the one for the highest level the player can use; the most in the
-- bags breaks a tie. nil if the bags have none.
function ns.BestFood()
	local best, bestLevel, bestCount
	local level = UnitLevel and UnitLevel("player") or 60
	for bag = 0, (NUM_BAG_SLOTS or 4) do
		local slots = C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, slots do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id then
				local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(id)
				local minLevel = select(5, C_Item.GetItemInfo(id))
				if classID == CONSUMABLE and subClassID == FOOD and (minLevel or 0) <= level then
					local count = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id) or info.stackCount or 1
					minLevel = minLevel or 0
					if not best or minLevel > bestLevel or (minLevel == bestLevel and count > bestCount) then
						best, bestLevel, bestCount = id, minLevel, count
					end
				end
			end
		end
	end
	return best
end

-- The mount the next press summons: one of the favourites that can be used here (any that can
-- be used with no favourite; any at all when the game says none can). A button can't run the
-- Mount Journal's own "summon a random favourite" (that is script, which the game asks about
-- and which taints: the author, 9 Dec), so the pick is made here, out of a fight, and the button
-- casts that mount by name; the pick is made again after each ride.
local mountPick
function ns.PickMount(roll)
	local journal = C_MountJournal
	if not (journal and journal.GetMountIDs and journal.GetMountInfoByID) then
		return nil
	end
	local favourites, usable, all = {}, {}, {}
	for _, id in ipairs(journal.GetMountIDs() or {}) do
		local name, _, icon, _, canUse, _, favourite, _, _, hidden, owned = journal.GetMountInfoByID(id)
		if name and owned and not hidden then
			local mount = { name = name, icon = icon }
			table.insert(all, mount)
			if canUse then
				table.insert(usable, mount)
				if favourite then
					table.insert(favourites, mount)
				end
			end
		end
	end
	local list = #favourites > 0 and favourites or #usable > 0 and usable or all
	if #list == 0 then
		return nil
	end
	return list[(roll or math.random)(#list)]
end

ns.SPECIALS = {
	MOUNT = {
		-- Blizzard's own name for the Mount Journal button (no global holds it alone).
		text = "Summon Random Favorite Mount",
		icon = "Interface\\Icons\\Ability_Mount_RidingHorse",
		Macro = function()
			mountPick = mountPick or ns.PickMount()
			return mountPick and ("/cast [nomounted] " .. mountPick.name .. "\n/dismount [mounted]") or "/dismount [mounted]"
		end,
	},
	EATDRINK = {
		text = "Eat / Drink",
		icon = "Interface\\Icons\\INV_Misc_Food_15",
		Macro = function()
			local id = ns.BestFood()
			return id and ("/use item:" .. id) or nil
		end,
		Icon = function()
			local id = ns.BestFood()
			return id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or nil
		end,
	},
	-- (the author, 8 Dec: "Stop attacking/casting. Are they not one function?" In the game they are
	-- two; this is both on one press.)
	STOPALL = {
		text = "Stop Casting and Attacking",
		icon = "Interface\\Icons\\Spell_Frost_Stun",
		Macro = function() return "/stopcasting\n/stopattack" end,
	},
	CHAT = {
		text = "Chat Keyboard",
		icon = "Interface\\Icons\\INV_Letter_15",
		Macro = function() return "/fpad chat" end,
	},
	-- (the author, 9 Dec: binding on the real screen, on the real bar. UI/QuickBind.lua.)
	QUICKBIND = {
		text = "Quick Bind",
		icon = "Interface\\Icons\\INV_Misc_Key_14",
		Macro = function() return "/fpad bind" end,
	},
	-- (the author, 11 Dec: "where is the bind to bind View Buffs?" The same press as the Main Menu's
	-- View Buffs: the game's own Shortcuts bar button for it, down then up. Core/MainMenu.lua.)
	VIEWBUFFS = {
		text = _G.RADIAL_LABEL_BUFFS or "View Buffs",
		atlas = "gamepad-radial-icon-viewbuffs",
		icon = "Interface\\Icons\\Spell_Holy_WordFortitude",
		Macro = function() return ns.MainMenu and ns.MainMenu.Macro(ns.MainMenu.ENTRIES.buffs) end,
	},
	-- (the author, 12 Dec 5:26 PM CT: one press while running, one generic action for any dot.)
	MINIMAPPOINT = {
		text = "Point at Minimap",
		atlas = "gamepad-mapquestlog-cursor-diamond-gold",
		icon = "Interface\\Icons\\INV_Misc_Map_01",
		Macro = function() return "/fpad minimap point" end,
	},
	-- (the author, 16 Dec: a see-through map while held. UI/PeekMap.lua.)
	PEEKMAP = {
		text = "Peek Map",
		atlas = "Waypoint-MapPin-Untracked",
		icon = "Interface\\Icons\\INV_Misc_Map02",
		Macro = function() return "/fpad peek" end,
	},
	-- (the author, 13 Dec: other add-ons' minimap buttons in one box. UI/AddonButtons.lua.)
	ADDONBUTTONS = {
		text = "Add-on Buttons",
		atlas = "ui-hud-minimap-addon-indicator",
		icon = "Interface\\Icons\\INV_Misc_Bag_10",
		-- (A click of its secure opener, so in a fight its snippet binds the box's keys: UI/AddonButtons.lua.)
		Macro = function() return "/click FamiliarPadAddonButtonsOpen" end,
	},
	OPENPADLINE = {
		text = "Open FamiliarPad",
		icon = "Interface\\Icons\\INV_Gizmo_01",
		Macro = function() return "/fpad" end,
	},
	-- (Blizzard's own names for the game's bindings.)
	ZOOMIN = {
		text = "Zoom In",
		icon = "Interface\\Icons\\INV_Misc_Spyglass_02",
		Macro = function() return "/fpad zoomin" end,
	},
	ZOOMOUT = {
		text = "Zoom Out",
		icon = "Interface\\Icons\\INV_Misc_Spyglass_03",
		Macro = function() return "/fpad zoomout" end,
	},
	CENTERCAMERA = {
		text = "Center Camera",
		icon = "Interface\\Icons\\Ability_Hunter_EagleEye",
		Macro = function() return "/fpad centercamera" end,
	},
	FLIPCAMERA = {
		text = "Flip Camera",
		icon = "Interface\\Icons\\Ability_Rogue_Sprint",
		Macro = function() return "/fpad flipcamera" end,
	},
}

function ns.SpecialMacro(name)
	local special = ns.SPECIALS[name]
	return special and special.Macro() or nil
end

-- Whether any bind uses a special action, so a change to what it does (the food in the bags,
-- the mount picked) needs the buttons written again.
local function Uses(special)
	for _, layer in ipairs(ns.BIND_LAYERS) do
		for _, bind in pairs(ns.Binds()[layer]) do
			for _, which in ipairs(ns.WHICH) do
				local action = bind[which]
				if action and action.kind == "special" and action.name == special then
					return true
				end
			end
		end
	end
	return false
end
ns.SpecialUsed = Uses

local lastFood
local function FoodLook()
	if not ns.char or not Uses("EATDRINK") then
		return
	end
	local food = ns.BestFood()
	if food ~= lastFood then
		lastFood = food
		ns.ApplyBinds("food in bags changed")
	end
end
part.On("BAG_UPDATE_DELAYED", FoodLook)

-- Another mount for the next press: after a ride, when a mount is learnt, in a new zone (what
-- can be used changes). In a fight the buttons wait, as every rebuild does.
local function NewMount(why)
	if not ns.char then
		return
	end
	local last = mountPick
	mountPick = ns.PickMount()
	if Uses("MOUNT") and (mountPick and mountPick.name) ~= (last and last.name) then
		ns.ApplyBinds(why)
	end
end
part.On("PLAYER_MOUNT_DISPLAY_CHANGED", function()
	if not (IsMounted and IsMounted()) then
		NewMount("another mount picked")
	end
end)
part.On("NEW_MOUNT_ADDED", function() NewMount("a mount learnt") end)
part.On("ZONE_CHANGED_NEW_AREA", function() NewMount("mounts for this zone") end)
-- (Bags, mounts or the zone changed while Gamepad mode was off: looked at again; a change re-binds.)
function part.Enable()
	FoodLook()
	NewMount("Gamepad mode on")
end

-- Two actions the same: a spell by its name (every rank is one spell to a bind), anything else
-- by its kind and id or name. A crossbar slot is what it shows.
local function ActionKey(action)
	if action and action.kind == "action" then
		action = action.shows
	end
	if not action then
		return nil
	end
	if action.kind == "spell" then
		local name = action.name or (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(action.id))
		return "spell:" .. tostring(name or action.id)
	end
	return tostring(action.kind) .. ":" .. tostring(action.id or action.name)
end
ns.ActionKey = ActionKey
function ns.SameAction(a, b)
	local key = ActionKey(a)
	return key ~= nil and key == ActionKey(b)
end

-- Where every action is now, asked once for a whole screen: map[ns.ActionKey(action)] = a list
-- of { layer, spot, which, own }, in the layers' and the pad's order. own: the player put it
-- there (a bind of FamiliarPad's or the crossbar slot), so it can be taken off; not own: FamiliarPad's
-- default targeting, which comes back by itself.
function ns.BoundMap()
	local map = {}
	-- (A Double Tap set switched Off: its binds stay saved and Unbind still takes them off, but
	-- they do nothing, so no screen names them: off. Core/DoubleTap.lua.)
	local function Add(action, layer, spot, which, own)
		local key = ActionKey(action)
		if key then
			map[key] = map[key] or {}
			table.insert(map[key], { layer = layer, spot = spot, which = which, own = own,
				off = not ns.LayerLive(layer) or nil })
		end
	end
	for _, layer in ipairs(ns.BIND_LAYERS) do
		for _, entry in ipairs(ns.SPOTS) do
			local spot = entry.spot
			if ns.CanBind(layer, spot) and ns.HasSpot(spot) then
				local bind = ns.GetBind(layer, spot) or {}
				local combat = ns.CombatAction(layer, spot)
				local crossbar = combat and combat.kind == "action"
				Add(combat, layer, spot, "combat", (crossbar or bind.combat ~= nil) and true or false)
				Add(bind.idle, layer, spot, "idle", true)
				Add(bind.hold, layer, spot, "hold", true)
			end
		end
	end
	return map
end
-- The places of one action that act now (nil: none). map: a ns.BoundMap() already asked for.
function ns.AllPlaces(action, map)
	local key = ActionKey(action)
	return key and (map or ns.BoundMap())[key] or nil
end
function ns.Places(action, map)
	local all = ns.AllPlaces(action, map)
	local live = {}
	for _, place in ipairs(all or {}) do
		if not place.off then
			table.insert(live, place)
		end
	end
	return #live > 0 and live or nil
end

-- "Out of Combat: {lt} + {bottom}, In Combat: {left}" (tokens: the buttons' pictures), or "Not Bound".
local WHICH_SAID = { combat = "In Combat", idle = "Out of Combat", hold = "Hold" }
ns.WHICH_SAID = WHICH_SAID
function ns.WhereBound(action, gameSpot, map, builtin)
	local found = {}
	if builtin then
		table.insert(found, builtin)
	end
	for _, place in ipairs(ns.Places(action, map) or {}) do
		local said = WHICH_SAID[place.which] .. ": " .. ns.BindKeys(place.layer, place.spot)
		-- (Healer {dpad} on: the bare D-pad picks a party member; the bind is kept for when it is
		-- Off, out of a party or in a raid. Core/Healer.lua.)
		if place.layer == "" and ns.DPAD_DIRS and ns.DPAD_DIRS[place.spot] and ns.HealerOn and ns.HealerOn() then
			said = said .. " (Healer {dpad}: Picks a Party Member)"
		end
		table.insert(found, said)
	end
	-- The game's own button for it, while that button is unchanged.
	if gameSpot and not ns.CombatAction("", gameSpot) and not ns.GameFaceOff(gameSpot) then
		table.insert(found, 1, "{" .. gameSpot .. "} (game)")
	end
	return #found > 0 and table.concat(found, ", ") or "Not Bound"
end

-- Takes an action off every button it is on: the ones the player put it on, and FamiliarPad's
-- default targeting buttons too (ns.DefaultOff), and the game's own face button for it (Back on
-- {right}...: ns.SetGameFaceOff) while it still has it, so an action put on another button moves
-- there (the author, 11 Dec: Back stayed on Circle). gameSpot: that face button (found from the special
-- actions list when not given). Returns how many it came off. but: { layer, spot, which } to
-- leave alone (the button it was just put on). keepOwn: leave the player's own places too (ns.PlacedOn).
function ns.UnbindAction(action, but, gameSpot, keepOwn)
	if not gameSpot then
		for _, entry in ipairs(ns.SPECIAL_ACTIONS or {}) do
			if entry.game and ns.SameAction(entry.action, action) then
				gameSpot = entry.game
			end
		end
	end
	local onItself = but and but.layer == "" and but.spot == gameSpot
	local count = 0
	ns.BindsTogether(function()
		for _, place in ipairs(ns.AllPlaces(action) or {}) do
			local kept = but and place.layer == but.layer and place.spot == but.spot and place.which == but.which
			if place.own and not kept then
				if not keepOwn then
					ns.SetBind(place.layer, place.spot, place.which, nil)
					count = count + 1
				end
			elseif not kept and ns.DefaultOff then
				ns.DefaultOff(place.layer, place.spot, true)
				count = count + 1
			end
		end
		if gameSpot and not onItself and not ns.CombatAction("", gameSpot) and not ns.GameFaceOff(gameSpot) then
			ns.SetGameFaceOff(gameSpot, true)
			count = count + 1
		end
	end)
	return count
end

-- What putting an action on a button from a list (the spellbook's Bind, Choose Action, All Actions)
-- does to its other places. As in the game, where a spell can sit in any number of action bar slots,
-- the player's own other buttons keep it: it is copied, not moved (the author, 18 Dec, "You can bind
-- the same spell anywhere"). FamiliarPad's default targeting buttons and the game's own face button
-- for it still give it up (the author, 9 and 11 Dec: the defaults stayed; Back stayed on Circle).
-- here: { layer, spot, which }, the button it went on. Returns how many it came off.
function ns.PlacedOn(action, here, gameSpot)
	return ns.UnbindAction(action, here, gameSpot, true)
end

-- Takes an action off one place only (Keybindings › All Actions, Unbind on an action on several
-- buttons): { layer, spot, which, own } from ns.Places, or { spot, game = true } for the game's own
-- face button. Returns 1 if it came off, else 0.
function ns.UnbindPlace(action, place)
	if not place then
		return 0
	end
	local count = 0
	ns.BindsTogether(function()
		if place.game then
			if not ns.CombatAction("", place.spot) and not ns.GameFaceOff(place.spot) then
				ns.SetGameFaceOff(place.spot, true)
				count = 1
			end
		elseif place.own then
			ns.SetBind(place.layer, place.spot, place.which, nil)
			count = 1
		elseif ns.DefaultOff then
			ns.DefaultOff(place.layer, place.spot, true)
			count = 1
		end
	end)
	return count
end

-- THE list of fixed actions (the author, 9 Dec: Special actions and the editor's tab were two lists,
-- and didn't hold the same). One list, in one order, used by Keybindings › Binds (its Special
-- actions section), Choose Action's Special actions tab, the Button rules picker and the Rings manager.
-- Each action, and which of the button's actions it becomes: the ones for between fights go
-- on Out of Combat, so the button keeps its fight action.
-- The groups, in order: each is a section inside Special actions in the Binds list, and a heading elsewhere.
ns.SPECIAL_GROUPS = { "Everyday", "Camera", "Targeting", "Party and Combat", "Game Windows" }
ns.SPECIAL_ACTIONS = {
	{ action = { kind = "command", name = "INTERACTTARGET" }, group = "Everyday", which = "idle", game = "left",
		about = "The game's own Interact key: it talks, loots, opens and gathers, whatever is nearest. There is no separate loot action, because this one already loots." },
	{ action = { kind = "command", name = "JUMP" }, group = "Everyday", which = "combat", game = "bottom",
		about = "The game's own Jump." },
	{ action = { kind = "command", name = "TOGGLEAUTORUN" }, group = "Everyday", which = "combat", game = "l3",
		about = "The game's own Auto Run, which starts on {l3}: you run on until you press it again or move. The game runs it only from a button's own key, so it works on a button with nothing else on it in any set ({l3}, {r3}, a paddle); on a button with other actions, pressing it says so." },
	{ action = { kind = "command", name = "BACK" }, group = "Everyday", which = "combat", game = "right",
		about = "The game's own Back, which starts on {right}. One thing each press, the first that applies: stops your cast, cancels a spell waiting for a target, clears your target, or lands a flight early. It doesn't stop auto attack." },
	{ action = { kind = "special", name = "STOPALL" }, group = "Everyday", which = "combat",
		about = "Both at once: stops the spell you are casting or channelling and your auto attack. The game keeps them as two commands; the two rows under this one are each on its own." },
	{ action = { kind = "command", name = "STOPCASTING" }, group = "Everyday", which = "combat",
		about = "The game's own Stop Casting: it stops the spell you are casting or channelling, and nothing else. (The game's Back also clears your target.)" },
	{ action = { kind = "command", name = "STOPATTACK" }, group = "Everyday", which = "combat",
		about = "The game's own Stop Attack: it stops your auto attack." },
	{ action = { kind = "special", name = "MOUNT" }, group = "Everyday", which = "idle",
		about = "Summons a random mount from your favourites in the Mount Journal, the same as its own button." },
	{ action = { kind = "special", name = "EATDRINK" }, group = "Everyday", which = "idle",
		about = "Eats or drinks the best food or drink in your bags: the one for the highest level you can use, the biggest stack if two tie." },
	{ action = { kind = "command", name = "SITORSTAND" }, group = "Everyday", which = "idle",
		about = "The game's own Sit/Move Down." },
	{ action = { kind = "command", name = "OPENALLBAGS" }, group = "Everyday", which = "idle",
		about = "The game's own Open All Bags: the game's bag, in FamiliarPad's look while Interface › Bags › FamiliarPad's Look is On." },
	{ action = { kind = "command", name = "TOGGLEWORLDMAP" }, group = "Everyday", which = "idle",
		about = "The game's own Toggle World Map: it opens the map, and closes it again." },
	{ action = { kind = "special", name = "CHAT" }, group = "Everyday", which = "idle",
		about = "Opens FamiliarPad's chat keyboard in the middle of the screen. It works in a fight too." },
	{ action = { kind = "special", name = "TOGGLECHAT" }, group = "Everyday", which = "combat",
		about = "Hides the game's chat, or shows it. Hidden: typing, toasts and the Activity Feed still work. Interface › Chat › Hide Chat." },
	{ action = { kind = "special", name = "TOGGLEIMMERSION" }, group = "Everyday", which = "combat",
		about = "Immersion Mode: fades chat, damage meters and the other parts set On, for questing; the same press brings them back. Interface › Immersion." },
	{ action = { kind = "special", name = "QUICKBIND" }, group = "Everyday", which = "idle",
		about = "Opens Quick Bind: FamiliarPad's window closes and your bar lights up where it sits. Press a button to select it, then another to move what is on it there. Out of a fight only." },
	-- (the author, 10 Dec: "Where is the bind to open FamiliarPad?" Its built-in way, holding L3 + R3, shows
	-- on its row; Help keeps the switch for that.)
	{ action = { kind = "special", name = "MINIMAPPOINT" }, group = "Everyday", which = "idle",
		about = "Point at Minimap: puts the pointer on the minimap; move it with {dpad} or {rstick} and the game names the dot under it, and it sticks there. {right} ends it. Out of a fight only." },
	{ action = { kind = "special", name = "PEEKMAP" }, group = "Everyday", which = "combat",
		about = "Peek Map: while you hold this button, a see-through map of your zone shows: your arrow, your party, your map pin and your tracked quests. You keep walking and turning; let go and it's gone. In Combat too. Minimap Settings › Peek Map." },
	{ action = { kind = "special", name = "ADDONBUTTONS" }, group = "Everyday", which = "combat",
		about = "Opens Add-on Buttons: other add-ons' minimap buttons in one box by the minimap, In Combat too. {dpad} moves, {bottom} clicks, {left} right-clicks, {right} closes. With Minimap Settings › Add-on Buttons On." },
	{ action = { kind = "special", name = "OPENPADLINE" }, group = "Everyday", which = "idle",
		builtin = function() return ns.db and ns.db.holdToOpen and "{l3} + {r3} held" or nil end,
		about = "Opens FamiliarPad's window, or closes it. Out of a fight only, as the window is." },
	-- (the author, 10 Dec: "Is zoom in and zoom out not a special action?" The game's own holds of L1 +
	-- R1 come back with FamiliarPad's targeting: Core/Zoom.lua.)
	{ action = { kind = "special", name = "ZOOMIN" }, group = "Camera", which = "combat",
		builtin = function() return ns.OwnTargeting() and "{lb} + {rb} + {rstick} up" or nil end,
		about = "Moves the camera closer, a step a press. The game's own: hold {lb} and {rb} and push {rstick} up." },
	{ action = { kind = "special", name = "ZOOMOUT" }, group = "Camera", which = "combat",
		builtin = function() return ns.OwnTargeting() and "{lb} + {rb} + {rstick} down" or nil end,
		about = "Moves the camera farther away, a step a press. The game's own: hold {lb} and {rb} and push {rstick} down." },
	{ action = { kind = "special", name = "CENTERCAMERA" }, group = "Camera", which = "combat",
		builtin = function() return ns.OwnTargeting() and "{lb} + {rb} + {l3}" or nil end,
		about = "Puts the camera behind you, as the game's {lb} + {rb} + {l3}." },
	{ action = { kind = "special", name = "FLIPCAMERA" }, group = "Camera", which = "combat",
		builtin = function() return ns.OwnTargeting() and "{lb} + {rb} + {r3}" or nil end,
		about = "Turns the camera round to look behind you; again to look ahead. On {lb} + {rb} it turns back when you let go, as the game's." },
	-- The game's other face buttons and its targeting.
	{ action = { kind = "command", name = "INSPECT" }, group = "Targeting", which = "combat", game = "top",
		about = "The game's own Inspect, which starts on {top}: the target's menu." },
	{ action = { kind = "command", name = "TARGETNEARESTENEMY" }, group = "Targeting", which = "combat",
		about = "The game's own Target Nearest Enemy; again for the next one." },
	{ action = { kind = "command", name = "TARGETNEARESTFRIEND" }, group = "Targeting", which = "combat",
		about = "The game's own Target Nearest Friend; again for the next one." },
	{ action = { kind = "command", name = "TARGETNEARESTENEMYPLAYER" }, group = "Targeting", which = "combat",
		about = "The game's own Target Nearest Enemy Player." },
	{ action = { kind = "command", name = "TARGETNEARESTFRIENDPLAYER" }, group = "Targeting", which = "combat",
		about = "The game's own Target Nearest Friendly Player." },
	{ action = { kind = "command", name = "TARGETLASTHOSTILE" }, group = "Targeting", which = "combat",
		about = "Targets the enemy you had targeted before." },
	{ action = { kind = "command", name = "ASSISTTARGET" }, group = "Targeting", which = "combat",
		about = "Targets what your target is targeting." },
	{ action = { kind = "command", name = "FOCUSTARGET" }, group = "Targeting", which = "combat",
		about = "Makes your target your focus." },
	{ action = { kind = "command", name = "TARGETFOCUS" }, group = "Targeting", which = "combat",
		about = "Targets your focus." },
	{ action = { kind = "command", name = "TARGETSELF" }, group = "Targeting", which = "combat",
		about = "Targets yourself." },
	{ action = { kind = "command", name = "TARGETPET" }, group = "Targeting", which = "combat",
		about = "Targets your pet." },
	{ action = { kind = "command", name = "TARGETPARTYMEMBER1" }, group = "Party and Combat", which = "combat", about = "Targets the first member of your party." },
	{ action = { kind = "command", name = "TARGETPARTYMEMBER2" }, group = "Party and Combat", which = "combat", about = "Targets the second member of your party." },
	{ action = { kind = "command", name = "TARGETPARTYMEMBER3" }, group = "Party and Combat", which = "combat", about = "Targets the third member of your party." },
	{ action = { kind = "command", name = "TARGETPARTYMEMBER4" }, group = "Party and Combat", which = "combat", about = "Targets the fourth member of your party." },
	{ action = { kind = "special", name = "HEALER" }, group = "Party and Combat", which = "combat",
		about = "Switches Healer {dpad} on and off, in a fight too: in a party {dpad} alone picks a member and helpful spells go to the pick. Targeting › Healer {dpad}." },
	{ action = { kind = "special", name = "GROUPWALK" }, group = "Party and Combat", which = "combat",
		about = "The game's own walk over your party or raid frames: hold this button and {dpad} steps from frame to frame as the screen shows them and targets each, in a fight too. Its press targets where you last stopped, else the top-left frame. On no button, {lt} + {lb} held is the walk (Targeting › Walk Group Frames)." },
	{ action = { kind = "special", name = "MARKNEXT" }, group = "Party and Combat", which = "combat",
		about = "Puts the next target marker on your target; after the last one, takes it off." },
	{ action = { kind = "special", name = "MARKPREVIOUS" }, group = "Party and Combat", which = "combat",
		about = "Puts the target marker before on your target; before the first one, takes it off." },
	{ action = { kind = "special", name = "PING" }, group = "Party and Combat", which = "combat", game = "r3",
		about = "The game's own ping key, which starts on {r3}: a tap pings what the crosshair is on (the game picks the kind), a hold opens the game's ping wheel and the stick picks Attack, Warning, On My Way or Assist as you let go. On {lb} or {rb}'s set (alone, no trigger) it is the ping key while that shoulder is held, wheel and all. On a button with other actions in any set, or with a trigger held, it can only tap: one ping, the kind the game picks, no wheel; /fpad check says which." },
	{ action = { kind = "special", name = "PINGATTACK" }, group = "Party and Combat", which = "combat",
		about = "The same ping, as Attack." },
	{ action = { kind = "special", name = "PINGWARNING" }, group = "Party and Combat", which = "combat",
		about = "The same ping, as Warning." },
	{ action = { kind = "special", name = "PINGONMYWAY" }, group = "Party and Combat", which = "combat",
		about = "The same ping, as On My Way." },
	{ action = { kind = "special", name = "PINGASSIST" }, group = "Party and Combat", which = "combat",
		about = "The same ping, as Assist." },
	-- (A shaman's: Core/Totems.lua.)
	{ action = { kind = "special", name = "DROPTOTEMS" }, group = "Party and Combat", which = "combat", class = "SHAMAN",
		about = "Drops your next totem, one a press: Earth, Fire, Water, then Air, each the one the Totems ring holds. After a fight, or 15 seconds without a press, it starts again at Earth. Pick the totems under Rings › Totems." },
	{ action = { kind = "special", name = "SHOOT" }, group = "Party and Combat", which = "combat",
		about = "Shoots with the ranged weapon you hold: a hunter's Auto Shot, a wand's Shoot, a bow, a gun or a thrown weapon." },
	{ action = { kind = "special", name = "SHEATHE" }, group = "Party and Combat", which = "idle",
		about = "Puts your weapons away, or draws them." },
	-- The game's windows, opened by a click of the game's own menu button.
	{ action = { kind = "command", name = "TOGGLECHARACTER0" }, group = "Game Windows", which = "idle", about = "Opens the game's Character window, and closes it again." },
	{ action = { kind = "command", name = "TOGGLESPELLBOOK" }, group = "Game Windows", which = "idle", about = "Opens the game's Spellbook, and closes it again." },
	{ action = { kind = "command", name = "TOGGLETALENTS" }, group = "Game Windows", which = "idle", about = "Opens the game's Talents, and closes them again." },
	{ action = { kind = "command", name = "TOGGLEGAMEMENU" }, group = "Game Windows", which = "idle", about = "Opens the Game Menu." },
	{ action = { kind = "special", name = "VIEWBUFFS" }, group = "Game Windows", which = "combat",
		builtin = function() return not ns.OwnTargeting() and not (ns.Binds().LBRB and ns.Binds().LBRB.top) and "{lb} + {rb} + {top}" or nil end,
		about = "The game's own View Buffs: your buffs and debuffs get the pointer, {dleft} {dright} move between them, {right} backs out. Nothing happens with none to view. In a fight too." },
}

-- Where a special action is on a button now: the first set and button found, on a set that acts
-- (Healer {dpad} and Walk Group Frames take the D-pad while theirs is anywhere). nil: on none.
function ns.SpecialPlace(name)
	if not ns.Binds then
		return nil
	end
	for _, layer in ipairs(ns.BIND_LAYERS) do
		if ns.LayerLive(layer) then
			for spot, bind in pairs(ns.Binds()[layer] or {}) do
				for _, which in ipairs(ns.WHICH) do
					local action = bind[which]
					if action and action.kind == "special" and action.name == name then
						return layer, spot
					end
				end
			end
		end
	end
	return nil
end

-- Those a button can run in this game (a command needs a slash command, a game button to click
-- or one of the game's own face buttons).
function ns.SpecialActions()
	local list = {}
	local _, class = UnitClass("player")
	for _, entry in ipairs(ns.SPECIAL_ACTIONS) do
		-- (A class's own, Drop Next Totem: for that class alone.)
		if (entry.action.kind ~= "command" or ns.CanFireCommand(entry.action.name))
			and (not entry.class or entry.class == class) then
			table.insert(list, entry)
		end
	end
	return list
end
function ns.SpecialAbout(action)
	for _, entry in ipairs(ns.SPECIAL_ACTIONS) do
		if ns.SameAction(entry.action, action) then
			return entry.about
		end
	end
	return nil
end

-- (Auto Run on a button that can't take it straight, ns.StraightKey: the press says why.)
part.Command("autorun", function()
	ns.Print("Auto Run works only on a button with nothing else on it in any set, such as {l3}: the game runs it from the key itself. Move the other actions off that button, or put Auto Run on another.")
end, "why Auto Run does nothing on a button with other actions")
