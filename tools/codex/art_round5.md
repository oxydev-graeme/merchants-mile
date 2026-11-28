Round 5 of the pixel art for this game. Rounds 1 to 4 (see art/ART_LOG.md) are live in the Godot
game. Two screenshots are attached: the player by day and at night.

This round is a polish pass on the player. docs/ART_SPEC.md has been updated; please re-read the
"Walk cycles" section and the new rows, then, keeping your palette and style:

1. Replace art/sprites/player_walk.png with an **8-column x 4-row** sheet (96x64, frames 12x16).
   Columns are one full looping walk cycle: contact (right foot forward), down, passing, up,
   contact (left foot forward), down, passing, up. Rows: facing down, left, right, up.
   Make it noticeably more detailed than the current 3-frame cycle: legs that actually stride,
   arms swinging opposite the legs, a 1 px body dip on the "down" frames, the backpack bouncing
   and the cloak hem trailing a frame behind. Column 0 is also used as the standing pose, so it
   must read as standing still on its own. Keep the character the same merchant (same palette,
   proportions and silhouette as art/sprites/player.png) so it doesn't look like a new person.
   Keep the right hand visible (screen-left when facing down): the game draws a held torch there.
2. art/sprites/torch_held.png 15x12: three 5x12 frames side by side of a hand torch, a short wooden
   stick with a wrapped head and a small bright flame. The three frames are a flame flicker loop.
   Bottom-centre anchored, transparent. The game adds the light, so no glow halo.
3. art/icons/torch.png 16x16: a torch as a trade icon, like the other icons.
4. Update your verify script (player_walk is now 96x64), regenerate art/contact_sheet.png
   (show the player walk sheet large enough to judge frame by frame, ideally also as a strip of
   each row) and append a "Round 5" section to art/ART_LOG.md.

Same rules as before: only write inside art/ (scripts in art/_work/), true-resolution pixel art,
one palette, verify dimensions, look at your contact sheet and fix what reads badly. Step through
the cycle frame by frame and check the feet never slide or pop. Reply with a short summary.
