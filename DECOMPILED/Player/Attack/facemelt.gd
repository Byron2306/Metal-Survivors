extends Node2D

# Minimal Facemelt weapon: when triggered, show overlay and apply wipe.
const FacemeltOverlayScene: PackedScene = preload("res://Utility/facemelt_overlay.tscn")

@export var level: int = 1

func trigger(player: Node) -> void:
    if not player:
        return
    var ov = FacemeltOverlayScene.instantiate()
    # Add deferred so the overlay is in the scene tree before trigger runs
    get_tree().get_root().call_deferred("add_child", ov)
    if ov and ov.has_method("trigger"):
        # Trigger deferred to allow onready vars to initialize (Root/TextureRect exist)
        ov.call_deferred("trigger", player, level)
    print("facemelt: triggered level=", level)
