# Facts about the game: index

What is known to be true in WoW Forever for a controller add-on, each fact with its proof, one file per subject.
Read the file for what you are building or fixing first; add what a fix taught to its file in the same commit.
Each file stays under 10 KB: past that, split it and add its line here (tests/test_facts.py checks both).

- [sources.md](sources.md): Where facts come from, how sure each is (Seen / File / CF / Unseen), where to look things up, what is not yet known
- [taint.md](taint.md): Before anything that touches the game's code or runs in a fight: taint, secret values, missing functions
- [secure.md](secure.md): Secure buttons, snippets, override bindings and what a secure button may run
- [press-features.md](press-features.md): Ground spells, Double Tap and the Healer D-pad
- [totems.md](totems.md): A shaman's totems: Forever's list by element, the game's totem bar, what a fight hides, Drop Next Totem's /castsequence
- [group-walk.md](group-walk.md): Walk Group Frames: the game's {lb} walk, FamiliarPad's own, and its {lt} + {lb} hold
- [other-features.md](other-features.md): Start Attack, the left stick in FamiliarPad's frames, quest items, targeting reach and the swing timer
- [controller-interact.md](controller-interact.md): The game's controller mode: its core bindings, X and soft interact, the shoulders and the class button
- [player-menu.md](player-menu.md): A player's menu: the game's Inspect on the top face button, the Player Options Prompt
- [spell-ranks.md](spell-ranks.md): Spell ranks: binds hold an exact rank, the learn event, Show All Spell Ranks, Controller Forever's RankUp, the New Rank Prompt, the game placing a new spell and the New Spell Prompt
- [rezzing.md](rezzing.md): Rezzing a dead friend with a controller: no soft friend, TargetAutoFriend, the hand cursor, Controller Forever's Rez Radar
- [controller-binds.md](controller-binds.md): The game's controller mode: the spellbook's Bind and Edit Action Bars, the bag's Bind, binding lists, the game's Input Legend, which controller is in use (Steam Input, Legion Go S)
- [controller-wheel.md](controller-wheel.md): The game's controller mode: shoulder targeting, the Start wheel, View Buffs, sticks reaching frames
- [controller-sticks.md](controller-sticks.md): The game's controller mode: windows taking the pad's keys, the camera and sticks, atlases by element, the Game Menu button, the ring's pick, Inspect, compare tooltips
- [look.md](look.md): Drawing in the game's look: the bar, the spellbook item, the Interact badge, cast bars, sizes on a real screen, screen sizes and UI scale (the one sizing rule)
- [nameplates.md](nameplates.md): The game's nameplates: its unit code can't run from an add-on (secret health), what a real Forever plate draws, the Options preview
- [game-bars.md](game-bars.md): Forms and override bars, the Target Tooltip, the experience and reputation bars
- [bar-layouts.md](bar-layouts.md): The bar's art, fit, menu and bag buttons, the keyboard bars' numbers, the Diamond Frame and the 17 Dec gallery, empty bar layouts, the experience bar's spot
- [escape.md](escape.md): The Escape order and Start, and the Start wheel's Minimap Settings and View Objectives
- [keys-stack.md](keys-stack.md): The game's controls stack taking the pad keys back, the game's own L3 / R3, View and the back buttons
- [menus-bags.md](menus-bags.md): The game's menus (More Actions), the bag's footer, the bag item menu, where the bag's cells sit
- [menus-flyouts.md](menus-flyouts.md): Bag tooltips and cooldowns, the character panel, an item's Bind, spellbook flyouts, Square at the bank and mailbox
- [chat.md](chat.md): Hiding the game's chat (Hide Chat) and fading the game's parts (Immersion Mode)
- [bags.md](bags.md): The game's bags
- [bags-grid.md](bags-grid.md): How the game's pointer walks the bag as a grid, and the bags' column on the left
- [minimap.md](minimap.md): The minimap: its dots can't be read, the game names them only under the real pointer, moving that pointer, other add-ons' buttons round it (Add-on Buttons)
- [peek-map.md](peek-map.md): Peek Map: the zone's art and explored parts drawn on its own frame, the arrow, the game's quest marks, the held button
- [window-list.md](window-list.md): The game's window list (L2 / R2 between windows): how a window joins, what still taints, Goldwright, Controller Forever, BagPad
- [window-list-who.md](window-list-who.md): Who joins the window list and how: Goldwright, Controller Forever, FamiliarPad's Add-on Buttons
- [window-cursor.md](window-cursor.md): The game's cursor in a window of FamiliarPad's: what it does, what an add-on may ask of it, L2 / R2 without joining, the author's call to keep FamiliarPad's own navigation
- [recorder.md](recorder.md): Reading the recorder's lines (input lines are the pad's own state), the key owner as seen On, other add-ons' blocked calls
- [tracker.md](tracker.md): The objectives tracker: its modules, the pad's moves on it, the watch order, FamiliarPad's zone order and look
- [gamepad-mode.md](gamepad-mode.md): The game's Gamepad mode (one setting, its event, its own Init / Uninit) and FamiliarPad being off with it
- [lifecycle-order.md](lifecycle-order.md): The lifecycle's order against the game's events: a fight's start before the lockdown, sleepers, off to on, the first on in a fight, twin-only gaps
- [edit-mode.md](edit-mode.md): The game's Edit Mode: its layouts through C_EditMode, moving its frames on a switch, the 5-layout limit, its ticks as account settings and what an add-on may not call
- [addon-list.md](addon-list.md): The game's add-on list: the toc's icon (FamiliarPad's own logo, not the game's gear)
