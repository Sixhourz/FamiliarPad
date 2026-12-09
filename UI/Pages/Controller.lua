-- Camera and feel › Your Controller: which controller is in your hands. Every screen then
-- uses its button names. Binds are saved by spot, so changing it keeps every bind where the
-- thumb expects it. Automatic goes by the name the game reads from the pad.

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
	sub = "Pick the one in your hands. Every screen then uses its button names.",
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
					{ label = "Names in use", kind = "text", get = function() return ns.DEVICE_LABEL[ns.DeviceType()] end,
						about = "Automatic picks this from the name above. Other controller uses Xbox names." },
				} },
				{ "Buttons", {
					{ label = "Hold Time", kind = "choice", default = 3,
						choices = { { 2, "0.4 s" }, { 3, "0.6 s" }, { 4, "0.8 s" } },
						get = function() return ns.db.holdTicks end,
						set = function(value) ns.SetHoldTicks(value) end,
						about = "How long a button is held before its Hold action fires in place of its press. Changed in a fight, it takes effect once the fight ends." },
				} },
			},
		})
	end,
})
