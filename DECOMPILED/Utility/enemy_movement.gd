




class_name EnemyMovement

enum Pattern{
    DIRECT,
    ZIGZAG,
    SPIRAL,
    CHARGE,
    ORBIT,
    FLANKING,
    RETREATING,
    SWARM,
    PULSE_AMBUSH,  # Bursts forward then pauses — unpredictable gaps
    CROSSFIRE,     # Arcs around the player to strike from the side
    WEAVE,         # Continuous S-curve, harder to lead-shot than zigzag
}


static func get_movement(enemy: Node2D, player: Node2D, pattern: Pattern, delta: float, state: Dictionary) -> Dictionary:
    if not is_instance_valid(player):
        return {"direction": Vector2.ZERO, "state": state}

    var base_dir: Vector2 = enemy.global_position.direction_to(player.global_position)
    var result_dir: Vector2 = base_dir
    var speed_mult: float = 1.0

    match pattern:
        Pattern.DIRECT:
            result_dir = base_dir

        Pattern.ZIGZAG:


            if not state.has("zig_dir"):
                state["zig_dir"] = 1.0 if randf() > 0.5 else -1.0
                state["zig_distance"] = 0.0
                state["zig_target"] = randf_range(40.0, 60.0)
                state["last_pos"] = enemy.global_position


            var moved: float = enemy.global_position.distance_to(state["last_pos"])
            state["zig_distance"] += moved
            state["last_pos"] = enemy.global_position


            if state["zig_distance"] >= state["zig_target"]:
                state["zig_dir"] *= -1.0
                state["zig_distance"] = 0.0
                state["zig_target"] = randf_range(40.0, 60.0)


            var perp: Vector2 = Vector2( - base_dir.y, base_dir.x)
            result_dir = (base_dir * 0.7 + perp * state["zig_dir"] * 0.7).normalized()
            speed_mult = 1.4

        Pattern.SPIRAL:
            if not state.has("spiral_angle"):
                state["spiral_angle"] = randf() * TAU
                state["spiral_radius"] = enemy.global_position.distance_to(player.global_position)

            state["spiral_angle"] += delta * 2.5
            state["spiral_radius"] -= delta * 40.0
            state["spiral_radius"] = max(state["spiral_radius"], 0.0)

            var target_pos: Vector2 = player.global_position + Vector2(
                cos(state["spiral_angle"]) * state["spiral_radius"], 
                sin(state["spiral_angle"]) * state["spiral_radius"]
            )
            result_dir = enemy.global_position.direction_to(target_pos)

        Pattern.CHARGE:

            if not state.has("charge_state"):
                state["charge_state"] = "approach"
                state["charge_timer"] = 0.0
                state["charge_dir"] = Vector2.ZERO
                state["charge_distance"] = 0.0
                state["charge_target_dist"] = 0.0

            state["charge_timer"] += delta
            var dist: float = enemy.global_position.distance_to(player.global_position)

            match state["charge_state"]:
                "approach":

                    result_dir = base_dir
                    speed_mult = 0.5
                    if dist < 350.0 or state["charge_timer"] > 4.0:
                        state["charge_state"] = "wind_up"
                        state["charge_timer"] = 0.0
                        state["charge_dir"] = base_dir
                "wind_up":

                    result_dir = - state["charge_dir"] * 0.5
                    speed_mult = 0.4
                    if state["charge_timer"] > 0.6:
                        state["charge_state"] = "charging"
                        state["charge_timer"] = 0.0
                        state["charge_distance"] = 0.0
                        state["charge_target_dist"] = dist + 200.0
                "charging":

                    result_dir = state["charge_dir"]
                    speed_mult = 3.5

                    state["charge_distance"] += enemy.movement_speed * speed_mult * delta
                    if state["charge_distance"] > state["charge_target_dist"] or state["charge_timer"] > 1.5:
                        state["charge_state"] = "stopped"
                        state["charge_timer"] = 0.0
                "stopped":

                    result_dir = Vector2.ZERO
                    speed_mult = 0.0
                    if state["charge_timer"] > 1.2:
                        state["charge_state"] = "approach"
                        state["charge_timer"] = 0.0

        Pattern.ORBIT:

            if not state.has("orbit_angle"):
                state["orbit_angle"] = atan2(
                    enemy.global_position.y - player.global_position.y, 
                    enemy.global_position.x - player.global_position.x
                )
                state["orbit_radius"] = enemy.global_position.distance_to(player.global_position)

            var dist_o: float = enemy.global_position.distance_to(player.global_position)


            state["orbit_angle"] += delta * 2.0


            state["orbit_radius"] = maxf(state["orbit_radius"] - delta * 60.0, 0.0)


            var target_orbit: Vector2 = player.global_position + Vector2(
                cos(state["orbit_angle"]) * state["orbit_radius"], 
                sin(state["orbit_angle"]) * state["orbit_radius"]
            )

            result_dir = enemy.global_position.direction_to(target_orbit)
            speed_mult = 1.2

        Pattern.FLANKING:
            if not state.has("flank_side"):
                state["flank_side"] = 1.0 if randf() > 0.5 else -1.0
                state["flank_time"] = 0.0

            state["flank_time"] += delta
            var dist_f: float = enemy.global_position.distance_to(player.global_position)

            if dist_f > 200.0:

                var perp_f: Vector2 = Vector2( - base_dir.y, base_dir.x) * state["flank_side"]
                result_dir = (base_dir * 0.6 + perp_f * 0.8).normalized()
            else:

                result_dir = base_dir

        Pattern.RETREATING:
            if not state.has("retreat_state"):
                state["retreat_state"] = "advance"
                state["retreat_timer"] = 0.0

            state["retreat_timer"] += delta
            var dist_r: float = enemy.global_position.distance_to(player.global_position)

            match state["retreat_state"]:
                "advance":
                    result_dir = base_dir
                    if dist_r < 100.0 or state["retreat_timer"] > 2.0:
                        state["retreat_state"] = "retreat"
                        state["retreat_timer"] = 0.0
                "retreat":
                    result_dir = - base_dir
                    speed_mult = 1.2
                    if state["retreat_timer"] > 1.0:
                        state["retreat_state"] = "advance"
                        state["retreat_timer"] = 0.0

        Pattern.SWARM:

            if not state.has("swarm_update"):
                state["swarm_update"] = 0.0
                state["swarm_offset"] = Vector2(randf_range(-50, 50), randf_range(-50, 50))

            state["swarm_update"] += delta
            if state["swarm_update"] > 0.5:
                state["swarm_update"] = 0.0

                var nearby: Array = []
                for e in enemy.get_tree().get_nodes_in_group("enemy"):
                    if e != enemy and is_instance_valid(e):
                        var d: float = enemy.global_position.distance_to(e.global_position)
                        if d < 150.0:
                            nearby.append(e)

                if nearby.size() > 0:
                    var center: Vector2 = Vector2.ZERO
                    for n in nearby:
                        center += n.global_position
                    center /= float(nearby.size())

                    state["swarm_offset"] = (center - enemy.global_position) * 0.3

            result_dir = (base_dir + state["swarm_offset"].normalized() * 0.3).normalized()

        Pattern.PULSE_AMBUSH:
            # Alternates between a brief full-speed lunge and a momentary stop.
            # Creates that "it almost got me" feeling that zigzag lacks.
            if not state.has("pulse_state"):
                state["pulse_state"] = "lunge"
                state["pulse_timer"] = 0.0
                state["lunge_dur"] = randf_range(0.18, 0.30)
                state["pause_dur"] = randf_range(0.35, 0.60)
            state["pulse_timer"] += delta
            match state["pulse_state"]:
                "lunge":
                    result_dir = base_dir
                    speed_mult = 3.2
                    if state["pulse_timer"] >= state["lunge_dur"]:
                        state["pulse_state"] = "pause"
                        state["pulse_timer"] = 0.0
                "pause":
                    result_dir = Vector2.ZERO
                    speed_mult = 0.0
                    if state["pulse_timer"] >= state["pause_dur"]:
                        state["pulse_state"] = "lunge"
                        state["pulse_timer"] = 0.0
                        state["lunge_dur"] = randf_range(0.18, 0.30)
                        state["pause_dur"] = randf_range(0.35, 0.60)

        Pattern.CROSSFIRE:
            # Arcs sideways (perpendicular to the player) staying just outside
            # strike range, then snaps in diagonally. Hard to predict.
            if not state.has("cross_side"):
                state["cross_side"] = 1.0 if randf() > 0.5 else -1.0
                state["cross_phase"] = "arc"
                state["cross_timer"] = 0.0
                state["arc_dur"] = randf_range(1.0, 2.0)
            state["cross_timer"] += delta
            var perp_c: Vector2 = Vector2(-base_dir.y, base_dir.x) * state["cross_side"]
            var dist_c: float = enemy.global_position.distance_to(player.global_position)
            match state["cross_phase"]:
                "arc":
                    # Move perpendicular while slowly drifting closer
                    result_dir = (perp_c * 1.2 + base_dir * 0.4).normalized()
                    speed_mult = 1.1
                    if state["cross_timer"] >= state["arc_dur"] or dist_c < 90.0:
                        state["cross_phase"] = "strike"
                        state["cross_timer"] = 0.0
                "strike":
                    # Diagonal lunge toward the player
                    result_dir = (base_dir * 1.5 + perp_c * 0.5).normalized()
                    speed_mult = 2.2
                    if dist_c < 30.0 or state["cross_timer"] > 1.0:
                        # Reverse side and arc again
                        state["cross_side"] *= -1.0
                        state["cross_phase"] = "arc"
                        state["cross_timer"] = 0.0
                        state["arc_dur"] = randf_range(0.8, 1.5)

        Pattern.WEAVE:
            # Continuous S-curve using a sine wave offset — smoother and less
            # predictable than zigzag because the frequency shifts over time.
            if not state.has("weave_t"):
                state["weave_t"] = randf() * TAU
                state["weave_freq"] = randf_range(2.5, 4.5)
                state["weave_amp"] = randf_range(0.6, 1.0)
            state["weave_t"] += delta * state["weave_freq"]
            var perp_w: Vector2 = Vector2(-base_dir.y, base_dir.x)
            var sine_offset: float = sin(state["weave_t"]) * state["weave_amp"]
            result_dir = (base_dir * 0.8 + perp_w * sine_offset).normalized()
            speed_mult = 1.3

    return {"direction": result_dir, "speed_mult": speed_mult, "state": state}


