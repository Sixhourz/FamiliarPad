-- Interface › Chat: the keyboard and quick chat.

local _, ns = ...
local UI = ns.UI

UI.AddPage({
	section = "Interface",
	tab = "Chat",
	title = "Interface",
	sub = "A keyboard in the middle of the screen; the game's chat window stays where it is.",
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Chat", {
					{ label = "Open Chat Keyboard", kind = "text", get = function() return "/padline chat" end,
						open = function() UI.window:Hide() UI.Chat.Open() end,
						about = "Opens it now. Keybindings can put Chat Keyboard on a button (Special actions)." },
					{ label = "Suggest Words", kind = "toggle", default = ns.defaults.chat.suggest,
						get = function() return ns.db.chat.suggest end,
						set = function(value) ns.db.chat.suggest = value end,
						about = "Words that start with what you're typing show above the keys; up from the top row reaches them." },
				} },
			},
			{
				{ "Quick Chat", {
					{ label = "Quick Chat Ring", kind = "text", get = function() return "Rings" end,
						open = function() UI.Open("Rings") end,
						about = "Short phrases and emotes, each sent with the stick and no typing, in a fight too. Change them on the Rings page like any ring; a phrase goes to raid, else party, else say." },
				} },
			},
		})
	end,
})
