extends Area2D

enum Kind { FREEZE, FACEMELT, LUCK, MAGNET }

@export var pickup_kind: Kind = Kind.FREEZE

# Textures - export so they can be set in the scene, or use fallbacks
@export var tex_freeze: Texture2D
@export var tex_wipe: Texture2D
@export var tex_luck: Texture2D
@export var tex_magnet: Texture2D

# Sounds - optional
@export var snd_freeze: AudioStream
@export var snd_wipe: AudioStream
@export var snd_luck: AudioStream
@export var snd_magnet: AudioStream

const FREEZE_DURATION_SEC: float = 3.0
const LUCK_BONUS: float = 0.05
const MAGNET_GEM_INITIAL_SPEED: float = 350.0

var velocity: Vector2 = Vector2.ZERO
var fall_gravity: float = 300.0
var is_collected: bool = false
var target: Node = null
var magnet_speed: float = 200.0
var max_fall_y: float = INF

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var collect_sound: AudioStreamPlayer2D = $CollectSound

func _ready() -> void:
    add_to_group("pickup")
    add_to_group("loot")
    max_fall_y = global_position.y + 64.0
    _load_fallback_textures()
    _apply_visuals()
    
    # Connect signals
    var cb_body = Callable(self, "_on_body_entered")
    var cb_area = Callable(self, "_on_area_entered")
    if not body_entered.is_connected(cb_body):
        body_entered.connect(cb_body)
    if not area_entered.is_connected(cb_area):
        area_entered.connect(cb_area)

const FacemeltOverlayScene: PackedScene = preload("res://Utility/facemelt_overlay.tscn")

func _load_fallback_textures() -> void:
    # Load fallback textures if not set. Prefer simple top-level textures if present.
    if tex_freeze == null and ResourceLoader.exists("res://Textures/freeze.png"):
        tex_freeze = load("res://Textures/freeze.png")
    elif tex_freeze == null and ResourceLoader.exists("res://Textures/Items/Upgrades/will.png"):
        tex_freeze = load("res://Textures/Items/Upgrades/will.png")

    if tex_wipe == null and ResourceLoader.exists("res://Textures/facemelt.png"):
        tex_wipe = load("res://Textures/facemelt.png")
    elif tex_wipe == null and ResourceLoader.exists("res://Textures/Items/Upgrades/power.png"):
        tex_wipe = load("res://Textures/Items/Upgrades/power.png")

    if tex_luck == null and ResourceLoader.exists("res://Textures/luck.png"):
        tex_luck = load("res://Textures/luck.png")
    elif tex_luck == null and ResourceLoader.exists("res://Textures/Items/Upgrades/runes.png"):
        tex_luck = load("res://Textures/Items/Upgrades/runes.png")

    if tex_magnet == null and ResourceLoader.exists("res://Textures/Items/Upgrades/magnet.png"):
        tex_magnet = load("res://Textures/Items/Upgrades/magnet.png")

func _apply_visuals() -> void:
    if sprite:
        match pickup_kind:
            Kind.FREEZE:
                sprite.texture = tex_freeze
            Kind.FACEMELT:
                sprite.texture = tex_wipe
            Kind.LUCK:
                sprite.texture = tex_luck
            Kind.MAGNET:
                sprite.texture = tex_magnet
    if collect_sound:
        match pickup_kind:
            Kind.FREEZE:
                collect_sound.stream = snd_freeze
            Kind.FACEMELT:
                collect_sound.stream = snd_wipe
            Kind.LUCK:
                collect_sound.stream = snd_luck
            Kind.MAGNET:
                collect_sound.stream = snd_magnet

func set_initial_velocity(vel: Vector2) -> void:
    velocity = vel

func _physics_process(delta: float) -> void:
    if is_collected:
        return
    
    if target:
        var direction: Vector2 = (target.global_position - global_position).normalized()
        position += direction * magnet_speed * delta
    else:
        if global_position.y >= max_fall_y:
            velocity = Vector2.ZERO
            global_position.y = max_fall_y
        else:
            velocity.y += fall_gravity * delta
            position += velocity * delta
        velocity.x *= 0.95

func _on_body_entered(body: Node) -> void:
    if is_collected:
        return
    if body.is_in_group("player"):
        collect()

