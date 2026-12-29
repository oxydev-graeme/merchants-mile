# HD art log

## Woodland pass

Run `godot --headless --script res://tools/woodland.gd` from the project root, then `godot --headless --import`. This replaces all 15 PNGs in `art/hd/woodland/`. Change the generator to preserve edits across runs. Pines use 36 x 60 frames and oaks use 48 x 60. The three title layers use the 1040 x 490 stage grid.


## HD run 3

Drew 19 static town sprites at native 1.5x world density in Python and Pillow. The supplied 48-colour palette sets the daylight ramps. Staggered roof courses and masonry sit behind hand-placed details such as laundry on the townhouse, a bird on the stable ridge, and tongs beside the smithy's hearth. The market stall has three produce bins, and the new bridge keeper's hut carries a striped barrier pole beside its shutter and coin box.

Reviewed every sprite at 4x and 1x over town terrain, then checked them together at 2x and 3x beside the merchant. During review I opened up the sawhorse legs, clarified the tankard handle, separated the forge's arch stones, and refined the wood grain, awning folds, and contact shadows. The [comparison sheet](contact_sheet_run3.png) shows the 18 legacy sprites beside their redraws at equal display size and includes the new toll booth.

Run `python -B art/hd/_work/run3/draw_town.py` to rebuild the sprites and previews. `python -B art/hd/_work/run3/verify.py` passed all 19 PNGs for exact dimensions, RGBA, the shared palette, ground contact, shadow alpha and position, and one static frame per file. Gameplay-scale review used Pillow composites of existing terrain and the original merchant. Godot playback remains unverified.


## HD run 2

Drew 24 game PNGs for the people, creatures, and held torch in Python and Pillow at the target pixel density. Directional heads, costume panels, packs, shells and flame silhouettes use hand-placed pixel clusters. Layered cels articulate the limbs and props. The merchant keeps the teal hood and red scarf, with separate pack straps, a bedroll and a hanging iron pot. The pack follows the body by one cel. The villagers have a stitched apron, a planted walking stick and a shoulder sack. The hired trader has a blue tabard and staff, and the broad-hatted pedlar carries hanging cookware on a wooden frame.

Reviewed native-size terrain composites and 4x directional strips, including the transition back to column 0. Extended the shins under the hems, opened the merchant's hood around the face, aligned the torch hand with the engine's attachment points and darkened the night hound's coat so its amber eyes stand out. The bog lurker has a stretching slime drip and the scorpion flexes its pincers under a segmented tail. The [comparison sheet](contact_sheet_run2.png) shows the complete HD and legacy sheets at 3x and 4.5x. The smuggler had no legacy sprite.

Run `python art/hd/_work/run2/draw.py` to rebuild the sprites and `python art/hd/_work/run2/review.py` to rebuild the comparison sheet, terrain previews and loop GIFs. `python art/hd/_work/run2/verify.py` passed all 24 game PNGs for size, RGBA, palette, contact shadows, frame counts and standing pose matches. Visual review used exported previews. Live Godot playback was outside this pass.

## HD run 1

Redrew 27 terrain strips at native 24 px per tile with Python and Pillow. Each strip has four variants drawn in the shared 48-colour palette. Hand-placed pixel clusters give packed earth hoof marks and a drying crack, shallow water a gravel bed, and bridge boards recessed nails and worn grain. The town square uses paler cobbles than the street. The brambles keep the same silhouette after picking, and the harvested herbs and glowcaps leave cut stems at the same ground contact points.

Reviewed each ground variant in a 3x3 repeat and mixed variants at 4x and 1x. Reviewed each object over two terrain types at the same scales. The second pass tightened the cobble joints, joined the mountain faces into larger strata, and added dappled light to sapling crowns and clearer facets to the blue crystals. The [comparison sheet](contact_sheet_run1.png) shows the old 16 px art at 4.5x and the new 24 px art at 3x. Ford uses the captured legacy engine fallback for its old side because no legacy PNG exists.

Run `python -B art/hd/_work/run1/draw.py` to rebuild the strips, `python -B art/hd/_work/run1/preview.py final` for the terrain and object previews, and `python -B art/hd/_work/run1/preview.py contact` for the comparison sheet. `python -B art/hd/_work/run1/verify.py` passed all 27 strips and checked 108 variants for dimensions, RGBA, palette, opacity, shadow rules and distinct silhouettes. It also checked the matching bramble masks and all 216 contact-sheet placements. Visual review used exported PNGs. Live Godot gameplay was not tested.


## HD run 4

