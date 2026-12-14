## Spell ranks (New Rank Prompt, Show All Spell Ranks)

What the game does with a spell's ranks, and what the New Rank Prompt reads. See also
[press-features.md](press-features.md) (how a bind casts) and [player-menu.md](player-menu.md) (the plates' rank).

- **File.** FamiliarPad's binds hold a spell by its id (`{ kind = "spell", id = n }`, `Core/Binds.lua`); the press
  sets the secure button's `spell` to that, so a bind casts that exact rank. Rings cast by name, so they are
  already on the newest rank.
- **Unseen.** Classic-era clients move a bar slot to a new rank by themselves only for spells whose cost stays
  the same (rage, energy); a mana spell keeps every rank and the slot stays on the old one (players on the
  forums, 2019 to 2021; not yet seen in Forever).
- **File.** The learn event in Forever is `LEARNED_SPELL_IN_SKILL_LINE`; there is no `LEARNED_SPELL_IN_TAB`
  (Ketho's Forever event list; Controller Forever listens to the same one). `SPELL_PUSHED_TO_ACTIONBAR` exists.
- **File.** The spellbook's settings menu has a "Show All Spell Ranks" checkbox (`SHOW_ALL_SPELL_RANKS`,
  `blizzard_spellbookframe.lua` fdid 6993216, `SetupAllRanksCheckbox`; 5484847). It is the CVar
  `ShowAllSpellRanks`, off by default; a lower rank is one `C_SpellBook.IsSpellBookItemLowRank` names. Not
  offered to Warriors and Rogues. The spellbook item writes the rank as `SubName` under `Name`, the same colour
  (`blizzard_spellbookitem.xml` 5408623).
- **CF.** Controller Forever 3.9.70 (`Profiles.lua`, RankUp "Update to New Spell Ranks") does it by itself, on
  by default: action slots 1 to 360, its own binds and its wheels, one chat line, a rank lock per bind
  (`SpellRanks.lua`), out of a fight only, 1 s after the learn.
- **Unseen.** FamiliarPad's New Rank Prompt (`Core/NewRank.lua`, built 14 Dec): 1 s after a learn (again while a
  subtext loads), any FamiliarPad bind (every set, both specs) or game slot 1 to 360 holding an older rank of
  the same name and rank word gives a plate "{bottom} New Rank: Holy Light (Rank 4)" and "{right} Not now"; never
  while the trainer's window is open (its Cross is Train), never in a fight. While it shows, bare Cross and
  Circle are claimed at the `feature` level for a plain button `FamiliarPadNewRank`, given back at
  `PLAYER_REGEN_DISABLED` (it comes before the lockdown). Cross finds the places again and moves them (binds by
  id, slots by pick-up and `PlaceAction`); Circle or 60 s marks the rank declined. A lower rank picked with
  Show All Spell Ranks is saved `rankKept` and left alone. While it waits, a slot or bind change finds the list
  again (no stale plate). Rank: rez, New Rank, Interact, Player Options.
  Twin: tests/test_newrank.lua "the trainer closed: the plate", "bare Cross: the plate's button",
  "in a fight: Cross casts its own spell", "the game's slot: Rank 4", "moved by hand: Holy Light dropped out".
- **Twin limit.** The twin's `C_Spell.GetSpellInfo(name)` names the highest known id, not the highest rank, and
  it has no `C_Spell.GetSpellSubtext` (the test stands one in). The game is expected to give the highest rank
  by name; unseen.
