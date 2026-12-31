extends Area2D

@export var speed: float = 150
@export var max_bounces: int = 3
@export var damage: int = 2

var direction: Vector2 = Vector2.ZERO
var bounces: int = 0
var shape_radius: float
var camera2d: Camera2D
const SLAM_TIME := 0.12
var slam := 0.0
var stride := 0.0
var enemy_rebounds := 0
var incoming := Vector2.RIGHT
var level: int = 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var snd_bounce: AudioStreamPlayer = $snd_bounce

func _ready() -> void :
    if not preload("res://Utility/shot_budget.gd").admit(self, "mosh_projectile"):
        return
    # Animate the actual fighter instead of covering him with the inventory icon.
    sprite.texture = preload("res://Textures/Metal/mosher.png")
    sprite.hframes = 6
    sprite.scale = Vector2.ONE * 0.46
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    $Trail.lifetime = 0.22
    $Trail.amount = 10
    $Glow.modulate.a = 0.29
    sprite.position = Vector2.ZERO
    collision.position = Vector2.ZERO


    if level == 1:
        max_bounces = 2
    else:
        max_bounces = 3

    var player = get_tree().get_first_node_in_group("player")
    if player:

        match level:
            1: damage = 2
            2: damage = 3
            3: damage = 4
            4: damage = 5

        damage = int(round(damage * player.damage_multiplier))
        speed *= player.projectile_speed_multiplier

        max_bounces += int(floor((player.effect_duration_multiplier - 1.0) * 10))

    if collision.shape is CircleShape2D:
        shape_radius = collision.shape.radius
    else:
        shape_radius = 16

    if direction == Vector2.ZERO:
        direction = Vector2.RIGHT.rotated(randf_range(0.0, TAU))
    direction = direction.normalized()
    pose()

func pose() -> void:
    var facing := incoming if slam > 0.0 else direction
    if absf(facing.x) > 0.01:
        sprite.flip_h = facing.x < 0
    sprite.frame = 5 if slam > 0.0 else int(stride) % 5
    sprite.rotation = facing.y * (-0.32 if sprite.flip_h else 0.32)
    $Trail.direction = -direction

func impact(before: Vector2) -> void:
    incoming = before
    slam = SLAM_TIME
    stride = 0
    pose()
    queue_redraw()

func _draw() -> void:
    if slam <= 0.0:
        return
    var t := 1.0 - slam / SLAM_TIME
    for i in 10:
        var ray := incoming.rotated(i * TAU / 10.0)
        var start := incoming * 9.0 + ray * (16.0 + t * 15.0)
        var tint := Color("ffb424") if i % 2 else Color("fff8bc")
        tint.a = 1.0 - t
        draw_line(start, start + ray * (9.0 - t * 6.0), tint, 2.0)

func _physics_process(delta: float) -> void:
    if slam > 0.0:
        slam = maxf(0.0, slam - delta)
        queue_redraw()
    else:
        stride += delta * clampf(speed / 15.0, 8.0, 14.0)
    # Canvas transform includes camera smoothing, zoom and viewport stretch.
    var view := get_viewport()
    var bounds := (view.get_canvas_transform().affine_inverse() * view.get_visible_rect()).grow(-shape_radius)
    var next := global_position + direction * speed * delta
    var before := direction
    global_position = next.clamp(bounds.position, bounds.end)
    for axis in 2:
        if (next[axis] - global_position[axis]) * direction[axis] > 0.001:
            direction[axis] *= -1.0
    if before != direction:
        bounces += 1
        impact(before)
        snd_bounce.play()
        if bounces >= max_bounces:
            queue_free()
    else:
        pose()

func _on_body_entered(body: Node) -> void:
    if not body.is_in_group("enemy") or not body.has_method("_on_hurt_box_hurt"):
        return
    var before := direction
    # Bound crowd ricochets separately so they cannot sustain a projectile forever.
    if slam <= 0.0 and body is Node2D:
        var normal: Vector2 = (global_position - body.global_position).normalized()
        if normal == Vector2.ZERO:
            normal = -before
        if enemy_rebounds < max_bounces and before.dot(normal) < -0.05:
            direction = before.bounce(normal)
            enemy_rebounds += 1
        impact(before)
    body._on_hurt_box_hurt(preload("res://Player/native.gd").strike(self,body,damage,"mosh_projectile",soul_first), before, 50)
    soul_first=false

var soul_first=true
