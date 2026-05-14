




class_name SpecialWaveEvent

const EnemyMovement = preload("res://Utility/enemy_movement.gd")


enum MetalGenre{
    DEATH, 
    BLACK, 
    THRASH, 
    DOOM, 
    POWER, 
    VIKING, 
    FOLK, 
    PROG, 
    INDUS, 
    GLAM, 
    NU, 
    GENERIC
}

enum EventType{

    SURROUND, 
    RUSH_WAVE, 
    ELITE_MINIBOSS, 
    PINCER, 
    SPIRAL_SPAWN, 
    GAUNTLET, 


    MOSH_PIT, 
    WALL_OF_DEATH, 
    BLAST_BEAT, 
    FROSTBITE, 
    FUNERAL_MARCH, 
    SHIELD_WALL, 
    CIRCLE_PIT, 
    STAGE_DIVE, 
    BREAKDOWN, 
    MACHINE_SURGE, 
}


static func detect_genre(enemy_scenes: Array) -> MetalGenre:
    for scene in enemy_scenes:
        if scene is PackedScene:
            var path: String = scene.resource_path.to_lower()
            if "death" in path: return MetalGenre.DEATH
            if "black" in path: return MetalGenre.BLACK
            if "doom" in path: return MetalGenre.DOOM
            if "power" in path: return MetalGenre.POWER
            if "viking" in path: return MetalGenre.VIKING
            if "folk" in path: return MetalGenre.FOLK
            if "prog" in path: return MetalGenre.PROG
            if "indus" in path: return MetalGenre.INDUS
            if "glam" in path: return MetalGenre.GLAM
            if "/nu" in path: return MetalGenre.NU
            if "enemy" in path: return MetalGenre.THRASH
    return MetalGenre.GENERIC


static func should_trigger_event(game_time: int, last_event_time: int) -> bool:

    if game_time - last_event_time < 60:
        return false


    if game_time % 180 == 0 and game_time > 0:
        return true


    var chance: float = 0.005 + (float(game_time) / 1200.0) * 0.01
    return randf() < chance


static func get_event_type(game_time: int, genre: MetalGenre) -> EventType:
    var available: Array[EventType] = [EventType.SURROUND, EventType.RUSH_WAVE]


    if game_time >= 300:
        available.append(EventType.PINCER)
    if game_time >= 480:
        available.append(EventType.ELITE_MINIBOSS)
    if game_time >= 600:
        available.append(EventType.SPIRAL_SPAWN)
    if game_time >= 900:
        available.append(EventType.GAUNTLET)


    match genre:
        MetalGenre.THRASH:
            available.append(EventType.MOSH_PIT)
            if game_time >= 240:
                available.append(EventType.CIRCLE_PIT)
        MetalGenre.POWER:
            available.append(EventType.WALL_OF_DEATH)
        MetalGenre.DEATH:
            available.append(EventType.BLAST_BEAT)
        MetalGenre.BLACK:
            available.append(EventType.FROSTBITE)
        MetalGenre.DOOM:
            available.append(EventType.FUNERAL_MARCH)
        MetalGenre.VIKING:
            available.append(EventType.SHIELD_WALL)
        MetalGenre.GLAM:
            available.append(EventType.STAGE_DIVE)
        MetalGenre.NU:
            available.append(EventType.BREAKDOWN)
        MetalGenre.INDUS:
            available.append(EventType.MACHINE_SURGE)

    return available[randi() % available.size()]


