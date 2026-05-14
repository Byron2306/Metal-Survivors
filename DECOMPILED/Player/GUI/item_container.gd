extends TextureRect

@onready var texture_node: TextureRect = $ItemCenter / ItemTexture

var upgrade = null
var _disabled: bool = false
var _disabled_overlay: ColorRect = null

func _ready():
    if upgrade != null:
        _update_texture()

func set_upgrade(v):
    upgrade = v
    _update_texture()

func set_disabled(disabled: bool) -> void :
    _disabled = disabled
    if disabled:
        _create_disabled_overlay()
    else:
        _remove_disabled_overlay()

func _create_disabled_overlay() -> void :
    if _disabled_overlay != null:
        return


    _disabled_overlay = ColorRect.new()
    _disabled_overlay.name = "DisabledOverlay"
    _disabled_overlay.color = Color(0, 0, 0, 0)
    _disabled_overlay.anchor_left = 0.0
    _disabled_overlay.anchor_top = 0.0
    _disabled_overlay.anchor_right = 1.0
    _disabled_overlay.anchor_bottom = 1.0
    _disabled_overlay.offset_left = 0.0
    _disabled_overlay.offset_top = 0.0
    _disabled_overlay.offset_right = 0.0
    _disabled_overlay.offset_bottom = 0.0
    add_child(_disabled_overlay)


    var line1: = Line2D.new()
    line1.name = "CrossLine1"
    line1.width = 3.0
    line1.default_color = Color(1.0, 0.2, 0.2, 0.9)
    line1.points = [Vector2(2, 2), Vector2(22, 22)]
    _disabled_overlay.add_child(line1)

    var line2: = Line2D.new()
    line2.name = "CrossLine2"
    line2.width = 3.0
    line2.default_color = Color(1.0, 0.2, 0.2, 0.9)
    line2.points = [Vector2(22, 2), Vector2(2, 22)]
    _disabled_overlay.add_child(line2)


    if texture_node:
        texture_node.modulate = Color(0.5, 0.5, 0.5, 1.0)

func _remove_disabled_overlay() -> void :
    if _disabled_overlay != null:
        _disabled_overlay.queue_free()
        _disabled_overlay = null


    if texture_node:
        texture_node.modulate = Color(1.0, 1.0, 1.0, 1.0)

func _update_texture():
    if upgrade == null:
        return
    if not UpgradeDb.UPGRADES.has(upgrade):
        return
    var data: Dictionary = UpgradeDb.UPGRADES[upgrade]
    var icon_path = data.get("icon", data.get("texture", null))
    if icon_path == null:
        return
    if typeof(icon_path) == TYPE_STRING:
        var tex = load(icon_path)
        if tex:
            texture_node.texture = tex
    elif typeof(icon_path) == TYPE_OBJECT:
        texture_node.texture = icon_path
    texture_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
