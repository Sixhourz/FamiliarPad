-- Healer D-pad (Targeting › Healer D-pad): while it is on and you are in a party, the D-pad alone
-- picks a party member, and helpful spells on any set go to the pick. The enemy target never
-- changes. Controller Forever's Healer D-pad (ControllerForever_HealFocus.lua), party only.
-- Off by default; Off binds nothing and changes nothing.
--
-- Facts from Controller Forever 3.9.68 (HealFocus.lua) and the game's files (1.60.1.71309):
--   The pick, the mode and the move live on a secure header, so they work in a fight. A pick runs
--   "/cleartarget [help]" (a friendly target is let go, an enemy stays) or, with Target Who You
--   Pick, "/target <unit>"; a D-pad pick also marks that it took over from a friendly target
--   ("override"), and a target change clears that mark (state driver "[@target,help,nodead]
--   friend; none").
--   Who a heal goes to: a living friendly target while one is targeted and no pick took over
--   since (always, with Target Who You Pick), else the pick, else you.
--   A secure button's "unit" sends its action to that unit (securetemplates.lua: the action type
--   calls UseAction(slot, unit), spell casts at the unit). A harmful spell gets no unit.
--   Helpful: the game's C_Spell.IsSpellHelpful, a list of names where it can't say, and never a
--   druid's form or a stealth (the game calls form spells helpful; cast at a unit they misfire:
--   CF 12-05).
--   A snippet may ask UnitExists, UnitIsDead, UnitPlayerOrPetInParty, PlayerCanAssist(unit) and
--   PlayerInGroup() ("party" / "raid" / nil) (restrictedenvironment.lua, file 7276832).
--   CF writes "unit" on the game's own bar buttons and recorded that a careless write there
--   taints them (9 Nov). FamiliarPad never does: only its own taken buttons carry the unit.
--
-- In FamiliarPad (no binding is ever made in a fight, rule 3):
--   The press header holds "heal" (on), "healpick" (a unit), "healfriend", "healover" and
--   "healtarget" (Target Who You Pick). While it is on, or its special action is on a button, the
--   four D-pad buttons are FamiliarPad's, and so is every button with a helpful spell on any set; each
--   layer whose action is a helpful spell carries a mark ("<prefix><mode>help"). The press
--   (Core/Press.lua) gives a marked layer its unit, and a bare D-pad press in a party moves the
--   pick and does nothing else. In a raid or alone, every button does what it does with it Off.

local _, ns = ...

-- Its part (Core/Lifecycle.lua). Setup makes the switch's secure button once, out of a fight, the first
-- time FamiliarPad is on (a login in a fight: when it ends).
local part = ns.Part("Healer")

ns.defaults.healer = { on = false, targetPick = false }

-- (The bare D-pad's spots and the way each moves the pick: ns.DPAD_DIRS, Core/Devices.lua.)

-- Spells a healer casts on friends, by name, for when the game can't say (C_Spell.IsSpellHelpful
-- answers nil). Every "Blessing of" and "Greater Blessing of" too.
local HEAL_NAMES = {}
for _, name in ipairs({
	-- Priest
	"Lesser Heal", "Heal", "Greater Heal", "Flash Heal", "Renew", "Prayer of Healing", "Power Word: Shield",
	"Power Word: Fortitude", "Prayer of Fortitude", "Divine Spirit", "Shadow Protection", "Fear Ward",
	"Dispel Magic", "Cure Disease", "Abolish Disease", "Resurrection", "Power Infusion",
	-- Paladin
	"Holy Light", "Flash of Light", "Holy Shock", "Lay on Hands", "Purify", "Cleanse", "Redemption",
	"Divine Intervention",
	-- Druid
	"Healing Touch", "Regrowth", "Rejuvenation", "Swiftmend", "Tranquility", "Mark of the Wild", "Gift of the Wild",
	"Thorns", "Remove Curse", "Cure Poison", "Abolish Poison", "Rebirth", "Innervate",
	-- Shaman
	"Healing Wave", "Lesser Healing Wave", "Chain Heal", "Ancestral Spirit", "Water Walking", "Water Breathing",
	-- Mage, warlock
	"Arcane Intellect", "Arcane Brilliance", "Amplify Magic", "Dampen Magic", "Remove Lesser Curse", "Slow Fall",
	"Unending Breath", "Detect Invisibility", "Detect Lesser Invisibility",
}) do
	HEAL_NAMES[name] = true
