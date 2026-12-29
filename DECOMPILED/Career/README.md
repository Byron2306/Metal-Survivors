# Career foundation • R0 and R1A–R1C

Pit Stop is preserved at `7deebc9b31c374748766407b585d9a402892e8b8` on `baseline/pit-stop-r0`. Keep both builds installed. Close the editor and game before switching builds or restoring files.

## Profiles

F6 or the title rank button cycles profiles. Imported appears when a legacy file or imported career exists. Fresh begins with the three starter guitars. Sandbox is debug-only. It copies the current inventory on first creation, then keeps its own wallet and unlocks. On launch the last regular slot opens. G grants 10,000 Sandbox gold. F7 cycles Sandbox rank thresholds. Opening the editor is safe. Editing, skipping time, using debug shortcuts or auditioning a locked guitar banks the legitimate part of a regular run as interrupted and forks temporary practice. Returning to the title discards the fork.

The first import reads the legacy wallet and guitar configuration, preserving byte copies in `user://career_v1/original-*`. Imported gold includes any historical cheats. Older files cannot prove wins. Later changes in Pit Stop do not sync. Each profile alternates two checksummed JSON generations. A damaged generation can cost the latest transaction. If both fail, or a different schema is detected, writes are blocked. Keep the folder for diagnosis. To roll back, launch the unmodified Pit Stop project with the original legacy files. Never open two copies against the same writable profile.

## Rewards

Regular stage runs earn Fame during this internal build. All stages stay open. Milestones bank 10 per full minute (maximum 20), 10 per hundred kills, 75 per distinct mini-boss gate, 50 per evolution and 100 per union. Only boss death grants the remaining minutes, 300 victory and 500 once per stage. Loss and quit keep milestone rewards. Reopening an active run closes the last checkpoint as interrupted. Lifetime and character totals include the saved portion. Mastery XP, contracts and Tour gates are deferred.

## Rehearsal

The offline installer creates an independent playtest, archives the prior installer, records engine and source details, and runs checks in temporary data directories. Use `--verify` to rerun, `--original` to open Pit Stop. The editor opens the new game on ordinary launch.

Run `--baseline` for Pit Stop and `--compare` for Foundation. Repeat both with `--evolved`. Use Axel, Thrash Metal and Hellrunner, the same display settings, no movement and the first level-up choice. The recorder seeds the loadout, enables invulnerability, advances to 17:50, starts recording at 18:00 and opens the pause menu at 18:20 for five seconds. Finish at results. Check the JSON for matched loadouts, five active evolutions on evolved runs, and combat, pause and boss samples. Use three pairs per loadout. Investigate a matched p95 frame-time increase above 10 percent. Memory tracks Godot static allocation and attack counts cover the temporary shot budget. These are separate from GPU usage, boss effects and unbudgeted objects.

For a standalone Linux regression from the project folder use a new disposable directory.

```sh
profile=$(mktemp -d)
XDG_DATA_HOME="$profile" METAL_TEST_PROFILE="$profile" godot --headless --path . -s res://Tests/career.gd
```
