# ==============================================================
# Editor.gd  —  Creador de desafios personalizados
# JAPI: Juegos Analogicos para Ingeniar
# ==============================================================
extends Control

var modo_actual: String = "menu"  # menu, editor, lista
var editor_cols: int = 7
var editor_rows: int = 5
var editor_tablero: Array = []
var editor_inicio: Vector2i = Vector2i(0, 0)
var editor_meta: Vector2i = Vector2i(6, 4)
var editor_dir: String = "E"
var editor_cartas_max: int = 15
var editor_portal_dest: Variant = null
var herramienta: String = "n"
var editor_nombre: String = ""
var tile_btns: Dictionary = {}

const TILE_SZ := 48
const TIPOS = ["n", "s", "m", "w", "a", "f", "h", "p", "t"]
const TIPO_NOMBRES = {"n": "Vacio", "s": "Inicio", "m": "Meta", "w": "Muro",
	"a": "Agua", "f": "Fuego", "h": "Hoyo", "p": "Portal", "t": "Trampolin"}
const TIPO_COLORES = {
	"n": Color(0.94, 0.91, 0.84), "s": Color(0.35, 0.65, 0.35),
	"m": Color(0.85, 0.31, 0.24), "w": Color(0.35, 0.25, 0.15),
	"a": Color(0.25, 0.52, 0.82), "f": Color(0.88, 0.42, 0.18),
	"h": Color(0.12, 0.08, 0.04), "p": Color(0.55, 0.35, 0.70),
	"t": Color(0.90, 0.75, 0.20),
}

func _ready() -> void:
	_mostrar_menu()

func _limpiar() -> void:
	for h in get_children():
		if h.name != "Fondo": h.queue_free()

func _fondo() -> void:
	if not has_node("Fondo"):
		var bg = ColorRect.new()
		bg.name = "Fondo"
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.color = Color(0.98, 0.965, 0.935)
		add_child(bg)
		move_child(bg, 0)

# ══════════════════════════════════════════════════════════════
# MENU: Crear nuevo o ver lista
# ══════════════════════════════════════════════════════════════
func _mostrar_menu() -> void:
	_limpiar(); _fondo()
	var vb = VBoxContainer.new()
	vb.name = "MenuVB"
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.offset_left = -200; vb.offset_top = -180
	vb.offset_right = 200; vb.offset_bottom = 180
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	add_child(vb)

	var titulo = Label.new()
	titulo.text = "Mis Desafios"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", Color(0.5, 0.25, 0.65))
	vb.add_child(titulo)

	var info = Label.new()
	info.text = "%d desafio%s creado%s" % [
		EstadoJuego.custom_levels.size(),
		"" if EstadoJuego.custom_levels.size() == 1 else "s",
		"" if EstadoJuego.custom_levels.size() == 1 else "s"]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 14)
	info.add_theme_color_override("font_color", Color(0.55, 0.48, 0.38))
	vb.add_child(info)

	var btn_crear = _btn("Crear nuevo desafio", Color(0.5, 0.25, 0.65), 18)
	btn_crear.pressed.connect(_mostrar_editor_config)
	vb.add_child(btn_crear)

	if EstadoJuego.custom_levels.size() > 0:
		var btn_jugar = _btn("Jugar mis desafios", Color(0.910, 0.518, 0.290), 18)
		btn_jugar.pressed.connect(func():
			EstadoJuego.en_tutorial = false
			EstadoJuego.en_custom = true
			EstadoJuego.nivel_actual = 0
			EstadoJuego.ir_a(EstadoJuego.ESCENA_DESAFIOS)
		)
		vb.add_child(btn_jugar)

	var btn_volver = _btn("Volver al menu", Color(0.6, 0.6, 0.65), 14)
	btn_volver.pressed.connect(func(): EstadoJuego.ir_a(EstadoJuego.ESCENA_INICIO))
	vb.add_child(btn_volver)

