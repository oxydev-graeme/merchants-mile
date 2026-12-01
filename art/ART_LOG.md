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

## Round 5

Redrew the merchant’s walk as 32 native 12×16 cels. The teal hood, red scarf, diagonal strap and buckled pack keep the merchant recognisable beside the original standing sprite. The arms swing against the stride, the shoulders dip one pixel under load, and the pack and split cloak hem follow a beat later. The right hand stays exposed for the torch. Its three flame shapes share a fixed wrapped head and wooden grip. The 16×16 trade icon shows the same torch at an angle.

Reviewed all four walks frame by frame on the [contact sheet](contact_sheet.png) at 8× and on sand at the game’s 3× scale, including the transition from frame 7 to frame 0. I shortened the hem where it hid a lifted boot, exposed the scarf below the chin and filled a gap at the nape in the rear passing pose. In both profiles the planted toe travels one pixel per frame from contact to toe-off. In the front and rear views each boot stays in its own lane and its sole changes height by at most one pixel between frames.

The updated verifier passed all 67 game PNGs, including all 32 player poses and the three anchored torch frames. The day and night game captures show the same standing silhouette, with the lit torch in the screen-left hand at night. The walk review used the exported frames.

## Round 6

Finished all 16 Pack sprites at native 32×32 in Python and Pillow. They share the trade icons’ colours, a one-pixel ink edge and top-left lighting. The larger sprites show details such as the fish’s gill and scales, cut rings on the logs and rock salt crystals in the open sack. The Pack torch shows the pitch-soaked wrapping before it is lit.

Reviewed each pair at 4× on the [contact sheet](contact_sheet.png) and the full set together at the Pack’s 2× scale on `#2a303c`. After that review I reworked the pitch and bands on the torch head, clarified the red wax on the wine and parcel, and added separation between the spices and the jar rim.

The updated verifier passed all 83 game PNGs. It checks the Pack IDs against `data/goods.json`, the 32×32 RGBA format, shared palette, binary transparency and 4× placement on the slot colour. Visual review used the exported PNGs.

## Round 7

Drew 23 new PNGs at native resolution in Python and Pillow using the shared daylight palette. The four big-prop strips contain 11 distinct silhouettes. The town set adds a timber tavern with a tankard sign and bench, a slate-roofed stone cottage, a two-storey townhouse and five street furnishings. The three villagers and travelling pedlar each have a static pose and 12 walk cels. The set also adds warm street paving and two sizes of pickaxe, and redraws the transparent rock strip as a single small stone, a pebble cluster, a medium rock and a split rock.

Reviewed the exported artwork at 4× on the [contact sheet](contact_sheet.png), including overlapping crowns on forest floor, mixed street variants beside square paving, and the new buildings beside the merchant, house and inn. After review I lightened the pine boughs where they blended into the forest floor, raised the townhouse eaves to clear the upper windows and made the pedlar’s bedroll and hanging cookware more visible.

`python3 art/_work/catalogue.py` rebuilds the artwork and contact sheet. `python3 art/_work/verify.py` passed all 106 game PNGs. The verifier now checks each large prop’s bottom-centre anchor and distinct silhouette, the street’s shared edges, and the residents’ standing cels against their static sprites. Godot playback was outside this art pass.

## Round 8

Drew the felling axe at native 16×16 and 32×32 with the shared daylight palette. Both sizes have a dark one-pixel outline, a broad iron blade with a top-left highlight, and a long wooden haft. The Pack sprite adds a bevel and a few pixels of wood grain.

Reviewed the exported axe beside the pickaxe on the [4× contact sheet](contact_sheet.png) and at the Pack’s 2× scale on the slot colour. I extended the heel of the blade and shortened the poll to give the head a clearer silhouette. The updated verifier passed all 108 game PNGs, including both axe sizes, binary transparency, palette membership and 4× sheet placement. Godot playback was outside this art pass.

## Round 9

Drew four low bramble silhouettes at native 16×16 resolution in Python and Pillow. Each picked bush uses the same silhouette and contact shadow as its fruiting counterpart, with duller leaves. The 16×16 pickup icon and 32×32 Pack sprite show a heap of purple-red berries with loose fruit and leaves, using the shared daylight palette.

Reviewed the exported strips and berry sprites on the [contact sheet](contact_sheet.png), with both bush states composited over grass and forest floor at 3× and the ground pickup reduced to 12×12. After review I tightened the contact shadows and kept a few leaf highlights on the picked bushes so their crowns stay readable on the forest floor. The sheet uses Georgia and Consolas as Windows fallbacks for its labels and headings.

The updated verifier passed all 112 game PNGs, including the four new assets, and confirmed that each picked variant has the exact same transparency mask as its fruiting counterpart. Visual review used the exported PNGs.

## Round 10

Drew four camp workshops, two smoked fish sprites, and a hired trader with twelve directional walk cels at native resolution in Python and Pillow. The workshops use the shared daylight palette, with a glowing stone hearth and anvil, a sheltered loom with rose cloth, two brewery casks beside a copper kettle, and smoke rising from a soot-darkened hut. The smoked fish are tied by the tails and use amber and bark tones. The trader wears a blue hood and tabard and carries a wooden pack frame and staff.

Reviewed the new art on the [contact sheet](contact_sheet.png) at 4× and in a forest camp composite at 3×, including the smoked fish pickup at 0.75×. I stepped the brewery casks forward so both lids and hoops read at play scale and corrected the foot order in the right-facing walk. The verifier passed all 120 game PNGs, including the workshop anchors, the trader's standing pose and walk cels, and both smoked fish sizes. Visual review used the exported sprites.

