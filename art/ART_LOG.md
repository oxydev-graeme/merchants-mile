# Frontier art log

## 28 November 2026

Delivered 18 terrain strips with four variants each, 10 static sprites, 15 trade icons and six four-direction walk sheets. The walk sheets contain 72 frames in total. Every asset in the contract is present.

### Drawing method

I drew the artwork at its final resolution with Python and Pillow. The characters and goods use hand-placed pixel clusters. The buildings combine those clusters with stepped roof planes, timber joints and small areas of plaster. The merchant carries a buckled pack under a rolled blanket. The pack is most visible in profile and from behind.

All assets share the daylight palette recorded in [PALETTE.md](PALETTE.md). Terrain marks that cross an edge wrap onto the opposite edge. The mountain uses a shared spur at the tile boundary and four different interior crags. Each walk direction has a standing pose and two alternating steps. The right-facing profiles have their own highlight corrections.

### Visual review

I reviewed the [labelled contact sheet](contact_sheet.png) at 4× and mixed-variant terrain patches at the game's 3× zoom. The first mountain pass formed rows of evenly spaced peaks. I split the ridge into smaller rock faces and carried a secondary spur across tile boundaries. I also varied the boulder profiles, cactus heights, tree crowns and flower spacing.

The first fish silhouette had a narrow tail and looked like a handle. I gave it a forked tail, a deeper body and distinct fins. I separated the hammer head from its handle, opened the tongs, and lightened the review background so the wolf's grey legs are easier to see.

### Verification

Run `python3 art/_work/verify.py` from the project root to print the dimension table again. It reads the contract, checks PNG dimensions, RGBA mode, palette membership and transparency, and checks each static sprite and animation frame for contact with the bottom row. It also checks that all four terrain variants and all three poses in each directional row are distinct, and locates every game PNG on the contact sheet at exactly 4×.

The final review used the exported PNGs. Godot import and playback remain untested.

<details>
<summary>Final dimension check</summary>

```text
File                                    Required       Actual  Result
-------------------------------------------------------------------
palette.png                                 32×1         32×1  PASS
tiles/deep_water.png                       64×16        64×16  PASS
tiles/water.png                            64×16        64×16  PASS
tiles/sand.png                             64×16        64×16  PASS
tiles/grass.png                            64×16        64×16  PASS
tiles/tall_grass.png                       64×16        64×16  PASS
tiles/flowers.png                          64×16        64×16  PASS
tiles/forest_floor.png                     64×16        64×16  PASS
tiles/tree.png                             64×16        64×16  PASS
tiles/hills.png                            64×16        64×16  PASS
tiles/rock.png                             64×16        64×16  PASS
tiles/mountain.png                         64×16        64×16  PASS
tiles/desert_sand.png                      64×16        64×16  PASS
tiles/cactus.png                           64×16        64×16  PASS
tiles/swamp.png                            64×16        64×16  PASS
tiles/bog_water.png                        64×16        64×16  PASS
tiles/road.png                             64×16        64×16  PASS
tiles/bridge.png                           64×16        64×16  PASS
tiles/town_floor.png                       64×16        64×16  PASS
sprites/player.png                         12×16        12×16  PASS
sprites/market_stall.png                   24×16        24×16  PASS
sprites/house.png                          24×20        24×20  PASS
sprites/inn.png                            32×24        32×24  PASS
sprites/lamp_post.png                       4×12         4×12  PASS
sprites/wolf.png                           14×10        14×10  PASS
sprites/ghoul.png                          12×16        12×16  PASS
sprites/night_hound.png                     14×9         14×9  PASS
sprites/bog_lurker.png                     16×14        16×14  PASS
sprites/sand_scorpion.png                   12×9         12×9  PASS
sprites/player_walk.png                    36×64        36×64  PASS
sprites/wolf_walk.png                      42×40        42×40  PASS
sprites/ghoul_walk.png                     36×64        36×64  PASS
sprites/night_hound_walk.png               42×36        42×36  PASS
sprites/bog_lurker_walk.png                48×56        48×56  PASS
sprites/sand_scorpion_walk.png             36×36        36×36  PASS
icons/grain.png                            16×16        16×16  PASS
icons/fish.png                             16×16        16×16  PASS
icons/ale.png                              16×16        16×16  PASS
icons/wool.png                             16×16        16×16  PASS
icons/cloth.png                            16×16        16×16  PASS
icons/timber.png                           16×16        16×16  PASS
icons/stone.png                            16×16        16×16  PASS
icons/iron_ore.png                         16×16        16×16  PASS
icons/tools.png                            16×16        16×16  PASS
icons/salt.png                             16×16        16×16  PASS
icons/spices.png                           16×16        16×16  PASS
icons/wine.png                             16×16        16×16  PASS
icons/pelts.png                            16×16        16×16  PASS
icons/medicine.png                         16×16        16×16  PASS
icons/parcel.png                           16×16        16×16  PASS
contact_sheet.png                     4× artwork    1264×1375  PASS

Verified 49 game PNGs, palette order, and all 4× contact-sheet placements.
```

