extends Node
## Loads assets/gen/manifest.json and builds every runtime resource:
## AtlasTextures, SpriteFrames libraries, the TileSet, the UI Theme, fonts,
## and audio streams. Everything else in the game asks this singleton.

var manifest: Dictionary = {}
var _sheet_tex: Dictionary = {}      # sheet name -> Texture2D
var _atlas_cache: Dictionary = {}    # sprite key -> AtlasTexture (first frame)
var _frame_cache: Dictionary = {}    # sprite key -> Array[AtlasTexture]
var _sf_cache: Dictionary = {}       # prefix -> SpriteFrames
var _audio_cache: Dictionary = {}    # audio key -> AudioStream

var tileset: TileSet
var tile_lookup: Dictionary = {}     # tile name (incl. _variant) -> {"src": int, "coords": Vector2i}
var tile_meta: Dictionary = {}       # base tile name -> meta dict

var theme: Theme
var font: FontFile
var font_big: FontFile
var font_out: FontFile
var font_out_big: FontFile

const TILE := 16


func _ready() -> void:
	var f := FileAccess.open("res://assets/gen/manifest.json", FileAccess.READ)
	manifest = JSON.parse_string(f.get_as_text())
	f.close()
	tile_meta = manifest.get("tiles", {})
	_load_fonts()
	_build_tileset()
	_build_theme()


func _tex(sheet: String) -> Texture2D:
	if not _sheet_tex.has(sheet):
		var info: Dictionary = manifest["sheets"][sheet]
		_sheet_tex[sheet] = load("res://assets/gen/" + String(info["file"]))
	return _sheet_tex[sheet]


func sheet_tex(sheet: String) -> Texture2D:
	return _tex(sheet)


func has_sprite(key: String) -> bool:
	return manifest["sprites"].has(key)


func atlas(key: String) -> AtlasTexture:
	if _atlas_cache.has(key):
		return _atlas_cache[key]
	var e: Dictionary = manifest["sprites"][key]
	var at := AtlasTexture.new()
	at.atlas = _tex(e["sheet"])
	at.region = Rect2(e["x"], e["y"], e["w"], e["h"])
	_atlas_cache[key] = at
	return at


func frames(key: String) -> Array:
	if _frame_cache.has(key):
		return _frame_cache[key]
	var e: Dictionary = manifest["sprites"][key]
	var arr: Array = []
	var count: int = int(e.get("count", 1))
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = _tex(e["sheet"])
		at.region = Rect2(e["x"] + i * e["w"], e["y"], e["w"], e["h"])
		arr.append(at)
	_frame_cache[key] = arr
	return arr


func anim_info(key: String) -> Dictionary:
	return manifest["sprites"][key]


## SpriteFrames for all anims under a prefix, e.g. "warrior" ->
## animations "idle_down", "walk_side", ... Cached.
func sprite_frames(prefix: String) -> SpriteFrames:
	if _sf_cache.has(prefix):
		return _sf_cache[prefix]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var pfx := prefix + "/"
	for key in manifest["sprites"]:
		if not String(key).begins_with(pfx):
			continue
		var e: Dictionary = manifest["sprites"][key]
		if e.get("kind", "") != "anim":
			continue
		var anim := String(key).substr(pfx.length())
		sf.add_animation(anim)
		sf.set_animation_speed(anim, float(e.get("fps", 8)))
		sf.set_animation_loop(anim, bool(e.get("loop", true)))
		for tex in frames(key):
			sf.add_frame(anim, tex)
	_sf_cache[prefix] = sf
	return sf


# ------------------------------------------------------------------ tiles --
func _register_tile(src: TileSetAtlasSource, src_id: int, name: String, e: Dictionary, meta: Dictionary) -> void:
	var coords := Vector2i(int(e["x"]) / TILE, int(e["y"]) / TILE)
	var count: int = int(e.get("count", 1))
	src.create_tile(coords)
	if count > 1:
		src.set_tile_animation_columns(coords, count)
		src.set_tile_animation_frames_count(coords, count)
		var fps: float = float(e.get("fps", 5))
		for i in count:
			src.set_tile_animation_frame_duration(coords, i, 1.0 / fps)
	if meta.get("solid", false):
		var td := src.get_tile_data(coords, 0)
		td.add_collision_polygon(0)
		var h := TILE / 2.0
		td.set_collision_polygon_points(0, 0, PackedVector2Array([
			Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]))
	tile_lookup[name] = {"src": src_id, "coords": coords}


