extends RefCounted
# Indexed by Progress.BAND. No references to the live wallet or player are retained.
const P = preload("res://Career/progression.gd")
const BIOS := [
    "Axel learned rhythm dodging boots in the pit.",
    "Lucias tunes frozen strings by candlelight.",
    "Brutus once paid for a tour in bottle deposits.",
    "Aiden carved a spear from a broken mic stand.",
    "Doug hears the dead count in before every gig.",
    "Jesse files every pick sharp enough to shave.",
    "Malcolm stole his first riff from a sea shanty.",
    "Xavier plays both halves of a sibling duet.",
    "Stryker rebuilt his stack from a wrecked tank.",
    "Kyle books cemeteries for the acoustics.",
    "Laurelei writes her set lists in storm runes.",
    "Artie started a riot with one borrowed chord."
]
const STOCK := [["mosh1"],["iceSpikes1"],["beer1"],["icespear1"],["pentagram1","bone_smash1"],["razorpick1"],["runeaxe1"],["treble1","bass1"],["ampwave1"],["corpse_rain1","bomb_banger1"],["galdr1"],["javelin1","rebellion1"]]
const ALT := [["razorpick1"],["galdr1"],["mosh1"],["iceSpikes1"],["corpse_rain1","pentagram1"],["javelin1"],["bone_smash1"],["ampwave1","bass1"],["rebellion1"],["beer1","bomb_banger1"],["icespear1"],["runeaxe1","treble1"]]
const ALT_NAME := ["Razor Picks","Galdr Runes","Mosh Ball","Ice Spikes","Corpse Rain + Pentagram","Javelin","Bone Smash","Amp + Bass","Rebellion","Beer + Banger","Ice Spear","Rune Axe + Treble"]
const SIGNATURE := ["Pit Viper","Whiteout","Keg King","North Star","Grave Tax","Switchblade","Keelbreaker","Twin Suns","Siege Engine","Last Laugh","Stormglass","Black Flag","Vox Aeterna"]
const COLOR := ["ff6e35","65edff","efb64e","b0d6ff","b78bff","ff4964","49f4cd","e88ef9","85afff","b2ff48","ff81ba","ff3838","ffba77"]
const LOOK := ["Original","Road crew","Stage lights","Legend"]
const REQUIRE := [1,3,8,10]
const STATS := [
    ["movement_speed",3,"+3 speed"],["spell_size",0.06,"+6% area"],["armor",1,"+1 armor"],
    ["xp_multiplier",0.06,"+6% XP"],["maxhp",8,"+8 HP"],["pickup_radius_bonus",8,"+8 reach"],
    ["hp_regen_per_sec",0.2,"+0.2 HP/s"],["damage_multiplier",0.05,"+5% power"],
    ["maxhp",10,"+10 HP"],["gold_multiplier",0.1,"+10% gold"],["movement_speed",4,"+4 speed"],["damage_multiplier",0.06,"+6% power"]
]
const TRIAL := [4,6,8,9,5,0,11,3,2,7,10,1,12]
const KILLS := [600,500,750,550,800,650,700,850,900,666,777,999,600]
const SHADER := """
shader_type canvas_item;
uniform vec4 ink : source_color;
uniform float look;
void fragment(){
    vec4 src=COLOR;
    float l=dot(src.rgb,vec3(0.299,0.587,0.114));
    vec3 tint=ink.rgb;
    if(look>2.5){
        tint=mix(vec3(0.55,0.14,0.025),vec3(1.0,0.84,0.32),smoothstep(0.08,0.55,l));
    }else if(look<1.5){
        tint=mix(vec3(0.12,0.14,0.22),ink.rgb,smoothstep(0.18,0.68,l));
    }
    float mask=smoothstep(0.04,0.25,l)*(1.0-smoothstep(0.70,0.95,l));
    COLOR=vec4(mix(src.rgb,tint*(0.18+1.35*l),mask*0.8),src.a);
}
"""

static func open(d:Dictionary,id:String) -> bool:
    if id=="seraphina":return true
    return id in P.BAND and (id in d.get("unlocks",[]) or (OS.is_debug_build() and d.slot=="Sandbox"))

static func kit(d:Dictionary,id:String) -> Dictionary:
    var level:int = P.mastery(d,id).level
    if OS.is_debug_build() and d.slot=="Sandbox":
        level = int(d.get("preview",{}).get(id,level))
    var preference = d.get("kits",{}).get(id,{})
    var look:int = int(preference.get("look",0))
    return {"level":level,"look":look if level>=REQUIRE[look] else 0,"alt":level>=4 and preference.get("alt",false),"job":int(preference.get("job",0))}

static func dress(target:CanvasItem,id:String,look:int):
    if look==0:
        target.material = null
        return
    var mat := ShaderMaterial.new()
    mat.shader = Shader.new()
    mat.shader.code = SHADER
    mat.set_shader_parameter("ink",Color(COLOR[P.BAND.find(id)]))
    mat.set_shader_parameter("look",float(look))
    target.material = mat

static func bonus(hero,i:int):
    var entry = STATS[i]
    hero.set(entry[0],hero.get(entry[0])+entry[1])
    if entry[0]=="maxhp":
        hero.hp += entry[1]

static func traits(hero,id:String,level:int):
    var i := P.BAND.find(id)
    if level>=5: bonus(hero,i)
    if level>=10: bonus(hero,(i+5)%12)

static func task(d:Dictionary,id:String,n:int) -> String:
    var i := P.BAND.find(id)
    var done:bool = token(id,n) in d.unlocks
    if id=="seraphina":
        return ("Complete" if done else ("600 kills + Dies Irae" if n==6 else "Win Requiem Hall (Headliner+)"))
    var goal:String = "%d kills in one gig"%KILLS[i] if n==6 else "Win "+P.GENRES[TRIAL[i]]+" (Headliner+)"
    return "Complete" if done else goal

static func token(id:String,n:int) -> String:
    return ("contract." if n==6 else "trial.")+id

static func settle(d:Dictionary,r:Dictionary):
    if r.get("free_play",false) or r.stage not in P.stops():
        return
    if r.outcome=="win" and r.get("bare",false):
        d.bare_win = true
    var id := P.key(r.character)
    var i := P.BAND.find(id)
    var n := int(r.get("band_job",0))
    if i<0 or n not in [6,9] or token(id,n) in d.unlocks or r.outcome=="interrupted":
        return
    if id=="seraphina":
        if n==6 and (r.kills<600 or not r.get("dies_irae",false)):return
        if n==9 and (r.stage!="hall" or r.outcome!="win" or r.get("tier",0)<1):return
    elif n==6 and r.kills<KILLS[i]: return
    elif n==9 and (r.outcome!="win" or r.stage!=P.stops()[TRIAL[i]] or r.get("tier",0)<1): return
    d.unlocks.append(token(id,n))
    d.kits[id].job = 0
    r.band_bonus = 200 if n==6 else 400
    d.fame += r.band_bonus
    r.earned += r.band_bonus