static func get_random_pattern(game_time: int) -> Pattern:
    # Weights align with the Pattern enum order:
    # DIRECT, ZIGZAG, SPIRAL, CHARGE, ORBIT, FLANKING, RETREATING, SWARM,
    # PULSE_AMBUSH, CROSSFIRE, WEAVE
    var weights: Array[float] = []

    if game_time < 180:
        # Very early: almost all direct so the player learns the game
        weights = [0.70, 0.20, 0.00, 0.10, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00]

    elif game_time < 360:
        # 3-6 min: introduce zigzag and light charge pressure
        weights = [0.45, 0.25, 0.00, 0.15, 0.00, 0.00, 0.00, 0.00, 0.10, 0.00, 0.05]

    elif game_time < 600:
        # 6-10 min: full mid-game variety, weave and crossfire appear
        weights = [0.25, 0.15, 0.10, 0.15, 0.05, 0.05, 0.00, 0.05, 0.10, 0.05, 0.05]

    elif game_time < 900:
        # 10-15 min: harder patterns dominate
        weights = [0.15, 0.10, 0.10, 0.15, 0.08, 0.08, 0.04, 0.05, 0.12, 0.08, 0.05]

    else:
        # 15-20 min: brutal mix — no safe direction
        weights = [0.08, 0.08, 0.10, 0.15, 0.09, 0.10, 0.05, 0.07, 0.13, 0.10, 0.05]

    var total: float = 0.0
    for w in weights:
        total += w

    var roll: float = randf() * total
    var cumulative: float = 0.0
    for i in range(weights.size()):
        cumulative += weights[i]
        if roll <= cumulative:
            return i as Pattern

    return Pattern.DIRECT