end
-- Stealth and shapes that the game calls helpful but that are never cast at a friend.
local NOT_HEALS = { Stealth = true, Prowl = true, Shadowform = true }

local function Saved()
	ns.db.healer = ns.db.healer or {}
	return ns.db.healer
end
function ns.HealerOn()
	local saved = ns.db and ns.db.healer
	return saved and saved.on == true or false
end
function ns.HealerTargetPick()
	local saved = ns.db and ns.db.healer
	return saved and saved.targetPick == true or false
end

-- Whether its special action is on any button (then the buttons are FamiliarPad's even while Off, so
-- the special action can switch it on in a fight).
local function SpecialBound()
	return ns.SpecialPlace("HEALER") ~= nil
end
-- Whether the D-pad and the helpful spells' buttons are FamiliarPad's now.
function ns.HealerTakes()
	return ns.HealerOn() or SpecialBound()
end

local function SpellName(id)
	local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
	return type(name) == "string" and name or nil
end
-- A druid's form or a stance of the game's form bar.
local function FormSpell(id, name)
	if name and NOT_HEALS[name] then
		return true
	end
	for index = 1, GetNumShapeshiftForms and GetNumShapeshiftForms() or 0 do
		local _, _, _, spell = GetShapeshiftFormInfo(index)
		if spell == id then
			return true
		end
	end
	return false
end
-- Whether a spell is cast on a friend: never a form; the names above; else the game's word.
function ns.IsHealSpell(id)
	if type(id) ~= "number" then
		return false
	end
	local name = SpellName(id)
	if FormSpell(id, name) then
		return false
	end
	if name and (HEAL_NAMES[name] or name:find("^Blessing of ") or name:find("^Greater Blessing of ")) then
		return true
	end
	local helpful = C_Spell and C_Spell.IsSpellHelpful and C_Spell.IsSpellHelpful(id)
	return helpful and true or false
end

-- Whether a layer's action gets the pick: a helpful spell, as a FamiliarPad bind or in a crossbar slot,
-- that isn't made into a macro (a ground spell's one press, Core/Ground.lua, decides itself).
function ns.HealMark(action)
	if type(action) ~= "table" or not ns.HealerTakes() then
		return false
	end
	local thing = action.kind == "action" and action.shows or action
	if not thing or thing.kind ~= "spell" or (ns.GroundMacro and ns.GroundMacro(action)) then
		return false
	end
	return ns.IsHealSpell(thing.id)
end
-- Whether a button has a helpful spell on any set that acts now.
function ns.HealSpot(spot)
	if not ns.HealerTakes() then
		return false
	end
	for _, layer in ipairs(ns.BIND_LAYERS) do
		if ns.LayerLive(layer) and ns.CanBind(layer, spot) then
			local bind = ns.GetBind(layer, spot) or {}
			if ns.HealMark(ns.CombatAction(layer, spot)) or ns.HealMark(bind.idle) or ns.HealMark(bind.hold) then
				return true
			end
		end
	end
	return false
end

-- The secure side ---------------------------------------------------------------------------

local header, clock = ns.pressHeader, ns.pressClock

-- The special action's own button: its press switches the header's "heal", in a fight too.
local TOGGLE = [[
	if not down then
		return false
	end
	local on = not control:GetAttribute("heal")
	control:SetAttribute("heal", on or nil)
	self:SetAttribute("padline-last", on and "on" or "off")
	return false
]]
local toggle
local function Toggle()
	if not toggle and not InCombatLockdown() then
		toggle = CreateFrame("Button", "FamiliarPadHealer", UIParent, "SecureHandlerBaseTemplate")
		toggle:RegisterForClicks("AnyDown")
		toggle:Hide()
		SecureHandlerWrapScript(toggle, "OnClick", header, TOGGLE)
	end
	return toggle
end
part.Setup = Toggle

-- A target change: a friend targeted or not, and a pick no longer takes over from it.
local FRIEND = [[
	local head = self:GetFrameRef("header")
	head:SetAttribute("healfriend", newstate == "friend" or nil)
	head:SetAttribute("healover", nil)
]]

