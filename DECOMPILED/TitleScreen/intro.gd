extends Control

const CLEAN := "res://intro_restored.ogv"
var _is_transitioning := false
var _aspect := 1.5
@onready var video: VideoStreamPlayer = $VideoPlayer

func _ready():
    # Keep the original stream in the scene as a fallback.
    if ResourceLoader.exists(CLEAN):
        var replacement = load(CLEAN)
        if replacement is VideoStream:
            video.stop()
            video.stream = replacement
    if video.stream == null:
        _go_to_menu()
        return
    video.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    video.expand = true
    video.set_anchors_preset(Control.PRESET_TOP_LEFT)
    resized.connect(_fit)
    _fit()
    video.play()
    call_deferred("_measure")

func _measure():
    if _is_transitioning: return
    var tex := video.get_video_texture()
    if tex != null and tex.get_width()>1 and tex.get_height()>1:
        _aspect = float(tex.get_width())/float(tex.get_height())
        _fit()

func _fit():
    var width := minf(size.x, size.y*_aspect)
    video.size = Vector2(width, width/_aspect)
    video.position = (size-video.size)*0.5

func _draw():
    draw_rect(Rect2(Vector2.ZERO,size), Color.BLACK)

func _unhandled_input(event):
    if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
        if event.is_pressed() and not event.is_echo():
            get_viewport().set_input_as_handled()
            video.stop()
            _go_to_menu()

func _on_VideoPlayer_finished():
    _go_to_menu()

func _go_to_menu():
    if _is_transitioning:
        return
    _is_transitioning = true
    set_process_unhandled_input(false)
    get_tree().call_deferred("change_scene_to_file", "res://TitleScreen/menu.tscn")
