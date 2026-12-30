extends Node2D

const Overlay = preload("res://Utility/facemelt_overlay.tscn")
@export_range(1, 4) var level: int = 1

func trigger(player: Node, rank: int = level) -> void:
    if is_instance_valid(player):
        var effect := Overlay.instantiate()
        player.call_deferred("add_child", effect)
        effect.call_deferred("trigger", player, rank)
    queue_free()
