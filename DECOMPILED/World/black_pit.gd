extends Node2D
# The original Black Metal traces are unchanged. Other gigs have independent source-pixel profiles.
const Venues=preload("res://World/venues.gd")
var source_size=Vector2(1536,1024)
var venue="Black Metal"
var labels=[]
var initial=[]
var stage_key=""
static var bypass={}

const SIZE=Vector2(1536,1024)
const NAMES=["Cathedral","West wall","Ice ridge"]
const COLORS=[Color("ffbf49"),Color("ff658f"),Color("47ffe8"),Color("8dbaff"),Color("da9eff"),Color("bdff72"),Color("fff192"),Color("ff8eeb")]
const OUTLINES=[
    [[116,181],[176,149],[331,139],[389,156],[390,190],[347,213],[219,249],[191,245],[122,222]],
    [[209,359],[215,355],[253,354],[259,360],[258,368],[251,371],[213,371],[208,368]],
    [[511,313],[547,303],[695,288],[741,291],[775,308],[766,316],[699,329],[583,333],[534,327]]
]
const WALL=16
const CELL=24
var ground
var hero
var solid=true
var detail=0
var sandbox=false
var outlines=[]
var shapes=[]
var cells=[]
var leased={}
var idle=[]
var history=[]
var time=0.0
var refresh=0.0
var hud
var ink
var note=""
var note_end=0.0
var editing=false
var draft=[]
var dragged=-1
var mouse_start=Vector2.ZERO
var poly_start=PackedVector2Array()
var old_mouse=0
var region=Rect2i()
var relocated=0

static func mount(stage,terrain):
    var wallet=stage.get_node_or_null("/root/Global")
    if not wallet or stage.has_node("BlackPit"): return
    var key=stage.scene_file_path.get_file().get_basename()
    if stage.scene_file_path!="res://World/"+key+".tscn": return
    if key!="level2" and not Venues.DATA.has(key): return
    var data=Venues.DATA.get(key,["Black Metal",SIZE,NAMES,OUTLINES])
    if not terrain.original.texture.get_size().is_equal_approx(data[1]):
        push_warning("R8E "+key+" floor left open. Expected "+str(data[1]))
        return
    var pilot=new()
    pilot.stage_key=key
    pilot.sandbox=OS.is_debug_build() and wallet.career.slot=="Sandbox" and not wallet.career.transient
    pilot.solid=not pilot.sandbox or not bypass.has(key)
    pilot.venue=data[0]
    pilot.source_size=data[1]
    pilot.labels=data[2]
    pilot.initial=traced(data[3])
    if not pilot.sandbox or key!="level2": pilot.detail=0
    pilot.name="BlackPit"
    pilot.ground=terrain
    pilot.hero=stage.get_node_or_null("Player")
    if not pilot.hero:
        pilot.free()
        return
    stage.add_child(pilot)

static func traced(rows=OUTLINES):
    var result=[]
    for row in rows:
        var points=PackedVector2Array()
        for pair in row: points.append(Vector2(pair[0],pair[1]))
        result.append(points)
    return result

func _ready():
    z_index=80
    process_mode=Node.PROCESS_MODE_ALWAYS
    outlines=initial.duplicate(true)
    for i in outlines.size(): shapes.append(ConvexPolygonShape2D.new())
    if not fields(outlines):
        push_warning(venue+" left open because the route is disconnected")
        queue_free()
        return
    bake()
    hero.set_meta("pit",self)
    get_tree().node_added.connect(watch)
    sweep()
    var spawner=get_parent().get_node_or_null("EnemySpawner")
    if spawner: spawner.child_entered_tree.connect(new_enemy)
    if solid and blocked(hero.global_position,18):
        hero.global_position=rescue(hero.global_position,normal)
    update_pool(true)
    if not sandbox:
        set_process_input(false)
        return
    hud=CanvasLayer.new()
    ink=Node2D.new()
    hud.layer=105
    add_child(hud)
    hud.add_child(ink)
    ink.draw.connect(draw_ui)

var wall_bounds:Array[Rect2]=[]
func bake():
    wall_bounds.clear()
    cells.clear()
    for i in outlines.size():
        shapes[i].points=Transform2D.IDENTITY.scaled(ground.scale)*outlines[i]
        var bounds=Rect2(outlines[i][0],Vector2.ZERO)
        for p in outlines[i]: bounds=bounds.expand(p)
        wall_bounds.append(bounds.grow(0.01))
        for y in range(floori(bounds.position.y/CELL),ceili(bounds.end.y/CELL)):
            for x in range(floori(bounds.position.x/CELL),ceili(bounds.end.x/CELL)):
                var pos=Vector2(x,y)*CELL
                if Geometry2D.is_point_in_polygon(pos+Vector2.ONE*CELL/2.0,outlines[i]):
                    cells.append(Rect2(pos*ground.scale,Vector2.ONE*CELL*ground.scale))

