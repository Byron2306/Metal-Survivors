extends RefCounted

# The original selection ID remains the key for voices, stats and equipment.
const SHEETS = {
    "axel_sprite.png": preload("res://Textures/Metal/Band/axel.png"),
    "lucias_sprite.png": preload("res://Textures/Metal/Band/lucias.png"),
    "brutus_sprite.png": preload("res://Textures/Metal/Band/brutus.png"),
    "aiden_sprite.png": preload("res://Textures/Metal/Band/aiden.png"),
    "doug_sprite.png": preload("res://Textures/Metal/Band/doug.png"),
    "jesse_sprite.png": preload("res://Textures/Metal/Band/jesse.png"),
    "malcolm_sprite.png": preload("res://Textures/Metal/Band/malcolm.png"),
    "xavier_sprite.png": preload("res://Textures/Metal/Band/xavier.png"),
    "stryker_sprite.png": preload("res://Textures/Metal/Band/stryker.png"),
    "kyle_sprite.png": preload("res://Textures/Metal/Band/kyle.png"),
    "artie_sprite.png": preload("res://Textures/Metal/Band/artie.png"),
    "laurelei_sprite.png": preload("res://Textures/Metal/Band/laurelei.png"),
}
const STRIDE := 36.0
const SOLE := 30.0
var sprite: Sprite2D
var phase := 0.0
var rest := 0.0

func setup(target: Sprite2D, selection: String) -> void:
    sprite = target
    sprite.frame = 0
    sprite.texture = SHEETS.get(selection.get_file(), SHEETS["axel_sprite.png"])
    sprite.hframes = 5
    sprite.vframes = 1
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sprite.centered = true
    sprite.offset = Vector2(0, -34)
    sprite.position = Vector2(0, SOLE)
    sprite.scale = Vector2.ONE
    sprite.flip_h = false
    var shade := Polygon2D.new()
    shade.name = "FootShadow"
    shade.color = Color(0.04,0.015,0.07,0.45)
    shade.position = Vector2(0,-1)
    shade.show_behind_parent = true
    var points := PackedVector2Array()
    for i in 20:
        points.append(Vector2.from_angle(i*TAU/20.0)*Vector2(17,3.5))
    shade.polygon = points
    sprite.add_child(shade)

func advance(displacement: Vector2, delta: float, frozen := false) -> void:
    if not sprite:
        return
    var distance := displacement.length()
    if frozen or distance < 0.001:
        phase = 0.0
        sprite.frame = 0
        rest = 0.0 if frozen else fmod(rest+delta,1.6)
        # Anchor the soles as the shoulders settle by a single pixel.
        sprite.scale.y = 63.0/64.0 if rest > 0.68 and rest < 1.32 else 1.0
        return
    rest = 0.0
    sprite.scale = Vector2.ONE
    if absf(displacement.x) > 0.001:
        sprite.flip_h = displacement.x < 0.0
    phase = fmod(phase + distance / STRIDE,1.0)
    sprite.frame = 1 + int(phase*4.0)
