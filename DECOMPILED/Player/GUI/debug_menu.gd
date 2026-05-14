extends Control

const UpgradeDb = preload("res://Utility/upgrade_db.gd")

var player: Node = null
@onready var chk_god: CheckBox = $Panel / VBox / GodRow / ChkGod
@onready var btn_close: Button = $Panel / VBox / RowTop / BtnClose
@onready var btn_skip_boss: Button = $Panel / VBox / ActionRow / BtnSkipBoss
@onready var btn_phase2: Button = $Panel / VBox / ActionRow / BtnPhase2
@onready var btn_phase3: Button = $Panel / VBox / ActionRow / BtnPhase3
@onready var opt_weapons: OptionButton = $Panel / VBox / WeaponsRow / OptWeapons
@onready var opt_passives: OptionButton = $Panel / VBox / PassivesRow / OptPassives
@onready var btn_add_weapon: Button = $Panel / VBox / WeaponsRow / BtnAddWeapon
@onready var btn_add_passive: Button = $Panel / VBox / PassivesRow / BtnAddPassive

var _populated: = false

func _ready() -> void :
    process_mode = Node.PROCESS_MODE_WHEN_PAUSED
    visible = false
    _btn_connect()

func set_player(p: Node) -> void :
    player = p
    _sync_state()
    if not _populated:
        _populate_options()

func open() -> void :
    visible = true
    if chk_god and player and "debug_god_mode" in player:
        chk_god.button_pressed = player.debug_god_mode
    grab_focus()

func close() -> void :
    visible = false

func _btn_connect() -> void :
    if btn_close:
        btn_close.pressed.connect(_on_close)
    if chk_god:
        chk_god.toggled.connect(_on_god_toggled)
    if btn_skip_boss:
        btn_skip_boss.pressed.connect(_on_skip_boss)
    if btn_phase2:
        btn_phase2.pressed.connect( func(): _force_boss_phase(2))
    if btn_phase3:
        btn_phase3.pressed.connect( func(): _force_boss_phase(3))
    if btn_add_weapon:
        btn_add_weapon.pressed.connect(_on_add_weapon)
    if btn_add_passive:
        btn_add_passive.pressed.connect(_on_add_passive)

func _sync_state() -> void :
    if chk_god and player and "debug_god_mode" in player:
        chk_god.button_pressed = player.debug_god_mode

func _populate_options() -> void :
    _populated = true
    if opt_weapons:
        _fill_option(opt_weapons, "weapon")
    if opt_passives:
        _fill_option(opt_passives, "upgrade")

func _fill_option(opt: OptionButton, kind: String) -> void :
    opt.clear()
    var bases: = {}
    for key in UpgradeDb.UPGRADES.keys():
        var data: Dictionary = UpgradeDb.UPGRADES[key]
        if data.get("type", "") != kind:
            continue
        var base: = _base_name(key)
        if not bases.has(base):
            bases[base] = data.get("displayname", base)
    var sorted_bases: Array = bases.keys()
    sorted_bases.sort()
    for i in range(sorted_bases.size()):
        var base: String = sorted_bases[i]
        var label: String = str(bases[base], " (", base, ")")
        opt.add_item(label, i)
        opt.set_item_metadata(i, base)
    if opt.item_count > 0:
        opt.select(0)

func _on_god_toggled(pressed: bool) -> void :
    if player:
        player.debug_god_mode = pressed

func _on_close() -> void :
    close()
    if player:
        player.get_tree().paused = false

func _on_skip_boss() -> void :
    if player and player.has_method("_activate_skip_cheat"):
        player._activate_skip_cheat()

func _force_boss_phase(which: int) -> void :
    var enemies: = get_tree().get_nodes_in_group("enemy")
    for e in enemies:
        if which == 2 and e.has_method("_enter_phase2"):
            e._enter_phase2()
            break
        if which == 3 and e.has_method("_enter_phase3"):
            e._enter_phase3()
            break

func _selected_base(opt: OptionButton) -> String:
    if opt == null or opt.item_count == 0:
        return ""
    var idx: = opt.get_selected_id()
    return str(opt.get_item_metadata(idx))

func _on_add_weapon() -> void :
    if player == null:
        return
    var base: = _selected_base(opt_weapons)
    if base == "":
        return
    if player.has_method("debug_add_full_upgrade"):
        player.debug_add_full_upgrade(base, "weapon")

func _on_add_passive() -> void :
    if player == null:
        return
    var base: = _selected_base(opt_passives)
    if base == "":
        return
    if player.has_method("debug_add_full_upgrade"):
        player.debug_add_full_upgrade(base, "upgrade")

func _base_name(src: String) -> String:
    var b: = src
    while b.length() > 0:
        var last_idx = b.length() - 1
        var ch = b.substr(last_idx, 1)
        if ch >= "0" and ch <= "9":
            b = b.substr(0, last_idx)
        else:
            break
    return b
