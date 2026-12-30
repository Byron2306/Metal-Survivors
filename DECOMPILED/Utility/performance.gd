extends Node
# One controller per run. Only cosmetic systems consume tier.
const NAMES=["Auto","Full","Balanced","Light"]
const FILE="user://metal_graphics.cfg"
static var tier:int=0
var preset:int=0
var elapsed:=0.0
var slow:=0.0
var good:=0
var bad:=0
var changes:=0
var last:int=0
var warm:=1.0
var residence:=[0.0,0.0,0.0]

func _ready():
    name="Soundcheck"
    add_to_group("metal_graphics")
    var cfg=ConfigFile.new()
    var choice=0
    if cfg.load(FILE)==OK:
        var value=cfg.get_value("display","fx",0)
        if typeof(value)==TYPE_INT and value>=0 and value<NAMES.size():choice=value
    select(choice)

func select(choice:int):
    preset=clampi(choice,0,3)
    tier=maxi(0,preset-1)
    elapsed=0.0
    slow=0.0
    good=0
    bad=0
    last=0
    warm=1.0

func cycle():
    select((preset+1)%NAMES.size())
    var cfg=ConfigFile.new()
    cfg.set_value("display","fx",preset)
    if cfg.save(FILE)!=OK:push_warning("Could not save graphics preset")

func _process(_dt):
    var now=Time.get_ticks_usec()
    var span=(now-last)*0.000001
    last=now
    if span>0.25 or span<=0.0:return
    sample(span)

func sample(span:float):
    residence[tier]+=span
    if preset!=0:return
    if warm>0.0:
        warm-=span
        return
    elapsed+=span
    if span>0.019:slow+=span
    if elapsed<0.5:return
    var ratio=slow/elapsed
    elapsed=0.0
    slow=0.0
    bad=bad+1 if ratio>0.24 else 0
    good=good+1 if ratio<0.055 else 0
    if bad>=2 and tier<2:
        tier+=1
    elif good>=12 and tier>0:
        tier-=1
    else:return
    changes+=1
    good=0
    bad=0
    warm=0.5
