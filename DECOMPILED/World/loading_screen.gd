extends Control

@onready var background: TextureRect = $Background
@onready var loading_label: Label = $LoadingLabel
@onready var flavor_label: Label = $FlavorLabel
@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var traits_label: RichTextLabel = $TraitsPanel/TraitsVBox/TraitsLabel

var level_path: String = ""
var progress: Array = []
var scene_load_status: int = 0
var loaded_scene: PackedScene = null
var loading_complete: bool = false
var ready_to_continue: bool = false
var loading_timeout_timer: Timer = null

func _safe_find_node_by_name(root: Object, node_name: String) -> Node:
    if not root:
        return null
    # Prefer built-in find_node if available
    if typeof(root) == TYPE_OBJECT and root.has_method("find_node"):
        return root.find_node(node_name, true, false)
    # Fallback: recursive child traversal if supported
    if root.has_method("get_child_count") and root.has_method("get_child"):
        var cnt := int(root.get_child_count())
        for i in range(cnt):
            var child = root.get_child(i)
            if not child:
                continue
            if child.get_name() == node_name:
                return child
            var found = _safe_find_node_by_name(child, node_name)
            if found:
                return found
    return null

# ═══════════════════════════════════════════════════════════════════════════════
# ASSET PRELOADING - Load all commonly used scenes during loading screen
# This prevents stuttering when these assets are first instantiated in-game
# ═══════════════════════════════════════════════════════════════════════════════

# All scenes that need preloading to prevent in-game stutters
const PRELOAD_SCENES: Array = [
    # Player attacks/weapons
    "res://Player/Attack/ice_spear.tscn",
    "res://Player/Attack/tornado.tscn",
    "res://Player/Attack/javelin.tscn",
    "res://Player/Attack/metal_spike.tscn",
    "res://Player/Attack/mosh_projectile.tscn",
    "res://Player/Attack/pentagram.tscn",
    "res://Player/Attack/ice_spikes.tscn",
    "res://Player/Attack/beer.tscn",
    "res://Player/Attack/facemelt.tscn",
    "res://Player/Attack/galdr_chant.tscn",
    "res://Player/Attack/galdr_zone.tscn",
    "res://Player/Attack/bone_smash.tscn",
    "res://Player/Attack/bomb_banger.tscn",
    "res://Player/Attack/razor_pick.tscn",
    "res://Player/Attack/rune_axe.tscn",
    "res://Player/Attack/treble.tscn",
    "res://Player/Attack/bass.tscn",
    "res://Player/Attack/amp_wave.tscn",
    "res://Player/Attack/rebellion.tscn",
    "res://Player/Attack/corpse_rain.tscn",
    # Common enemy types and effects
    "res://Enemy/explosion.tscn",
    "res://Enemy/flanker_projectile.tscn",
    "res://Objects/experience_gem.tscn",
    # Gold pickups
    "res://Objects/gold_small.tscn",
    "res://Objects/gold_medium.tscn",
    "res://Objects/gold_large.tscn",
    # UI elements
    "res://Player/GUI/pause_menu.tscn",
    "res://Utility/item_option.tscn",
    "res://Utility/boss_health_widget.tscn",
]

