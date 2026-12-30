# Career foundation • R0 and R1A–R1C

Pit Stop is preserved at `7deebc9b31c374748766407b585d9a402892e8b8` on `baseline/pit-stop-r0`. Keep both builds installed. Close the editor and game before switching builds or restoring files.

## Profiles

F6 or the title rank button cycles profiles. Imported appears when a legacy file or imported career exists. Fresh begins with the three starter guitars. Sandbox is debug-only. It copies the current inventory on first creation, then keeps its own wallet and unlocks. On launch the last regular slot opens. G grants 10,000 Sandbox gold. F7 cycles Sandbox rank thresholds. Opening the editor is safe. Editing, skipping time, using debug shortcuts or auditioning a locked guitar banks the legitimate part of a regular run as interrupted and forks temporary practice. Returning to the title discards the fork.

The first import reads the legacy wallet and guitar configuration, preserving byte copies in `user://career_v1/original-*`. Imported gold includes any historical cheats. Older files cannot prove wins. Later changes in Pit Stop do not sync. Each profile alternates two checksummed JSON generations. A damaged generation can cost the latest transaction. If both fail, or a different schema is detected, writes are blocked. Keep the folder for diagnosis. To roll back, launch the unmodified Pit Stop project with the original legacy files. Never open two copies against the same writable profile.

## Rewards

Regular stage runs earn Fame during this internal build. All stages stay open. Milestones bank 10 per full minute (maximum 20), 10 per hundred kills, 75 per distinct mini-boss gate, 50 per evolution and 100 per union. Only boss death grants the remaining minutes, 300 victory and 500 once per stage. Loss and quit keep milestone rewards. Reopening an active run closes the last checkpoint as interrupted. Lifetime and character totals include the saved portion. The Garage update below extends these rules.

## Rehearsal

The offline installer creates an independent playtest, archives the prior installer, records engine and source details, and runs checks in temporary data directories. Use `--verify` to rerun, `--original` to open Pit Stop. The editor opens the new game on ordinary launch.

Run `--baseline` for Pit Stop and `--compare` for Foundation. Repeat both with `--evolved`. Use Axel, Thrash Metal and Hellrunner, the same display settings, no movement and the first level-up choice. The recorder seeds the loadout, enables invulnerability, advances to 17:50, starts recording at 18:00 and opens the pause menu at 18:20 for five seconds. Finish at results. Check the JSON for matched loadouts, five active evolutions on evolved runs, and combat, pause and boss samples. Use three pairs per loadout. Investigate a matched p95 frame-time increase above 10 percent. Memory tracks Godot static allocation and attack counts cover the temporary shot budget. These are separate from GPU usage, boss effects and unbudgeted objects.

For a standalone Linux regression from the project folder use a new disposable directory.

```sh
profile=$(mktemp -d)
XDG_DATA_HOME="$profile" METAL_TEST_PROFILE="$profile" godot --headless --path . -s res://Tests/career.gd
```

## Garage • R1 completion and R2 pilot

Play opens the Garage. Select a landmark or use D-pad, A and B. The photo cycles the 12 performers and opens Backstage. The amp leads to upgrades. The rack lists the 28 guitars and their requirements. Pick equipment when entering a stage. The board tracks recruit conditions and offers First Blood at 500 Fame. Accept it and defeat a mini-boss to collect 150 Fame once. The extra Fame and contract completion use the same save as the mini-boss award.

The van starts Punk, Thrash or Glam. Win Thrash on Tour and reach 1,500 Fame to play Death Metal. Existing Foundation clears count. Free Play keeps every performer and stage selectable. New Free Play victories grant regular Fame, mastery, discoveries and genre records, but only Tour runs qualify for the next venue. The first-clear bonus is shared across modes. After a win or loss the result appears automatically. Quitting via pause also gives a report. Retry uses the recorded performer, stage and mode. Returning from temporary editor practice discards its rewards.

Mastery uses recorded performer totals so a reload or update cannot award a run twice. Each minute earns 10 XP, each kill 1, each mini-boss 50, each evolution 100, each union 200 and each victory 300. Level thresholds are 0, 250, 750, 1,500, 2,500, 4,000, 6,000, 8,500, 11,500 and 15,000 XP. These are provisional balance values. The existing counter for minutes includes victory credit. Only milestones present in the last saved checkpoint survive an interrupted run.

