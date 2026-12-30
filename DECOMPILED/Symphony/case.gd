extends "res://Ascension/cases.gd"
func choose(id):
    var opened_before=opened
    super.choose(id)
    if opened_before and id!=null and not opened:
        hero.get_parent().choir()
