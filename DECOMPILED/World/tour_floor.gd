extends Sprite2D

# The world-space lattice is the single source of truth for the art and future footprints.
const ROUTES=preload("res://Career/progression.gd")
const TARGET="ParallaxBackground/ParallaxLayer/Sprite2D"
const BAND=14
var original:Sprite2D
var origin:Vector2
var period:Vector2
var mode=2
var smooth_tile:Texture2D
var last_cell=Vector2.INF
var last_grid=Vector2.ZERO

# Standalone R8B hook, leaving other careers and gigs on their original renderer.
static func pilot(stage):
    if not OS.is_debug_build() or stage==null or stage.scene_file_path!="res://World/level2.tscn": return
    var wallet=stage.get_node_or_null("/root/Global")
    if wallet and wallet.career.slot=="Sandbox" and not wallet.career.transient:
        install(stage)

static func install(stage):
    if not stage or stage.scene_file_path.get_file().get_basename() not in ROUTES.stops(): return
    # EnemySpawner enters ready while its parent is still adding children.
    if not stage.is_node_ready():
        stage.ready.connect(func(): mount(stage),CONNECT_ONE_SHOT)
        return
    mount(stage)

static func mount(stage):
    var src=stage.get_node_or_null(TARGET) as Sprite2D
    if not src or not src.visible or src.centered or not src.texture or stage.has_node("TourFloor"): return
    var floor_sprite=new()
    if not floor_sprite.prepare(src):
        floor_sprite.free()
        return
    floor_sprite.name="TourFloor"
    stage.add_child(floor_sprite)
    if stage.scene_file_path=="res://World/level2.tscn" and OS.is_debug_build():
        preload("res://World/black_pit.gd").mount(stage,floor_sprite)

static func blend(image:Image,band:int):
    # Pair opposite strips. A separable second pass makes all four corners agree.
    var w=image.get_width()
    var h=image.get_height()
    var count=mini(band,mini(w,h)/4)
    for i in count:
        var alpha=0.5*(1.0-smoothstep(0.0,float(count),float(i)))
        var other=w-1-i
        for y in h:
            var a=image.get_pixel(i,y)
            var b=image.get_pixel(other,y)
            image.set_pixel(i,y,a.lerp(b,alpha))
            image.set_pixel(other,y,b.lerp(a,alpha) if i else image.get_pixel(i,y))
    for i in count:
        var alpha=0.5*(1.0-smoothstep(0.0,float(count),float(i)))
        var other=h-1-i
        for x in w:
            var a=image.get_pixel(x,i)
            var b=image.get_pixel(x,other)
            image.set_pixel(x,i,a.lerp(b,alpha))
            image.set_pixel(x,other,b.lerp(a,alpha) if i else image.get_pixel(x,i))

static func polished(tex:Texture2D):
    var im=tex.get_image()
    if not im or im.is_empty(): return null
    im=im.duplicate()
    if im.is_compressed() and im.decompress()!=OK: return null
    im.clear_mipmaps()
    im.convert(Image.FORMAT_RGBA8)
    blend(im,BAND)
    if im.generate_mipmaps()!=OK: return null
    return im

func prepare(src:Sprite2D):
    var im=polished(src.texture)
    if im==null or src.scale.x<=0 or src.scale.y<=0: return false
    original=src
    smooth_tile=ImageTexture.create_from_image(im)
    centered=false
    origin=src.position
    scale=src.scale
    period=src.texture.get_size()*scale
    z_index=-100
    region_enabled=true
    texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
    return true

func _ready():
    select_mode(2)
    _process(0.0)

func select_mode(n):
    if n==0 and get_parent() and get_parent().has_node("BlackPit") and get_parent().get_node("BlackPit").solid: n=1
    mode=n
    original.visible=n==0
    visible=n!=0
    texture=original.texture if n==1 else smooth_tile
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if n==2 else CanvasItem.TEXTURE_FILTER_LINEAR
    last_cell=Vector2.INF

func _unhandled_key_input(event):
    if OS.is_debug_build() and event.pressed and not event.echo and event.keycode==KEY_F8:
        select_mode((mode+1)%3)
        print("R8A floor / ",["original","aligned","blended"][mode])
        get_viewport().set_input_as_handled()

func tile_at(point:Vector2) -> Vector2:
    return ((point-origin)/period).floor()

func fit_bounds(bounds:Rect2):
    var cell=tile_at(bounds.position)-Vector2.ONE
    var grid=(bounds.size/period).ceil()+Vector2(3,3)
    if cell==last_cell and grid==last_grid: return
    last_cell=cell
    last_grid=grid
    position=origin+cell*period
    region_rect=Rect2(Vector2.ZERO,grid*texture.get_size())

func _process(_dt):
    if visible:
        fit_bounds(get_viewport().get_canvas_transform().affine_inverse()*get_viewport_rect())

func _exit_tree():
    if is_instance_valid(original): original.visible=true
