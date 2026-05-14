extends Control

var _is_transitioning := false

func _ready():
    $VideoPlayer.play()

func _unhandled_input(event):
    if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
        if event.is_pressed() and not event.is_echo():
            $VideoPlayer.stop()
            _go_to_menu()

func _on_VideoPlayer_finished():
    _go_to_menu()

func _go_to_menu():
    if _is_transitioning:
        return
    _is_transitioning = true
    set_process_unhandled_input(false)
    get_tree().call_deferred("change_scene_to_file", "res://TitleScreen/menu.tscn")
