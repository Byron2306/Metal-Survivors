extends RefCounted

const REGULAR = 12
const TOTAL = 24
var live := 0
var regular := 0
var peak := 0
var rejected := 0

static func ledger(actor: Node):
    var tree := actor.get_tree()
    var stage := tree.get_first_node_in_group("enemy_spawner")
    if not stage:stage=tree.current_scene
    if not stage:stage=tree.root
    if not stage.has_meta("r14_fire"):
        stage.set_meta("r14_fire",new())
    return stage.get_meta("r14_fire")

func room(common: bool) -> int:
    return mini(TOTAL-live,REGULAR-regular) if common else TOTAL-live

func reserve(common: bool) -> bool:
    if room(common)<=0:
        rejected+=1
        return false
    live+=1
    if common:regular+=1
    peak=maxi(peak,live)
    return true

func release(common: bool) -> void:
    live-=1
    if common:regular-=1

# Reserve before deferred parenting. No hidden colliders or waiting volleys.
static func launch(actor: Node, scene: PackedScene, common:=false) -> Node:
    var counter=ledger(actor)
    if not counter.reserve(common):return null
    var shot=scene.instantiate()
    if not shot:
        counter.release(common)
        return null
    shot.tree_exited.connect(counter.release.bind(common),CONNECT_ONE_SHOT)
    return shot