The unlock list records permanent IDs for recruits, mastery, the contract and Tour progress. Historical level 30 and Bare Bones wins cannot be inferred from Foundation totals. The Garage installer preserves the previous project and snapshots career files on Debian before opening the editor. Use --original for the previous project. The projects share user data so close the other game before switching. Restore a saved copy only with both games closed.

Run Tests/garage.gd with the same disposable environment as Tests/career.gd, using a new empty directory for each test.

## R3A • Underground World Tour

Open Play → Tour van. Choose a map pin or a genre tile. The direction pad moves through three rows and four acts. Press A to focus the Play button on an open venue, then A to start. B returns to the Garage. Select Albums for the record wall. Returning from the performer picker restores your map selection. The map cities and album titles are original display names. Each stop uses its existing game scene and stage music.

| Route | Act I · 0 | Act II · 1,500 | Act III · 5,000 | Act IV · 12,000 |
| --- | --- | --- | --- | --- |
| Punk | Punk Rock · New York | Nu Metal · Mexico City | Industrial Metal · Johannesburg | Prog Metal · Tokyo |
| Thrash | Thrash Metal · San Francisco | Death Metal · Tampa | Black Metal · Oslo | Doom Metal · Cairo |
| Glam | Glam Metal · Sydney | Power Metal · São Paulo | Folk Metal · Mumbai | Viking Metal · Reykjavík |

Earn the listed lifetime Fame and beat the previous venue in that row, or earn the previous venue's R5 road pass. Earlier wins stay replayable. Each Underground win stamps the current performer and stage. The first Tour clear awards Bronze, a boss trophy and an album, even if a prior Free Play win already paid the shared 500 Fame genre bonus. The game retains the best kill count, credited minutes, mini-boss count and evolutions separately for each genre. Win all twelve to finish Underground. The finale remains sealed.

Existing saved Tour wins receive the collectibles automatically. Only the last retained Tour result can seed detailed bests when migrating an older profile. Remaining detailed counts start with your next recorded gig. Legacy totals and first-win payments are preserved.

Tests/tour.gd uses a separate disposable profile and synthetic boss scenes to exercise the real spawner under population pressure. For hardware comparisons run the installer with --baseline or --compare and --route punk, thrash or glam. Add --evolved for the five-evolution loadout. Choose Hellrunner, keep still and pick the first level-up choice. Use three matched runs per configuration. These benchmark sessions use disposable profiles.

## R3B • Headliner and Hellfest

Use Q/E, controller shoulders or the three World Tour tabs. Bronze unlocks Headliner at that venue. Silver opens Hellfest there. Gold plus wins by all twelve performers at the venue across any Tour tiers earns Platinum. Free Play stays Underground and awards no Tour stamps. F6 Sandbox allows immediate testing in debug builds.

| Tier | Enemy HP | Damage | Speed | Repeatable Fame | Final encounter |
| --- | --- | --- | --- | --- | --- |
| Underground | unchanged | unchanged | unchanged | unchanged | original |
| Headliner | +18% | +8% | +4% | +25% | hazards intensify at 72% and 38% HP |
| Hellfest | +38% | +16% | +8% | +50% | echoes and changes at 82%, 55% and 25% HP |

Punk's final boss uses a 500 HP base on the two higher tiers. The genre hazards use one pausable node with at most five marks. Step clear during the warning. Hellfest can rotate a second strike around the first position. Neither tier increases enemy or projectile limits. One-time bonuses stay flat. Records migrate on load and track personal bests by venue and difficulty.

Tests/difficulty.gd verifies progression, controls, migration, attack geometry and simulated encounters. For a recorded high-tier run add --tier hellfest or --tier headliner to --compare --route thrash (or punk or glam).

## R4 • The Band

