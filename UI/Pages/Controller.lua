-- Camera and feel › Your Controller: which controller is in your hands. Every screen then
-- draws its button pictures. Binds are saved by spot, so changing it keeps every bind where the
-- thumb expects it. Automatic goes by the name the game reads from the pad. (Hold Time is
-- under Keybindings › Config.) FamiliarPad's Window: Motion and Sound (the look pass, UI/Look.lua).

local _, ns = ...
local UI = ns.UI

local choices = { { "auto", "Automatic" } }
for _, deviceType in ipairs(ns.DEVICE_TYPES) do
	table.insert(choices, { deviceType, ns.DEVICE_LABEL[deviceType] })
end

UI.AddPage({
	section = "Camera and feel",
	tab = "Your Controller",
	title = "Your Controller",
	sub = "Pick the one in your hands. Every screen then draws its buttons.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Controller", {
					{ label = "Controller", kind = "choice", choices = choices, default = "auto",
						get = function() return ns.db.device end,
						set = function(value)
							ns.db.device = value
							ns.Log("ui", "controller %s (%s)", value, ns.DeviceType())
							ns.Send("DEVICE_CHANGED")
						end,
						about = "Binds are saved by where a button is, not by its name: Mortal Strike on {bottom} stays on that button with any controller." },
					{ label = "Found by the Game", kind = "text", get = function() return ns.DeviceName() or "None yet" end,
						about = "The name the game reads from the pad you used last." },
					{ label = "Pictures in use", kind = "text", get = function() return ns.DEVICE_LABEL[ns.DeviceType()] end,
						about = "Automatic picks this from the name above. Other controller uses Xbox pictures." },
				} },
				-- (The look pass, 11 Dec: the one setting for its motion and sound. Off keeps the art.)
				{ "FamiliarPad's Window", {
					{ label = "Motion and Sound", kind = "toggle", default = true,
						get = function() return ns.db.motion ~= false end,
						set = function(value) ns.db.motion = value and true or false end,
						about = "The focus glides, pages fade in, and the game's own interface sounds play as you move, change tab and choose. Off: everything is still and quiet. Never in a fight." },
				} },
			},
		})
	end,
})
