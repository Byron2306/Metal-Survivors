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
# Each 288x272 cell occupies the same world space as the original 72x68.
const ART_SCALE := Vector2(0.25, 0.25)
const MAX_CYCLES := 2.125
const BASE_SPEED := 60.0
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
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    sprite.centered = true
    sprite.offset = Vector2(0, -136)
    sprite.position = Vector2(0, SOLE)
    sprite.scale = ART_SCALE
    sprite.flip_h = false
    var shade := Polygon2D.new()
    shade.name = "FootShadow"
    shade.color = Color(0.04,0.015,0.07,0.45)
    shade.position = Vector2(0,-4)
    shade.scale = Vector2(4,4)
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
        sprite.scale.y = ART_SCALE.y * (1.0 - (1.0 - cos(rest * TAU / 1.6)) / 128.0)
        return
    rest = 0.0
    sprite.scale = ART_SCALE
    if absf(displacement.x) > 0.001:
        sprite.flip_h = displacement.x < 0.0
    # At 60 px/s keep the familiar gait. Speed bonuses lengthen each
    # stride, so the four poses stay readable even at maximum speed.
    var base_distance := minf(distance, BASE_SPEED * delta)
    var cycles := base_distance / 36.0 + (distance - base_distance) / 160.0
    phase = fmod(phase + minf(cycles, MAX_CYCLES * delta), 1.0)
    sprite.frame = 1 + int(phase*4.0)