func base(tile):
    return ground.origin+Vector2(tile)*ground.period

func local_pixel(world):
    return (world-base(ground.tile_at(world)))/ground.scale

func blocked(world,pad=0.0,polys=outlines):
    var p=local_pixel(world)
    var indexed=is_same(polys,outlines) and wall_bounds.size()==polys.size()
    var radius=pad/maxf(0.000001,minf(absf(ground.scale.x),absf(ground.scale.y)))
    for i in polys.size():
        if indexed and not wall_bounds[i].grow(radius).has_point(p):continue
        var poly=polys[i]
        if Geometry2D.is_point_in_polygon(p,poly): return true
        if pad>0:
            for j in poly.size():
                var q=Geometry2D.get_closest_point_to_segment(p,poly[j-1],poly[j])
                if ((q-p)*ground.scale).length_squared()<=pad*pad: return true
    return false

func actors():
    var list=[hero]
    for e in get_tree().get_nodes_in_group("enemy"):
        if e is Node2D and is_instance_valid(e) and not e.is_queued_for_deletion(): list.append(e)
    return list

func update_pool(force=false):
    var size=get_viewport_rect().size
    var bounds=Rect2(hero.global_position-size*0.75,size*1.5).grow(216)
    var view=get_viewport().get_canvas_transform().affine_inverse()*get_viewport_rect()
    if bounds.intersects(view): bounds=bounds.merge(view.grow(128))
    var lo=Vector2i(ground.tile_at(bounds.position))
    var hi=Vector2i(ground.tile_at(bounds.end))+Vector2i.ONE
    var next=Rect2i(lo,hi-lo)
    if not force and next==region: return
    region=next
    var used={}
    for actor in actors(): used[Vector2i(ground.tile_at(actor.global_position))]=true
    for tile in leased.keys():
        if region.has_point(tile) or used.has(tile): continue
        var old=leased[tile]
        old.collision_layer=0
        leased.erase(tile)
        idle.append(old)
    for y in range(lo.y,hi.y):
        for x in range(lo.x,hi.x):
            var tile=Vector2i(x,y)
            if leased.has(tile): continue
            var body
            if idle.is_empty():
                body=StaticBody2D.new()
                body.collision_mask=0
                body.collision_layer=0
                for i in shapes.size():
                    var shape=CollisionShape2D.new()
                    shape.shape=shapes[i]
                    shape.name=labels[i]
                    body.add_child(shape)
                add_child(body)
            else: body=idle.pop_back()
            body.position=base(tile)
            body.collision_layer=WALL if solid else 0
            leased[tile]=body

func new_enemy(e):
    if e is Node2D: check_spawn.call_deferred(e)

func check_spawn(e):
    if not is_instance_valid(e) or not e.is_inside_tree() or not e.is_in_group("enemy") or e.has_meta("pit_spawn"): return
    e.global_position=spawn_at(e,e.global_position)

const Flow=preload("res://World/horde.gd")
var normal
var heavy
var catches=[]
var saved_loot=0
var fallback_count=0
var traces=[]
var trace_clock=0.0
var routes=0

func fields(polys):
    var small=Flow.new()
    var large=Flow.new()
    small.configure(ground,polys,14)
    large.configure(ground,polys,42)
    if not small.connected or not large.connected: return false
    normal=small
    heavy=large
    return true

func large_actor(e):
    return e.has_meta("case_gate") or e.is_in_group("boss") or e.scene_file_path.ends_with("18.tscn")

func rescue(p:Vector2,field,away=Vector2.ZERO,minimum=0.0) -> Vector2:
    var at=field.nearest(p,away,minimum)
    if at.is_finite(): return at
    fallback_count+=1
    var tile=base(ground.tile_at(p))
    at=tile+field.fixed-ground.origin
    if at.distance_to(away)<minimum: at+=ground.period
    print("R8C fallback ",p," -> ",at)
    return at

func safe_drop(p:Vector2) -> Vector2:
    if not solid or not normal.occupied(normal.cell(p)): return p
    saved_loot+=1
    return rescue(p,normal)

