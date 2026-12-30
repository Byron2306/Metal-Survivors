extends Button


signal click_end

func _ready():
    focus_entered.connect(_on_focus_entered)

func _on_focus_entered():
    if has_node("snd_hover"):
        $snd_hover.play()

func _on_mouse_entered():
    $snd_hover.play()

func _on_pressed():
    $snd_click.play()
    emit_signal("click_end")





func _on_btn_play3_click_end() -> void :
    pass
