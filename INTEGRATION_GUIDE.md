# Metal Survivors - Integration Guide
## Merging VSCode History (Newer) with .PCK (Stable Build)

**Date:** February 4, 2026  
**PCK Version:** Metal_Survivors.pck (1.4GB) - STABLE, PLAYABLE  
**VSCode History:** Contains newer features not in PCK

---

## 📊 Version Comparison Summary

| Component | PCK (Stable) | VSCode History (Newer) | Action |
|-----------|--------------|------------------------|--------|
| player.gd | 98KB (95 functions) | 127KB (124 functions) | ⚠️ MERGE CAREFULLY |
| pause_menu.gd | 680 bytes (basic) | 15.6KB (full stats) | ✅ REPLACE |
| upgrade_db.gd | 35.6KB | 30.6KB (has Facemelt) | ⚠️ MERGE |
| loading_screen.gd | ❌ MISSING | 24.6KB (full) | ✅ ADD NEW |
| special_pickup.gd | ❌ MISSING | 5.9KB | ✅ ADD NEW |
| facemelt_overlay.gd | ❌ MISSING | 3KB | ✅ ADD NEW |

---

## 🟢 SAFE TO REPLACE (No Conflicts)

### 1. `Player/GUI/pause_menu.gd`
**PCK:** Simple 680-byte pause menu with just Resume/Quit buttons  
**NEW:** Full 15.6KB stats dashboard with:
- 16 player stats (Attack, Area, Cooldown, Speed, etc.)
- 4 combat stats (Enemies Killed, Damage Dealt, etc.)
- Per-weapon damage breakdown
- Color-coded stat values

**Action:** Direct replacement
```
DECOMPILED/Player/GUI/pause_menu.gd → recovered_vscode_history_best/pause_menu.gd
```

**⚠️ REQUIRES:** New pause_menu.tscn with proper UI layout (MainContainer, StatsGrid, WeaponsList nodes)

---

## 🟡 NEW FILES TO ADD

### 2. `World/loading_screen.gd` + `loading_screen.tscn`
**Status:** Does NOT exist in PCK  
**New Features:**
- Character-specific loading backgrounds (xxxload.png)
- Full character narratives (5+ paragraphs each)
- Character traits display with bonuses/penalties
- Asset preloading system (prevents in-game stuttering)
- Rotating flavor text with fade animations

**Action:** Add new files
```
recovered_vscode_history_best/loading_screen_FULL.gd → DECOMPILED/World/loading_screen.gd
```

**⚠️ REQUIRES:**
- Create `loading_screen.tscn` scene with: Background (TextureRect), LoadingLabel, FlavorLabel, MusicPlayer, TraitsPanel
- Create/obtain 12 loading images: `axelload.png`, `luciasload.png`, etc.

---

### 3. `Objects/special_pickup.gd` + pickup scenes
**Status:** Does NOT exist in PCK  
**New Features:**
- Freeze pickup (3-sec enemy freeze)
- Facemelt pickup (triggers screen wipe weapon)
- Luck pickup (+5% luck)
- Magnet pickup (vacuum XP gems)

**Action:** Add new files
```
recovered_vscode_history_best/special_pickup.gd → DECOMPILED/Objects/special_pickup.gd
```

**⚠️ REQUIRES:**
- Create scene files: `freeze_pickup.tscn`, `luck_pickup.tscn`, `magnet_pickup.tscn`, `facemelt_pickup.tscn`
- Create/obtain textures: `Freeze.png`, `Luck.png`, `Wipe.png`, `Facemelt.png`
- Create/obtain sound effects: `freeze.mp3`, `luck.mp3`, `wipe.mp3`

---

### 4. `Player/Attack/facemelt_overlay.gd` (+ scene)
**Status:** Does NOT exist in PCK  
**New Feature:** Screen wipe visual effect for Facemelt weapon

**Action:** Add new file
```
recovered_vscode_history_best/facemelt_overlay.gd → DECOMPILED/Player/Attack/facemelt_overlay.gd
```

---

## 🔴 COMPLEX MERGES (Requires Manual Work)

### 5. `Player/player.gd` - CRITICAL
**PCK:** 98KB, 95 functions (stable, working)  
**NEW:** 127KB, 124 functions (+29 new functions)

**New functions in VSCode history:**
```gdscript
# Character System
_apply_character_traits()
_show_level_intro()
_start_intro_pulse()
_cleanup_intro()

# Victory/Defeat
_show_defeat_screen()
_show_victory_screen()
_start_result_pulse()
_on_result_sound_finished()

# Audio
_on_intro_sound_finished()
_start_stage_music()
_stop_stage_music()

# Luck System
add_run_luck()
get_effective_luck()
get_effective_crit_chance()
get_effective_crit_damage_multiplier()
get_effective_xp_multiplier()
get_current_xp_drop_chance()

# Utilities
get_active_enemy_count()
get_weapon_count()
_post_ready_init()
_exit_tree()

# Debug (optional)
_debug_open_log_file()
_debug_close_log_file()
_debug_log_snapshot()
_debug_tick_combat_dps()
_debug_get_top_weapon()
_debug_get_total_damage_dealt()
_setup_debug_hud()
_update_debug_hud()
```