Start Tour with Axel, Lucias, Brutus and Aiden. View each recruit condition in Band photo or Noticeboard. Prior careers retain earned XP and unlocks. Free Play keeps its open roster. Choose Bare Bones on the Tour map to play one gig with the standard opening weapons, native character stats, no amplifier purchases applied and no mastery stat bonuses. Victory recruits Artie. Retry repeats this setting. Switching it off before launch restores the standard rules. Purchases never leave the wallet.

Band photo → Backstage opens each musician's loadout. The biography appears at 2. Cycle the original palette and looks unlocked at 3, 8 and 10. Choose an alternate opener at 4. Passive and legendary bonuses apply automatically at 5 and 10. At 7 the signature is permanently added to the Guitar Vault. F6 Sandbox allows testing any musician. Test level cycles that musician's effective mastery without writing XP to the regular profile.

Select one objective per musician. Level 6 contracts pay 200 Fame once for the listed kill count in a single Tour run, including a loss or voluntary quit. Level 9 trials pay 400 once for winning the specified genre on Headliner or Hellfest. The bonuses are flat. Interruptions and Free Play do not complete objectives. Press the selected objective again to deselect it.

Use --verify for isolated checks and --original to open the previous project. Both games share save storage. Close the game before installing. The installer snapshots the career before launch.

## R5 • The Collection

Open Collection above the Garage landmarks. Book of Metal shows ingredients before discovery and reveals each name and effect after the first ascension. Max your weapon (4, or 5 for Galdr) and its listed power-up, then take a boss chest. Seven unions combine two active evolutions at a subsequent chest and free a slot. Weapon ranks reset each run. Recipes remain on file.

| Underground act | Kills | Level | Minutes |
| --- | ---: | ---: | ---: |
| I | 60 | 5 | 3 |
| II | 200 | 10 | 6 |
| III | 450 | 15 | 9 |
| IV | 750 | 20 | 12 |

Each venue keeps its best result in each column across Underground Tour gigs. Two targets earn a road pass and open the next stop in the same row regardless of Fame. The last pass pays shards. The original victory and Fame route also works. A pass never substitutes for Bronze, a trophy or a higher difficulty unlock. Free Play and temporary practice do not count. First-act Underground enemies start with 20% less health and damage before the first Bronze there. This assistance fades linearly over five minutes.

All three rotating contracts are active together. Complete one in a single Tour gig and its replacement starts next gig. Swap an unwanted objective for free before playing. A contract pays once on win, loss or quit. No automatic payout for an interrupted run. The original First Blood and Backstage objectives stay separate.

Passes grant 2 shards. Bronze through Platinum grant 2, 3, 4 and 5. First evolutions pay 1 and unions pay 3. Permanent Garage lights are cosmetic. The Garage records purchases and calculates the balance from rewards and ownership. Existing records seed the cabinet on first load. The bestiary remembers first encounters and backfills confirmed Tour bosses. Older saves have no per-venue player level or individual enemy history.

Browse the 36 stage MP3s in Soundtrack. Play, pause, resume or stop. At track end playback advances to the next available local MP3. Leaving the tab restores Garage audio. Missing files stay unavailable. The installer includes no music.

Each standard gig includes one reroll, one banish of a new item family and one skip. Select Banish then a new card, or press Cancel banish. The ban lasts for that run. Skip spends the level without taking an item. Bare Bones disables these actions. No gold or shard cost.

## R6 • Legendary Instruments

Press G during play or tap the guitar strip. Switch between four pages with Q/E, shoulder buttons or the tabs. Use arrows and Enter or select a card and press Equip. Closing the first choice starts the normal opening loadout. You can fill empty slots later. Each run starts with one slot, grows to two after the first claimed boss chest and reaches three after the third. Deferred chests do not count. No duplicate instruments or mid-run swaps. F6 Sandbox makes all 28 available in the run. On debug builds F8 preview of a locked guitar forks the run into practice.

Originals retain their previous conditions. Each performer grants a signature at mastery 7. Prior signatures migrate automatically. All musicians can play any owned signature.

