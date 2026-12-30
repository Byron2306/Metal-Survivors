# Metal Survivors | Ascensions

Open the Godot 4.5 project under DECOMPILED after fetching the repository's Git LFS assets. The web export is separate.

Mini-bosses at 5, 10, 15 and 18 minutes each drop a road case on death. Walk within 22 world units to open one. Choosing Leave for later keeps the case until you move more than 38 units away and return. The stage boss still ends the run. Mini-boss cases replace the two guaranteed special pickups. Containers still supply pickups.

A case offers all currently eligible ascensions and unions. Otherwise it offers up to three normal upgrades to choose from, or health when exhausted. Hover over weapon upgrade cards for recipes. The weapon and passive must both reach their last rank. The passive stays equipped. A union combines the two attack schedules, boosts ordinary damage by 18% and frees one weapon slot. Each case grants one choice.

## Quick check

In a fresh debug run press Shift+O to grant Facemelt IV, Pentagram IV and Blood Oath V and drop a case. Choose The Rapture. Press O for another case and choose The Black Mass. Press O again for Apocalypse. These shortcuts are disabled in release builds. Test on a new run so there are free inventory slots.

Run the headless lab from the project directory with `godot --headless -s Tests/ascension_lab.gd`. Use a debug-capable editor binary with assertions enabled. Check for the final PASS line and no script errors.

The lab uses a stationary dummy with one million HP, no crits and no passive bonuses. All attacks start ready. The Rapture and Apocalypse take 25% of current boss HP on activation, so their totals cannot be compared directly to flat damage. The 500-target scene exercises six attack schedules for ten simulated seconds. It does not benchmark graphics or real enemy AI.

## Tuning

Catalog order follows the 9 by 3 atlas in Textures/Metal. Index 26 is the case. The combat controller owns the damage schedule and draws a maximum of 72 concurrent cosmetic effects. Fields and spills have separate lifetimes. The current unions reuse both underlying attacks with their union icon. Necroconcert uses repeated spectral strikes, and Anarchy uses timed native charm. These are first-pass mechanics. Final animation, audio and balance need live playtesting.