Redrew all 29 wilds, camp, workshop and transport PNGs at native HD resolution in Python and Pillow. The sprites use hand-placed planes, stepped outlines and pixel clusters in the shared 48-colour palette. The broadleaf variants have distinct crown profiles and exposed roots. The ruin's arch has a shaded recess, and the shrine has a lamp and offerings. Searched camps and wrecks retain familiar outlines while showing an emptied bedroll spot or opened crates.

Reviewed the art at native resolution and 4x on forest floor, grass, hills, mountain, paving, road and sand. After the first pass I broke up the canopy highlights, strengthened the crag strata, closed a gap between stacked palisade courses and exposed more of the mule's legs during the walk. The transport cels use alternating diagonal hooves, trailing panniers and canvas, and rotating wheel details.

The [comparison sheet](contact_sheet_run4.png) shows the HD art at 3x beside the originals at 4.5x, including all four full walk sheets. The [run 4 workspace](_work/run4/) holds the drawing scripts, terrain composites and one looping GIF per transport direction. The verifier passed all 29 PNGs, 11 prop variants, 88 animation cels and both 3x3 wall layouts. This delivery includes sprites only. Visual review used exported previews, with live Godot playback untested.



## HD run 6

Drew 13 ground decal strips, four directional bridge rail strips, and the six-frame water glint in Python and Pillow. Each decal has four individually placed clusters that use the terrain's daylight ramps. The rails share fixed post and joint positions across the split timber, rope lashing, missing lower slat, and moss variants. The glint grows from one Verdigris pixel to a six-pixel crest and fades again.

Reviewed every variant at 4x on its intended terrain, including both backgrounds for the rotting logs and lily pads. The 4x bridge previews put the variants in sequence on both deck orientations. After review I strengthened the undersides of the seashells and added a glint to the smallest swamp puddle. The labelled [contact sheet](contact_sheet_run6.png) shows the final art in context at 3x.

Run `python -B art/hd/_work/run6/draw.py` to rebuild the strips and `python -B art/hd/_work/run6/review.py` to regenerate the previews. `python -B art/hd/_work/run6/verify.py` passed all 18 PNGs for exact dimensions, RGBA, palette, transparency, and frame counts. It also checked decal margins and coverage, rail joins for every pair of variants, and the glint's buildup and fade. Visual review used exported composites. Live Godot playback remains unverified.


## HD run 5

Drew 21 ground decal strips in Python and Pillow with hand-placed pixel clusters at native HD resolution. Each strip has four 24 px variants. Packed-earth details borrow the road ramp, the paving decals share colours between the street and town square, and the cart ruts use fixed lane positions with varied grit and shoulder shapes.

Reviewed all variants at 4x over their assigned HD terrain, including both grounds for the shared decals and four joined segments for each rut direction. The second pass clarified the boot tread, strengthened the cracks and recesses in the paving, and added definition to the pinecone scales. The [contact sheet](contact_sheet_run5.png) shows every variant in context at 3x. Live Godot placement remains untested.

From the repository root, run `python -B art/hd/_work/run5/draw.py` to rebuild the strips and `python -B art/hd/_work/run5/review.py` to rebuild the contact sheet and six 4x previews. The verifier, `python -B art/hd/_work/run5/verify.py`, passed all 21 PNGs and 84 variants for dimensions, frame layout, RGBA, palette, alpha, coverage, margins, distinct variants, and every rut variant pairing.



## HD run 8

Redrew 31 trade icons (16x16) and 31 Pack items (32x32), and added 31 ground pickups (18x18). Drew the material planes and details in Pillow with the 48-colour HD palette, then refined focal pixels at trade and pickup sizes. Grain has a stitched sack and spilled kernels, ale pairs a banded cask with a foam-topped tankard, and the steel tools use brighter edges and brass details. Brandy, silk and tobacco have art in all three sets.

Reviewed every sprite at 4x in dark UI slots or over grass, packed earth, sand and town cobbles. Refined the fish eye, tankard handle, wool edge and pickup contact shadows after review. The [3x comparison sheet](contact_sheet_run8.png) shows all three sets beside their legacy art. Legacy pickups are reconstructed from the old icons at their 12 px drop size.

Run `python -B art/hd/_work/run8/draw.py` to rebuild the sprites and `python -B art/hd/_work/run8/review.py` to rebuild the comparison and terrain previews. `python -B art/hd/_work/run8/verify.py` passed all 93 PNGs for exact dimensions, RGBA, palette, transparency, shadow and one frame per file. Visual review used the exported composites. Live Godot playback remains unverified.


## HD run 7

Drew 15 registered night overlays and six ambient sheets in Python and Pillow with hand-placed pixel clusters. The sparrow, crow and gull each have 12 right-facing poses. Falling leaves tumble through four angles in four seasonal colours, smoke expands from a tight puff into loose wisps, and both butterflies share a four-pose wingbeat. The nine smoke anchors include the brewery kettle vent and smokehouse roof vent.