## Round 11

Drew 18 native-resolution PNGs in Python and Pillow with the shared 32-colour daylight palette. The herb and glowcap strips each have four layouts with matching gathered footprints. The gem outcrops show blue facets emerging from split stone. Herbs, glowcaps and gems each have a 16×16 pickup icon and a separately drawn 32×32 Pack sprite. The apothecary has drying herbs, jars and a mortar. The four wilderness landmarks include a jagged watchtower, a lamp-lit stone shrine, an overturned wagon and a collapsed camp. Searched wagons show open crates and loose boards, and searched camps lose their bedroll.

Reviewed the [contact sheet](contact_sheet.png) at 4× and in 3× terrain samples beside the merchant, house, tent and earlier workshops. I clarified the detached wagon wheel and open crates, brightened the shrine's figure and lamp, and added broader leaves to the Pack herb bundle. The verifier passed all 138 game PNGs and checked the new object footprints, landmark anchors, searched states and 4× placements. Visual review used the exported PNGs.

## Round 12

Drew four native-resolution town services in Python and Pillow with the shared 32-colour daylight palette. The 40×40 smithy has a stone hearth, an anvil and a quench barrel. The 40×40 stable has double barn doors, hay in the loft, a horseshoe and a water trough. The 32×32 trading house has shutters, a coin sign and a strongbox. The 32×32 workshop yard has a covered bench, stacked planks and a sawhorse.

Added 16×16 icons and 32×32 Pack sprites for the steel axe, steel pickaxe, iron sword, steel sword and sealed letter. The reforged tools keep their iron silhouettes and wooden hafts, with brighter steel heads. The steel sword has a longer blade with a fuller and a brass guard.

Reviewed the [contact sheet](contact_sheet.png) at 4×, the services beside the inn and tavern at 3×, and the gear on the dark Pack slot. I deepened the workshop opening, separated the sawhorse legs, rounded the traders’ coin and simplified the letter icon’s folds. The verifier passed all 152 game PNGs, including dimensions, palette, transparency, building anchors, matching iron and steel tool silhouettes, and 4× contact-sheet placement. The art inventory follows the spec and the catalogue includes goods with Pack artwork. Visual review used the exported PNGs.

## Title round 1

Drew the Merchant's Mile wordmark as hand-placed pixel glyphs in saffron and chaff, outlined in ink, with a milestone under the second line. Painted five 640x360 palette-limited landscape layers: dusk sky, distant ridges, a rolling road and lit town, window lights, and a foreground lantern post and milestone. Their edge columns match for horizontal tiling. The two-frame caravan reuses the ox wagon and hired trader walk art.

Reviewed the title at 1280x720, 1920x1080 and 2560x1440. The wordmark, menu and road remain legible at each size, without bands or visible seams. The far and near layers use a restrained shader blur; the town lights flicker, the caravan walks along the road, and fireflies drift in front. The updated verifier passed all 152 game PNGs and seven title PNGs, including title dimensions, shared palette, horizontal seams and native-resolution contact-sheet placements. Godot's Vulkan renderer crashed on this machine, so visual captures used its OpenGL compatibility renderer.


## Title round 2

Built a native-pixel dusk panorama with a moon, drifting cloud banks, snow ridges, fields, a river crossing and a hillside town. The title recomposes the HD houses, inn, tavern, smithy, market stall, cobbles and night windows, plus the trees, roadside foliage, tent, bridge rails and road decals. The canopy, milestone and lantern frame the foreground. A translucent left-side menu leaves the road and town visible.

Compared a brass ribbon with an engraved road against a slate guild sign with cart wheels. The brass design leaves more sky visible and keeps the motif clear of the lettering. The custom 392x132 wordmark drops in, bobs slightly and catches a slow sweep of light. Both concepts are on the [comparison sheet](_work/title_wordmarks.png).

The merchant, pedlar and hired trader use the eight-frame HD walks. The ox wagon and pack mule use six frames, and the hired trader pulls the four-frame hand cart. The same atlas carries birds, smoke, leaves, butterflies, river glints and campfire flicker. Windows and lanterns strengthen over a 60-second dusk cycle. Godot composites the panorama in a native-resolution viewport and scales it by a whole number. The UI stays at window resolution.

Rebuilt the [contact sheet](contact_sheet.png) and verified 11 title PNGs for size, HD palette, transparency, motion cels and board placement. Inspected OpenGL captures at 1280x720, 1920x1080, 2560x1440 and 3440x1440 after Vulkan lost its device at startup. Also checked the late-night lighting, walk cels, menu keyboard focus and mouse input. The headless unit and smoke suites both finished with zero failures.

## Title round 3

Redrew the river crossing as a stone arch with timber rails. The road's dirt and wheel tracks continue across the deck, and the river is visible beneath the arch. The near rail and masonry draw in front of the traveling sprites.

Sized the left menu from the panorama scale, including the panel, spacing, button heights, tagline and version. Button text uses 36 px at 1440p, and the two smaller labels use 24 px. Repositioned foreground trees so the road stays visible at both sides of each window.

Inspected the OpenGL captures at 1280x720, 1920x1080, 2560x1440 and 3440x1440. Regenerated the [contact sheet](contact_sheet.png) and verified all 12 title PNGs for HD palette, dimensions, transparency, motion cels and sheet placement.
