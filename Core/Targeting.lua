-- FamiliarPad's own targeting (the author, 9 Dec: "if they are WoW Forever's own buttons when we use
-- FamiliarPad, then I think we should switch to using our own ... so it matches WoW Forever's own
-- one-to-one"). LB and RB are FamiliarPad's buttons, as Controller Forever takes them (it puts
-- Target Friend on LB and Target Enemy on RB): the game's two targeting bars and its Shortcuts
-- bar never show, and every button of those layers is a bind of FamiliarPad's like any other.
--
-- What each button does until it is changed is Forever's own, one for one, from its files
-- (targetactionbars/friendlytargetingactionbar.lua, hostiletargetingactionbar.lua,
-- shortcutsactionbar.lua; the tap from targetlogic.lua):
--
--   LB tapped              Target Nearest Friend      RB tapped       Target Nearest Enemy
--   LB + A / X / B / Y     self, pet, the target's target, the next target marker
--   LB + D-pad             party member 1 to 4 (up, right, down, left)
--   RB + A / X / B / Y     the last enemy, Shoot (Auto Shot), the target's target, the marker before
--   LB + RB + A / X / B    focus, sheathe, bags;  D-pad down: chat (FamiliarPad's keyboard)
--   LB + RB + L3 / R3      Center Camera, Flip Camera; the right stick zooms (Core/Zoom.lua)
--   LT + LB held, D-pad    Walk Group Frames (Core/GroupWalk.lua; FamiliarPad's own, the author 13 Dec:
--                          the game walks on LB alone, which here is a set of the player's)
--   LT + LB                the class ring (a paladin's auras, a pet's actions), where the game
--                          had its class button
--
-- Not matched, and why (told to the author): the D-pad moving over raid frames in a raid, and the
-- Shortcuts bar's buttons that hand the pad to the game's buff frame, quest tracker and action
-- bar pages (the game's own code, which an addon can't run without taint).
--
-- A tap is the shoulder let go with no other button pressed meanwhile (Core/Press.lua). Unbind
-- on an action put over one of these gives the default back; Unbind on the default itself, or
-- putting its action on another button, takes it off (ns.DefaultOff). With the setting off (Targeting › FamiliarPad's
-- Targeting), the shoulders are the game's again, as before.

local _, ns = ...

-- Its part (Core/Lifecycle.lua). Setup makes the target marker's secure button once, out of a fight, the
-- first time FamiliarPad is on (a login in a fight: when it ends). Off puts the game's class buttons and
-- stand-in keys back (ns.ApplyClassSlots), on takes them again.
local part = ns.Part("Targeting")

ns.defaults.ownTargeting = true

function ns.OwnTargeting()
	return ns.db ~= nil and ns.db.ownTargeting ~= false
end

local function Command(name)
	return { kind = "command", name = name, default = true }
end
local function Special(name)
	return { kind = "special", name = name, default = true }
end

-- (Blizzard's own names, used only if the game's binding names are missing.)
ns.COMMAND_SAID = {
	TOGGLEAUTORUN = "Toggle Autorun", -- (the game's BINDING_NAME_TOGGLEAUTORUN, where the game has none)
	TARGETNEARESTFRIEND = "Target Nearest Friend", TARGETNEARESTENEMY = "Target Nearest Enemy", TARGETSELF = "Target Self",
	TARGETPET = "Target Pet", ASSISTTARGET = "Assist Target", TARGETLASTHOSTILE = "Target Previous Enemy",
	TARGETFOCUS = "Target Focus", TARGETPARTYMEMBER1 = "Target Party Member 1", TARGETPARTYMEMBER2 = "Target Party Member 2",
	TARGETPARTYMEMBER3 = "Target Party Member 3", TARGETPARTYMEMBER4 = "Target Party Member 4",
	OPENALLBAGS = "Open All Bags", TOGGLEWORLDMAP = "Toggle World Map",
}

local DEFAULTS = {
	[""] = { lb = Command("TARGETNEARESTFRIEND"), rb = Command("TARGETNEARESTENEMY") },
	LB = {
		bottom = Command("TARGETSELF"), left = Command("TARGETPET"), right = Command("ASSISTTARGET"),
		top = Special("MARKNEXT"),
		up = Command("TARGETPARTYMEMBER1"), dright = Command("TARGETPARTYMEMBER2"),
		down = Command("TARGETPARTYMEMBER3"), dleft = Command("TARGETPARTYMEMBER4"),
	},
	RB = {
		bottom = Command("TARGETLASTHOSTILE"), left = Special("SHOOT"), right = Command("ASSISTTARGET"),
		top = Special("MARKPREVIOUS"),
	},
	LBRB = {
		bottom = Command("TARGETFOCUS"), left = Special("SHEATHE"), right = Command("OPENALLBAGS"),
		down = Special("CHAT"),
		-- (L3 and R3 with both held centre and turn the camera, as the game's: Core/Zoom.lua reads
		-- them while the hold runs, so they aren't taken from the game here. A bind on L3 alone
		-- has no crossbar slot to fall back on: taking it would lose the game's own L3.)
	},
}

-- The game's class button (classspellflyout.lua, file 8484043; petactionflyout.lua), as a ring of
-- FamiliarPad's on the same button: a paladin's auras, a hunter's or warlock's pet actions and a
-- druid's forms on LT + LB (the left class slot), a warrior's stances on RT + RB (the right one).
local CLASS_RING = { PALADIN = "auras", HUNTER = "pet", WARLOCK = "pet", DRUID = "forms",
	WARRIOR = { ring = "forms", layer = "RT", spot = "rb" } }

-- What a button does until it is changed, with FamiliarPad's targeting on: nil on every other
-- layer and spot.
function ns.DefaultAction(layer, spot)
	if not ns.OwnTargeting() then
		return nil
	end
	-- (Taken off by the player: Unbind, or the action put on another button. ns.DefaultOff.)
	local bind = ns.GetBind and ns.GetBind(layer, spot)
	if bind and bind.off then
		return nil
	end
	local list = DEFAULTS[layer]
	if list and list[spot] then
		return list[spot]
	end
	-- (LT + LB was the game's class button, switched off below: FamiliarPad's ring of the same.)
	local _, class = UnitClass("player")
	local entry = CLASS_RING[class or ""]
	local ring = type(entry) == "table" and entry.ring or entry
	local onLayer = type(entry) == "table" and entry.layer or "LT"
	local onSpot = type(entry) == "table" and entry.spot or "lb"
	if ring and layer == onLayer and spot == onSpot and ns.rings and ns.rings[ring] then
		return { kind = "ring", name = ring, default = true }
	end
	return nil
end

-- A default taken off its button, or put back (the author, 9 Dec: Target Nearest Friend moved to
-- another button stayed on LB too, and Unbind did nothing there). It is saved with the button's
-- binds, so each spec has its own, and Reset To Default and Undo treat it as any bind. It stays
-- off until then: unbound means unbound. The action bound to the button again from the list
-- is the player's own bind, as on any button.
function ns.DefaultOff(layer, spot, off)
	local binds = ns.Binds()
	local entry = binds[layer][spot] or {}
	entry.off = off and true or nil
	binds[layer][spot] = next(entry) and entry or nil
	ns.Log("bind", "%s: FamiliarPad's default %s", ns.BindName(layer, spot), off and "off" or "back")
	if ns.ApplyBinds then
		ns.ApplyBinds("default " .. (off and "off" or "back"))
	end
end

-- A target marker on the target: the next one (step 1) or the one before (step -1), off after
-- the last, as the game's own button does it (targetactionbars/shared.lua). SetRaidTarget is
-- forbidden to addon code in this game (the author's log, 9 Dec: Mark Next did nothing), so the
-- marker is given by the game's own secure action "raidtarget" on a button of FamiliarPad's,
-- FamiliarPadMark, which the bound button's macro clicks ("/click FamiliarPadMark LeftButton 1" the
-- next, "RightButton" the one before): Controller Forever's way. Its snippet can't ask the
-- game which marker the target wears, so the button is told ("pl-at") whenever the target or
-- a marker changes out of a fight; in a fight it walks on from the last one it gave.
local MARKERS = 8
local MARK_STEP = [[
	if not down then
		return false
	end
	local at = self:GetAttribute("pl-at") or 0
	local to
	if button == "RightButton" then
		to = at == 0 and ]] .. MARKERS .. [[ or at - 1
	else
		to = at == 0 and 1 or at + 1
	end
	if to < 1 or to > ]] .. MARKERS .. [[ then
		to = 0
	end
	if to == 0 then
		self:SetAttribute("action", "clear")
	else
		self:SetAttribute("action", "set")
		self:SetAttribute("marker", to)
	end
	self:SetAttribute("pl-at", to)
]]
local markButton
local function MarkSync()
	if not markButton or InCombatLockdown() then
		return
	end
	local at = UnitExists and UnitExists("target") and GetRaidTargetIndex and GetRaidTargetIndex("target") or 0
	if markButton:GetAttribute("pl-at") ~= at then
		markButton:SetAttribute("pl-at", at)
	end
end
function ns.MarkButton()
	if markButton or not SecureHandlerWrapScript or InCombatLockdown() then
		return markButton
	end
	local button = CreateFrame("Button", "FamiliarPadMark", UIParent, "SecureActionButtonTemplate,SecureHandlerBaseTemplate")
	button:SetSize(1, 1)
	button:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -20, 20)
	button:RegisterForClicks("AnyDown")
	-- (Acts on the press whatever the game's Cast On Key Down says: securetemplates.lua.)
	button:SetAttribute("useOnKeyDown", true)
	button:SetAttribute("type", "raidtarget")
	button:SetAttribute("unit", "target")
	button:SetAttribute("action", "set")
	button:SetAttribute("marker", 1)
	button:SetAttribute("pl-at", 0)
	if not pcall(SecureHandlerWrapScript, button, "OnClick", button, MARK_STEP) then
		ns.Log("error", "target markers: the game refused the marker button's snippet")
	end
	markButton = button
	MarkSync()
	return markButton
end
part.Setup = function() ns.MarkButton() end
for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "RAID_TARGET_UPDATE", "PLAYER_REGEN_ENABLED" }) do
	part.On(event, MarkSync)
end

part.Command("sheathe", function()
	if ToggleSheath then
		ToggleSheath()
	end
end, "sheathe or draw your weapons")

-- Shoot: the spell for the ranged weapon held, as the game's hostile bar picks it
-- (hostiletargetingactionbar.lua RefreshShootButton): Auto Shot for a hunter, else by the
-- weapon's kind. nil with no ranged weapon or the spell not known.
local AUTO_SHOT = 75
local function ShootByKind()
	local kinds = Enum and Enum.ItemWeaponSubclass
	if not kinds then
		return {}
	end
	return { [kinds.Bows] = 2480, [kinds.Guns] = 7918, [kinds.Thrown] = 2764, [kinds.Crossbow] = 7919, [kinds.Wand] = 5019 }
end
function ns.ShootSpell()
	local slot = INVSLOT_RANGED or 18
	local weapon = GetInventoryItemID and GetInventoryItemID("player", slot)
	if not weapon then
		return nil
	end
	local spell
	if UnitClassBase and UnitClassBase("player") == "HUNTER" then
		spell = AUTO_SHOT
	elseif C_Item and C_Item.GetItemInfoInstant then
		local _, _, _, _, _, class, kind = C_Item.GetItemInfoInstant(weapon)
		if Enum and Enum.ItemClass and class == Enum.ItemClass.Weapon then
			spell = ShootByKind()[kind]
		end
	end
	if spell and C_SpellBook and C_SpellBook.IsSpellKnown and not C_SpellBook.IsSpellKnown(spell) then
		return nil
	end
	return spell
end

local function ShootName()
	local spell = ns.ShootSpell()
	return spell and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spell) or nil
end

ns.SPECIALS.MARKNEXT = {
	text = "Next Target Marker",
	icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1",
	Macro = function() return "/click FamiliarPadMark LeftButton 1" end,
}
ns.SPECIALS.MARKPREVIOUS = {
	text = "Previous Target Marker",
	icon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8",
	Macro = function() return "/click FamiliarPadMark RightButton 1" end,
}
-- Pings (the author, 9 Dec: "Is ping a special action that's available?"). The game's own secure
-- /ping, as its Ping keys send it (slashcommandsoverrides.lua, PingManager:SendMacroPing): on
-- the unit under the crosshair or the target when there is one, else a bare /ping, which pings
-- the spot the game's pointer is on. Two lines because the game's /ping gives up on a line
-- with conditions that picked no unit; /stopmacro keeps it to one ping a press. The kind goes
-- by its number (1 Attack, 2 Warning, 3 On My Way, 4 Assist): its words work only in the
-- game's own language. No number: the game picks the kind from what is pinged.
local PING_UNIT = "[@mouseover,exists][@target,exists]"
local function PingMacro(kind)
	local tail = kind and (" " .. kind) or ""
	return "/ping " .. PING_UNIT .. tail .. "\n/stopmacro " .. PING_UNIT .. "\n/ping" .. tail
end
local PING = ns.GameText("PING", "Ping")
local function Ping(name, kind, global, fallback, icon)
	ns.SPECIALS[name] = {
		text = kind and (PING .. ": " .. ns.GameText(global, fallback)) or PING,
		icon = "Interface\\Icons\\" .. icon,
		Macro = function() return PingMacro(kind) end,
	}
end
Ping("PING", nil, nil, nil, "Spell_Fire_Flare")
Ping("PINGATTACK", 1, "PING_TYPE_ATTACK", "Attack", "Ability_MeleeDamage")
Ping("PINGWARNING", 2, "PING_TYPE_WARNING", "Warning", "Spell_Fire_SelfDestruct")
Ping("PINGONMYWAY", 3, "PING_TYPE_ON_MY_WAY", "On My Way", "Ability_Rogue_Sprint")
Ping("PINGASSIST", 4, "PING_TYPE_ASSIST", "Assist", "Spell_Holy_Heal")

ns.SPECIALS.SHEATHE = {
	text = "Sheathe/Unsheathe Weapon",
	icon = "Interface\\Icons\\UI_WarMode",
	Macro = function() return "/fpad sheathe" end,
}
ns.SPECIALS.SHOOT = {
	text = "Shoot",
	icon = "Interface\\Icons\\Ability_ShootWand",
	Macro = function()
		local name = ShootName()
		return name and ("/cast " .. name) or nil
	end,
	Icon = function()
		local spell = ns.ShootSpell()
		return spell and C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spell) or nil
	end,
}
-- Shoot follows the ranged weapon.
local lastShoot
part.On("PLAYER_EQUIPMENT_CHANGED", function()
	if not ns.char or not ns.OwnTargeting() then
		return
	end
	local now = ns.ShootSpell()
	if now ~= lastShoot then
		lastShoot = now
		ns.ApplyBinds("ranged weapon changed")
	end
end)

