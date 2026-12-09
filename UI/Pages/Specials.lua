-- Special actions: the actions every class uses, each with where it is now (its button and
-- layer, In Combat or Out of Combat). A on a row waits for the button: press it, holding LT
-- or RT for that layer, and the action goes there (Menu cancels). X takes the action off every button.
-- Interact With Target and Jump start on the game's own X and A (nothing is changed until the
-- player changes it). Below, the game's own Auto Loot.

local _, ns = ...
local UI = ns.UI

-- (The list itself is ns.SPECIAL_ACTIONS in Core/Specials.lua: the editor's Special actions tab
-- and the Rings manager show the same one.)
local ACTIONS = ns.SPECIAL_ACTIONS
local Same = ns.SameAction

-- "Out of Combat: {lt} + {bottom}, In Combat: {left}" (tokens: the buttons' pictures), or "Not Bound".
function ns.WhereBound(action, gameSpot)
	local found = {}
	for _, layer in ipairs(ns.BIND_LAYERS) do
		for _, entry in ipairs(ns.SPOTS) do
			local spot = entry.spot
			local bind = ns.GetBind(layer, spot)
			if bind and Same(bind.idle, action) then
				table.insert(found, "Out of Combat: " .. ns.BindKeys(layer, spot))
			end
			if Same(ns.CombatAction(layer, spot), action) then
				table.insert(found, "In Combat: " .. ns.BindKeys(layer, spot))
			end
		end
	end
	-- The game's own button for it, while that button is unchanged.
	if gameSpot and not ns.CombatAction("", gameSpot) then
		table.insert(found, 1, "{" .. gameSpot .. "} (game)")
	end
	return #found > 0 and table.concat(found, ", ") or "Not Bound"
end

local SUBS = {
	["Everyday"] = "The actions every class uses. Put each on a button.",
	["Targeting"] = "The game's targeting, one action each. Put each on a button.",
	["Party and Combat"] = "Party members, target markers and your weapons. Put each on a button.",
	["Game Windows"] = "The game's windows. Put each on a button.",
}

-- Takes the action off every button (the game's own buttons keep theirs).
local function Unbind(action)
	for _, layer in ipairs(ns.BIND_LAYERS) do
		for _, entry in ipairs(ns.SPOTS) do
			local bind = ns.GetBind(layer, entry.spot)
			if bind and Same(bind.idle, action) then
				ns.SetBind(layer, entry.spot, "idle", nil)
			end
			if bind and Same(bind.combat, action) then
				ns.SetBind(layer, entry.spot, "combat", nil)
			end
		end
	end
end

local function Wait(page, entry)
	page.waiting = entry
	page.about:SetText(("Press the button for %s. %s {menu}: Cancel."):format(ns.ActionText(entry.action), UI.BIND_HOW))
	ns.Log("ui", "special: waiting for a button for %s", entry.action.name)
end

local function OnPad(self, spot)
	local entry = self.waiting
	if not entry then
		return nil
	end
	-- (Every other button can take the action, B too, so Menu cancels.)
	if spot == "menu" then
		self.waiting = nil
		UI.BindCancel()
		UI.Select(self, self.selected or 1)
		return true
	end
	-- (The buttons held pick the layer; a shoulder by itself waits to be let go: UI.BindPress.)
	UI.BindPress(spot, function(layer, button)
		self.waiting = nil
		ns.SetBind(layer, button, entry.which, entry.action)
		self:Show()
		UI.Select(self, self.selected or 1)
	end)
	return true
end

local function Show(self)
	for _, row in ipairs(self.rows or {}) do
		if row.frame then
			UI.RefreshRow(row)
		end
	end
end

local function Build(self, frame)
	local rows = {}
	for _, entry in ipairs(ACTIONS) do
		if entry.group == self.group then
			table.insert(rows, {
				label = ns.ActionText(entry.action),
				kind = "text",
				get = function() return ns.WhereBound(entry.action, entry.game) end,
				format = function(value) return value end,
				open = function() Wait(self, entry) end,
				clear = function() Unbind(entry.action) end,
				about = entry.about,
			})
		end
	end
	local loot = {
		label = type(_G.AUTO_LOOT_DEFAULT_TEXT) == "string" and _G.AUTO_LOOT_DEFAULT_TEXT or "Auto Loot",
		kind = "toggle",
		get = function() return GetCVar("autoLootDefault") == "1" end,
		set = function(value) SetCVar("autoLootDefault", value and "1" or "0") end,
		about = type(_G.OPTION_TOOLTIP_AUTO_LOOT_DEFAULT) == "string" and _G.OPTION_TOOLTIP_AUTO_LOOT_DEFAULT
			or "Sets Auto Looting as the default action when clicking on lootable things.",
	}
	local default = C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault("autoLootDefault")
	loot.default = default ~= nil and default == "1" or nil
	local groups = { { self.group, rows } }
	if self.group == ns.SPECIAL_GROUPS[1] then
		table.insert(groups, { "The game's own", { loot } })
	end
	UI.StandardPage(self, frame, { groups })
end

-- One tab per group of the list (it grew past one screen, 9 Dec).
for _, group in ipairs(ns.SPECIAL_GROUPS) do
	UI.AddPage({ section = "Special actions", tab = group, title = "Special actions", group = group,
		sub = SUBS[group], OnPad = OnPad, Show = Show, Build = Build,
		hints = { { "bottom", "Bind" }, { "right", "Back" }, { "left", "Unbind Key" }, { "top", "Reset To Default" },
			{ "lbrb", "Section" }, { "ltrt", "Tab" } } })
end