func spawn_at(e,p:Vector2) -> Vector2:
    var field=heavy if large_actor(e) else normal
    var min_dist=120.0 if field==heavy else 60.0
    var bad=field.occupied(field.cell(p)) or p.distance_to(hero.global_position)<min_dist
    var at=p
    if solid and bad:
        # Preserve the distance of an off-screen spawn even if its footprint is blocked.
        at=rescue(p,field,hero.global_position,maxf(min_dist,p.distance_to(hero.global_position)))
        relocated+=1
    if solid:
        var clearance=42.0 if field==heavy else 14.0
        # Verify the final coordinate, even if the route cache reported it safe.
        if blocked(at,clearance):
            var away=hero.global_position
            var minimum=maxf(min_dist,p.distance_to(away))
            var invalid=blocked.bind(clearance)
            at=field.nearest(p,away,minimum,invalid)
            if not at.is_finite():
                # A complete repeat always has a connected clear cell.
                # Search along the outward diagonal to preserve spawn distance.
                var step_out=ground.period*Vector2(1 if p.x>=away.x else -1,1 if p.y>=away.y else -1)
                var corner=base(ground.tile_at(p))+step_out*2
                for i in field.blocked.size():
                    if field.blocked[i]: continue
                    var candidate=corner+field.center(Vector2i(i%field.W,i/field.W))-field.origin
                    if candidate.distance_to(away)>=minimum and not blocked(candidate,clearance):
                        at=candidate
                        break
                if not at.is_finite():
                    push_error("No legal spawn on "+stage_key)
                    at=hero.global_position+step_out*2
            if not bad: relocated+=1
            bad=true
    if sandbox:
        if history.size()>=32: history.pop_front()
        history.append([p,at,bad,time+4.0])
    e.set_meta("pit_spawn",true)
    return at

func watch(node):
    if not node is Node2D or not get_parent().is_ancestor_of(node): return
    if node.has_method("set_initial_velocity") or node.has_method("spawn_drop") or node.is_in_group("container") or node.is_in_group("pickup") or node.scene_file_path.ends_with("breakable_container.tscn") or node.scene_file_path.ends_with("/experience_gem.tscn") or node.get_parent().name=="Loot":
        guard_item.call_deferred(node)

func guard_item(item):
    if not is_instance_valid(item) or item.is_queued_for_deletion() or not item.is_inside_tree(): return
    if "target" in item and is_instance_valid(item.target): return
    if "is_collected" in item and item.is_collected: return
    if "max_fall_y" in item and "velocity" in item and item.global_position.y<item.max_fall_y:
        if not catches.has(item): catches.append(item)
        return
    protect(item)

func protect(item):
    var p=safe_drop(item.global_position)
    if p!=item.global_position:
        item.global_position=p
        if "max_fall_y" in item:
            item.max_fall_y=p.y
            item.velocity=Vector2.ZERO

func landings():
    for i in range(catches.size()-1,-1,-1):
        var item=catches[i]
        if not is_instance_valid(item) or item.is_queued_for_deletion() or item.is_collected or is_instance_valid(item.target):
            catches.remove_at(i)
        elif item.global_position.y>=item.max_fall_y:
            protect(item)
            catches.remove_at(i)

func sweep():
    if not solid: return
    for group in ["pickup","container"]:
        for item in get_tree().get_nodes_in_group(group):
            if get_parent().is_ancestor_of(item): guard_item(item)
    var loot=get_parent().get_node_or_null("Loot")
    if loot:
        for item in loot.get_children():
            if item is Node2D: guard_item(item)
    if "cases" in hero and is_instance_valid(hero.cases):
        for box in hero.cases.drops:
            if is_instance_valid(box): protect(box)
    if "guitars" in hero and is_instance_valid(hero.guitars) and hero.guitars.tape_active:
        hero.guitars.tape=safe_drop(hero.guitars.tape)

