extends Control
## Boot menu — Premade Fight or Career Mode.


func _ready() -> void:
	_style_buttons()


func _style_buttons() -> void:
	_style_btn(%PremadeButton, Color(0.22, 0.28, 0.18), Color(0.55, 0.85, 0.45))
	_style_btn(%CareerButton, Color(0.32, 0.22, 0.1), Color(0.95, 0.78, 0.35))
	_style_btn(%QuitButton, Color(0.18, 0.14, 0.12), Color(0.55, 0.45, 0.38))


func _style_btn(btn: Button, bg: Color, border: Color) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.border_color = border
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 14
	normal.content_margin_bottom = 14
	var hover := normal.duplicate()
	hover.bg_color = Color(bg.r + 0.08, bg.g + 0.08, bg.b + 0.08)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", Color(0.98, 0.94, 0.88))
	btn.add_theme_color_override("font_hover_color", Color(1, 1, 1))


func _on_premade_pressed() -> void:
	## Clear any leftover career match so the fight uses the starter deck.
	CareerRun.match_pending = false
	CareerRun.match_config = {}
	CareerRun.awaiting_rewards = false
	get_tree().change_scene_to_file("res://main.tscn")


func _on_career_pressed() -> void:
	CareerRun.start_new_run()
	get_tree().change_scene_to_file("res://career_map.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