# Character traits for display on loading screen
var character_traits: Dictionary = {
    "axel": [
        "[color=lime]+15% Attack Speed[/color]",
        "[color=lime]+10% Movement Speed[/color]",
        "[color=red]-15% Max HP[/color]",
        "",
        "[color=gray]\"Fast, aggressive, relentless\"[/color]"
    ],
    "lucias": [
        "[color=lime]+20% Spell Area[/color]",
        "[color=lime]+15% Effect Duration[/color]",
        "[color=red]-10% Movement Speed[/code]",
        "",
        "[color=gray]\"Slow, hypnotic, atmospheric\"[/color]"
    ],
    "brutus": [
        "[color=lime]+25% Damage[/code]",
        "[color=red]-10% Movement Speed[/code]",
        "[color=red]-10% Pickup Radius[/code]",
        "",
        "[color=gray]\"Pure brutal devastation\"[/color]"
    ],
    "aiden": [
        "[color=lime]+20% XP Gain[/code]",
        "[color=lime]+10% Movement Speed[/code]",
        "[color=red]-15% Damage[/code]",
        "",
        "[color=gray]\"The questing hero\"[/color]"
    ],
    "doug": [
        "[color=lime]+20% Damage[/code]",
        "[color=lime]+15% Max HP[/code]",
        "[color=red]-25% Attack Speed[/code]",
        "",
        "[color=gray]\"Everything... slows... down...\"[/color]"
    ],
    "jesse": [
        "[color=lime]+30% Pickup Radius[/code]",
        "[color=lime]+10% Movement Speed[/code]",
        "[color=red]-20% Armor (min 0)[/code]",
        "",
        "[color=gray]\"Style over substance\"[/color]"
    ],
    "malcolm": [
        "[color=lime]+50% HP Regen[/code]",
        "[color=lime]+10% Effect Duration[/code]",
        "[color=red]-10% Damage[/code]",
        "",
        "[color=gray]\"Patient and enduring\"[/color]"
    ],
    "xavier": [
        "[color=lime]+25% Spell Area[/code]",
        "[color=lime]+15% Effect Duration[/code]",
        "[color=red]-15% Attack Speed[/code]",
        "",
        "[color=gray]\"Complex arrangements\"[/color]"
    ],
    "stryker": [
        "[color=lime]+3 Armor[/code]",
        "[color=lime]+10% Damage[/code]",
        "[color=red]-15% Movement Speed[/code]",
        "",
        "[color=gray]\"Armored, mechanical\"[/color]"
    ],
    "laurelei": [
        "[color=lime]+20% Movement Speed[/code]",
        "[color=lime]+10% Damage[/code]",
        "[color=red]-20% HP Regen[/code]",
        "[color=red]-10% Max HP[/code]",
        "[color=gray]\"Swift raider\"[/color]"
    ],
    "kyle": [
        "[color=lime]+25% Gold Bonus[/code]",
        "[color=lime]+15% Pickup Radius[/code]",
        "[color=red]-15% XP Gain[/code]",
        "",
        "[color=gray]\"Street-smart hustler\"[/color]"
    ],
    "artie": [
        "[color=lime]+20% Attack Speed[/code]",
        "[color=lime]+10% Movement Speed[/code]",
        "[color=red]-20% Spell Area[/code]",
        "[color=red]-10% Damage[/code]",
        "[color=gray]\"Fast, loud, DIY chaos\"[/color]"
    ]
}