func steer(e,direction:Vector2,cache:Dictionary) -> Vector2:
    if not solid: return direction
    var p=e.global_position
    var target=hero.global_position
    var field=heavy if large_actor(e) else normal
    var stuck=false
    for i in e.get_slide_collision_count():
        var other=e.get_slide_collision(i).get_collider()
        if other is StaticBody2D and other.get_parent()==self:
            stuck=true
            break
    # Only a detour waypoint needs replacing on arrival. Direct pursuit
    # already tracks the live hero every tick, including at contact.
    var reached=cache.get("detour",false) and p.distance_squared_to(cache.get("aim",p))<16
    if cache.get("field")!=field or cache.get("until",0.0)<=time or stuck or reached:
        cache.field=field
        cache.until=time+0.12+float(e.get_instance_id()%5)*0.009
        var ray=PhysicsRayQueryParameters2D.create(p,target,WALL)
        var obstacle=not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
        if not obstacle and p.distance_squared_to(target)>900:
            var side=p.direction_to(target).orthogonal()*10
            for offset in [side,-side]:
                ray.from=p+offset
                ray.to=target+offset
                if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
                    obstacle=true
                    break
        cache.detour=obstacle or stuck
        cache.aim=target
        if cache.detour:
            var route=field
            if field==heavy:
                # A shove, a tight pursuit or a player tucked behind cover can
                # put either end outside the wide lanes. Keep the standard
                # path until sight returns to avoid alternating between lanes.
                heavy.ensure(target)
                if time>=cache.get("review",0.0):
                    var distance=p.distance_to(target)
                    if distance>=cache.get("distance",INF)-8: cache.tight=true
                    cache.distance=distance
                    cache.review=time+1.25
                if cache.get("tight",false) or heavy.links[heavy.index(heavy.cell(p))]<=0 or heavy.occupied(heavy.cell(target)):
                    route=normal
                    cache.tight=true
            cache.aim=route.waypoint(p,target)
            if not cache.aim.is_finite(): cache.aim=target
            routes+=1
            if detail==2 and traces.size()<96: traces.append([p,cache.aim])
    if not cache.detour:
        cache.tight=false
        cache.review=0.0
        cache.distance=INF
        return direction
    return p.direction_to(cache.aim)

func say(message):
    note=message
    note_end=time+3.0
    ink.queue_redraw()

func toggle():
    if not solid:
        for actor in actors():
            if blocked(actor.global_position,42 if large_actor(actor) else 12):
                say("Move actors clear first")
                return
        if ground.mode==0: ground.select_mode(2)
    solid=not solid
    if solid: bypass.erase(stage_key)
    else: bypass[stage_key]=true
    if solid: sweep()
    for body in leased.values(): body.collision_layer=WALL if solid else 0
    say("Collision ON" if solid else "Collision OFF")
    queue_redraw()

func _physics_process(dt):
    if not is_instance_valid(hero) or get_tree().paused: return
    time+=dt
    landings()
    trace_clock-=dt
    if trace_clock<=0:
        traces.clear()
        trace_clock=0.25
    update_pool()
    if not sandbox: return
    while not history.is_empty() and history[0][3]<time: history.pop_front()
    refresh-=dt
    if refresh<=0:
        refresh=0.1
        ink.queue_redraw()
        if detail: queue_redraw()

