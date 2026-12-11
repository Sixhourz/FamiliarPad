-- Targeting › Ground Spells (Core/Ground.lua): two rows, and a box under About naming a ground
-- spell from the player's own buttons or spellbook and what one press of it does with the rows as
-- they are (board Main, overseer, 11 Dec). No ground spell known: the box isn't drawn.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local ASIDE_W = UI.COLUMN.aside

local page = { section = "Targeting", tab = "Ground Spells", title = "Ground Spells",
	sub = "Spells placed on the ground: Rain of Fire, Blizzard, Flamestrike, Hurricane, Volley, Flare, Distract." }
UI.GroundPage = page

local NO_TARGET_NOW = { cursor = "No target: at the crosshair.", none = "No target: nothing.",
	circle = "No target: the circle, press again." }

local function IconOf(id)
	local icon = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
	if not icon and C_Spell and C_Spell.GetSpellInfo then
		local info = C_Spell.GetSpellInfo(id)
		icon = info and info.iconID
	end
	return icon
end

-- The ground spell the box names: the first on a button (as the bar shows it), else the first of
-- the list the spellbook knows. nil: none.
function UI.GroundExample()
	for _, entry in ipairs(ns.SPOTS) do
		for _, layer in ipairs(ns.BIND_LAYERS) do
			local action = ns.CombatAction(layer, entry.spot)
			local thing = action and (action.kind == "action" and action.shows or action)
			if thing and thing.kind == "spell" and ns.IsGroundSpell(thing.id) then
				return thing.id
			end
		end
	end
	for _, spell in ipairs(ns.GROUND_SPELLS) do
		if C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(spell[1]) then
			return spell[1]
		end
	end
	return nil
end

-- What one press does now, in two lines: { now, noTarget or nil }.
function UI.GroundNow()
	local mode = ns.GroundMode()
	if mode == "twice" then
		return "Now: two presses, the game's way."
	elseif mode == "cursor" then
		return "Now: one press, at the crosshair."
	end
	return "Now: one press, on the target.", NO_TARGET_NOW[ns.GroundNoTarget()]
end

local function InCombat()
	return InCombatLockdown() and "\nIn Combat: changes after the fight." or ""
end

local function Refresh()
	local box = page.box
	if not box then
		return
	end
	local id = UI.GroundExample()
	box:SetShown(id ~= nil)
	if id then
		box.icon:SetTexture(IconOf(id))
		local _, name = ns.IsGroundSpell(id)
		box.name:SetText(name or "")
		local now, other = UI.GroundNow()
		box.now:SetText(now)
		box.other:SetText(other or "")
		box:SetHeight(other and 92 or 72)
	end
	-- (The result line sits under the box when it shows, else under Default.)
	if page.result then
		page.result:ClearAllPoints()
		page.result:SetPoint("TOPLEFT", id and box or page.default, "BOTTOMLEFT", 0, -14)
	end
end

local function Changed()
	Refresh()
	-- (With No Target comes and goes with At Your Target: the rows are laid out again.)
	if page.selected then
		UI.Select(page, page.selected)
	end
end

local ROWS = {
	{
		label = "Ground Spells",
		kind = "choice",
		choices = ns.GROUND_MODES,
		default = ns.defaults.ground.mode,
		width = 180,
		get = function() return ns.GroundMode() end,
		set = function(value)
			ns.SetGroundMode(value)
			Changed()
		end,
		about = function()
			return "Press Twice: the game's way.\nAt Your Target: one press drops it on the target.\nAt the Crosshair: one press drops it where the crosshair points."
				.. InCombat()
		end,
	},
	{
		label = "With No Target",
		kind = "choice",
		choices = ns.GROUND_NO_TARGET,
		default = ns.defaults.ground.noTarget,
		width = 180,
		shown = function() return ns.GroundMode() == "target" end,
		get = function() return ns.GroundNoTarget() end,
		set = function(value)
			ns.SetGroundNoTarget(value)
			Changed()
		end,
		about = function()
			return "With no target, a dead one, or a friend for a harmful spell.\nAt the Crosshair: drops it where the crosshair points.\nDo Not Cast: nothing.\nShow the Circle: the game's way, press again."
				.. InCombat()
		end,
	},
}

function page:Build(frame)
	UI.StandardPage(self, frame, { { { "Ground Spells", ROWS } } })
	-- The box under About: the spell's picture and name, then what one press does now.
	local aside = self.default:GetParent()
	local box = CreateFrame("Frame", nil, aside)
	UI.Name(box, "aside.ground")
	box:SetPoint("TOPLEFT", self.default, "BOTTOMLEFT", 0, -18)
	box:SetSize(ASIDE_W - 2 * S.pad, 92)
	UI.Background(box, C.box)
	box.icon = box:CreateTexture(nil, "ARTWORK")
	box.icon:SetSize(28, 28)
	box.icon:SetPoint("TOPLEFT", 12, -12)
	UI.IconEdge(box.icon)
	box.name = UI.Text(box, "GameFontNormal", C.text)
	box.name:SetPoint("LEFT", box.icon, "RIGHT", 8, 0)
	box.name:SetWidth(ASIDE_W - 2 * S.pad - 60)
	box.name:SetJustifyH("LEFT")
	box.now = UI.Text(box, "GameFontHighlightSmall", C.text)
	box.now:SetPoint("TOPLEFT", box.icon, "BOTTOMLEFT", 0, -8)
	box.now:SetWidth(ASIDE_W - 2 * S.pad - 24)
	box.now:SetJustifyH("LEFT")
	box.other = UI.Text(box, "GameFontHighlightSmall", C.muted)
	box.other:SetPoint("TOPLEFT", box.now, "BOTTOMLEFT", 0, -2)
	box.other:SetWidth(ASIDE_W - 2 * S.pad - 24)
	box.other:SetJustifyH("LEFT")
	self.box = box
	Refresh()
end

function page:Show()
	Refresh()
end

UI.AddPage(page)
