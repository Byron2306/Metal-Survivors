extends Area2D

@export var experience = 1

var spr_green = preload("res://Textures/Items/Gems/Gem_green.png")
var spr_blue = preload("res://Textures/Items/Gems/Gem_blue.png")
var spr_red = preload("res://Textures/Items/Gems/Gem_red.png")

var target = null
var speed = -1

@onready var sprite = $Sprite2D
@onready var collision = $CollisionShape2D
@onready var sound = $snd_collected

var claimed := false
var vacuum_speed := 0.0

func vacuum_to(hero: Node2D) -> void:
    if claimed or is_queued_for_deletion():
        return
    target = hero
    # Stagger long trips so large drops don't all hit CollectArea on one tick.
    var duration := 0.65 + float(get_instance_id() % 61) * 0.015
    vacuum_speed = maxf(vacuum_speed, 850.0 + global_position.distance_to(hero.global_position) / duration)

func _ready():
    add_to_group("xp_gems")
    if experience < 5:
        return
    elif experience < 25:
        sprite.texture = spr_blue
    else:
        sprite.texture = spr_red

func _physics_process(delta):
    if claimed or not is_instance_valid(target):
        return
    if vacuum_speed > 0.0:
        global_position = global_position.move_toward(target.global_position, vacuum_speed * delta)
    else:
        global_position = global_position.move_toward(target.global_position, speed)
        speed += 2 * delta

func collect():
    if claimed:
        return 0
    claimed = true
    remove_from_group("xp_gems")
    set_physics_process(false)
    $Glow.hide()
    sound.play()
    collision.call_deferred("set", "disabled", true)
    sprite.visible = false
    return experience


func _on_snd_collected_finished():
    queue_free()
