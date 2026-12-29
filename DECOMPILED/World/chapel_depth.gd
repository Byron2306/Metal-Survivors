extends Node
# Skyline traces at half native size. Each x column stores the frontmost edge
# of its own facade. No collision changes or extra world sprites.
const Crew=preload("res://Career/band.gd")
const ROOFS=[
[58,107,58,78,64,49,69,76,79,67,86,63,91,32,96,52,101,40,105,51,113,16,118,36,123,19,127,34,133,10,139,35,143,23,148,38,153,32,157,15,163,41,164,57,171,55,175,39,178,54,182,31,186,56,193,49,197,68,196,93,175,105,109,125,95,122],
[104,185,106,173,109,179,124,179,126,174,130,185],
[462,96,464,67,470,52,477,67,483,62,489,26,495,50,499,32,504,14,511,38,516,19,520,47,529,40,532,22,538,55,543,76,549,57,554,74,562,52,569,77,568,100,527,119],
[604,113,611,84,616,60,622,89,626,82,628,55,636,42,640,54,648,22,658,56,659,75,663,47,673,27,684,50,682,74,689,62,695,42,703,70,707,95,714,76,719,100,729,73,739,104,738,131,700,145,662,126,632,130],
[78,242,91,193,109,200,118,198,128,218,124,246,100,255],
[514,182,518,155,524,167,540,153,548,153,557,136,566,133,575,150,582,148,585,177,550,192],
[131,317,133,292,139,301,156,290,181,292,191,281,196,298,200,291,206,312,171,326],
[573,259,578,224,584,204,591,222,597,211,604,216,611,202,620,215,632,226,642,235,649,222,661,211,674,223,678,242,684,233,696,241,702,256,711,252,731,276,726,285,694,270,682,285,642,278,605,259],
[484,372,487,342,494,327,500,343,515,341,523,324,530,329,539,315,548,311,558,319,566,333,580,335,589,345,598,351,615,342,631,345,647,362,661,352,668,378,682,376,690,398,682,426,642,432,633,407,594,399,563,389,537,392],
[557,428,567,415,575,402,584,409,601,404,613,419,603,435,581,440],
[403,470,408,446,415,453,442,438,449,426,459,430,469,453,473,441,476,466,438,480],
[293,428,297,407,307,418,321,409,332,409,341,432,317,438],
[55,406,59,359,66,322,74,367,79,366,84,344,91,364,106,359,119,382,124,390,131,376,135,394,144,364,150,396,160,391,165,408,183,418,186,443,151,428,115,426,76,416],
[20,151,24,154,25,161,22,175,19,180,17,174],
[255,407,258,393,253,383,243,376,251,377,262,385,274,374,269,388,266,399,273,412,257,412],
[715,353,718,335,707,322,719,328,725,333,738,319,729,338,730,359,718,360]
]
const EXTRA="""
uniform sampler2D facade : filter_nearest, repeat_enable;
uniform vec2 tile_origin;
uniform vec2 tile_period;
uniform float anchor_y;
uniform bool live = true;
varying vec2 floor_uv;
void vertex() {
    floor_uv=((MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy-tile_origin)/tile_period;
}
"""
const VEIL="""
    if (live && COLOR.a>0.001) {
        float depth=texture(facade,fract(floor_uv)).r;
        float front=depth+floor(floor_uv.y);
        if(depth>0.0 && anchor_y<front) {
            vec2 dx=vec2(TEXTURE_PIXEL_SIZE.x*4.0,0.0);
            vec2 dy=vec2(0.0,TEXTURE_PIXEL_SIZE.y*4.0);
            float edge=min(min(texture(TEXTURE,UV+dx).a,texture(TEXTURE,UV-dx).a),
                           min(texture(TEXTURE,UV+dy).a,texture(TEXTURE,UV-dy).a));
            float rim=1.0-smoothstep(0.05,0.7,edge);
            COLOR.rgb=mix(vec3(0.23,0.61,0.82),vec3(0.66,0.96,1.0),rim);
            COLOR.a*=0.24+rim*0.65;
        }
    }
}
"""
static var mask:Texture2D
static var pixels:Image
var floor_node
var hero
var sprite
var previous
var mat
var enabled=true
var shadow
var shadow_color