ns.SPECIALS.HEALER = {
	text = "Healer {dpad}",
	icon = "Interface\\Icons\\Spell_Holy_FlashHeal",
	Macro = function()
		Toggle()
		return "/click FamiliarPadHealer LeftButton 1"
	end,
}

-- From ns.ApplyBinds, out of a fight: the header's switches from the saved ones, the friend watch
-- while the buttons are FamiliarPad's. With it Off and its special action on no button, nothing of it
-- is left on the header.
local driver, applying = false, false
function ns.HealerApply(active)
	applying = true
	local takes = active and ns.HealerTakes()
	if takes then
		Toggle()
	end
	header:SetAttribute("heal", takes and ns.HealerOn() or nil)
	header:SetAttribute("healtarget", takes and ns.HealerTargetPick() or nil)
	if not takes then
		header:SetAttribute("healpick", nil)
		header:SetAttribute("healfriend", nil)
		header:SetAttribute("healover", nil)
	else
		local pick = header:GetAttribute("healpick")
		if pick and not UnitExists(pick) then
			header:SetAttribute("healpick", nil)
		end
	end
	if takes ~= driver then
		driver = takes
		if takes then
			clock:SetAttribute("_onstate-padlinefriend", FRIEND)
			RegisterStateDriver(clock, "padlinefriend", "[@target,help,nodead] friend; none")
		else
			UnregisterStateDriver(clock, "padlinefriend")
		end
	end
	applying = false
end

-- (Watching only: the header's switch, as the special action sets it in a fight too, is saved;
-- the pick and the friend watch tell the screens.)
header:HookScript("OnAttributeChanged", function(_, name, value)
	if name == "heal" then
		if ns.db and not applying then
			Saved().on = value and true or false
		end
		ns.Send("HEALER_CHANGED")
	elseif name == "healpick" or name == "healfriend" or name == "healover" then
		ns.Send("HEALER_PICK")
	end
end)

function ns.SetHealer(on)
	Saved().on = on and true or false
	ns.Log("bind", "Healer D-pad: %s%s", on and "On" or "Off", InCombatLockdown() and " (after the fight)" or "")
	ns.ApplyBinds("Healer {dpad}")
	ns.Send("HEALER_CHANGED")
end
function ns.SetHealerTargetPick(on)
	Saved().targetPick = on and true or false
	ns.ApplyBinds("Target Who You Pick")
end

-- Who the next helpful spell goes to now, as the press works it out (nil: it is off, or not in a
-- party, so nobody is picked).
function ns.HealerParty()
	return IsInGroup and IsInGroup() and not (IsInRaid and IsInRaid()) or false
end
function ns.HealerWho()
	if not header:GetAttribute("heal") or not ns.HealerParty() then
		return nil
	end
	if header:GetAttribute("healfriend") and (header:GetAttribute("healtarget") or not header:GetAttribute("healover")) then
		return "target"
	end
	local pick = header:GetAttribute("healpick") or "player"
	return UnitExists(pick) and pick or "player"
end
-- The pick itself (the green edge), whoever the heals go to.
function ns.HealerPick()
	if not header:GetAttribute("heal") or not ns.HealerParty() then
		return nil
	end
	local pick = header:GetAttribute("healpick") or "player"
	return UnitExists(pick) and pick or "player"
end

-- A member leaving: a pick no longer there becomes you (out of a fight; in one the press does it).
part.On("GROUP_ROSTER_UPDATE", function()
	local pick = header:GetAttribute("healpick")
	if pick and not UnitExists(pick) and not InCombatLockdown() then
		header:SetAttribute("healpick", nil)
	end
	ns.Send("HEALER_PICK")
end)
part.On("PLAYER_REGEN_ENABLED", function()
	local pick = header:GetAttribute("healpick")
	if pick and not UnitExists(pick) then
		header:SetAttribute("healpick", nil)
	end
end)
-- On again: a pick whose unit left the group while off becomes you (out of a fight; in one, after it).
function part.Enable()
	ns.WhenSafe("healer pick", function()
		local pick = header:GetAttribute("healpick")
		if pick and not UnitExists(pick) then
			header:SetAttribute("healpick", nil)
		end
		ns.Send("HEALER_PICK")
	end, { kind = "secure" })
end