static func execute_event(event_type: EventType, player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []

    match event_type:

        EventType.SURROUND:
            spawns = _spawn_surround(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.RUSH_WAVE:
            spawns = _spawn_rush_wave(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.ELITE_MINIBOSS:
            spawns = _spawn_elite_miniboss(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.PINCER:
            spawns = _spawn_pincer(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.SPIRAL_SPAWN:
            spawns = _spawn_spiral(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.GAUNTLET:
            spawns = _spawn_gauntlet(player_pos, enemy_scenes, game_time, viewport_size)

        EventType.MOSH_PIT:
            spawns = _spawn_mosh_pit(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.WALL_OF_DEATH:
            spawns = _spawn_wall_of_death(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.BLAST_BEAT:
            spawns = _spawn_blast_beat(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.FROSTBITE:
            spawns = _spawn_frostbite(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.FUNERAL_MARCH:
            spawns = _spawn_funeral_march(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.SHIELD_WALL:
            spawns = _spawn_shield_wall(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.CIRCLE_PIT:
            spawns = _spawn_circle_pit(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.STAGE_DIVE:
            spawns = _spawn_stage_dive(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.BREAKDOWN:
            spawns = _spawn_breakdown(player_pos, enemy_scenes, game_time, viewport_size)
        EventType.MACHINE_SURGE:
            spawns = _spawn_machine_surge(player_pos, enemy_scenes, game_time, viewport_size)

    return spawns






static func _spawn_surround(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemy_count: int = 12 + int(game_time / 200.0) * 4

    var radius: float = minf(viewport_size.x, viewport_size.y) * 0.35

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns

    for i in range(enemy_count):
        var angle: float = (float(i) / float(enemy_count)) * TAU
        var spawn_pos: Vector2 = player_pos + Vector2(cos(angle), sin(angle)) * radius
        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": EnemyMovement.Pattern.DIRECT, 
            "hp_mult": 2.0, 
            "speed_mult": 0.8, 
        })

    return spawns


static func _spawn_rush_wave(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemy_count: int = 8 + int(game_time / 300.0) * 3

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns

    var direction: Vector2 = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT].pick_random()

    var spawn_distance: float = minf(viewport_size.x, viewport_size.y) * 0.4
    var base_pos: Vector2 = player_pos + direction * spawn_distance
    var perp: Vector2 = Vector2( - direction.y, direction.x)
    var spread: float = viewport_size.x * 0.5

    for i in range(enemy_count):
        var offset: float = (float(i) - float(enemy_count) / 2.0) * (spread / float(enemy_count))
        var spawn_pos: Vector2 = base_pos + perp * offset
        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": EnemyMovement.Pattern.CHARGE, 
            "hp_mult": 1.5, 
            "speed_mult": 2.0, 
        })

    return spawns


static func _spawn_elite_miniboss(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns


    var spawn_distance: float = minf(viewport_size.x, viewport_size.y) * 0.35
    var angle: float = randf() * TAU
    var elite_pos: Vector2 = player_pos + Vector2(cos(angle), sin(angle)) * spawn_distance

    spawns.append({
        "scene": scene, 
        "position": elite_pos, 
        "pattern": EnemyMovement.Pattern.CHARGE, 
        "hp_mult": 8.0 + (float(game_time) / 300.0), 
        "speed_mult": 1.0, 
        "damage_mult": 2.5, 
        "scale_mult": 1.6, 
        "exp_mult": 3.0
    })

    var escort_count: int = 4 + int(game_time / 400.0) * 2
    for i in range(escort_count):
        var escort_angle: float = angle + (float(i) - float(escort_count) / 2.0) * 0.3
        var escort_dist: float = spawn_distance * 0.85
        var escort_pos: Vector2 = player_pos + Vector2(cos(escort_angle), sin(escort_angle)) * escort_dist
        spawns.append({
            "scene": scene, 
            "position": escort_pos, 
            "pattern": EnemyMovement.Pattern.FLANKING, 
            "hp_mult": 2.0, 
            "speed_mult": 1.2, 
        })

    return spawns


static func _spawn_pincer(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemies_per_side: int = 6 + int(game_time / 300.0) * 2

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns

    var horizontal: bool = randf() > 0.5

    var spawn_distance: float = minf(viewport_size.x, viewport_size.y) * 0.35

    for side in [-1.0, 1.0]:
        var base_dir: Vector2 = Vector2(side, 0) if horizontal else Vector2(0, side)
        var perp_spread: Vector2 = Vector2(0, 1) if horizontal else Vector2(1, 0)
        var base_pos: Vector2 = player_pos + base_dir * spawn_distance

        for i in range(enemies_per_side):
            var offset: float = (float(i) - float(enemies_per_side) / 2.0) * 50.0
            var spawn_pos: Vector2 = base_pos + perp_spread * offset
            spawns.append({
                "scene": scene, 
                "position": spawn_pos, 
                "pattern": EnemyMovement.Pattern.FLANKING, 
                "hp_mult": 2.0, 
                "speed_mult": 1.3, 
            })

    return spawns


static func _spawn_spiral(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemy_count: int = 15 + int(game_time / 200.0) * 3

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns


    var base_radius: float = minf(viewport_size.x, viewport_size.y) * 0.3
    var spiral_turns: float = 1.5

    for i in range(enemy_count):
        var t: float = float(i) / float(enemy_count)
        var angle: float = t * spiral_turns * TAU
        var radius: float = base_radius * (0.4 + t * 0.6)
        var spawn_pos: Vector2 = player_pos + Vector2(cos(angle), sin(angle)) * radius
        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": EnemyMovement.Pattern.SPIRAL, 
            "hp_mult": 1.5, 
            "speed_mult": 1.1, 
        })

    return spawns


static func _spawn_gauntlet(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemy_count: int = 20 + int(game_time / 150.0) * 5

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns

    for i in range(enemy_count):
        var angle: float = randf() * TAU
        var distance: float = maxf(viewport_size.x, viewport_size.y) * randf_range(0.5, 0.8)
        var spawn_pos: Vector2 = player_pos + Vector2(cos(angle), sin(angle)) * distance

        var patterns: Array = [
            EnemyMovement.Pattern.DIRECT, 
            EnemyMovement.Pattern.ZIGZAG, 
            EnemyMovement.Pattern.CHARGE
        ]
        var pattern: int = patterns.pick_random()

        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": pattern, 
            "hp_mult": 0.7, 
            "speed_mult": randf_range(1.0, 1.5), 
        })

    return spawns






static func _spawn_mosh_pit(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemy_count: int = 16 + int(game_time / 200.0) * 4

    var radius: float = minf(viewport_size.x, viewport_size.y) * 0.25

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns


    for i in range(enemy_count):
        var angle: float = (float(i) / float(enemy_count)) * TAU + randf_range(-0.3, 0.3)
        var dist: float = radius * randf_range(0.8, 1.2)
        var spawn_pos: Vector2 = player_pos + Vector2(cos(angle), sin(angle)) * dist
        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": EnemyMovement.Pattern.SWARM, 
            "hp_mult": 1.8, 
            "speed_mult": 1.4, 
        })

    return spawns


static func _spawn_circle_pit(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemy_count: int = 12 + int(game_time / 250.0) * 3

    var radius: float = minf(viewport_size.x, viewport_size.y) * 0.3

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns

    for i in range(enemy_count):
        var angle: float = (float(i) / float(enemy_count)) * TAU
        var spawn_pos: Vector2 = player_pos + Vector2(cos(angle), sin(angle)) * radius
        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": EnemyMovement.Pattern.ORBIT, 
            "hp_mult": 1.8, 
            "speed_mult": 1.3, 
        })

    return spawns


static func _spawn_wall_of_death(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemies_per_wall: int = 10 + int(game_time / 200.0) * 3

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns


    var spawn_distance: float = minf(viewport_size.x, viewport_size.y) * 0.4
    var wall_height: float = viewport_size.y * 0.6


    for i in range(enemies_per_wall):
        var y_offset: float = (float(i) - float(enemies_per_wall) / 2.0) * (wall_height / float(enemies_per_wall))
        var spawn_pos: Vector2 = player_pos + Vector2( - spawn_distance, y_offset)
        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": EnemyMovement.Pattern.CHARGE, 
            "hp_mult": 2.0, 
            "speed_mult": 2.2, 
            "damage_mult": 1.5, 
        })


    for i in range(enemies_per_wall):
        var y_offset: float = (float(i) - float(enemies_per_wall) / 2.0) * (wall_height / float(enemies_per_wall))
        var spawn_pos: Vector2 = player_pos + Vector2(spawn_distance, y_offset)
        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": EnemyMovement.Pattern.CHARGE, 
            "hp_mult": 1.3, 
            "speed_mult": 2.0, 
            "damage_mult": 1.5, 
        })

    return spawns


static func _spawn_blast_beat(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var waves: int = 4
    var enemies_per_wave: int = 6 + int(game_time / 300.0) * 2

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns


    var base_distance: float = minf(viewport_size.x, viewport_size.y) * 0.35

    for wave in range(waves):
        var wave_angle_offset: float = float(wave) * (TAU / float(waves * 2))
        for i in range(enemies_per_wave):
            var angle: float = wave_angle_offset + (float(i) / float(enemies_per_wave)) * TAU
            var dist: float = base_distance + float(wave) * 30.0
            var spawn_pos: Vector2 = player_pos + Vector2(cos(angle), sin(angle)) * dist
            spawns.append({
                "scene": scene, 
                "position": spawn_pos, 
                "pattern": EnemyMovement.Pattern.CHARGE, 
                "hp_mult": 1.3, 
                "speed_mult": 1.8 + float(wave) * 0.2, 
                "damage_mult": 1.2, 
            })

    return spawns


static func _spawn_frostbite(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemy_count: int = 8 + int(game_time / 300.0) * 2

    var radius: float = minf(viewport_size.x, viewport_size.y) * 0.35

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns

    for i in range(enemy_count):
        var angle: float = (float(i) / float(enemy_count)) * TAU
        var spawn_pos: Vector2 = player_pos + Vector2(cos(angle), sin(angle)) * radius
        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": EnemyMovement.Pattern.DIRECT, 
            "hp_mult": 4.0, 
            "speed_mult": 0.5, 
            "damage_mult": 1.8, 
            "scale_mult": 1.3, 
        })

    return spawns


static func _spawn_funeral_march(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemy_count: int = 6 + int(game_time / 400.0) * 2

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns

    var direction: Vector2 = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT].pick_random()

    var spawn_distance: float = minf(viewport_size.x, viewport_size.y) * 0.4
    var base_pos: Vector2 = player_pos + direction * spawn_distance
    var perp: Vector2 = Vector2( - direction.y, direction.x)


    for i in range(enemy_count):
        var offset: float = (float(i) - float(enemy_count) / 2.0) * 80.0
        var spawn_pos: Vector2 = base_pos + perp * offset
        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": EnemyMovement.Pattern.DIRECT, 
            "hp_mult": 6.0, 
            "speed_mult": 0.25, 
            "damage_mult": 2.5, 
            "scale_mult": 1.4, 
            "exp_mult": 3.0, 
        })

    return spawns


static func _spawn_shield_wall(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var rows: int = 3
    var enemies_per_row: int = 5 + int(game_time / 400.0)

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns

    var direction: Vector2 = (player_pos - Vector2(randf_range(-200, 200), - viewport_size.y * 0.5)).normalized()

    var spawn_distance: float = minf(viewport_size.x, viewport_size.y) * 0.4
    var base_pos: Vector2 = player_pos - direction * spawn_distance
    var perp: Vector2 = Vector2( - direction.y, direction.x)

    for row in range(rows):
        for i in range(enemies_per_row):
            var row_offset: float = float(row) * 60.0
            var side_offset: float = (float(i) - float(enemies_per_row) / 2.0) * 70.0
            var spawn_pos: Vector2 = base_pos - direction * row_offset + perp * side_offset
            spawns.append({
                "scene": scene, 
                "position": spawn_pos, 
                "pattern": EnemyMovement.Pattern.DIRECT, 
                "hp_mult": 2.5 if row == 0 else 1.6, 
                "speed_mult": 0.8, 
                "damage_mult": 1.5, 
            })

    return spawns


static func _spawn_stage_dive(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemy_count: int = 10 + int(game_time / 250.0) * 3

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns


    var spawn_y: float = player_pos.y - viewport_size.y * 0.35
    var spread_x: float = viewport_size.x * 0.6

    for i in range(enemy_count):
        var x_offset: float = randf_range( - spread_x / 2.0, spread_x / 2.0)
        var spawn_pos: Vector2 = Vector2(player_pos.x + x_offset, spawn_y)
        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": EnemyMovement.Pattern.CHARGE, 
            "hp_mult": 1.4, 
            "speed_mult": 2.4, 
            "damage_mult": 1.3, 
        })

    return spawns


static func _spawn_breakdown(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var enemy_count: int = 12 + int(game_time / 250.0) * 3

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns


    var spawn_distance: float = minf(viewport_size.x, viewport_size.y) * 0.35

    for i in range(enemy_count):
        var angle: float = randf() * TAU
        var spawn_pos: Vector2 = player_pos + Vector2(cos(angle), sin(angle)) * spawn_distance
        spawns.append({
            "scene": scene, 
            "position": spawn_pos, 
            "pattern": EnemyMovement.Pattern.ZIGZAG, 
            "hp_mult": 1.8, 
            "speed_mult": 1.5, 
        })

    return spawns

    return spawns


static func _spawn_machine_surge(player_pos: Vector2, enemy_scenes: Array, game_time: int, viewport_size: Vector2) -> Array[Dictionary]:
    var spawns: Array[Dictionary] = []
    var grid_size: int = 4 + int(game_time / 400.0)

    var scene: PackedScene = _pick_enemy_scene(enemy_scenes)
    if scene == null:
        return spawns

    var spacing: float = 70.0
    var grid_offset: Vector2 = Vector2(float(grid_size - 1) * spacing / 2.0, float(grid_size - 1) * spacing / 2.0)
    var direction: Vector2 = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT].pick_random()

    var base_pos: Vector2 = player_pos + direction * minf(viewport_size.x, viewport_size.y) * 0.35

    for x in range(grid_size):
        for y in range(grid_size):
            var grid_pos: Vector2 = Vector2(float(x) * spacing, float(y) * spacing) - grid_offset
            var spawn_pos: Vector2 = base_pos + grid_pos
            spawns.append({
                "scene": scene, 
                "position": spawn_pos, 
                "pattern": EnemyMovement.Pattern.DIRECT, 
                "hp_mult": 1.6, 
                "speed_mult": 1.1, 
            })

    return spawns





static func _pick_enemy_scene(enemy_scenes: Array) -> PackedScene:
    if enemy_scenes.is_empty():
        return null

    var valid_scenes: Array[PackedScene] = []
    for s in enemy_scenes:
        if s is PackedScene:
            valid_scenes.append(s)

    if valid_scenes.is_empty():
        return null

    return valid_scenes[randi() % valid_scenes.size()]
