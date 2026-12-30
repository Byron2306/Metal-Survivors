
extends HBoxContainer

@onready var gold_icon: TextureRect = $GoldIcon
@onready var gold_label: Label = $GoldLabel

func _ready() -> void :

    var cb = Callable(self, "_on_gold_changed")
    if Engine.has_singleton("Global"):
        var G = Engine.get_singleton("Global")
        if G and not G.gold_changed.is_connected(cb):
            G.gold_changed.connect(cb)

        _update_display(G.gold)
    else:

        if typeof(Global) != TYPE_NIL:
            if not Global.gold_changed.is_connected(cb):
                Global.gold_changed.connect(cb)
            _update_display(Global.gold)

func _on_gold_changed(new_amount: int) -> void :
    _update_display(new_amount)

    _animate_gold_change()

func _update_display(amount: int) -> void :
    if gold_label:
        gold_label.text = str(amount)

func _animate_gold_change() -> void :

    var tween = create_tween()
    tween.tween_property(self, "scale", Vector2(1.2, 1.2), 0.1)
    tween.tween_property(self, "scale", Vector2.ONE, 0.1)


    if gold_label:
        var original_color = gold_label.modulate
        gold_label.modulate = Color.YELLOW
        tween.tween_property(gold_label, "modulate", original_color, 0.2)
