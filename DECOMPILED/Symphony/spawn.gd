extends "res://Symphony/orchestra_base.gd"
func _ready()->void:
    boss_resource_paths.append("res://Symphony/cast18.tscn")
    super._ready()
    changetime.connect(get_parent().beat)

func _gate_scene(gate_time:int):
    return load("res://Symphony/cast%d.tscn"%(14+maxi(0,MINIBOSS_TIMES.find(gate_time))))

func _attach_miniboss_widget(widget:Node,mb:Node,gate_index:int)->void:
    super._attach_miniboss_widget(widget,mb,gate_index)
    if is_instance_valid(widget) and widget.has_node("Name"):
        widget.get_node("Name").text=get_parent().NAMES[gate_index]

var entrances=0
func get_random_position():
    if player and time<=3 and entrances<4:
        var offset=[Vector2(-215,74),Vector2(215,-74),Vector2(-202,-93),Vector2(202,93)][entrances]
        entrances+=1
        return player.global_position+offset
    return super.get_random_position()
