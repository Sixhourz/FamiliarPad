-- Special actions: the actions every class uses, each with where it is now (its button and
-- layer, In Combat or Out of Combat). A on a row waits for the button: press it, holding LT
-- or RT for that layer, and the action goes there (Menu cancels). X takes the action off every button.
-- Interact With Target and Jump start on the game's own X and A (nothing is changed until the
-- player changes it). Below, the game's own Auto Loot.

local _, ns = ...
local UI = ns.UI

-- Each action, and which of the button's actions it becomes: the ones for between fights go
-- on Out of Combat, so the button keeps its fight action.
local ACTIONS = {
	{ action = { kind = "command", name = "INTERACTTARGET" }, which = "idle", game = "left",
		about = "The game's own Interact key: it talks, loots, opens and gathers, whatever is nearest. There is no separate loot action, because this one already loots." },
	{ action = { kind = "command", name = "JUMP" }, which = "combat", game = "bottom",
		about = "The game's own Jump." },
	{ action = { kind = "command", name = "BACK" }, which = "combat", game = "right",
		about = "The game's own Back, which starts on {right}. One thing each press, the first that applies: stops your cast, cancels a spell waiting for a target, clears your target, or lands a flight early. It doesn't stop auto attack." },
	{ action = { kind = "special", name = "STOPALL" }, which = "combat",
		about = "Both at once: stops the spell you are casting or channelling and your auto attack. The game keeps them as two commands; the two rows under this one are each on its own." },
	{ action = { kind = "command", name = "STOPCASTING" }, which = "combat",
		about = "The game's own Stop Casting: it stops the spell you are casting or channelling, and nothing else. (The game's Back also clears your target.)" },
	{ action = { kind = "command", name = "STOPATTACK" }, which = "combat",
		about = "The game's own Stop Attack: it stops your auto attack." },
	{ action = { kind = "special", name = "MOUNT" }, which = "idle",
		about = "Summons a random mount from your favourites in the Mount Journal, the same as its own button." },
	{ action = { kind = "special", name = "EATDRINK" }, which = "idle",
		about = "Eats or drinks the best food or drink in your bags: the one for the highest level you can use, the biggest stack if two tie." },
	{ action = { kind = "command", name = "SITORSTAND" }, which = "idle",
		about = "The game's own Sit/Move Down." },
	{ action = { kind = "command", name = "OPENALLBAGS" }, which = "idle",
		about = "The game's own Open All Bags. With Use Padline's Bags on (Interface › Bags), it opens Padline's bags." },
	{ action = { kind = "command", name = "TOGGLEWORLDMAP" }, which = "idle",
		about = "The game's own Toggle World Map: it opens the map, and closes it again." },
	{ action = { kind = "special", name = "CHAT" }, which = "idle",
		about = "Opens Padline's chat keyboard in the middle of the screen. It works in a fight too." },
}

local function Same(a, b)
	return a and b and a.kind == b.kind and a.name == b.name
end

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

local page = { section = "Special actions", tab = "Special actions", title = "Special actions",
	sub = "The actions every class uses. Put each on a button.",
	hints = { { "bottom", "Bind" }, { "right", "Back" }, { "left", "Unbind Key" }, { "top", "Reset To Default" },
		{ "lbrb", "Section" } } }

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

local function Wait(entry)
	page.waiting = entry
	page.about:SetText(("Press the button for %s. %s {menu}: Cancel."):format(ns.ActionText(entry.action), UI.BIND_HOW))
	ns.Log("ui", "special: waiting for a button for %s", entry.action.name)
end

function page:OnPad(spot)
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

function page:Show()
	for _, row in ipairs(self.rows or {}) do
		if row.frame then
			UI.RefreshRow(row)
		end
	end
end

page.Build = function(self, frame)
	local rows = {}
	for _, entry in ipairs(ACTIONS) do
		table.insert(rows, {
			label = ns.ActionText(entry.action),
			kind = "text",
			get = function() return ns.WhereBound(entry.action, entry.game) end,
			format = function(value) return value end,
			open = function() Wait(entry) end,
			clear = function() Unbind(entry.action) end,
			about = entry.about,
		})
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
	UI.StandardPage(self, frame, {
		{ { "Actions every class shares", rows }, { "The game's own", { loot } } },
	})
end

UI.AddPage(page)