# Flavor text for each character - array of paragraphs
var character_flavor_text: Dictionary = {
    "axel": [
        "Axel \"Riffbreaker\" Kade",
        "Before the world burned, Axel was a road-worn thrash guitarist—small venues, busted amps, sweat and feedback. When the reactors fell and the deserts swallowed the cities, his music didn't stop. It hardened.",
        "Now Axel roams the wasteland with a scarred red guitar tuned low and loud, scavenging strings from wrecked towns and power plants. His riffs cut through the dead air, stirring dust storms and drawing both raiders and mutants who've learned to fear the sound.",
        "In a world of silence and decay, Axel believes noise is survival—every song a reminder that rage, rhythm, and rebellion outlived civilisation.",
        "They say when you hear fast palm-muted chugs echoing across the cracked highways, Axel is nearby—and something violent is about to break."
    ],
    "lucias": [
        "Lucias \"Frostcrown\" Vaelor",
        "When the world froze, Lucias did not flee the cold—he crowned himself within it. Once a black metal purist obsessed with ritual, atmosphere, and absolute isolation, Lucias found his faith answered when the skies blackened and the sun died behind eternal storm clouds.",
        "The land calcified into ice and ruin, and from it rose cathedrals of stone and spire—monuments not to gods, but to defiance.",
        "Now he wanders a satanic gothic realm locked in perpetual winter, his corpse-painted face as pale as the snowfields beneath his boots. His riffs are slow, venomous, and hypnotic, echoing across frozen valleys and awakening things long buried under ice.",
        "Each note is a liturgy, each performance a blasphemous rite that keeps the world cold and the darkness obedient.",
        "They say the castle burns with witch-light because Lucias still plays—anchoring the frost, binding the night, and ensuring that nothing warm, merciful, or holy ever returns."
    ],
    "brutus": [
        "Brutus \"Gravehammer\" Morn",
        "Brutus was forged in brutality long before Hell claimed him—down-tuned strings, blast beats, and lyrics obsessed with mortality, decay, and the inevitability of extinction.",
        "When the world finally tore itself open, it wasn't punishment that dragged him into the infernal realms—it was recognition.",
        "Now Brutus stalks an endless hellscape of fire, bone, and screaming stone, where rivers of magma pulse like veins and colossal demons watch from the smoke.",
        "His guitar growls like a slaughterhouse engine, each chug sending shockwaves through pentagrams carved into the scorched earth. The dead do not rest here—they rise, convulse, and are torn apart again by the violence of his sound.",
        "Brutus doesn't worship the demons looming behind the flames. He drowns them out. In Hell, suffering is constant—but Brutus proves that something heavier, uglier, and louder still rules the abyss."
    ],
    "aiden": [
        "Aiden \"Brightblade\" Solaryn",
        "Aiden always believed power metal was about more than speed and melody—it was about heroism made real. Raised on soaring solos, galloping rhythms, and tales of knights and lost kingdoms, he spent years building intricate D&D worlds where hope always survived the darkness.",
        "One night, as a final solo rang out, the veil tore—and his fantasy answered back.",
        "Now Aiden stands within a living high-fantasy realm of crystal spires, enchanted rivers, and ancient castles crowned in blue flame. His red guitar has become both weapon and relic, its chords summoning light, courage, and arcane force.",
        "Each song strengthens the land itself, reawakening shrines, restoring paths, and rallying those who still believe in valor.",
        "Where other worlds trap their metal gods in ruin, Aiden's world tests him with destiny. Here, every riff is a quest, every chorus a vow—until the final anthem is played and the realm, at last, is saved."
    ],
    "doug": [
        "Doug \"Graveslow\" Mercer",
        "Doug didn't chase speed, glory, or immortality. He chased weight. The kind found in old Sabbath records, endless Candlemass riffs, and the quiet understanding that everything—eventually—slows down.",
        "Years passed, hair thinned, knees ached, but the music stayed heavy and patient, like the earth itself.",
        "Now Doug stands in an undead graveyard where time barely moves. Tombstones lean, lanterns flicker, and the soil breathes beneath his boots. His riffs crawl forward like funeral processions, awakening coffins and drawing the dead upward one by one.",
        "The grave doesn't threaten him—it waits, respectful, knowing he'll come when the song is done.",
        "Doug plays not to escape death, but to walk beside it. In this world of rot and remembrance, every note is an acceptance, every chord a reminder: doom isn't fear—it's inevitability, amplified."
    ],
    "jesse": [
        "Jesse \"Neon Rogue\" Valentine",
        "Jesse lived for excess done right—towering hair, razor hooks, leather, glitter, and riffs sharp enough to cut through nostalgia. Glam wasn't a joke to him; it was danger wrapped in beauty, swagger balanced on the edge of collapse.",
        "Then the world snapped, and whatever listens between realities decided to laugh.",
        "Now Jesse is trapped in a hyper-saturated dreamland of rainbows, smiling clouds, plastic hearts, and pastel mockery. Everything is too soft, too cheerful, too clean. Lipstick grows like flowers, mirrors whisper affirmations, and the ground itself sparkles in a way that drains all menace from style.",
        "It's glam stripped of rebellion—turned into parody.",
        "But Jesse refuses to break. His teal guitar still screams beneath the sugarcoated surface, injecting sleaze and defiance into a world that wants him cute and harmless. Every power chord warps the smiles, cracks the rainbows, and reminds this place that glam was never meant to be safe."
    ],
    "malcolm": [
        "Malcolm \"Greenwarden\" O'Rourke",
        "Malcolm was raised on old songs—tales carried in peat smoke and fiddle strings, sung in pubs where history lived in the voice more than the book. Folk metal gave those melodies steel and thunder, but the heart remained ancient: forests older than kings, gods half-forgotten, and laughter earned through hardship.",
        "He was stern by nature, steady as stone—but give him good company and a mug of ale, and the warmth followed. When the veil thinned, it wasn't violence that claimed him, but calling.",
        "Now Malcolm walks a primeval glade where standing stones whisper and the earth remembers every footstep. The forest is sick—roots twisted, spirits corrupted, old paths choked by rot. Cernunnos himself has stirred, antlered and watchful, binding Malcolm to the task of restoration.",
        "His blue guitar sings like a war-harp, melodies weaving courage, mourning, and defiance into the soil.",
        "Each tune cleanses a grove, steadies a spirit, or drives back the creeping blight. This is no battle for conquest—it is stewardship. Malcolm does not rage against the wild; he listens to it, laughs with it, and fights only when the balance demands blood."
    ],
    "xavier": [
        "Xavier \"Polymancer\" Hale",
        "Xavier never cared for simplicity. Music, to him, was a puzzle—nested time signatures, asymmetrical phrasing, riffs that bent back on themselves like equations written in sound. He listened only to what challenged him, what demanded attention, precision, understanding.",
        "If it didn't make you count, it wasn't worth playing. When the patterns finally grew too complex, the universe answered in kind.",
        "Now Xavier stands on an alien world where geometry replaces nature and rhythm governs reality. Obelisks hum in shifting meters, fungal lights pulse in impossible cycles, and vast domed cities rise beneath a sky that never quite repeats itself.",
        "His purple guitar resonates with the terrain, locking into the planet's polyrhythmic heartbeat as if it were built for him alone.",
        "Something ancient watches from beyond perception—a Great Old One that speaks not in words, but in patterns, sequences, and recursive motifs. It beckons Xavier not as a servant, but as a collaborator. Each riff unlocks new structures, each odd-time passage stabilizes—or destabilizes—the world further."
    ],
    "stryker": [
        "Stryker \"Nullpulse\" Kade",
        "Stryker never believed in purity—only augmentation. Flesh was firmware, music was code, and distortion was truth once it passed through enough filters. He lived for glitch, for synthetic rage, for beats crushed into machine logic.",
        "A hacker by obsession and a raver by instinct, he modulated his voice until it barely sounded human at all. Then the world complied.",
        "Now Stryker stalks a sprawling cyber-dystopia of neon vats, endless factories, and data-lit streets where the sky itself hums in binary. His guitar interfaces directly with the city's infrastructure, riffs hijacking power grids and rewriting security protocols mid-song.",
        "Every breakdown spawns interference, every drop corrupts reality like a virus.",
        "Above it all watches the Cyber Seraph—a radiant, artificial angel of chrome wings and blue fire, neither god nor machine but something worse: optimized divinity. It does not threaten Stryker. It educates him. Through brutal lessons of control, simulation, and erasure, it forces him to confront the question he never asked— If everything can be artificial... what, then, is freedom?"
    ],
    "kyle": [
        "Kyle \"Backalley Static\" Reyes",
        "Kyle never wanted to choose a side. He grew up on downtuned riffs and boom-bap beats, screaming hooks and scratched choruses, convinced nu metal wasn't a phase—it was an identity.",
        "He talked the talk, dressed the part, and tried to live loud, even when the lines between image and truth started to blur. Then the city closed in.",
        "Now Kyle is trapped in an endless urban slum where cracked streets loop forever and neon signs flicker with the same tired promises. Pawn shops never close, motels never empty, and trash piles like history nobody wants to remember.",
        "His guitar spits distorted grooves that bounce off brick walls and alleyways, part riff, part rhythm—always searching for balance, never finding it.",
        "The forces that bound him here don't mock him or judge him. They trap him in the performance, forcing him to confront what's real and what's borrowed. Every verse echoes back heavier, every breakdown hits harder, but the streets remain unchanged."
    ],
    "artie": [
        "Artie \"Redtip Riot\" Collins",
        "Artie was born too late for the chaos he idolised. He worshipped three-chord anthems, sneered at authority, and blasted Blink-182 while dreaming of the days when British punk ruled streets instead of playlists.",
        "His jacket was patched, his boots scuffed, and his mohawk—freshly dyed red at the tips—was a promise to never settle down or shut up. One night of cheap booze and bad decisions proved him right.",
        "A missed step. A cracked grate. And suddenly Artie was gone—dropped into a sewer beneath the city where rebellion never died, it mutated.",
        "The tunnels pulse with graffiti sigils, toxic sludge, and warped creatures born from rage, neglect, and discarded youth. Pipes scream like feedback, and every echo sounds like a chant waiting to explode. Artie doesn't panic. He plugs in.",
        "His riffs are fast, sloppy, and honest—fuelled by defiance rather than skill. Each chord rattles the tunnels, stirs the freaks, and reminds this underground hell that punk was never about perfection. It was about standing up, even when everything's against you."
    ],
    "laurelei": [
        "Laurelei \"Stormwyrd\" Hrafnsd\u00f3ttir",
        "Laurelei lived by iron and oath—leather jacket scarred by miles, engine thunder beneath her, and pagan hymns roaring in her chest. Viking metal wasn't fantasy to her; it was lineage.",
        "She played rhythm like a war drum, steady and unbreakable, proving her worth riff by riff until her place in the band was finally secured.",
        "Moments before stepping on stage, she whispered a prayer to Odin—not for fame, but for valour. The answer came swiftly.",
        "Now Laurelei stands in a living Nordic age, where great wooden halls glow with hearthfire, rune stones hum with old power, and longboats rest on frozen waters awaiting the tide. The air tastes of pine, smoke, and destiny.",
        "Her guitar rings like forged steel, each chord a saga, each rhythm a binding oath to gods who still listen.",
        "This world does not test her ego—it weighs her spirit. Here, strength is proven through endurance, loyalty, and the courage to stand fast when the storm breaks. Laurelei does not question why she was chosen."
    ]
}

