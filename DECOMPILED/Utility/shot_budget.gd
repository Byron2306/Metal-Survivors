extends RefCounted

# Per run. Persistent equipment, enemy attacks and the evolution FX pool are separate.
const LIMIT := 64
# Maximum concurrent instances and emergency lifetime in unpaused game seconds.
const RULES := {
    "corpse_rain":[12, 4.5], "mosh_projectile":[12, 8.0], "beer":[10, 5.0],
    "ice_spear":[16, 5.0], "razor_pick":[12, 4.0], "bass":[10, 4.0],
    "treble":[10, 4.0], "tornado":[6, 8.0], "bone_smash":[8, 4.0],
    "ice_spikes":[8, 10.0], "galdr_zone":[8, 12.0], "amp_wave":[5, 10.0],
    "rebellion":[4, 6.0], "bomb_banger":[6, 12.0]
}
var live := {}
var counts := {}
var clock := 0.0
var next_check := 0.0
var rejected := 0
var expired := 0

static func admit(shot: Node2D, kind: String) -> bool:
    var hero := shot.get_tree().get_first_node_in_group("player")
    if not hero or not ("shot_budget" in hero):
        return true
    return hero.shot_budget.track(shot, kind)

func available(kind: String) -> int:
    return mini(LIMIT - live.size(), RULES[kind][0] - counts.get(kind,0))

func track(shot: Node2D, kind: String) -> bool:
    var rule: Array = RULES[kind]
    if available(kind) <= 0:
        rejected += 1
        shot.hide()
        shot.process_mode = Node.PROCESS_MODE_DISABLED
        shot.queue_free()
        return false
    live[shot] = [kind, clock + rule[1]]
    counts[kind] = counts.get(kind,0) + 1
    shot.tree_exiting.connect(release.bind(shot,kind), CONNECT_ONE_SHOT)
    return true

func release(shot: Node2D, kind: String) -> void:
    if live.erase(shot):
        counts[kind] -= 1

func advance(delta: float, view: Viewport) -> void:
    clock += delta
    if clock < next_check or live.is_empty():
        return
    next_check = clock + 0.1
    var bounds := view.get_canvas_transform().affine_inverse() * view.get_visible_rect()
    var padded := bounds.grow(112.0)
    for shot in live:
        var row: Array = live[shot]
        var at: Vector2 = shot.global_position
        var outside := not padded.has_point(at)
        # Beer has a high arc and can return from above. Placed traps stay behind.
        if row[0] == "beer":
            outside = at.x < padded.position.x or at.x > padded.end.x or at.y > padded.end.y
        elif row[0] not in ["corpse_rain","treble","bass","razor_pick","ice_spear","tornado"]:
            outside = false
        if (outside or clock >= row[1]) and not shot.is_queued_for_deletion():
            expired += 1
            if row[0] == "galdr_zone":
                shot._on_lifetime_timer_timeout()
            else:
                shot.queue_free()
