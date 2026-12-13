-- The press buttons' writer (Core/Press.lua), two edges the overseer asked for (13 Dec): a re-bind started
-- from inside another joins it (its Begin and Commit only count; the outer one writes both), and a write in a
-- fight is refused and not kept (an error line says so), so what was kept never parts from what a button holds.
local MS, OP, HEAL = 12294, 7384, 635

local function Kept(ns, what)
	local checked, wrong = ns.PressWriter.Differences()
	check(checked > 0 and #wrong == 0, ("%s: button attributes as written: %d of %d%s"):format(what, checked - #wrong,
		checked, #wrong > 0 and (" (" .. table.concat(wrong, "; ", 1, math.min(3, #wrong)) .. ")") or ""))
end
local function Attributes()
	local out = {}
	for _, frame in ipairs(MOCK.frames) do
		local name = frame.GetName and frame:GetName()
		if type(name) == "string" and name:find("^FamiliarPadButton") then
			local names = {}
			for key in pairs(frame.attributes) do
				table.insert(names, key)
			end
			table.sort(names)
			for _, key in ipairs(names) do
				local value = frame.attributes[key]
				table.insert(out, name .. " " .. key .. "=" .. (type(value) == "table" and "frame" or tostring(value)))
			end
		end
	end
	return table.concat(out, "\n")
end

function Run(ns)
	ns.SetDebug(true)
	ns.SetOwnTargeting(false)
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = MS })
	ns.SetBind("", "right", "hold", { kind = "spell", id = HEAL })
	ns.SetBind("LT", "left", "combat", { kind = "spell", id = OP })
	MOCK.Advance(0.5)
	Kept(ns, "binds set")

	-- A re-bind from inside another: the ground-spell check, asked half-way, makes a new bind and re-binds.
	local heal, inner = ns.GroundMacro, false
	ns.GroundMacro = function(...)
		if not inner then
			inner = true
			-- (Joined: the inner re-bind writes nothing itself, the outer one's Commit writes both.)
			local mt = getmetatable(_G["FamiliarPadButton" .. ns.SPOT.bottom.index]).__index
			local set, during = mt.SetAttribute, 0
			mt.SetAttribute = function(self, name, ...)
				if not ns.PRESS_ALWAYS_WRITTEN[name] and type(self.GetName and self:GetName()) == "string"
					and self:GetName():find("^FamiliarPadButton") then
					during = during + 1
				end
				return set(self, name, ...)
			end
			ns.SetBind("", "top", "combat", { kind = "spell", id = OP }) -- (its own ns.ApplyBinds)
			mt.SetAttribute = set
			equal(during, 0, "a re-bind inside a re-bind writes nothing itself: it joins the outer one")
		end
		return heal(...)
	end
	ns.ApplyBinds("test: the outer re-bind")
	ns.GroundMacro = heal
	check(inner, "(the inner re-bind ran inside the outer one)")
	MOCK.Advance(0.1)
	Kept(ns, "after a re-bind inside a re-bind")
	local joined = Attributes()
	ns.db.dev.fullRebind = true
	ns.ApplyBinds("test: all forgotten")
	ns.db.dev.fullRebind = false
	equal(Attributes(), joined, "and every press button's attributes are as a re-bind with everything forgotten makes them")
	check(Attributes():find("n%-combat%-spell=" .. OP) ~= nil, "(the inner one's bind is on its button)")
	ns.ApplyBinds("test: after")
	Kept(ns, "the next re-bind, on its own")

	-- A write in a fight: refused, not kept.
	local button = _G["FamiliarPadButton" .. ns.SPOT.bottom.index]
	local before = button:GetAttribute("n-combat-spell")
	MOCK.EnterCombat()
	ns.PressWriter.Set(button, "n-combat-spell", HEAL)
	MOCK.LeaveCombat()
	equal(button:GetAttribute("n-combat-spell"), before, "a write in a fight: the button keeps what it had")
	equal(ns.PressWriter.Kept(button)["n-combat-spell"], before, "and the writer keeps what the button holds")
	contains(table.concat(ns.db.debug.lines or {}, "\n"), "a press button's n-combat-spell written in a fight: refused, not kept",
		"an error line says so")
	Kept(ns, "after the refused write")
end
