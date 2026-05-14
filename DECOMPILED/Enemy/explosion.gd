extends Sprite2D



func _ready():
    if typeof(Global) != TYPE_NIL and Global.has_method("clamp_animations"):
        Global.clamp_animations($AnimationPlayer, self)
    $AnimationPlayer.play("explode")


func _on_animation_player_animation_finished(anim_name):
    queue_free()