Lit asymmetric banks of panes and left selected windows dark. The stable has a softly lit loft opening, and the workshop hall, apothecary and loom have small patches of light inside their open fronts. The smokehouse is closed and has an all-clear night overlay. Existing static smoke remains baked into several daytime sprites.

Audited the previous drawing passes to find colours exclusive to each swappable part across all 32 villager walk cels and each building sprite. The clay roofs share Madder and Peat with details outside the roof, and the house and tavern also share Clay-Wheat. The slate roofs share Ink-Gunmetal, Gunmetal-Blue iron and Blue iron with other building details. The roof variants therefore keep those original shades alongside the new roof colours. The townswoman's shared Madder and Clay accents and the labourer's shared Sound-Estuary accent also stay fixed. Each source ramp affects only its named part.

Reviewed all art at 4x over the corresponding building or terrain, then checked the [3x contact sheet](contact_sheet_run7.png). The review tightened the birds' tucked silhouettes, softened the roof recolours and moved butterfly previews clear of the flower silhouettes. Run `python -B art/hd/_work/run7/ambient.py` and `python -B art/hd/_work/run7/town.py` to rebuild the assets. Run `python -B art/hd/_work/run7/review.py` for the proofs and `python -B art/hd/_work/run7/verify.py` to check all 21 game PNGs, 66 animation cels, nine outlets and eight swap entries. Visual verification used exported composites. Live Godot playback remains unverified.

## HD run 10

Drew nine sea goods as 16x16 trade icons, 32x32 Pack items and 18x18 ground pickups: rope, tar, coffee, dyes, pearls, amber, tea, porcelain and indigo. The sprites use hand-placed pixel clusters and the 48-colour HD palette. Their silhouettes separate the rope coil, black-lipped tar keg, bean sack, three pigment pots, oyster shell, amber lumps, lacquered tea chest, white-and-blue pottery and fractured indigo cakes from the existing goods.

Reviewed the complete 40-good set at 4x in dark slots and the nine new pickups at 4x over grass, packed road, sand and town cobbles. The [3x contact sheet](contact_sheet_run10.png) compares all three new sprite sizes with existing goods. Run `python -B art/hd/_work/run10/draw.py` to rebuild the sprites and `python -B art/hd/_work/run10/review.py` to rebuild the proofs. `python -B art/hd/_work/run10/verify.py` passed all 27 PNGs for exact dimensions, RGBA, palette, transparency, Pack margins and pickup shadows. Visual review used exported composites; live Godot playback was not tested.

## HD run 9

Drew 23 sea PNGs: five harbour buildings, four night overlays, five boats, three four-variant pier strips, a pirate and 32-cel walk sheet, and searched and unsearched beach sites. The harbour office has a sailings slate and signal flag; the warehouse has a hoist and loading door; the open shipyard holds a ribbed hull. Ships grow from an open rowing boat to a three-masted carrack, with their hull waterlines on transparent ground. The lighthouse lantern and occupied windows use opaque night overlay pixels.

Reviewed every sprite at 4x on sand, cobbles or water, and checked the new buildings beside an existing house and the pirate beside the player and pedlar. Also reviewed an eight-tile north-south pier from sand into water and the opposite deck orientation. The second pass strengthened the warehouse roof courses and made all eight pirate walk cels distinct in each direction. The labelled [contact sheet](contact_sheet_run9.png) shows the complete set at 3x in context; [run 9 workspace](_work/run9/) holds the 4x and pier proofs.

Run `python -B art/hd/_work/run9/draw.py` to rebuild the PNGs and metadata, `python -B art/hd/_work/run9/review.py` to rebuild the contact sheet and proofs, and `python -B art/hd/_work/run9/verify.py` for exact dimensions, 48-colour palette, RGBA alpha, bottom anchors, night masks, 32 walk cels and 12 pier variants. The verifier passed. Visual review used exported composites; live Godot playback remains unverified.

## HD run 11

Claude drew Copper Finch (static sprite and 32-cel walk sheet), a stranded cart and a debt ledger icon as a style test after Codex became unavailable. Finch uses the run 2 walking rig with new clothes, hat and cane; the cart uses the run 4 prop canvas and the ledger the run 8 icon canvas. The first ledger read as a box, so it was redrawn as a slim book. The eye in both side views moved clear of the hat brim.

Run `python -B art/hd/_work/run11/draw.py` to rebuild and `python -B art/hd/_work/run11/review.py` to check sizes, palette and walk frames and rebuild the [contact sheet](contact_sheet_run11.png). The game uses them from v1.5.0.
