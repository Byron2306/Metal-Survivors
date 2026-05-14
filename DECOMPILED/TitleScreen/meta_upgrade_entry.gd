extends HBoxContainer

signal purchase_request(id: String)

@onready var icon: TextureRect = $Icon
@onready var name_label: Label = $TextColumn / Name
@onready var desc_label: Label = $TextColumn / Desc
@onready var level_label: Label = $TextColumn / Level
@onready var cost_label: Label = $CostColumn / CostLabel
@onready var buy_button: Button = $CostColumn / BuyButton

var upgrade_id: String = ""

func set_data(id: String, data: Dictionary, level: int, gold: int) -> void :
    upgrade_id = id
    if icon:
        var tex_path: String = data.get("icon", "")
        if tex_path != "":
            icon.texture = load(tex_path)
    if name_label:
        name_label.text = data.get("name", id)
    if desc_label:
        desc_label.text = data.get("desc", "")
    var max_level: int = int(data.get("max_level", 0))
    if level_label:
        level_label.text = "Level %d / %d" % [level, max_level]
    var is_maxed: = level >= max_level
    var cost: = Global.get_meta_cost(id)
    if cost_label:
        cost_label.text = "Maxed" if is_maxed else "Cost: %d" % cost
    if buy_button:
        buy_button.disabled = is_maxed or gold < cost
        buy_button.text = "Buy" if not is_maxed else "Owned"

func _on_BuyButton_pressed() -> void :
    if upgrade_id == "":
        return
    purchase_request.emit(upgrade_id)