# ══════════════════════════════════════════════════════════════
# EDITOR CONFIG: tamaño del tablero
# ══════════════════════════════════════════════════════════════
func _mostrar_editor_config() -> void:
	_limpiar(); _fondo()
	var vb = VBoxContainer.new()
	vb.name = "ConfigVB"
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.offset_left = -220; vb.offset_top = -220
	vb.offset_right = 220; vb.offset_bottom = 220
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	add_child(vb)

	var titulo = Label.new()
	titulo.text = "Configurar tablero"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 24)
	titulo.add_theme_color_override("font_color", Color(0.5, 0.25, 0.65))
	vb.add_child(titulo)

	# Nombre
	var lbl_nom = Label.new()
	lbl_nom.text = "Nombre del desafio:"
	lbl_nom.add_theme_font_size_override("font_size", 13)
	lbl_nom.add_theme_color_override("font_color", Color(0.2, 0.15, 0.08))
	vb.add_child(lbl_nom)
	var txt_nombre = LineEdit.new()
	txt_nombre.name = "TxtNombre"
	txt_nombre.placeholder_text = "Mi desafio"
	txt_nombre.text = "Desafio personalizado"
	vb.add_child(txt_nombre)

	# Columnas
	vb.add_child(_spin_row("Columnas:", 3, 12, editor_cols, func(v): editor_cols = int(v)))
	# Filas
	vb.add_child(_spin_row("Filas:", 3, 10, editor_rows, func(v): editor_rows = int(v)))
	# Tarjetas max
	vb.add_child(_spin_row("Max tarjetas:", 5, 30, editor_cartas_max, func(v): editor_cartas_max = int(v)))
	# Direccion inicial
	var dir_row = HBoxContainer.new()
	dir_row.add_theme_constant_override("separation", 8)
	var lbl_dir = Label.new()
	lbl_dir.text = "Dir. inicial:"
	lbl_dir.add_theme_font_size_override("font_size", 13)
	lbl_dir.add_theme_color_override("font_color", Color(0.2, 0.15, 0.08))
	dir_row.add_child(lbl_dir)
	for d in ["N", "E", "S", "W"]:
		var btn_d = Button.new()
		btn_d.text = d
		btn_d.toggle_mode = true
		btn_d.button_pressed = d == editor_dir
		btn_d.custom_minimum_size = Vector2(40, 30)
		btn_d.pressed.connect(func(dir = d): editor_dir = dir)
		dir_row.add_child(btn_d)
	vb.add_child(dir_row)

	var btn_siguiente = _btn("Crear tablero", Color(0.5, 0.25, 0.65), 16)
	btn_siguiente.pressed.connect(func():
		editor_nombre = txt_nombre.text if txt_nombre.text != "" else "Desafio personalizado"
		_iniciar_tablero()
		_mostrar_editor()
	)
	vb.add_child(btn_siguiente)

	var btn_cancel = _btn("Cancelar", Color(0.6, 0.6, 0.65), 13)
	btn_cancel.pressed.connect(_mostrar_menu)
	vb.add_child(btn_cancel)

func _spin_row(label: String, min_v: int, max_v: int, val: int, callback: Callable) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var lbl = Label.new()
	lbl.text = label
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.2, 0.15, 0.08))
	lbl.custom_minimum_size = Vector2(120, 0)
	row.add_child(lbl)
	var spin = SpinBox.new()
	spin.min_value = min_v
	spin.max_value = max_v
	spin.value = val
	spin.value_changed.connect(callback)
	row.add_child(spin)
	return row

# ══════════════════════════════════════════════════════════════
# EDITOR: pintar el tablero
# ══════════════════════════════════════════════════════════════
func _iniciar_tablero() -> void:
	editor_tablero = []
	for i in range(editor_cols * editor_rows):
		editor_tablero.append("n")
	editor_inicio = Vector2i(0, 0)
	editor_meta = Vector2i(editor_cols - 1, editor_rows - 1)
	editor_tablero[0] = "s"
	editor_tablero[editor_tablero.size() - 1] = "m"

func _mostrar_editor() -> void:
	_limpiar(); _fondo()

	var vb_main = VBoxContainer.new()
	vb_main.name = "EditorMain"
	vb_main.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb_main.offset_left = 10; vb_main.offset_top = 10
	vb_main.offset_right = -10; vb_main.offset_bottom = -10
	vb_main.add_theme_constant_override("separation", 8)
	add_child(vb_main)

	# Top bar
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var btn_cancel = Button.new()
	btn_cancel.text = "< Cancelar"
	btn_cancel.pressed.connect(_mostrar_menu)
	btn_cancel.add_theme_font_size_override("font_size", 12)
	top.add_child(btn_cancel)
	var lbl_t = Label.new()
	lbl_t.text = "Editando: %s  (%dx%d)" % [editor_nombre, editor_cols, editor_rows]
	lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_t.add_theme_font_size_override("font_size", 16)
	lbl_t.add_theme_color_override("font_color", Color(0.5, 0.25, 0.65))
	top.add_child(lbl_t)
	var btn_guardar = _btn("Guardar", Color(0.35, 0.65, 0.35), 14)
	btn_guardar.custom_minimum_size = Vector2(100, 34)
	btn_guardar.pressed.connect(_guardar_custom)
	top.add_child(btn_guardar)
	vb_main.add_child(top)

	# Herramientas
	var tools = HBoxContainer.new()
	tools.name = "Tools"
	tools.add_theme_constant_override("separation", 4)
	var lbl_h = Label.new()
	lbl_h.text = "Pintar:"
	lbl_h.add_theme_font_size_override("font_size", 12)
	lbl_h.add_theme_color_override("font_color", Color(0.2, 0.15, 0.08))
	tools.add_child(lbl_h)
	for tipo in TIPOS:
		var btn = Button.new()
		btn.text = TIPO_NOMBRES[tipo]
		btn.custom_minimum_size = Vector2(60, 30)
		btn.add_theme_font_size_override("font_size", 10)
		var tsb = StyleBoxFlat.new()
		tsb.bg_color = TIPO_COLORES[tipo]
		tsb.set_corner_radius_all(6)
		tsb.set_content_margin_all(3)
		btn.add_theme_stylebox_override("normal", tsb)
		btn.add_theme_color_override("font_color", Color.WHITE if tipo != "n" else Color(0.3, 0.2, 0.1))
		btn.pressed.connect(func(t = tipo): herramienta = t)
		tools.add_child(btn)
	vb_main.add_child(tools)

	# Grid del tablero
	var grid = GridContainer.new()
	grid.name = "EditorGrid"
	grid.columns = editor_cols
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	tile_btns.clear()

	for fila in range(editor_rows):
		for col in range(editor_cols):
			var idx = fila * editor_cols + col
			var tipo = editor_tablero[idx]
			var btn = Button.new()
			btn.custom_minimum_size = Vector2(TILE_SZ, TILE_SZ)
			btn.text = TIPO_NOMBRES.get(tipo, "")[0] if tipo != "n" else ""
			_colorear_tile_btn(btn, tipo)
			btn.pressed.connect(_pintar_tile.bind(col, fila))
			grid.add_child(btn)
			tile_btns[Vector2i(col, fila)] = btn

	vb_main.add_child(grid)