-- The game's class buttons (the round one under each side bar: a paladin's auras on LT + LB).
-- They are not bindings: while one is SHOWN its own OnUpdate reads the two keys and opens its
-- pop-up from the game's code (classactionflyout.lua), whatever the keys are bound to. With the
-- shoulders FamiliarPad's, LT + LB is a button of FamiliarPad's, so the game's slot is switched off the
-- way Controller Forever does it (facts from its notes, own code): a "*" attribute is read
-- before the plain one the game writes, so an empty macro there makes its click do nothing;
-- and the slot is hidden, and hides itself again from secure code whenever the game shows it
-- (it shows it on pet events, in a fight too, where Lua can't hide it).
local PREFIXES = { "*", "shift-", "ctrl-", "alt-", "ctrl-shift-", "alt-shift-", "alt-ctrl-", "alt-ctrl-shift-" }
local KEEP_OFF = [[
	if control:GetAttribute("padline-off") == 1 and self:IsShown() then
		self:Hide()
	end
]]
local keepers = {}
local function ClassSlot(side)
	local unit = ns.Game.PageUnit()
	return unit and unit[side .. "ClassAction"] or nil
end
local function SwitchSlot(side, off)
	local slot = ClassSlot(side)
	if not slot or not slot.SetAttribute then
		return false
	end
	local keeper = keepers[side]
	if not keeper and off and SecureHandlerWrapScript then
		keeper = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
		local ok = pcall(SecureHandlerWrapScript, slot, "OnShow", keeper, "return true, 1", KEEP_OFF)
		if ok then
			keepers[side] = keeper
		else
			keeper = nil
		end
	end
	if keeper then
		keeper:SetAttribute("padline-off", off and 1 or nil)
	end
	for _, prefix in ipairs(PREFIXES) do
		slot:SetAttribute(prefix .. "type1", off and "macro" or nil)
		slot:SetAttribute(prefix .. "macrotext1", off and "" or nil)
		slot:SetAttribute(prefix .. "type", off and "macro" or nil)
		slot:SetAttribute(prefix .. "macrotext", off and "" or nil)
	end
	if off then
		slot:SetAttribute("statehidden", true)
		slot:Hide()
	elseif slot:GetAttribute("statehidden") then
		slot:SetAttribute("statehidden", nil)
	end
	return true
end

-- A shoulder that is also the game's stand-in for Ctrl, Shift or Alt (Forever's default:
-- GamePadEmulateCtrl is PADLSHOULDER) doesn't arrive as a key of its own on the press, so
-- Controller Forever sets that to "none" while LB is its button and puts it back after. The
-- same here: what it was is kept in the saved file and put back when the setting goes off.
local EMULATE = { "GamePadEmulateCtrl", "GamePadEmulateShift", "GamePadEmulateAlt" }
local SHOULDER_KEY = { PADLSHOULDER = true, PADRSHOULDER = true }
local function ApplyEmulate(off)
	if off then
		for _, name in ipairs(EMULATE) do
			local now = GetCVar(name)
			if SHOULDER_KEY[now or ""] then
				ns.db.emulateBefore = ns.db.emulateBefore or {}
				ns.db.emulateBefore[name] = now
				SetCVar(name, "none")
				ns.Log("bind", "%s was %s: set to none while the shoulders are FamiliarPad's", name, now)
			end
		end
	elseif ns.db.emulateBefore then
		for name, value in pairs(ns.db.emulateBefore) do
			if GetCVar(name) == "none" then
				SetCVar(name, value)
			end
		end
		ns.db.emulateBefore = nil
		ns.Log("bind", "the game's stand-in keys put back")
	end
