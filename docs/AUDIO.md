# Audio

Sounds work like art: **drop a file in, no code changes.** `Sfx` (src/autoload/sfx.gd) looks for
`audio/<id>.ogg`, then `audio/<id>.wav`; if neither exists it synthesises a placeholder in code,
so the game always has sound. Volumes are in `config.json` → `audio`. F8 mutes.

Hear the placeholders (writes one .wav per id):
`godot --headless --path . -s res://tools/sound_preview.gd -- --out=/abs/dir`

| id | When | Placeholder |
|---|---|---|
| coin | buying/selling, buying a transport | two bright pings |
| step | footsteps (player); louder on roads | short filtered noise |
| swing | player attacks | noise whoosh |
| hit | a mob is struck | low thud + click |
| hurt | player takes damage | falling square tone |
| alert | a mob spots you and gives chase (max once per 3 s) | dissonant minor-second sting |
| mob_die | a mob is killed | falling tone + noise |
| death | player dies | long low falling drone |
| quest_done / quest_failed | quest completes / fails | rising arpeggio / falling pair |
| dawn | the sun comes up | soft two-note bell |
| build | a structure is built | low thunk + wood knock |
| dismantle | a structure is taken down | knocks + scrape |
| ignite | a campfire is built or fed | flame whump + crackle |
| chest | goods moved into/out of a chest | lid knock |
| thunder | lightning in a storm | distant crack and low roll |
| chip | a pickaxe strikes rock without breaking it | bright clink, gritty tick |
| rubble | a rock or boulder breaks | crack, then stones settling |
| chop | an axe strikes a tree without felling it | dull knock, splintery crack |
| creak | the last cut: a tree starts to go | groaning wood |
| thud | a felled tree hits the ground | heavy thump, leaves settling |
| pickup | something flies into your pack | tiny soft two-note blip |
| ambience_day | looped, fades with daylight | light wind + occasional birds |
| ambience_night | looped, fades in at dusk | stronger wind + crickets |

## Rules for replacement files
- Short one-shots: mono, 22–44 kHz, trimmed tight (no leading silence), peak about -3 dB.
- Ambience: seamless loops, 8 s or longer. Loop flags are set automatically for `ambience_*`.
- Open the project in the editor once before exporting so the files are imported.
- Adding a new sound id: call `Sfx.play("id")` (or connect an `Events` signal in `Sfx._ready`),
  add a recipe in `Sfx.synth()` so it has a fallback, and list it here and in
  `tools/sound_preview.gd`.
