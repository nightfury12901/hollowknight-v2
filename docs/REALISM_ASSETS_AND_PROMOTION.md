# Realism plan, asset list and promotion

Written 2026-12-25 from the recorded full playthrough. Nothing in part 1 or 2 is built yet.

---

# 1. Why it looks plain and generated, and what fixes it

In order of how much each one changes the picture.

| # | What the footage shows | Cause in the project | Fix | Who |
|---|---|---|---|---|
| 1 | Stone is smooth, one beige tone, no pores, chips or stains | Most world stone uses `painted_stone.gdshader`: flat painted colour. Scans only add faint grain | Put real scanned stone on walls, floors and cliffs (colour, normal, roughness), with grime in corners and wear on edges | the team; most scans are already in `assets/megascans/surfaces` |
| 2 | Grass is a smooth green carpet with a few tufts; leaves are flat red or green shapes | `painted_leaf.gdshader` colours leaves with one flat tone | Scanned grass, fern, nettle and shrub models in clumps, dead leaves on the ground, thicker near walls and thin on paths | You download set A below; the team places it |
| 3 | Paving slabs lie on top of the grass like cards | No contact: no dirt, moss or grass where stone meets ground | Sink slabs, fill gaps with soil and moss, blend wall bases into the ground | the team |
| 4 | Colours look like a toy: strong red, strong green, orange light everywhere | Colour is boosted 18% (`golden_look.gd`), and red trees sit beside green ones | Lower saturation to about 0.92, one main colour per area, red kept for Kael and enemies | the team |
| 5 | Shadows are flat; metal and wet stone do not reflect | Bounce light detail (SSIL) and reflections (SSR) are off | Turn both on in the High preset only, then check the frame rate | the team |
| 6 | Everything has the same finish | Nearly all surfaces share a roughness of about 0.85 to 0.95 | Damp patches, polished steps, puddles, dull cloth, bright armour edges | the team |
| 7 | Mobs look built from parts | Built in Blender by code; no hand sculpting or skin detail | Replace with sculpted models, list B below | You download; the team fits and animates |
| 8 | Fight effects look like a game debug view: thin wire slash lines, purple glow over Kael's whole body, stacked numbers | Effects are simple shapes | Soft wide slash smear, glow only on the sword and arm, fewer and smaller numbers, dust and stone chips | the team |
| 9 | Straight walls and repeated pieces | Same kit pieces at the same scale | Broken edges, missing blocks, leaning pieces, rubble and roots at the base | the team; set A helps |
| 10 | A bright ice river crosses a green summer lawn by the hospice, with trees standing in it | The river is left over from when the whole region was snow | Turn it into dark flowing water with muddy banks and reeds; keep ice only in the pass and the ravine | the team |
| 11 | In conversations you often cannot see who is talking: the camera keeps looking wherever it was, and the text box covers Kael | There is no conversation camera | Turn to an over-the-shoulder shot of the speaker, and back when they finish | the team |

**Suggested first step:** finish one place, the Ruined Courtyard, with fixes 1 to 6. Compare it with the recording. If you like it, roll it out region by region.

---

# 2. Downloads

**Use `ALL_REGIONS_DOWNLOADS.md` instead; it replaces the tables below.**

