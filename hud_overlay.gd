## HudOverlay — Canvas-layer HUD showing turn, day, and tide state.
class_name HudOverlay
extends CanvasLayer

@onready var _label: RichTextLabel = _make_label()


func _make_label() -> RichTextLabel:
	var lbl := RichTextLabel.new()
	lbl.bbcode_enabled = true
	lbl.fit_content    = true
	lbl.scroll_active  = false
	lbl.position       = Vector2(12.0, 8.0)
	lbl.size           = Vector2(320.0, 120.0)
	add_child(lbl)
	return lbl


## Refresh the HUD. Called by World whenever TurnManager or TideManager update.
func refresh(_turn: int, day: int, day_turn: int,
			tide_level: int, tide_lbl: String,
			high_in: int, high_lvl: int,
			low_in: int,  low_lvl: int,
			time_phase: String) -> void:

	var tide_color: String
	match tide_level:
		2:      tide_color = "#5ab4f5"
		1:      tide_color = "#4898d4"
		0:      tide_color = "#3070a0"
		_:      tide_color = "#1a4060"

	_label.text = (
		"[color=#e8c96a]Day %d[/color]  Turn %d / %d  [color=%s]%s[/color]\n" % [
			day + 1, day_turn + 1, TideManager.TURNS_PER_DAY,
			_phase_color(time_phase), time_phase]
		+ "[color=%s]Tide %+d \u2014 %s[/color]\n" % [tide_color, tide_level, tide_lbl]
		+ "[color=#5ab4f5]\u25b2 High %+d[/color] in %d turn%s   " % [
			high_lvl, high_in, "" if high_in == 1 else "s"]
		+ "[color=#1a4060]\u25bc Low %+d[/color] in %d turn%s" % [
			low_lvl, low_in, "" if low_in == 1 else "s"]
	)


func _phase_color(p: String) -> String:
	match p:
		"Dawn", "Dusk":       return "#f59642"
		"Morning", "Afternoon": return "#b0d4f0"
		"Noon":                return "#f5e880"
		_:                     return "#404870"  # Night