| Performer | Instrument | Perk |
| --- | --- | --- |
| Axel | Pit Viper | Moving lashes three foes |
| Lucias | Whiteout | Frost nova |
| Brutus | Keg King | Kill-triggered blast |
| Aiden | North Star | XP boost and level-up shockwave |
| Doug | Grave Tax | Healing and bone shields |
| Jesse | Switchblade | Double strike |
| Malcolm | Keelbreaker | Boss-seeking strike |
| Xavier | Twin Suns | Flanking explosions |
| Stryker | Siege Engine | Armor and block retaliation |
| Kyle | Last Laugh | Explosions and gold |
| Laurelei | Stormglass | Moving lightning arcs |
| Artie | Black Flag | Speed, pull and blast |

Blood Cathedral needs Death Metal Bronze. World Eater needs a 1,000-kill Tour record. Ragnarök needs Viking Bronze. Black Mass needs The Black Mass evolution. Apocalypse Engine needs three distinct lifetime unions. Its repeat is limited to one pending direct evolved attack and cannot schedule another repeat.

Open Garage → Guitar Vault → Fragments. Each Tour venue hides one tape. Touch its violet ring within 30 seconds of its appearance. Act I starts at 2:10, II at 2:30, III at 2:50 and IV at 3:10. Each tape is saved once. A missed tape can be retried. Three tapes unlock The Hollow One, six unlock The Conductor and twelve unlock The Silent String.

The Hollow One caps health at one, doubles damage and blocks a hit every eight seconds. Last Encore revives it once at one HP. The Conductor uses three orbiting spirits. The Silent String replaces weapons with level-scaled attacks only if chosen at the opening prompt. A later pick adds a smaller pulse and preserves existing weapons.

Tests/instruments.gd exercises profile migration, tapes, all pairs and selected trios with simulated enemies. Use a disposable profile as for Tests/garage.gd.

## R7A • The Last Chord

Earn all twelve Bronze records, then choose The Last Chord or Go to goal in the Garage. F6 at the title cycles into Sandbox on debug builds. Sandbox can rehearse both endings independently of the main career. The normal route is always replayable. Collect all twelve Lost Tape fragments for the alternate mix, stronger record strikes during the final battle and a second ending. Replay credits from the briefing without awarding another win.

Each champion restores one step of the filtered stereo mix, heals nine HP and grants a level’s worth of XP. Every third champion drops a case. Keep moving out of red circles and lanes. The automatic record strike bypasses weapon suppression and works with The Silent String. The three movements have protected transitions. A mute lasts 2.5 seconds of gameplay. Victory saves before credits, and abandoning a gig leaves both endings intact. Regular stages have a one-off backstage rider at 1:06 when the announcement area is free.

Run Tests/last_chord.gd with isolated test storage like Tests/garage.gd. This accelerates the Tour and injects a test musician. Check feel, controller movement, the live mix and a full unassisted run on the target build before release.

## R7B • Encore

Clear either ending and open Encore in the Garage. The debug Sandbox (666 on the title screen) also opens it. Each career has its own records. Challenge runs use a temporary copy of the current loadout, wallet and career. Only results and setlist checkpoints return. Quitting records partial progress. Using the run editor on a regular challenge discards its score.

* Boss Rush times the 12 Last Chord champions and all three movements of The Silence. No support enemies spawn. Best time requires all 13 defeats.
* Endless Tour cycles the 12 champions in the finale arena. Your build carries over. Each lap adds health and damage, changes the soundtrack rotation and shortens the intervals between attacks. Up to 36 enemies and four unclaimed cases can remain in play.
* Custom Setlist uses one to twelve distinct World Tour stages in selection order. Pick a shared unlocked difficulty. Select a gig again to remove it. After each win, choose Play in Encore to continue with a fresh build. Losses leave the checkpoint in place. Fastest time counts winning gigs only and is tracked by exact order and tier.
* New Game Plus creates a separate pair of save files per profile after confirmation. Gold, upgrades, artists, mastery, kits, guitars, fragments and discoveries carry over. Tour clears, Fame, medals, challenges and endings start fresh. Tour enemies gain 30% HP, 15% damage and 6% movement speed without opening relief. Finale enemies gain 30% HP. Resume or return via Encore. Profile selection loads the base career.

Run Tests/encore.gd as a headless script with an isolated XDG_DATA_HOME and matching METAL_TEST_PROFILE.