Save everything in `Downloads\realism_assets\`, one folder per item. All are free. Nothing has been downloaded yet.

## Set A: nature and ground (Poly Haven, no account, CC0, no credit needed)

Models: choose **glTF, 2K**.

| Asset | Page | Used for |
|---|---|---|
| Grass Medium 01 | https://polyhaven.com/a/grass_medium_01 | Main grass, all regions |
| Grass Medium 02 | https://polyhaven.com/a/grass_medium_02 | Second grass, so it does not repeat |
| Fern 02 | https://polyhaven.com/a/fern_02 | Vareth floor, damp corners |
| Nettle Plant | https://polyhaven.com/a/nettle_plant | Wall bases |
| Shrub 02 | https://polyhaven.com/a/shrub_02 | Courtyard and road edges |
| Shrub 03 | https://polyhaven.com/a/shrub_03 | Same, lighter model |
| Weed Plant 02 | https://polyhaven.com/a/weed_plant_02 | Between paving slabs |
| Moss 01 | https://polyhaven.com/a/moss_01 | Stone tops and roots |
| Root Cluster 01 | https://polyhaven.com/a/root_cluster_01 | Vareth, broken walls |
| Root Cluster 02 | https://polyhaven.com/a/root_cluster_02 | Same |
| Rock Moss Set 01 | https://polyhaven.com/a/rock_moss_set_01 | Rubble and stream banks |
| Rock Moss Set 02 | https://polyhaven.com/a/rock_moss_set_02 | Same |
| Dry Branches Medium 01 | https://polyhaven.com/a/dry_branches_medium_01 | Forest litter |
| Tree Small 02 | https://polyhaven.com/a/tree_small_02 | Real broadleaf tree. Very heavy (4.6 million faces), so it must be reduced first |

Textures: choose **2K, JPG, and tick Diffuse, Normal (GL), Rough, AO, Displacement**.

| Asset | Page | Used for |
|---|---|---|
| Castle Wall Slates | https://polyhaven.com/a/castle_wall_slates | Sanctuary walls |
| Mossy Cobblestone | https://polyhaven.com/a/mossy_cobblestone | Courtyard and roads |
| Brown Mud Leaves 01 | https://polyhaven.com/a/brown_mud_leaves_01 | Paths |
| Forest Leaves 03 | https://polyhaven.com/a/forest_leaves_03 | Under trees |
| Cliff Side | https://polyhaven.com/a/cliff_side | Canyon walls |

## Set B: every mob and boss (Sketchfab, free account)

On each page choose **Download 3D Model, then glTF, with the largest textures offered**. All are CC BY 4.0: allowed in a sold game if the author is credited, which goes in `THIRD_PARTY`. "Rig" means it already has bones; the rest I rig to the skeleton our enemies use.

| Enemy in the game | Asset and author | Page | Rig | Note |
|---|---|---|---|---|
| Corrupted Sentinel, Oathbreaker Sentinel | Medieval Knight, by__Rx | https://sketchfab.com/3d-models/6cdd055b4afa41eb9360dbbfe75c7f10 | Yes | Two recolours of one model |
| Gate-Breaker | Low-poly orc, Riltariki | https://sketchfab.com/3d-models/62f1637181cb4f6aa38897f5b7ab5edf | Yes, 9 clips | 4K textures |
| Oath-Broken | Cursed Knight, Blue Spirit | https://sketchfab.com/3d-models/f204e0ad3af645bcb0ecffd9e9ae9a15 | Yes | Page says fully rigged |
| Hollowed Knight | Undead Knight, SchrisArt | https://sketchfab.com/3d-models/0453f93869af4776ac69d9ef896aa6a1 | No | The most common enemy. Tagged "NoAI": it may not be fed to AI training or image generators; using it in the game is allowed |
| Oathbound Captain | The Forgotten Knight, dark_igorek | https://sketchfab.com/3d-models/d14eb14d83bd4e7ba7cbe443d76a10fd | No | |
| Frostbound Archer | Warrior, alanikk | https://sketchfab.com/3d-models/1b862fe8b5d3449eb928eb49ff093c0e | No | I add the bow |
| Poacher | Game ready Pirate Hunter / Viking / Medieval man, Chenuka Wijesundara | https://sketchfab.com/3d-models/9f51d396733b451bab550b406b067805 | No, T-pose | I add the hood and crossbow |
| Pale Wraith, Scavenger Shade | Demon Shroud, DivyeSh PanchAl | https://sketchfab.com/3d-models/eb8a168defd24abcb9d9ded76435e33c | No | |
| Hollow Acolyte | Cultist Tpose, DJMaesen | https://sketchfab.com/3d-models/4ed6ff150848409b99ef64f6d61310a9 | No, T-pose | 2K. I replace the plague mask with a hood |
| Blightcaller | Plague Doctor, BeardenInc | https://sketchfab.com/3d-models/41f7a1dfd6984135b876f334908e3ca4 | Yes, 1 clip | Slightly stylised; I darken it |
| Root Husk | Creeping Shadow Creature, Purple.Point | https://sketchfab.com/3d-models/53e77576ca0b4c5988ba2991a4bff075 | No | |
| Rootbound Stalker | Infernal Magma Hound, Tim0 (Yury Misiyuk) | https://sketchfab.com/3d-models/bd8290074df34eb99f174edb176fcc46 | Yes, 2 clips | I replace the lava with roots |
| Blightmaw | Four Legged Predator, Timsblends | https://sketchfab.com/3d-models/7f68f9daa698433299092bfecaae4e9e | Yes, 7 clips | |
| Thornbound | WendigoWolf, maiacoimbra69 | https://sketchfab.com/3d-models/06acb0b2e908471e90a521c94df04d62 | No | Second choice: antlers, not thorns. I add bark and thorns |
| Briar Stag, deer | Realistic Animated Elk, WildMesh 3D | https://sketchfab.com/3d-models/787834f9caa2474d9f1814b807c072d7 | Yes, 53 clips | Best single win. Its author says the rig has known faults, so I check it first |
| Moth | Animated Peacock Moth, OsianOHM | https://sketchfab.com/3d-models/1c3db0798f1c46be9764e99631cbb0a7 | Yes | |

**No good free match found:**

- **Rootbound Monarch.** Everything I found was cartoonish, had no usable licence, or came from another game. Keep our model and give it scanned bark (Pine Bark, https://polyhaven.com/a/pine_bark, plus Root Cluster 01 and 02).
- **Thornbound** is only a second choice, as noted above. The better treant I found is from a commercial game (Dark and Light), so I left it out.
- **Ilyra and the villagers.** You approved them, so they stay.
- **The dragon.** It is our own model and has no fight yet.

**If you only want five:** Elk, Undead Knight, Low-poly orc, Medieval Knight, Demon Shroud.

I read the licences on Sketchfab's own listing. I have not opened the files, so their real quality is only known after download.

---

# 3. Where to show and publish the game

## Publish

| Site | Cost | Use it for |
|---|---|---|
| itch.io | Free | Put a free Sanctuary demo here first |
| Steam | $100 per game, returned after $1,000 in sales | The main store. Put the "Coming Soon" page up early so people can wishlist |

- Steam needs the Coming Soon page up for at least two weeks before release, and a review request at least seven business days before.
- **Steam Next Fest** is a free demo event. February 2027 is cancelled. The next is **14 to 21 June 2027**, and registration closes **25 April 2027**.
- **AI disclosure.** Steam asks you to declare AI-made art, sound or writing that ships in the game, and itch.io has a similar field. Much of this game's art was made with AI help, so answer yes.

## Show it

| Site | What to post |
|---|---|
| YouTube Shorts, TikTok, Instagram Reels | One clip, 10 to 20 seconds, several a week. Same clip on all three |
| YouTube | Trailer, devlogs, the full playthrough |
| Reddit r/IndieGaming | A short clip, not often. r/Games allows it only on Indie Sunday |
| Reddit r/godot, r/soulslikes | Read the sidebar first; I could not confirm their rules |
| Bluesky, X | GIFs on Saturdays with #screenshotsaturday |
| Discord | Your own small server, linked everywhere |

## Videos to make

1. **Parry clip, 10 s.** Sentinel swings, perfect parry, finishing blow. Start on the swing, not on a logo.
2. **Monarch climb, 15 s.** Kael runs up the roots onto the boss.
3. **Before and after, 15 s.** The old ASCII version, then the game today. This is your strongest story.
4. **Three worlds in 15 s.** Snow pass, Vareth forest, Aetherion sky city, one cut each.
5. **"The door that locked you out", 30 s.** A bug found by a bot that plays the game.
6. **Enemy reveal series, 10 s each.** Name, one attack, how it dies. One per mob gives about 15 posts.
7. **Trailer, 60 to 75 s.** Fighting in the first five seconds, store link at the end.
8. **Devlog, 5 to 8 min.** "I'm making a dark fantasy action game in Godot."
9. **Choice clip, 20 s.** Offer or sever at the Monarch. Ask viewers which they would pick.
10. **Realism makeover.** The courtyard before and after part 1 of this plan.

**Order I would follow:** realism pass on the courtyard, clips 3 and 1, itch.io demo, Steam page, trailer, Next Fest in June.

## Sources

- https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest/june_2027
- https://partner.steamgames.com/doc/marketing/upcoming_events/nextfest/feb_2027
- https://partner.steamgames.com/doc/gettingstarted/appfee
- https://partner.steamgames.com/doc/store/coming_soon
- https://partner.steamgames.com/doc/gettingstarted/contentsurvey
- https://pcgamer.com/software/platforms/indie-distribution-platform-itch-io-now-requires-asset-creators-to-disclose-the-use-of-generative-ai-in-their-work
- https://skydome.itch.io/thehive/devlog/1164902/10000-wishlists-in-10-days-what-changed-for-the-hive
- https://www.gamedeveloper.com/game-platforms/from-400-to-20-000-wishlists-with-1-video-how-tiktok-can-make-your-game-go-viral
- https://bugnet.io/blog/youtube-shorts-for-indie-game-marketing
- https://gamesbeat.com/if-players-can-clip-it-in-15-seconds-theyll-market-it-for-you-gamesbeat-summit-recap/
- https://gtstu.com/promote-indie-game-reddit-without-ban/
- https://impress.games/blog/how-to-promote-your-indie-game-on-reddit