**Recommended Strategy:**
1. **KEEP PCK player.gd as base** (it's stable and working)
2. **Add new functions one at a time** from VSCode history
3. **Test after each addition**
4. **Priority additions:**
   - Luck system functions (for new pickups)
   - Character traits (for loading screen)
   - Level intro/outro (for polish)

**Variables to add (from new player.gd):**
```gdscript
# Luck system
var luck_base: float = 0.25
var luck_run_bonus: float = 0.0

# Character traits integration
var character_traits_applied: bool = false

# Level intro
var intro_label: Label
var intro_tween: Tween
```

---

### 6. `Utility/upgrade_db.gd`
**PCK:** 35.6KB - Has all existing weapons  
**NEW:** 30.6KB - Has Facemelt1-4, may be missing some weapons

**Recommended Strategy:**
1. **KEEP PCK upgrade_db.gd as base**
2. **ADD only the Facemelt entries** from new version:

```gdscript
# Add these entries to UPGRADES dictionary:
"facemelt1": {
    "icon": "res://Textures/Facemelt.png",
    "displayname": "Facemelt",
    "details": "Trigger a devastating screen wipe attack.",
    "level": "Level: 1",
    "prerequisite": [],
    "type": "weapon"
},
"facemelt2": {
    "icon": "res://Textures/Facemelt.png",
    "displayname": "Facemelt",
    "details": "Increased damage and XP residue.",
    "level": "Level: 2",
    "prerequisite": ["facemelt1"],
    "type": "weapon"
},
"facemelt3": {
    "icon": "res://Textures/Facemelt.png",
    "displayname": "Facemelt",
    "details": "Faster cooldown and wider coverage.",
    "level": "Level: 3",
    "prerequisite": ["facemelt2"],
    "type": "weapon"
},
"facemelt4": {
    "icon": "res://Textures/Facemelt.png",
    "displayname": "Facemelt (Final)",
    "details": "Maximum devastation with boss damage bonus.",
    "level": "Level: 4",
    "prerequisite": ["facemelt3"],
    "type": "weapon"
}
```

---

## 📁 Missing Assets Checklist

### Textures (must create or obtain):
- [ ] `Textures/Freeze.png` - Freeze pickup icon
- [ ] `Textures/Luck.png` - Luck pickup icon  
- [ ] `Textures/Facemelt.png` - Facemelt weapon/pickup icon
- [ ] `Textures/Wipe.png` - Screen wipe effect
- [ ] `Textures/axelload.png` - Axel loading screen
- [ ] `Textures/luciasload.png` (or luciusload.png)
- [ ] `Textures/brutusload.png`
- [ ] `Textures/aidenload.png`
- [ ] `Textures/dougload.png`
- [ ] `Textures/jessieload.png`
- [ ] `Textures/malcolmload.png`
- [ ] `Textures/xavierload.png`
- [ ] `Textures/strykerload.png`
- [ ] `Textures/laureleiload.png`
- [ ] `Textures/kyleload.png`
- [ ] `Textures/artieload.png`

### Audio (must create or obtain):
- [ ] `Audio/SoundEffect/freeze.mp3`
- [ ] `Audio/SoundEffect/luck.mp3`
- [ ] `Audio/SoundEffect/wipe.mp3`

### Video (optional):
- [ ] `Video/Metal Survivors intro.ogv` - Intro movie

### Scenes (must create):
- [ ] `World/loading_screen.tscn`
- [ ] `Objects/freeze_pickup.tscn`
- [ ] `Objects/luck_pickup.tscn`
- [ ] `Objects/magnet_pickup.tscn`
- [ ] `Objects/facemelt_pickup.tscn`
- [ ] `Player/Attack/facemelt_overlay.tscn` (or facemelt.tscn)
- [ ] Updated `Player/GUI/pause_menu.tscn` with stats layout

---

## 🔧 Integration Order (Recommended)

### Phase 1: Safe Additions (No Risk)
1. ✅ Add `loading_screen.gd` (new file, no conflicts)
2. ✅ Add `special_pickup.gd` (new file, no conflicts)
3. ✅ Add `facemelt_overlay.gd` (new file, no conflicts)

### Phase 2: Safe Replacements
4. ✅ Replace `pause_menu.gd` (680 bytes → 15.6KB)
5. ⚠️ Create new `pause_menu.tscn` with stats UI

### Phase 3: Careful Merges
6. ⚠️ Add Facemelt entries to `upgrade_db.gd`
7. ⚠️ Add luck functions to `player.gd`
8. ⚠️ Add character traits to `player.gd`

### Phase 4: Create Missing Assets
9. Create placeholder textures for pickups
10. Create pickup scenes
11. Create loading screen scene
12. Create loading screen backgrounds (can use existing character portraits as base)

### Phase 5: Full Integration
13. Test each new feature in isolation
14. Test full game flow with all features

---

## ⚠️ Important Notes

1. **BACKUP FIRST:** Always keep a copy of the working DECOMPILED folder before making changes

2. **PCK IS STABLE:** The decompiled .pck is a known-working state. When in doubt, keep the PCK version.

3. **VSCode History Code Quality:** The recovered code was in active development - it may have bugs or incomplete features.

4. **Scene Files Missing:** The VSCode history has .gd scripts but many corresponding .tscn scene files are not present. You'll need to create these.

5. **UIDs:** Godot 4 uses unique IDs. When adding new files, let Godot generate new UIDs rather than copying old ones.

---

## 📋 Quick Reference: File Locations

| Source | Path |
|--------|------|
| PCK Decompiled | `DECOMPILED/` |
| New Code | `recovered_vscode_history_best/` |
| All VSCode History | `Downloads/SurvivorsClone_Complete-main/recovered_vscode_history/` |

---

## 🎮 Testing Checklist After Integration

- [ ] Game launches without errors
- [ ] Character selection works
- [ ] Level loads correctly
- [ ] Pause menu shows all stats
- [ ] Player can move and attack
- [ ] Enemies spawn correctly
- [ ] XP gems can be collected
- [ ] Level up works
- [ ] All existing weapons work
- [ ] New Facemelt weapon works (if integrated)
- [ ] New pickups work (if integrated)
- [ ] Victory/defeat screens work
- [ ] Return to menu works