var current_flavor_index: int = 0
var current_flavor_text: Array = []
var flavor_tween: Tween = null

func _ready() -> void:
    visible = true
    # Get the level to load from Global
    level_path = Global.selected_level
    if level_path.is_empty():
        push_error("No level selected!")
        return

    # Ensure this control can receive input
    set_process_input(true)
    focus_mode = Control.FOCUS_ALL
    grab_focus()

    # Reset pause menu stats for new game (safe runtime lookup to avoid parse-time class resolution)
    var pause_node: Node = null
    if get_tree():
        var root_obj = get_tree().get_root()
        pause_node = _safe_find_node_by_name(root_obj, "PauseMenu")
    if pause_node and pause_node.has_method("reset_stats"):
        pause_node.call("reset_stats")

    # Stop menu music


    # Set up character-specific background
    _setup_background()

    # Set up flavor text for this character
    _setup_flavor_text()

    # Set up character traits display
    _setup_traits_display()

    # Start loading music
    music_player.play()

    # Start pulsing animation for LOADING text
    _start_loading_animation()

    # Begin background loading of the level
    _start_level_loading()

    # Start flavor text rotation
    _show_next_flavor_text()
func _get_character_name() -> String:
    var char_path: String = Global.selected_character
    var filename = char_path.get_file()
    
    var char_name = filename.replace("_sprite.png", "").replace(".png", "")
    
    # Handle naming mismatches
    var name_mapping = {
        "jesse": "jesse",
        "lucias": "lucias"
    }
    if name_mapping.has(char_name):
        char_name = name_mapping[char_name]
    
    return char_name