static func bake():
    var im=Image.create(768,512,false,Image.FORMAT_R8)
    im.fill(Color.BLACK)
    for row in ROOFS:
        var pts=PackedVector2Array()
        var bounds=Rect2(row[0],row[1],0,0)
        for k in range(0,row.size(),2):
            var q=Vector2(row[k],row[k+1])
            bounds=bounds.expand(q)
            pts.append(q)
        for x in range(int(bounds.position.x),int(bounds.end.x)):
            var ys=[]
            for j in pts.size():
                var a=pts[j-1]
                var b=pts[j]
                if (a.x>x+0.5)!=(b.x>x+0.5):
                    ys.append(roundi(lerpf(a.y,b.y,(x+0.5-a.x)/(b.x-a.x))))
            ys.sort()
            for k in range(0,ys.size(),2):
                if ys[k+1]>ys[k]:
                    im.fill_rect(Rect2i(x,ys[k],1,ys[k+1]-ys[k]),Color(ys[k+1]/512.0,0,0))
    return im

static func install(stage,board):
    if stage.scene_file_path!="res://World/level2.tscn" or board.original.texture.get_size()!=Vector2(1536,1024): return
    var target=stage.get_node_or_null("Player/Sprite2D")
    if not target is Sprite2D or stage.has_node("ChapelDepth"): return
    var fx=new()
    fx.name="ChapelDepth"
    fx.floor_node=board
    fx.hero=stage.get_node("Player")
    fx.sprite=target
    stage.add_child(fx)

func _ready():
    previous=sprite.material
    if previous and (not previous is ShaderMaterial or not previous.shader or previous.shader.code!=Crew.SHADER):
        set_process(false)
        return
    if mask==null:
        pixels=bake()
        mask=ImageTexture.create_from_image(pixels)
    mat=ShaderMaterial.new()
    mat.shader=Shader.new()
    var code=Crew.SHADER.replace("void fragment()",EXTRA+"void fragment()").replace("if(look>2.5)","if(look<0.5){tint=src.rgb;}else if(look>2.5)")
    mat.shader.code=code.left(code.rfind("}"))+VEIL
    if previous:
        for key in ["ink","look"]: mat.set_shader_parameter(key,previous.get_shader_parameter(key))
    mat.set_shader_parameter("facade",mask)
    mat.set_shader_parameter("tile_origin",floor_node.get_parent().to_global(floor_node.origin))
    mat.set_shader_parameter("tile_period",floor_node.period*floor_node.get_parent().global_scale)
    sprite.material=mat
    shadow=sprite.get_node_or_null("FootShadow")
    if shadow: shadow_color=shadow.modulate
    _process(0)

func _process(_delta):
    if not is_instance_valid(hero) or not is_instance_valid(sprite) or not is_instance_valid(floor_node):
        set_process(false)
        return
    var anchor=(hero.position.y-floor_node.origin.y)/floor_node.period.y
    mat.set_shader_parameter("anchor_y",anchor)
    mat.set_shader_parameter("live",enabled and floor_node.visible)
    if is_instance_valid(shadow):
        var uv=(shadow.global_position-floor_node.get_parent().to_global(floor_node.origin))/(floor_node.period*floor_node.get_parent().global_scale)
        var edge=pixels.get_pixelv(Vector2i(uv.posmod(1.0)*Vector2(768,512))).r
        var hide=enabled and floor_node.visible and edge>0 and anchor<floorf(uv.y)+edge
        shadow.modulate=Color(shadow_color,0.0) if hide else shadow_color

func _unhandled_key_input(e):
    if mat and e.pressed and not e.echo and e.keycode==KEY_F4:
        enabled=not enabled
        get_viewport().set_input_as_handled()

func _exit_tree():
    if is_instance_valid(shadow): shadow.modulate=shadow_color
    if mat and is_instance_valid(sprite) and sprite.material==mat: sprite.material=previous