func line_label(canvas,p,msg,color,px=11):
    canvas.draw_string(ThemeDB.fallback_font,p+Vector2(1,1),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color.BLACK)
    canvas.draw_string(ThemeDB.fallback_font,p,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func polygon(canvas,points,tint,alpha):
    canvas.draw_colored_polygon(points,Color(tint,alpha))
    var stroke=points.duplicate()
    stroke.append(points[0])
    canvas.draw_polyline(stroke,Color("100f20"),4,true)
    canvas.draw_polyline(stroke,tint,1.8,true)

func _draw():
    if detail==0: return
    var screen=get_viewport().get_canvas_transform().affine_inverse()*get_viewport_rect()
    for tile in leased:
        var corner=base(tile)
        if not screen.intersects(Rect2(corner,ground.period)): continue
        draw_rect(Rect2(corner,ground.period),Color("fbf699"),false,2)
        draw_set_transform(corner)
        for i in shapes.size():
            var tint=COLORS[i%COLORS.size()] if solid else Color("aba7b7")
            polygon(self,shapes[i].points,tint,0.23 if solid else 0.07)
            line_label(self,shapes[i].points[0]+Vector2(0,-5),labels[i],tint)
        if detail==2:
            for rect in cells: draw_rect(rect,Color("ff5069cc"),false,1)
        draw_set_transform(Vector2.ZERO)
    if detail==2:
        if solid:
            for pair in traces: draw_line(pair[0],pair[1],Color("85ffcbce"),1.8)
        for mark in history:
            draw_arc(mark[0],6,0,TAU,18,Color.RED if mark[2] else Color.GREEN,2)
            if mark[0]!=mark[1]:
                draw_line(mark[0],mark[1],Color.GOLD,2)
                draw_circle(mark[1],4,Color.GREEN)

func atlas():
    var size=get_viewport_rect().size
    var factor=minf((size.x-10)/source_size.x,(size.y-48)/source_size.y)
    return Rect2((size-source_size*factor)/2,source_size*factor)

func draw_ui():
    if not is_instance_valid(hero): return
    var size=get_viewport_rect().size
    if editing:
        var map=atlas()
        ink.draw_rect(Rect2(Vector2.ZERO,size),Color("080917f8"))
        ink.draw_texture_rect(ground.original.texture,map,false)
        var xf=Transform2D.IDENTITY.scaled(map.size/source_size)
        xf.origin=map.position
        for i in draft.size(): polygon(ink,xf*draft[i],COLORS[i%COLORS.size()],0.33)
        ink.draw_circle(xf*local_pixel(hero.global_position),4,Color.WHITE)
        line_label(ink,Vector2(10,16),venue.to_upper()+"  /  Drag    •    R reset    •    Enter apply    •    Esc cancel",Color.GOLD)
        line_label(ink,Vector2(10,size.y-8),note if time<note_end else (labels[dragged] if dragged>=0 else str(labels.size())+" landmarks")+"    •    White dot = player",Color.WHITE)
        return
    if detail==0 and time>=note_end: return
    var p=Vector2(9,size.y-78)
    ink.draw_rect(Rect2(p,Vector2(244,32 if detail==2 else 18)),Color("10091eea"))
    var state="ON" if solid else "OFF"
    line_label(ink,p+Vector2(5,13),note if time<note_end else "K  Walls "+state+"    J  Overlay    L  Map",Color.GOLD)
    if detail==2:
        var q=local_pixel(hero.global_position)
        line_label(ink,p+Vector2(5,27),"Tile %s    px %d,%d    moved %d"%[str(ground.tile_at(hero.global_position)),q.x,q.y,relocated],Color.WHITE,10)
        line_label(ink,Vector2(10,185),"Routes %d    Drops %d    Fallbacks %d"%[routes,saved_loot,fallback_count],Color.WHITE,10)
        var mini=Rect2(9,86,129,86)
        ink.draw_texture_rect(ground.original.texture,mini,false,Color(0.8,0.8,0.8,0.94))
        var xf=Transform2D.IDENTITY.scaled(mini.size/source_size)
        xf.origin=mini.position
        for i in outlines.size(): ink.draw_colored_polygon(xf*outlines[i],COLORS[i%COLORS.size()])
        for mark in history:
            ink.draw_circle(xf*local_pixel(mark[0]),2,Color.RED if mark[2] else Color.GREEN)
        ink.draw_circle(xf*q,3,Color.WHITE)

func open_map():
    draft=outlines.duplicate(true)
    old_mouse=Input.mouse_mode
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    editing=true
    note_end=0
    get_tree().paused=true
    ink.queue_redraw()

func close_map(apply_changes):
    if apply_changes:
        for actor in actors():
            var pad=42 if large_actor(actor) else 12
            if blocked(actor.global_position,pad,draft) and not blocked(actor.global_position,pad):
                say("An actor is in the way. Drag clear or press Esc.")
                return
        if not fields(draft):
            say("That closes a route. Leave wider lanes.")
            return
        outlines=draft
        bake()
        sweep()
    editing=false
    dragged=-1
    Input.mouse_mode=old_mouse
    get_tree().paused=false
    say("Applied for this gig" if apply_changes else "Map closed")
    queue_redraw()

func _input(event):
    if not sandbox: return
    if not editing:
        if get_tree().paused or not event is InputEventKey or not event.pressed or event.echo: return
        match event.keycode:
            KEY_J:
                detail=(detail+1)%3
                note_end=0
                queue_redraw()
                ink.queue_redraw()
            KEY_K: toggle()
            KEY_L: open_map()
            _: return
    else:
        if event is InputEventKey and event.pressed and not event.echo:
            match event.keycode:
                KEY_ESCAPE,KEY_L: close_map(false)
                KEY_ENTER,KEY_KP_ENTER: close_map(true)
                KEY_R:
                    draft=initial.duplicate(true)
                    dragged=-1
                    ink.queue_redraw()
        elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
            dragged=-1
            if event.pressed:
                mouse_start=(event.position-atlas().position)*source_size/atlas().size
                for i in draft.size():
                    if Geometry2D.is_point_in_polygon(mouse_start,draft[i]):
                        dragged=i
                        poly_start=draft[i].duplicate()
                        break
        elif event is InputEventMouseMotion and dragged>=0:
            var delta=(event.position-atlas().position)*source_size/atlas().size-mouse_start
            var moved=Transform2D(0,delta.round())*poly_start
            var safe=true
            for pt in moved:
                if not Rect2(Vector2(18,18),source_size-Vector2(36,36)).has_point(pt): safe=false
            for i in draft.size():
                if i!=dragged and not Geometry2D.intersect_polygons(moved,draft[i]).is_empty(): safe=false
            if safe:
                draft[dragged]=moved
                note_end=0
                ink.queue_redraw()
    get_viewport().set_input_as_handled()

func _exit_tree():
    if editing:
        Input.mouse_mode=old_mouse
        get_tree().paused=false