func _build_tileset() -> void:
	tileset = TileSet.new()
	tileset.tile_size = Vector2i(TILE, TILE)
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, 1)  # world layer bit 1
	var src := TileSetAtlasSource.new()
	src.texture = _tex("tiles")
	src.texture_region_size = Vector2i(TILE, TILE)
	var src_id := tileset.add_source(src)
	for base_name in tile_meta:
		var meta: Dictionary = tile_meta[base_name]
		if meta.has("variants"):
			for i in int(meta["variants"]):
				var nm := "%s_%d" % [base_name, i]
				_register_tile(src, src_id, nm, manifest["sprites"]["tile/" + nm], meta)
		else:
			_register_tile(src, src_id, base_name, manifest["sprites"]["tile/" + base_name], meta)


func tile_id(name: String, variant: int = -1) -> Dictionary:
	if variant >= 0 and tile_lookup.has("%s_%d" % [name, variant]):
		return tile_lookup["%s_%d" % [name, variant]]
	if tile_lookup.has(name):
		return tile_lookup[name]
	return tile_lookup[name + "_0"]


func variants_of(name: String) -> int:
	return int(tile_meta.get(name, {}).get("variants", 1))


# ------------------------------------------------------------------ fonts --
func _load_fonts() -> void:
	font = load("res://assets/gen/fonts/ember.fnt")
	font_big = load("res://assets/gen/fonts/ember_big.fnt")
	font_out = load("res://assets/gen/fonts/ember_out.fnt")
	font_out_big = load("res://assets/gen/fonts/ember_out_big.fnt")
	for fnt in [font, font_big, font_out, font_out_big]:
		if fnt != null:
			fnt.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY


# ------------------------------------------------------------------ theme --
func nine(key: String, scale: float = 1.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = atlas("ui/" + key)
	var m: float = float(manifest["ui"].get(key, {}).get("margin", 6)) * scale
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	return sb


var _light_tex: Texture2D = null

func light_tex() -> Texture2D:
	if _light_tex == null:
		_light_tex = load("res://assets/gen/sheets/light_soft.png")
	return _light_tex


func ui_tex(key: String) -> AtlasTexture:
	return atlas("ui/" + key)


func icon(key: String) -> AtlasTexture:
	return atlas("icon/" + key)


func _build_theme() -> void:
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 14
	var btn_n := nine("btn_normal", 2.0)
	var btn_p := nine("btn_pressed", 2.0)
	var btn_h := nine("btn_hover", 2.0)
	var btn_d := nine("btn_disabled", 2.0)
	for cls in ["Button"]:
		theme.set_stylebox("normal", cls, btn_n)
		theme.set_stylebox("pressed", cls, btn_p)
		theme.set_stylebox("hover", cls, btn_h)
		theme.set_stylebox("disabled", cls, btn_d)
		theme.set_stylebox("focus", cls, StyleBoxEmpty.new())
		theme.set_color("font_color", cls, Color("f5e6bd"))
		theme.set_color("font_pressed_color", cls, Color("c9a86a"))
		theme.set_color("font_hover_color", cls, Color("fff3d6"))
		theme.set_color("font_disabled_color", cls, Color("807d94"))
		theme.set_font("font", cls, font)
		theme.set_font_size("font_size", cls, 14)
		theme.set_constant("h_separation", cls, 6)
	theme.set_stylebox("panel", "PanelContainer", nine("panel_dark", 2.0))
	theme.set_color("font_color", "Label", Color("f5e6bd"))
	theme.set_font("font", "Label", font)
	theme.set_font_size("font_size", "Label", 14)
	theme.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	var slider_bg := nine("inset", 2.0)
	theme.set_stylebox("slider", "HSlider", slider_bg)
	theme.set_stylebox("grabber_area", "HSlider", nine("btn_pressed", 1.0))
	theme.set_stylebox("grabber_area_highlight", "HSlider", nine("btn_hover", 1.0))
	theme.set_icon("grabber", "HSlider", ui_tex("joy_knob"))
	theme.set_icon("grabber_highlight", "HSlider", ui_tex("joy_knob"))


# ------------------------------------------------------------------ audio --
func sound(key: String) -> AudioStream:
	if _audio_cache.has(key):
		return _audio_cache[key]
	if not manifest["audio"].has(key):
		push_warning("missing audio: " + key)
		return null
	var e: Dictionary = manifest["audio"][key]
	var stream: AudioStream = load("res://assets/gen/" + String(e["file"]))
	if stream is AudioStreamWAV and bool(e.get("loop", false)):
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = stream.data.size() / 2  # 16-bit mono
	_audio_cache[key] = stream
	return stream