func _on_area_entered(area: Node) -> void:
    if is_collected:
        return
    if area.name == "GrabArea":
        target = area.get_parent()
    if area.name == "CollectArea":
        collect()

func collect() -> int:
    if is_collected:
        return 0
    is_collected = true
    
    # Apply effect based on pickup type
    match pickup_kind:
        Kind.FREEZE:
            _freeze_visible_enemies(FREEZE_DURATION_SEC)
        Kind.FACEMELT:
            _spawn_facemelt_overlay()
        Kind.LUCK:
            _apply_luck_bonus()
        Kind.MAGNET:
            _magnet_visible_experience_gems()
    
    # Play sound and remove
    if collect_sound and collect_sound.stream != null:
        collect_sound.play()
        collect_sound.finished.connect(func():
            if is_instance_valid(self):
                queue_free()
        )
    if sprite:
        sprite.visible = false
    if collision_shape:
        collision_shape.set_deferred("disabled", true)
    if not collect_sound or collect_sound.stream == null:
        queue_free()
    return 0

func _get_visible_enemies() -> Array:
    var enemies: Array = get_tree().get_nodes_in_group("enemy")
    var vp := get_viewport()
    if vp == null:
        return enemies
    var rect := vp.get_visible_rect()
    var canvas_xform: Transform2D = vp.get_canvas_transform()
    var visible: Array = []
    for e in enemies:
        if not is_instance_valid(e):
            continue
        if not (e is Node2D):
            continue
        var sp: Vector2 = canvas_xform * (e as Node2D).global_position
        if rect.has_point(sp):
            visible.append(e)
    return visible

func _magnet_visible_experience_gems() -> void:
    var vp := get_viewport()
    if vp == null:
        return
    var rect := vp.get_visible_rect()
    var canvas_xform: Transform2D = vp.get_canvas_transform()
    var player: Node = get_tree().get_first_node_in_group("player")
    if player == null:
        return
    
    var loot: Array = get_tree().get_nodes_in_group("loot")
    for obj in loot:
        if not is_instance_valid(obj):
            continue
        if not (obj is Node2D):
            continue
        # Only vacuum experience gems
        if not ("experience" in obj):
            continue
        if not ("target" in obj):
            continue
        var sp: Vector2 = canvas_xform * (obj as Node2D).global_position
        if not rect.has_point(sp):
            continue
        obj.target = player
        if "speed" in obj:
            obj.speed = max(float(obj.speed), MAGNET_GEM_INITIAL_SPEED)

func _freeze_visible_enemies(duration: float) -> void:
    for e in _get_visible_enemies():
        if e and e.has_method("_apply_status_effect"):
            e._apply_status_effect("freeze", duration, {})
        elif e and "is_frozen" in e:
            # Fallback: set a simple frozen state
            e.is_frozen = true
            get_tree().create_timer(duration).timeout.connect(func():
                if is_instance_valid(e):
                    e.is_frozen = false
            )

func _facemelt_visible_enemies() -> void:
    # Kept for fallback, but prefer spawning overlay which handles wipe logic and visuals
    for e in _get_visible_enemies():
        if not e:
            continue
        if e.has_method("death"):
            e.death()
        elif e.has_method("_on_hurt_box_hurt"):
            e._on_hurt_box_hurt(999999, Vector2.ZERO, 0, "Facemelt")
        else:
            e.queue_free()

func _spawn_facemelt_overlay() -> void:
    var player := get_tree().get_first_node_in_group("player")
    var ov = FacemeltOverlayScene.instantiate()
    # Add the overlay to the root and trigger it with level=1 (pickup is a one-time use)
    get_tree().get_root().call_deferred("add_child", ov)
    ov.call_deferred("trigger", player, 1)

func _apply_luck_bonus() -> void:
    var player: Node = get_tree().get_first_node_in_group("player")
    if not player:
        return
    if player.has_method("add_run_luck"):
        print("special_pickup: calling add_run_luck with ", LUCK_BONUS)
        player.add_run_luck(LUCK_BONUS)
        print("special_pickup: add_run_luck called")
        return
    # Fallback: try to modify luck_run_bonus directly
    if "luck_run_bonus" in player:
        player.luck_run_bonus = clampf(player.luck_run_bonus + LUCK_BONUS, 0.0, 1.0)
        print("special_pickup: fallback set player.luck_run_bonus to ", player.luck_run_bonus)