</details>

## Round 2

Redrew the five object strips on transparent 16×16 canvases. Each has four variants. In a 3× composite over grass, forest floor, swamp and desert sand, the ground shows through the gaps between trunks, stems and cactus arms. The first contact sheet exposed a detached shadow under a boulder. I removed the shadow strokes from the rocks and cacti.

The town square uses small chalk-coloured cobbles with fawn and chaff in the joints. After reviewing a mixed patch behind the merchant, I curved the courses and broke up the joints. Their heights match at tile boundaries so any of the four variants can meet.

I drew the town sprites at native resolution with the original 32-colour palette. The 32×24 market stall has a scalloped awning and a slatted crate. The 32×32 house and 48×40 inn have front doors, and the inn carries a hanging tankard sign. A 6×18 iron lamp, a 16×20 two-post notice board and a 16×16 roofed well complete the square.

The [4× contact sheet](contact_sheet.png) shows the merchant beside the town sprites for scale. The updated verifier passed all 51 game PNGs, including dimensions, palette, bottom-row anchors, transparency in every object variant, opacity on every ground strip and 4× sheet placement. Visual review used the exported PNGs at 3× and 4×. Godot playback was outside this pass.

## Round 3

Drew the pack mule, one-humped camel, two-wheeled hand cart and covered ox wagon at native resolution with the original daylight palette. The Stable portraits use the standing profile so the mule's panniers, camel's hump, projecting cart handles and yoked ox are visible. Each transport has twelve walk frames. The animals alternate planted hooves, and the carts turn their wheels as their loads rise and settle by one pixel.

Reviewed the [contact sheet](contact_sheet.png) at 4× and the transports beside the merchant on terrain at 3×. Spaced the cart shafts apart and darkened the camel's muzzle for contrast on sand. The updated verifier passed all 59 game PNGs, including the dimensions, palette, transparency, bottom-row contact, distinct directional poses and 4× sheet placement. Visual review used the exported frames. Godot playback remains untested.

## Round 4

Drew six camp sprites at native resolution with the shared daylight palette. The lit and spent fires share a stone ring. The flame sits between crossed logs, leaving the surrounding light to Godot. The travel tent has a tied-back canvas flap and a dark opening facing the camera. Two iron bands follow the curve of the chest’s closed lid.

Reviewed the camp beside the merchant on grass and sand at 3×. The first stone wall read as diagonal stripes, so I redrew it with staggered courses and carried individual stones across the tile edge. I also lightened the ash behind the charred logs so their crossed shape survives at play scale.

The [contact sheet](contact_sheet.png) shows each wall as a single segment and as a 3×2 block on the game’s 16-pixel grid. The updated verifier passed all 65 game PNGs and checked both blocks for gaps and correct overlap. Visual review used the exported sprites and terrain composites.
