extends Node

var selected_character = "res://Textures/Player/axel.png"

# Centralized fix for "Sprite2D frame out of bounds" and empty track blending errors.
func clamp_animations(anim_player: AnimationPlayer, sprite: Sprite2D) -> bool:
    if not anim_player or not sprite:
        return false
    
    var h: = float(sprite.hframes)
    var v: = float(sprite.vframes)
    var max_f: = int(max(h * v - 1.0, 0.0))
    var modified: = false
    
    for anim_name in anim_player.get_animation_list():
        var anim: = anim_player.get_animation(anim_name)
        if not anim:
            continue
            
        # Iterate backwards to safely remove empty tracks
        for track_idx in range(anim.get_track_count() - 1, -1, -1):
            var type: = anim.track_get_type(track_idx)
            if type != Animation.TYPE_VALUE and type != Animation.TYPE_BEZIER:
                continue
            
            var path: = str(anim.track_get_path(track_idx))
            var is_frame_track: = path.ends_with(":frame") or path == "frame" or path.ends_with(":frame_coords") or path == "frame_coords"
            
            var key_count: = anim.track_get_key_count(track_idx)
            
            # Fix 1: Remove empty tracks to prevent AnimationMixer blending errors
            if key_count == 0:
                anim.remove_track(track_idx)
                modified = true
                continue
            
            # Fix 2: Clamp out-of-bounds indices for frame tracks
            # (Note: we skip coords as they are Vector2, clamping requires more complex logic)
            if is_frame_track and not path.contains("coords"):
                for key_idx in range(key_count):
                    var val
                    if type == Animation.TYPE_VALUE:
                        val = anim.track_get_key_value(track_idx, key_idx)
                    else: # BEZIER
                        val = anim.bezier_track_get_key_value(track_idx, key_idx)
                        
                    var frame_val: int = int(round(float(val)))
                    
                    if frame_val < 0 or frame_val > max_f:
                        var new_val = clamp(frame_val, 0, max_f)
                        if type == Animation.TYPE_VALUE:
                            anim.track_set_key_value(track_idx, key_idx, new_val)
                        else:
                            anim.bezier_track_set_key_value(track_idx, key_idx, float(new_val))
                        modified = true
    
    # Also fix the current frame if it's already over
    if sprite.frame > max_f:
        sprite.frame = max_f
        modified = true
        
    return modified
