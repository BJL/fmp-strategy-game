## HudOverlay — Canvas-layer HUD showing turn, day, tide state, and faction status.
class_name HudOverlay
extends CanvasLayer

@onready var _label: RichTextLabel = _make_label()
@onready var _faction_label: RichTextLabel = _make_faction_label()
@onready var _winner_label: RichTextLabel = _make_winner_label()


func _make_label() -> RichTextLabel:
	var lbl := RichTextLabel.new()
	lbl.bbcode_enabled = true
	lbl.fit_content    = true
	lbl.scroll_active  = false
	lbl.position       = Vector2(12.0, 8.0)
	lbl.size           = Vector2(320.0, 120.0)
	add_child(lbl)
	return lbl


func _make_faction_label() -> RichTextLabel:
	var lbl := RichTextLabel.new()
	lbl.bbcode_enabled = true
	lbl.fit_content    = true
	lbl.scroll_active  = false
	lbl.position       = Vector2(12.0, 130.0)
	lbl.size           = Vector2(320.0, 100.0)
	add_child(lbl)
	return lbl


func _make_winner_label() -> RichTextLabel:
	var lbl := RichTextLabel.new()
	lbl.bbcode_enabled = true
	lbl.fit_content    = true
	lbl.scroll_active  = false
	lbl.visible        = false
	lbl.position       = Vector2(0.0, 0.0)
	lbl.size           = Vector2(800.0, 60.0)
	add_child(lbl)
	return lbl


## Refresh the HUD.  Called by World whenever TurnManager or TideManager update.
## *faction_units* maps GameData.Faction → Array[Unit] of surviving units.
func refresh(_turn: int, day: int, day_turn: int,
			tide_level: int, tide_lbl: String,
			high_in: int, high_lvl: int,
			low_in: int,  low_lvl: int,
			time_phase: String,
			faction_units: Dictionary = {}) -> void:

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

	if not faction_units.is_empty():
		_refresh_factions(faction_units)


## Show a game-over banner with the winning faction's name.
func show_winner(winner_name: String, color_hex: String) -> void:
	var c: String = color_hex if color_hex != "" else "#ffffff"
	_winner_label.text = (
		"\n[center][color=%s][b]\u2605  %s WINS!  \u2605[/b][/color][/center]" % [c, winner_name.to_upper()]
	)
	_winner_label.visible = true


# ---------------------------------------------------------------------------
# Private
# ---------------------------------------------------------------------------

func _refresh_factions(faction_units: Dictionary) -> void:
	var text: String = ""
	for f: GameData.Faction in GameData.Faction.values():
		var units: Array = faction_units.get(f, [])
		var color: String = GameData.FACTION_HUD_COLORS[f]
		var name_str: String = GameData.FACTION_NAMES[f]
		if units.is_empty():
			text += "[color=#555555][s]%s — eliminated[/s][/color]\n" % name_str
		else:
			# Show each unit's HP as small filled/empty squares.
			var hp_bar: String = ""
			for u: Unit in units:
				hp_bar += _hp_bar(u.hp, GameData.UNIT_MAX_HP)
				hp_bar += "  "
			text += "[color=%s]%s:[/color]  %s\n" % [color, name_str, hp_bar.strip_edges()]
	_faction_label.text = text


func _hp_bar(current: int, max_hp: int) -> String:
	# Render HP as coloured squares: green when >50 %, yellow when >25 %, else red.
	var filled: int = current
	var pct: float  = float(current) / float(max_hp)
	var bar_color: String
	if pct > 0.5:
		bar_color = "#30cc40"
	elif pct > 0.25:
		bar_color = "#e8cc20"
	else:
		bar_color = "#e83030"
	return "[color=%s]%d/%d[/color]" % [bar_color, filled, max_hp]


func _phase_color(p: String) -> String:
	match p:
		"Dawn", "Dusk":       return "#f59642"
		"Morning", "Afternoon": return "#b0d4f0"
		"Noon":                return "#f5e880"
		_:                     return "#404870"  # Night