end

local slotsOff
function ns.ClassSlotsOff()
	return slotsOff == true
end
-- Out of a fight only (the slots are protected); in one it waits for the fight's end.
ns.SafeSlot("class slots", { kind = "secure" })
function ns.ApplyClassSlots()
	if InCombatLockdown() then
		ns.WhenSafe("class slots", function() ns.ApplyClassSlots() end, { kind = "secure" })
		return false
	end
	local off = part.on and ns.OwnTargeting()
	ApplyEmulate(off)
	if off == (slotsOff or false) and (not off or (ClassSlot("Left") and not ClassSlot("Left"):IsShown())) then
		return true
	end
	local did = SwitchSlot("Left", off)
	did = SwitchSlot("Right", off) or did
	if did or not off then
		slotsOff = off
		ns.Log("bind", "the game's class buttons %s", off and "switched off: {lt} + {lb} is FamiliarPad's" or "left to the game")
	end
	return true
end
part.On("PLAYER_ENTERING_WORLD", function() ns.ApplyClassSlots() end)
part.Listen("BINDS_APPLIED", function() ns.ApplyClassSlots() end)
-- (Off: BINDS_APPLIED isn't heard, so the part puts the game's class buttons back itself.)
function part.Enable() ns.ApplyClassSlots() end
function part.Disable() ns.ApplyClassSlots() end

-- The setting (Targeting › FamiliarPad's Targeting).
function ns.SetOwnTargeting(on)
	ns.db.ownTargeting = on and true or false
	ns.Log("ui", "FamiliarPad's Targeting: %s", on and "On" or "Off")
	ns.ApplyBinds("FamiliarPad's Targeting " .. (on and "on" or "off"))
	ns.ApplyClassSlots()
end