func _colorear_tile_btn(btn: Button, tipo: String) -> void:
	var tsb = StyleBoxFlat.new()
	tsb.bg_color = TIPO_COLORES.get(tipo, TIPO_COLORES["n"])
	tsb.border_color = Color(0, 0, 0, 0.1)
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", tsb)
	btn.add_theme_color_override("font_color", Color.WHITE if tipo != "n" else Color(0.3, 0.2, 0.1))
	btn.add_theme_font_size_override("font_size", 10)

func _pintar_tile(col: int, fila: int) -> void:
	var idx = fila * editor_cols + col
	var tipo_anterior = editor_tablero[idx]

	# Si ponemos inicio o meta, quitar el anterior
	if herramienta == "s":
		var old_idx = editor_inicio.y * editor_cols + editor_inicio.x
		editor_tablero[old_idx] = "n"
		_refrescar_tile(editor_inicio)
		editor_inicio = Vector2i(col, fila)
	elif herramienta == "m":
		var old_idx = editor_meta.y * editor_cols + editor_meta.x
		editor_tablero[old_idx] = "n"
		_refrescar_tile(editor_meta)
		editor_meta = Vector2i(col, fila)

	editor_tablero[idx] = herramienta
	_refrescar_tile(Vector2i(col, fila))

func _refrescar_tile(pos: Vector2i) -> void:
	if not tile_btns.has(pos): return
	var btn = tile_btns[pos]
	var tipo = editor_tablero[pos.y * editor_cols + pos.x]
	btn.text = TIPO_NOMBRES.get(tipo, "")[0] if tipo != "n" else ""
	_colorear_tile_btn(btn, tipo)

func _guardar_custom() -> void:
	# Verificar que haya inicio y meta
	if not editor_tablero.has("s") or not editor_tablero.has("m"):
		return  # Silencioso, ya los ponemos por defecto

	var portal = null
	if editor_tablero.has("p"):
		# Portal dest = la casilla normal mas cercana a la meta
		portal = editor_meta + Vector2i(-1, 0)
		if portal.x < 0: portal = editor_meta + Vector2i(1, 0)

	var nivel = {
		"id": EstadoJuego.custom_levels.size() + 1,
		"nombre": editor_nombre,
		"desc": "Desafio personalizado",
		"dificultad": "medio",
		"cartas_max": editor_cartas_max,
		"cols": editor_cols,
		"rows": editor_rows,
		"tablero": editor_tablero.duplicate(),
		"inicio": editor_inicio,
		"meta": editor_meta,
		"dir": editor_dir,
		"cartas": ["av1", "av2", "av3", "ret", "gd", "gi", "nadar", "saltar", "romper", "trampo"],
		"portal_dest": portal,
		"objetivo": "Llega a la meta en %d movimientos o menos." % editor_cartas_max,
	}

	EstadoJuego.custom_levels.append(nivel)
	EstadoJuego.guardar_custom()
	_mostrar_menu()

# ══════════════════════════════════════════════════════════════
# HELPERS
# ══════════════════════════════════════════════════════════════
func _btn(texto: String, color: Color, font_sz: int) -> Button:
	var btn = Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(260, 44)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(8)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", font_sz)
	var sbh = sb.duplicate()
	sbh.bg_color = color.lightened(0.15)
	btn.add_theme_stylebox_override("hover", sbh)
	return btn