func _setup_background() -> void:
    var char_name = _get_character_name()
    
    # Handle naming mismatches between sprites and loading images
    var load_name_mapping = {
        "jesse": "jessie",
        "lucias": "lucius"
    }
    var load_name = char_name
    if load_name_mapping.has(char_name):
        load_name = load_name_mapping[char_name]
    
    # Build loading image path
    var load_image_path = "res://Textures/" + load_name + "load.png"
    
    if ResourceLoader.exists(load_image_path):
        var texture = load(load_image_path)
        if texture:
            background.texture = texture
            #print("Loaded character background: ", load_image_path)
    else:
        # Fallback to axel
        var fallback = "res://Textures/axelload.png"
        if ResourceLoader.exists(fallback):
            background.texture = load(fallback)

func _setup_flavor_text() -> void:
    var char_name = _get_character_name()
    
    if character_flavor_text.has(char_name):
        current_flavor_text = character_flavor_text[char_name]
    else:
        # Default flavor text
        current_flavor_text = ["A warrior of sound...", "Ready to unleash metal fury upon the wasteland."]
    
    current_flavor_index = 0
    flavor_label.modulate.a = 0.0

func _setup_traits_display() -> void:
    var char_name = _get_character_name()
    
    if traits_label and character_traits.has(char_name):
        var traits = character_traits[char_name]
        traits_label.bbcode_enabled = true
        traits_label.text = "\n".join(traits)
    elif traits_label:
        traits_label.text = "No special traits"

func _show_next_flavor_text() -> void:
    if current_flavor_text.is_empty():
        return
    
    # Kill any existing tween
    if flavor_tween and flavor_tween.is_valid():
        flavor_tween.kill()
    
    # Set the text
    flavor_label.text = current_flavor_text[current_flavor_index]
    
    # Create fade in/hold/fade out sequence - 7 seconds total per paragraph
    flavor_tween = create_tween()
    flavor_tween.tween_property(flavor_label, "modulate:a", 1.0, 0.5)  # Fade in
    flavor_tween.tween_interval(6.0)  # Hold for 6 seconds
    flavor_tween.tween_property(flavor_label, "modulate:a", 0.0, 0.5)  # Fade out
    flavor_tween.tween_callback(_on_flavor_fade_complete)

func _on_flavor_fade_complete() -> void:
    # Move to next paragraph, loop if needed
    current_flavor_index = (current_flavor_index + 1) % current_flavor_text.size()
    _show_next_flavor_text()

func _start_loading_animation() -> void:
    var tween = create_tween().set_loops()
    tween.tween_property(loading_label, "modulate:a", 0.3, 0.5)
    tween.tween_property(loading_label, "modulate:a", 1.0, 0.5)

