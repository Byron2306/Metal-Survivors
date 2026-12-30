extends Sprite2D

# The world-space lattice is the single source of truth for the art and future footprints.
const ROUTES=preload("res://Career/progression.gd")
const TARGET="ParallaxBackground/ParallaxLayer/Sprite2D"
const BAND=14
var original:Sprite2D
var origin:Vector2
var period:Vector2
var mode=2
static var prefer_remaster=true
var remaster:Texture2D
var detail:Sprite2D

func load_remaster(stop:String):
    if original.texture.get_size()!=Vector2(1536,1024): return
    var path="res://World/remaster_"+stop+".webp"
    if stop in ["level3","level5"] and FileAccess.file_exists(path+".hq"):
        path+=".hq"
    if not FileAccess.file_exists(path): return
    var im=Image.new()
    if im.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))!=OK: return
    if im.get_size()!=Vector2i(1536,1024): return
    im.convert(Image.FORMAT_RGBA8)
    # The cemetery has branch tips at the north-west boundary. Feather
    # into bare cobbles from the opposite edge without duplicating the tips.
    if stop=="level4":
        for d in 10:
            var mix_amount=1.0-smoothstep(0.0,10.0,float(d))
            for x in 840:
                if x<250 or x>620:
                    im.set_pixel(x,d,im.get_pixel(x,d).lerp(im.get_pixel(x,1023-d),mix_amount))
            for y in 135:
                im.set_pixel(d,y,im.get_pixel(d,y).lerp(im.get_pixel(1535-d,y),mix_amount))
    var factor = 2 if stop in ["level2","level3","level5"] else 1
    if factor==2:
        im.resize(3072,2048,Image.INTERPOLATE_LANCZOS)
    blend(im,6 if stop=="level10" else BAND*factor)
    if im.generate_mipmaps()==OK:
        remaster=ImageTexture.create_from_image(im)

var smooth_tile:Texture2D
var last_cell=Vector2.INF
var last_grid=Vector2.ZERO

# Both historical spawner hooks now use the same regular tour floor.
static func pilot(stage):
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
    floor_sprite.load_remaster(stage.scene_file_path.get_file().get_basename())
    floor_sprite.name="TourFloor"
    stage.add_child(floor_sprite)
    if stage.has_node("Player"):
        preload("res://World/black_pit.gd").mount(stage,floor_sprite)
        preload("res://World/living.gd").install(stage,floor_sprite)
        preload("res://World/chapel_depth.gd").install(stage,floor_sprite)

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
    texture=original.texture if n==1 else (remaster if remaster and prefer_remaster else smooth_tile)
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if n==2 else CanvasItem.TEXTURE_FILTER_LINEAR
    if detail: detail.visible=false
    if texture==remaster and texture.get_width()==3072:
        if not detail:
            detail=Sprite2D.new()
            detail.centered=false
            detail.region_enabled=true
            detail.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
            detail.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
            detail.scale=Vector2(0.5,0.5)
            detail.texture=remaster
            add_child(detail)
        detail.visible=true
        texture=null
    last_cell=Vector2.INF

func _unhandled_key_input(event):
    if event.pressed and not event.echo and event.keycode==KEY_F9:
        if remaster:
            prefer_remaster=not prefer_remaster
            select_mode(2)
            print("R12 / ", "Remastered" if prefer_remaster else "Classic")
        else:
            print("R12 / Classic only on this stage")
        get_viewport().set_input_as_handled()
        return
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
    region_rect=Rect2(Vector2.ZERO,grid*original.texture.get_size())
    if detail and detail.visible:
        detail.region_rect=Rect2(Vector2.ZERO,grid*remaster.get_size())

func _process(_dt):
    if visible:
        fit_bounds(get_viewport().get_canvas_transform().affine_inverse()*get_viewport_rect())

func _exit_tree():
    if is_instance_valid(original): original.visible=true
