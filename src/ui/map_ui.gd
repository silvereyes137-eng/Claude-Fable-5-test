extends VBoxContainer
## World map: full minimap image with fog, player + portal markers.

const W := preload("res://src/ui/widgets.gd")

var map_view: Control
var _tex: ImageTexture


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var title := "WORLD MAP" if Game.current_area != null and Game.current_area.area_kind == "overworld" else "DUNGEON MAP"
	add_child(W.label(title, 18, Color("ffe88a"), true))
	map_view = Control.new()
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(map_view)
	map_view.draw.connect(_draw_map)
	add_child(W.label("Gold dot: you   -   Purple: dungeon portals   -   Unexplored areas are veiled.",
		10, Color("a6a5b8")))


func _draw_map() -> void:
	var area := Game.current_area
	if area == null or not is_instance_valid(area):
		return
	if _tex == null:
		_tex = ImageTexture.create_from_image(area.minimap_img)
	var avail: Vector2 = map_view.size
	var scale: float = minf(avail.x / area.grid_w, avail.y / area.grid_h)
	var draw_size := Vector2(area.grid_w, area.grid_h) * scale
	var origin := (avail - draw_size) / 2.0
	map_view.draw_texture_rect(_tex, Rect2(origin, draw_size), false)
	# fog of war
	var cell := 4.0 * scale
	for cy in range(0, area.grid_h / 4 + 1):
		for cx in range(0, area.grid_w / 4 + 1):
			if not area.is_explored(cx * 4, cy * 4):
				map_view.draw_rect(Rect2(origin + Vector2(cx * 4, cy * 4) * scale,
					Vector2(cell, cell)), Color(0.04, 0.03, 0.07, 0.85))
	# markers
	if area.area_kind == "overworld":
		for did in area.PORTALS:
			var c: Vector2i = area.PORTALS[did]
			if area.is_explored(c.x, c.y):
				map_view.draw_circle(origin + Vector2(c) * scale, 4.0, Color("bd8af0"))
	if Game.player != null and is_instance_valid(Game.player):
		var pp: Vector2 = Game.player.global_position / 16.0 * scale + origin
		map_view.draw_circle(pp, 5.0, Color("ffe88a"))
		map_view.draw_circle(pp, 3.0, Color("8c2230"))