func _start_level_loading() -> void:
    var error = ResourceLoader.load_threaded_request(level_path)
    if error != OK:
        push_error("Failed to start loading level: " + level_path + " Error: " + str(error))
        # Fallback to direct loading
        _fallback_direct_load()
    else:
        # Set up a timeout timer in case loading gets stuck
        loading_timeout_timer = Timer.new()
        loading_timeout_timer.wait_time = 30.0  # 30 second timeout
        loading_timeout_timer.one_shot = true
        loading_timeout_timer.connect("timeout", Callable(self, "_on_loading_timeout"))
        add_child(loading_timeout_timer)
        loading_timeout_timer.start()

func _process(_delta: float) -> void:
    if level_path.is_empty():
        return

    # Check level loading progress
    scene_load_status = ResourceLoader.load_threaded_get_status(level_path, progress)

    # Update loading percentage based on threaded load progress
    # (Don't overwrite the CONTINUE prompt once ready.)
    if not ready_to_continue and progress.size() > 0:
        loading_label.text = "LOADING %d%%" % int(progress[0] * 100)

    if scene_load_status == ResourceLoader.THREAD_LOAD_LOADED and not loading_complete:
        loaded_scene = ResourceLoader.load_threaded_get(level_path)
        loading_complete = true
        # Clean up timeout timer since loading succeeded
        if loading_timeout_timer:
            loading_timeout_timer.queue_free()
            loading_timeout_timer = null
        _show_continue_prompt()
    elif scene_load_status == ResourceLoader.THREAD_LOAD_FAILED:
        _fallback_direct_load()
    elif scene_load_status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
        _fallback_direct_load()

func _on_loading_timeout() -> void:
    if not loading_complete:
        push_warning("Loading timed out, attempting direct load")
        _fallback_direct_load()
    if loading_timeout_timer:
        loading_timeout_timer.queue_free()
        loading_timeout_timer = null

func _fallback_direct_load() -> void:
    loaded_scene = load(level_path)
    if loaded_scene:
        loading_complete = true
        _show_continue_prompt()
    else:
        push_error("Failed to load level via direct load: " + level_path)
        # Diagnostic: scan the .tscn for ext_resource paths and report any missing files
        var missing: Array = []
        var file = null
        if FileAccess.file_exists(level_path):
            file = FileAccess.open(level_path, FileAccess.READ)
        if file:
            var content: String = file.get_as_text()
            file.close()
            var rx := RegEx.new()
            var err := rx.compile("\\[ext_resource[^\n]*path=\"([^\"]+)\"")
            if err == OK:
                var from_idx := 0
                var m := rx.search(content, from_idx)
                while m:
                    var path_str := m.get_string(1)
                    if not ResourceLoader.exists(path_str):
                        missing.append(path_str)
                    from_idx = m.get_end()
                    m = rx.search(content, from_idx)
        if missing.size() > 0:
            push_error("Missing resources referenced by scene:")
            for p in missing:
                push_error(" - " + p)
        loading_label.text = "LOAD FAILED"

func _show_continue_prompt() -> void:
    ready_to_continue = true
    loading_label.text = "CONTINUE"
    var label_tween = create_tween().set_loops()
    label_tween.tween_property(loading_label, "modulate:a", 0.5, 0.6)
    label_tween.tween_property(loading_label, "modulate:a", 1.0, 0.6)

func _input(event: InputEvent) -> void:
    if not ready_to_continue:
        return
    if not is_inside_tree():
        return
    var tree = get_tree()
    if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
        if event.is_pressed() and not event.is_echo():
            _transition_to_level()
            # Mark the event handled to prevent propagation (guard method existence)
            if event and typeof(event) == TYPE_OBJECT and event.has_method("set_handled"):
                event.set_handled()

func _transition_to_level() -> void:
    set_process(false)
    set_process_input(false)
    music_player.stop()
    # Clean up timeout timer
    if loading_timeout_timer:
        loading_timeout_timer.queue_free()
        loading_timeout_timer = null

    if not is_inside_tree():
        push_warning("_transition_to_level called while not inside tree; aborting scene change")
        return

    var tree = get_tree()
    if loaded_scene and tree:
        var error = tree.change_scene_to_packed(loaded_scene)
        if error != OK:
            push_error("Failed to change to packed scene: " + str(error))
            # Fallback to file path
            if tree:
                tree.change_scene_to_file(level_path)
    elif tree:
        tree.change_scene_to_file(level_path)
 
 