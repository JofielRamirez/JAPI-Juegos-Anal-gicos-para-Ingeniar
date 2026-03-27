# ==============================================================
# Juego.gd  —  Pantalla principal del juego
# JAPI: Juegos Analogicos para Ingeniar
# ==============================================================
extends Control

# ── Nodos ──────────────────────────────────────────────────
@onready var lbl_titulo:        Label         = $VBox/Header/Centro/LblTitulo
@onready var lbl_sub:           Label         = $VBox/Header/Centro/LblSub
@onready var lbl_objetivo:      Label         = $VBox/Layout/Panel/Scroll/PanelVBox/LblObjetivo
@onready var lbl_cartas_left:   Label         = $VBox/Layout/Panel/Scroll/PanelVBox/LblCartasLeft
@onready var contenedor_cartas: GridContainer = $VBox/Layout/Panel/Scroll/PanelVBox/ContenedorCartas
@onready var card_seq:          PanelContainer= $VBox/Layout/Panel/Scroll/PanelVBox/CardSeq
@onready var contenedor_seq:    HFlowContainer= $VBox/Layout/Panel/Scroll/PanelVBox/CardSeq/SeqVBox/ContenedorSeq
@onready var lbl_mensaje:       Label         = $VBox/Layout/Panel/Scroll/PanelVBox/LblMensaje
@onready var btn_ejecutar:      Button        = $VBox/Layout/Panel/Scroll/PanelVBox/BtnEjecutar
@onready var btn_borrar:        Button        = $VBox/Layout/Panel/Scroll/PanelVBox/BtnBorrar
@onready var tablero_grid:      GridContainer = $VBox/Layout/TableroArea/Tablero
@onready var robot_control:     Control       = $VBox/Layout/TableroArea/Robot
@onready var btn_volver:        Button        = $VBox/Header/BtnVolver
@onready var btn_reset:         Button        = $VBox/Header/BtnReset

# ── Estado ─────────────────────────────────────────────────
var desafio:          Dictionary = {}
var pos_robot:        Vector2i   = Vector2i.ZERO
var dir_robot:        String     = "S"
var secuencia:        Array      = []
var ejecutando:       bool       = false
var motor:            Motor      = Motor.new()
var tiles:            Dictionary = {}
var muros_destruidos: Array      = []

var tile_size: float = 64.0  # Se calcula dinamicamente en _tablero()

# ── Colores ────────────────────────────────────────────────
const COL_INFO     = Color(0.29, 0.565, 0.851)
const COL_ERROR    = Color(0.851, 0.31, 0.239)
const COL_OK       = Color(0.3, 0.65, 0.3)
const COL_MOVER    = Color(0.2, 0.55, 0.2)
const COL_GIRAR    = Color(0.85, 0.55, 0.1)
const COL_ESPECIAL = Color(0.5, 0.25, 0.65)

# ── Sonidos ────────────────────────────────────────────────
var snd_move: AudioStreamPlayer
var snd_turn: AudioStreamPlayer
var snd_error: AudioStreamPlayer
var snd_win: AudioStreamPlayer
var snd_click: AudioStreamPlayer
var snd_special: AudioStreamPlayer

# ── Texturas de iconos (generadas al vuelo) ────────────────
var icon_textures: Dictionary = {}

# ══════════════════════════════════════════════════════════════
# READY
# ══════════════════════════════════════════════════════════════
func _ready() -> void:
	desafio = EstadoJuego.get_niveles()[EstadoJuego.nivel_actual]
	# FIX: asignar dir_robot ANTES de colocar el robot
	pos_robot = desafio.inicio
	dir_robot = desafio.dir
	motor.desafio = desafio
	motor.muros_destruidos = muros_destruidos

	btn_volver.pressed.connect(func(): EstadoJuego.ir_a(EstadoJuego.ESCENA_DESAFIOS))
	btn_reset.pressed.connect(reset_nivel)
	btn_ejecutar.pressed.connect(_on_ejecutar)
	btn_borrar.pressed.connect(limpiar)

	_generar_iconos()
	_crear_sonidos()
	_header()
	_modo()
	_cartas()
	_actualizar_left()
	_msg("Toca una tarjeta para comenzar", "info")

	# Esperar a que el layout tenga tamanio real
	await get_tree().process_frame
	await get_tree().process_frame

	# Ahora si construir tablero con tamanio dinamico
	_tablero()
	_construir_robot()

	await get_tree().process_frame
	await get_tree().process_frame
	_colocar_robot(desafio.inicio, false)

	modulate.a = 0
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.3)

	# Mostrar popup de mecanica al inicio del tutorial
	if EstadoJuego.en_tutorial and desafio.has("mecanica"):
		await get_tree().create_timer(0.4).timeout
		_mostrar_popup_mecanica()

	# Conectar resize DESPUES de que todo el setup inicial este completo
	await get_tree().process_frame
	get_tree().root.size_changed.connect(_on_resize)

func _on_resize() -> void:
	if ejecutando: return
	_tablero()
	# Esperar 2 frames para que el layout se actualice
	await get_tree().process_frame
	await get_tree().process_frame
	_colocar_robot(pos_robot, false)

# ══════════════════════════════════════════════════════════════
# GENERACION DE ICONOS (dibujos vectoriales en ImageTexture)
# ══════════════════════════════════════════════════════════════
func _generar_iconos() -> void:
	icon_textures["s"] = _icon_inicio()
	icon_textures["m"] = _icon_meta()
	icon_textures["a"] = _icon_agua()
	icon_textures["f"] = _icon_fuego()
	icon_textures["w"] = _icon_muro()
	icon_textures["h"] = _icon_hoyo()
	icon_textures["p"] = _icon_portal()
	icon_textures["t"] = _icon_trampo()

func _icon_img(sz: int = 32) -> Image:
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img

func _icon_inicio() -> ImageTexture:
	var img = _icon_img()
	# Bandera verde: mastil + bandera triangular
	for y in range(4, 28): img.set_pixel(8, y, Color.WHITE)
	for row in range(4, 16):
		var w = int((16 - row + 4) * 1.2)
		for col in range(9, min(9 + w, 32)):
			img.set_pixel(col, row, Color(0.3, 0.8, 0.3))
	return ImageTexture.create_from_image(img)

func _icon_meta() -> ImageTexture:
	var img = _icon_img()
	# Estrella de 5 puntas
	var cx := 16.0; var cy := 16.0; var r_out := 12.0; var r_in := 5.0
	var puntos: Array[Vector2] = []
	for i in range(10):
		var angle = -PI / 2.0 + i * PI / 5.0
		var r = r_out if i % 2 == 0 else r_in
		puntos.append(Vector2(cx + cos(angle) * r, cy + sin(angle) * r))
	_fill_polygon_img(img, puntos, Color(1.0, 0.85, 0.1))
	return ImageTexture.create_from_image(img)

func _icon_agua() -> ImageTexture:
	var img = _icon_img()
	# 3 ondas azules
	for wave in range(3):
		var base_y = 10 + wave * 7
		for x in range(4, 28):
			var y = base_y + int(sin(x * 0.5) * 2)
			if y >= 0 and y < 32:
				img.set_pixel(x, y, Color(0.4, 0.7, 1.0))
				if y + 1 < 32: img.set_pixel(x, y + 1, Color(0.3, 0.6, 0.95))
	return ImageTexture.create_from_image(img)

func _icon_fuego() -> ImageTexture:
	var img = _icon_img()
	# Llama: naranja con centro amarillo
	for y in range(6, 28):
		var t = float(y - 6) / 22.0
		var w = int(t * 8 + 2)
		var cx = 16
		for x in range(cx - w, cx + w):
			if x >= 0 and x < 32:
				var inner = abs(x - cx) < w / 2
				img.set_pixel(x, y, Color(1.0, 0.9, 0.2) if inner else Color(1.0, 0.45, 0.1))
	return ImageTexture.create_from_image(img)

func _icon_muro() -> ImageTexture:
	var img = _icon_img()
	# Ladrillos
	var brick_col = Color(0.7, 0.45, 0.25)
	var mortar = Color(0.85, 0.8, 0.7)
	img.fill(mortar)
	for row in range(4):
		var y0 = row * 8
		var offset = 0 if row % 2 == 0 else 8
		for bx in range(0, 32, 16):
			var x0 = bx + offset
			for y in range(y0, min(y0 + 6, 32)):
				for x in range(x0, min(x0 + 14, 32)):
					if x >= 0: img.set_pixel(x, y, brick_col)
	return ImageTexture.create_from_image(img)

func _icon_hoyo() -> ImageTexture:
	var img = _icon_img()
	# Circulo oscuro con borde
	var cx := 16.0; var cy := 16.0
	for y in range(32):
		for x in range(32):
			var d = Vector2(x - cx, y - cy).length()
			if d < 10: img.set_pixel(x, y, Color(0.05, 0.02, 0.0))
			elif d < 12: img.set_pixel(x, y, Color(0.25, 0.15, 0.08))
	return ImageTexture.create_from_image(img)

func _icon_portal() -> ImageTexture:
	var img = _icon_img()
	# Espiral / anillos concentricos morados
	var cx := 16.0; var cy := 16.0
	for y in range(32):
		for x in range(32):
			var d = Vector2(x - cx, y - cy).length()
			if d < 13:
				var ring = int(d) % 4
				if ring < 2:
					img.set_pixel(x, y, Color(0.6, 0.3, 0.85))
				else:
					img.set_pixel(x, y, Color(0.4, 0.15, 0.6))
	return ImageTexture.create_from_image(img)

func _icon_trampo() -> ImageTexture:
	var img = _icon_img()
	# Triangulo apuntando arriba (trampoln)
	for y in range(6, 28):
		var t = float(y - 6) / 22.0
		var half_w = int((1.0 - t) * 0.5 + t * 10)
		var cx = 16
		for x in range(cx - half_w, cx + half_w):
			if x >= 0 and x < 32:
				img.set_pixel(x, y, Color(0.95, 0.75, 0.15))
	# Resorte debajo
	for x in range(10, 22):
		if x % 3 != 0:
			for y in range(24, 28):
				if y < 32: img.set_pixel(x, y, Color(0.6, 0.6, 0.6))
	return ImageTexture.create_from_image(img)

func _fill_polygon_img(img: Image, puntos: Array[Vector2], col: Color) -> void:
	# Scanline fill simple para estrella
	for y in range(32):
		var nodes: Array[float] = []
		var n = puntos.size()
		var j = n - 1
		for i in range(n):
			var pi = puntos[i]; var pj = puntos[j]
			if (pi.y < y and pj.y >= y) or (pj.y < y and pi.y >= y):
				nodes.append(pi.x + (y - pi.y) / (pj.y - pi.y) * (pj.x - pi.x))
			j = i
		nodes.sort()
		for i in range(0, nodes.size() - 1, 2):
			var x0 = max(0, int(nodes[i]))
			var x1 = min(31, int(nodes[i + 1]))
			for x in range(x0, x1 + 1):
				img.set_pixel(x, y, col)

# ══════════════════════════════════════════════════════════════
# SONIDOS PROCEDURALES
# ══════════════════════════════════════════════════════════════
func _crear_sonidos() -> void:
	snd_move = _crear_audio(220.0, 0.08, -12.0)
	snd_turn = _crear_audio(330.0, 0.06, -14.0)
	snd_error = _crear_audio(110.0, 0.2, -10.0)
	snd_win = _crear_audio(440.0, 0.3, -8.0)
	snd_click = _crear_audio(500.0, 0.04, -16.0)
	snd_special = _crear_audio(380.0, 0.12, -11.0)

func _crear_audio(freq: float, dur: float, vol: float) -> AudioStreamPlayer:
	var player = AudioStreamPlayer.new()
	add_child(player)
	var gen = AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = dur + 0.05
	player.stream = gen
	player.volume_db = vol
	player.set_meta("freq", freq)
	player.set_meta("dur", dur)
	return player

func _reproducir_tono(player: AudioStreamPlayer) -> void:
	if not player or not player.stream: return
	player.play()
	var playback = player.get_stream_playback() as AudioStreamGeneratorPlayback
	if not playback: return
	var freq = player.get_meta("freq") as float
	var dur = player.get_meta("dur") as float
	var rate = (player.stream as AudioStreamGenerator).mix_rate
	var samples = int(rate * dur)
	var phase = 0.0
	var increment = freq / rate
	for i in range(samples):
		var t = float(i) / float(samples)
		var envelope = (1.0 - t) * (1.0 - t)
		var sample = sin(phase * TAU) * envelope * 0.3
		playback.push_frame(Vector2(sample, sample))
		phase += increment

# ══════════════════════════════════════════════════════════════
# HEADER
# ══════════════════════════════════════════════════════════════
func _header() -> void:
	if EstadoJuego.en_tutorial:
		lbl_titulo.text = "Tutorial %d: %s" % [desafio.id, desafio.nombre]
		lbl_sub.text = "Tutorial"
		lbl_sub.add_theme_color_override("font_color", Color(0.29, 0.565, 0.851))
	else:
		lbl_titulo.text = "Desafio %d: %s" % [desafio.id, desafio.nombre]
		lbl_sub.text = "%s  |  Modo %s" % [
			desafio.get("dificultad", "medio").capitalize(),
			"Facil" if EstadoJuego.modo == "facil" else "Dificil"
		]

func _modo() -> void:
	card_seq.visible    = EstadoJuego.modo == "dificil"
	btn_ejecutar.visible = EstadoJuego.modo == "dificil"

# ══════════════════════════════════════════════════════════════
# TABLERO
# ══════════════════════════════════════════════════════════════
func _tablero() -> void:
	for h in tablero_grid.get_children(): h.queue_free()
	tiles.clear()
	tablero_grid.columns = desafio.cols

	# Calcular tile_size para llenar el area disponible
	var tablero_area = tablero_grid.get_parent() as Control
	var area_size = tablero_area.size
	if area_size.x < 10 or area_size.y < 10:
		area_size = get_viewport_rect().size * Vector2(0.6, 0.85)

	var gap = 2  # separacion entre tiles en el grid
	var max_tile_w = (area_size.x - gap * (desafio.cols - 1)) / desafio.cols
	var max_tile_h = (area_size.y - gap * (desafio.rows - 1)) / desafio.rows
	tile_size = floor(min(max_tile_w, max_tile_h))
	tile_size = clamp(tile_size, 36, 160)

	for fila in range(desafio.rows):
		for col in range(desafio.cols):
			var tipo = _tipo_actual(col, fila)
			var tile = _tile(tipo)
			tablero_grid.add_child(tile)
			tiles[Vector2i(col, fila)] = tile

func _tile(tipo: String) -> Control:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(tile_size, tile_size)
	var s = StyleBoxFlat.new()
	s.bg_color = _color_tile(tipo)
	s.border_color = Color(0, 0, 0, 0.08)
	s.set_border_width_all(1)
	s.set_corner_radius_all(max(4, int(tile_size * 0.12)))
	panel.add_theme_stylebox_override("panel", s)

	var vb = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER

	# Icono dibujado - escala con el tile
	if icon_textures.has(tipo):
		var tex_rect = TextureRect.new()
		tex_rect.texture = icon_textures[tipo]
		var icon_sz = max(16, int(tile_size * 0.45))
		tex_rect.custom_minimum_size = Vector2(icon_sz, icon_sz)
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(tex_rect)

	# Texto descriptivo - escala con el tile
	var nombres = {"s": "INICIO", "m": "META", "a": "AGUA", "f": "FUEGO",
					"w": "MURO", "h": "HOYO", "p": "PORTAL", "t": "TRAMPO"}
	if nombres.has(tipo):
		var lbl = Label.new()
		lbl.text = nombres[tipo]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		var font_sz = max(7, int(tile_size * 0.14))
		lbl.add_theme_font_size_override("font_size", font_sz)
		lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
		vb.add_child(lbl)

	panel.add_child(vb)

	if tipo in ["p", "t", "f"]:
		_animar_tile(panel)

	return panel

func _animar_tile(panel: Control) -> void:
	var tw = create_tween().set_loops()
	tw.tween_property(panel, "modulate:a", 0.85, 0.8).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(panel, "modulate:a", 1.0, 0.8).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

func _color_tile(tipo: String) -> Color:
	match tipo:
		"n": return Color(0.94, 0.91, 0.84)
		"s": return Color(0.35, 0.65, 0.35)
		"m": return Color(0.85, 0.31, 0.24)
		"a": return Color(0.25, 0.52, 0.82)
		"f": return Color(0.88, 0.42, 0.18)
		"w": return Color(0.35, 0.25, 0.15)
		"h": return Color(0.12, 0.08, 0.04)
		"p": return Color(0.55, 0.35, 0.70)
		"t": return Color(0.90, 0.75, 0.20)
	return Color(0.94, 0.91, 0.84)

func _tipo_actual(col: int, fila: int) -> String:
	if muros_destruidos.has(Vector2i(col, fila)): return "n"
	return desafio.tablero[fila * desafio.cols + col]

func _destruir_muro(pos: Vector2i) -> void:
	if not tiles.has(pos): return
	var tile = tiles[pos] as PanelContainer
	var tw = create_tween()
	tw.tween_property(tile, "modulate", Color(1, 1, 1, 0.3), 0.15)
	tw.tween_callback(func():
		var s = StyleBoxFlat.new()
		s.bg_color = _color_tile("n")
		s.border_color = Color(0, 0, 0, 0.08)
		s.set_border_width_all(1)
		s.set_corner_radius_all(8)
		tile.add_theme_stylebox_override("panel", s)
		for h in tile.get_children():
			h.queue_free()
		tile.modulate = Color.WHITE
	)

# ══════════════════════════════════════════════════════════════
# ROBOT
# ══════════════════════════════════════════════════════════════
func _construir_robot() -> void:
	var cuerpo = robot_control.get_node_or_null("Cuerpo")
	if not cuerpo: return
	for child in cuerpo.get_children():
		child.queue_free()
	await get_tree().process_frame

	var skin = EstadoJuego.get_skin()

	# Fondo
	var fondo = ColorRect.new()
	fondo.name = "FondoRobot"
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.color = skin.cuerpo
	cuerpo.add_child(fondo)

	# Ojos
	_add_ojo(cuerpo, 10, 8, skin.ojos, skin.pupila)
	_add_ojo(cuerpo, 34, 8, skin.ojos, skin.pupila)

	# Boca
	var boca = ColorRect.new()
	boca.offset_left = 16; boca.offset_top = 30
	boca.offset_right = 40; boca.offset_bottom = 35
	boca.color = skin.cuerpo.darkened(0.15)
	boca.color.a = 0.7
	cuerpo.add_child(boca)

	# Flecha grande (apunta abajo = Sur cuando rotation=0)
	var tallo = ColorRect.new()
	tallo.offset_left = 24; tallo.offset_top = 38
	tallo.offset_right = 32; tallo.offset_bottom = 48
	tallo.color = skin.flecha
	cuerpo.add_child(tallo)
	for data in [[18, 48, 38, 52], [21, 52, 35, 56], [24, 56, 32, 60]]:
		var r = ColorRect.new()
		r.offset_left = data[0]; r.offset_top = data[1]
		r.offset_right = data[2]; r.offset_bottom = data[3]
		r.color = skin.flecha
		cuerpo.add_child(r)

	# Antena
	var antena = ColorRect.new()
	antena.offset_left = 25; antena.offset_top = -8
	antena.offset_right = 31; antena.offset_bottom = 4
	antena.color = skin.cuerpo
	cuerpo.add_child(antena)
	var bol = ColorRect.new()
	bol.offset_left = 22; bol.offset_top = -14
	bol.offset_right = 34; bol.offset_bottom = -4
	bol.color = skin.antena
	cuerpo.add_child(bol)

func _add_ojo(parent: Control, x: int, y: int, col_ojo: Color = Color.WHITE, col_pupila: Color = Color(0.1, 0.05, 0.0)) -> void:
	var blanco = ColorRect.new()
	blanco.offset_left = x; blanco.offset_top = y
	blanco.offset_right = x + 14; blanco.offset_bottom = y + 16
	blanco.color = col_ojo
	parent.add_child(blanco)
	var pupila = ColorRect.new()
	pupila.offset_left = x + 4; pupila.offset_top = y + 4
	pupila.offset_right = x + 10; pupila.offset_bottom = y + 12
	pupila.color = col_pupila
	parent.add_child(pupila)

func _colocar_robot(pos: Vector2i, animar: bool = true) -> void:
	pos_robot = pos
	var tile = tiles.get(pos) as Control
	if not tile: return
	var tablero_area = tablero_grid.get_parent()
	var tile_pos_global = tile.global_position
	var area_pos_global = tablero_area.global_position
	var rel = tile_pos_global - area_pos_global

	# Robot siempre 56x56 base, escalamos para que quepa bien en el tile
	var robot_base = 56.0
	var robot_scale_factor = clamp(tile_size / 70.0, 0.6, 1.5)
	robot_control.scale = Vector2(robot_scale_factor, robot_scale_factor)
	var robot_real = robot_base * robot_scale_factor
	var target = rel + Vector2(tile_size, tile_size) / 2.0 - Vector2(robot_real, robot_real) / 2.0

	if not animar:
		robot_control.position = target
	else:
		var tw = create_tween()
		tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(robot_control, "position", target, 0.35)
	_rotar_robot(dir_robot, animar)

func _rotar_robot(dir: String, animar: bool = true) -> void:
	var cuerpo = robot_control.get_node_or_null("Cuerpo")
	if not cuerpo: return
	cuerpo.pivot_offset = Vector2(28, 28)
	var angulos = {"S": 0.0, "W": 90.0, "N": 180.0, "E": -90.0}
	var target_angle = deg_to_rad(angulos.get(dir, 0.0))

	var lbl = robot_control.get_node_or_null("LblDir")
	var flechas = {"N": "Norte", "S": "Sur", "E": "Este", "W": "Oeste"}
	if lbl: lbl.text = flechas.get(dir, "Sur")

	if not animar:
		cuerpo.rotation = target_angle
	else:
		var tw = create_tween()
		tw.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(cuerpo, "rotation", target_angle, 0.25)

# ══════════════════════════════════════════════════════════════
# CARTAS
# ══════════════════════════════════════════════════════════════
func _cartas() -> void:
	for h in contenedor_cartas.get_children(): h.queue_free()
	var cartas_a_mostrar: Array
	if EstadoJuego.en_tutorial:
		# Tutorial: solo las cartas del desafio
		cartas_a_mostrar = desafio.cartas
	else:
		# Desafios y custom: TODAS las cartas disponibles
		cartas_a_mostrar = Datos.CARTAS.keys()
	for id in cartas_a_mostrar:
		var def = Datos.CARTAS.get(id)
		if not def: continue
		contenedor_cartas.add_child(_crear_boton_carta(id, def))

func _crear_boton_carta(id: String, def: Dictionary) -> Button:
	var btn = Button.new()
	btn.name = "CB_" + id
	btn.text = def.nombre
	btn.custom_minimum_size = Vector2(130, 44)

	var c: Color
	match def.tipo:
		"mover": c = COL_MOVER
		"girar": c = COL_GIRAR
		_: c = COL_ESPECIAL

	btn.add_theme_color_override("font_color", c)
	btn.add_theme_font_size_override("font_size", 14)

	var sb = StyleBoxFlat.new()
	sb.bg_color = c.lightened(0.85)
	sb.border_color = c.lightened(0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(6)
	btn.add_theme_stylebox_override("normal", sb)

	var sb_hover = sb.duplicate()
	sb_hover.bg_color = c.lightened(0.75)
	sb_hover.border_color = c
	btn.add_theme_stylebox_override("hover", sb_hover)

	var sb_pressed = sb.duplicate()
	sb_pressed.bg_color = c.lightened(0.65)
	btn.add_theme_stylebox_override("pressed", sb_pressed)

	if EstadoJuego.modo == "facil":
		btn.pressed.connect(_carta_inmediata.bind(id))
	else:
		btn.pressed.connect(_agregar_carta.bind(id))
	return btn

func _actualizar_left() -> void:
	var rest = desafio.cartas_max - secuencia.size()
	lbl_cartas_left.text = "%d tarjetas restantes" % rest
	if EstadoJuego.en_tutorial and desafio.has("mecanica"):
		lbl_objetivo.text = desafio.mecanica + "\n\n" + desafio.objetivo
	else:
		lbl_objetivo.text = desafio.objetivo
	if rest <= 2 and rest > 0:
		lbl_cartas_left.add_theme_color_override("font_color", COL_GIRAR)
	elif rest <= 0:
		lbl_cartas_left.add_theme_color_override("font_color", COL_ERROR)
	else:
		lbl_cartas_left.add_theme_color_override("font_color", COL_INFO)
	if EstadoJuego.modo == "dificil":
		_bloquear(rest <= 0)

func _bloquear(b: bool) -> void:
	for btn in contenedor_cartas.get_children():
		if btn is Button: btn.disabled = b

# ══════════════════════════════════════════════════════════════
# SECUENCIA VISUAL (modo dificil)
# ══════════════════════════════════════════════════════════════
func _seq_add(id: String, idx: int) -> void:
	var def = Datos.CARTAS.get(id)
	if not def: return
	var btn = Button.new()
	btn.text = "%d. %s" % [idx + 1, def.nombre]
	btn.tooltip_text = "Clic para quitar"
	btn.pressed.connect(_quitar_carta.bind(idx))
	btn.add_theme_font_size_override("font_size", 12)

	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.92, 0.88)
	sb.border_color = Color(0.8, 0.75, 0.65)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(4)
	btn.add_theme_stylebox_override("normal", sb)
	contenedor_seq.add_child(btn)

	btn.modulate.a = 0; btn.scale = Vector2(0.8, 0.8)
	var tw = create_tween().set_parallel()
	tw.tween_property(btn, "modulate:a", 1.0, 0.2)
	tw.tween_property(btn, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)

func _seq_clear() -> void:
	for h in contenedor_seq.get_children(): h.queue_free()

func _seq_mark(idx: int, estado: String) -> void:
	if idx >= contenedor_seq.get_child_count(): return
	var btn = contenedor_seq.get_child(idx) as Button
	if not btn: return
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	match estado:
		"activa":
			btn.add_theme_color_override("font_color", Color(0.85, 0.65, 0.0))
			sb.bg_color = Color(1.0, 0.95, 0.8)
			sb.border_color = Color(0.85, 0.65, 0.0)
			sb.set_border_width_all(2)
		"ejecutada":
			btn.add_theme_color_override("font_color", Color(0.3, 0.62, 0.3))
			sb.bg_color = Color(0.9, 0.96, 0.9)
			sb.border_color = Color(0.3, 0.62, 0.3)
			sb.set_border_width_all(1)
	btn.add_theme_stylebox_override("normal", sb)

# ══════════════════════════════════════════════════════════════
# MODO FACIL
# ══════════════════════════════════════════════════════════════
func _carta_inmediata(id: String) -> void:
	if ejecutando: return
	if secuencia.size() >= desafio.cartas_max:
		_msg("Ya no tienes tarjetas! Pulsa Reiniciar.", "error"); return

	_reproducir_tono(snd_click)
	ejecutando = true; _bloquear(true)
	var res: Motor.ResultadoCarta = motor.aplicar_carta(id, pos_robot, dir_robot)
	secuencia.append(id); _actualizar_left()

	if res.error != "":
		_animacion_error()
		_reproducir_tono(snd_error)
		_msg(res.error, "error")
		ejecutando = false; _bloquear(false)
		await get_tree().create_timer(0.8).timeout
		_mostrar_derrota(res.error)
		return

	for mp in res.muros_destruidos:
		muros_destruidos.append(mp); motor.muros_destruidos = muros_destruidos
		_destruir_muro(mp); _reproducir_tono(snd_special)

	if id == "gd" or id == "gi":
		_reproducir_tono(snd_turn)
	elif Datos.CARTAS.has(id) and Datos.CARTAS[id].tipo == "especial":
		_reproducir_tono(snd_special)
	else:
		_reproducir_tono(snd_move)

	dir_robot = res.dir; pos_robot = res.pos
	_colocar_robot(pos_robot, true)
	if res.mensajes.size() > 0: _msg(" - ".join(res.mensajes), "info")

	await get_tree().create_timer(0.45).timeout
	ejecutando = false; _bloquear(false)
	if res.victoria: _victoria()

# ══════════════════════════════════════════════════════════════
# MODO DIFICIL
# ══════════════════════════════════════════════════════════════
func _agregar_carta(id: String) -> void:
	if ejecutando or secuencia.size() >= desafio.cartas_max: return
	_reproducir_tono(snd_click)
	secuencia.append(id); _seq_add(id, secuencia.size() - 1); _actualizar_left()

func _quitar_carta(idx: int) -> void:
	if ejecutando: return
	secuencia.remove_at(idx); _seq_clear()
	for i in range(secuencia.size()): _seq_add(secuencia[i], i)
	_actualizar_left()

func _on_ejecutar() -> void:
	if ejecutando or secuencia.is_empty(): return
	_ejecutar_seq()

func _ejecutar_seq() -> void:
	ejecutando = true; btn_ejecutar.disabled = true; _bloquear(true)
	muros_destruidos = []; motor.muros_destruidos = muros_destruidos
	_tablero()
	pos_robot = desafio.inicio; dir_robot = desafio.dir

	await get_tree().process_frame
	await get_tree().process_frame
	_colocar_robot(pos_robot, false)
	await get_tree().create_timer(0.3).timeout

	# En modo dificil ejecutamos TODAS las cartas sin cortar en victoria
	# Solo al terminar evaluamos si la posicion final es la meta
	var err := ""
	var paso_por_meta := false
	for i in range(secuencia.size()):
		var id = secuencia[i]
		for j in range(i): _seq_mark(j, "ejecutada")
		_seq_mark(i, "activa")

		var def = Datos.CARTAS.get(id)
		var nombre = def.nombre if def else id
		_msg(nombre + "...", "info")

		var res: Motor.ResultadoCarta = motor.aplicar_carta(id, pos_robot, dir_robot)

		if id == "gd" or id == "gi":
			dir_robot = res.dir; _rotar_robot(dir_robot, true)
			_reproducir_tono(snd_turn)
			await get_tree().create_timer(0.32).timeout
		else:
			if res.error != "":
				err = res.error; _animacion_error(); _reproducir_tono(snd_error); break
			for mp in res.muros_destruidos:
				muros_destruidos.append(mp); motor.muros_destruidos = muros_destruidos
				_destruir_muro(mp); _reproducir_tono(snd_special)
			dir_robot = res.dir; pos_robot = res.pos
			_colocar_robot(pos_robot, true)
			_reproducir_tono(snd_move)
			if res.mensajes.size() > 0: _msg(" - ".join(res.mensajes), "info")
			if res.victoria: paso_por_meta = true
			await get_tree().create_timer(0.45).timeout
			# NO break aqui: seguimos ejecutando todas las cartas

	ejecutando = false; btn_ejecutar.disabled = false; _bloquear(false)
	for j in range(secuencia.size()): _seq_mark(j, "ejecutada")

	if err != "":
		_msg(err, "error")
		await get_tree().create_timer(0.8).timeout
		_mostrar_derrota(err)
	elif pos_robot == desafio.meta:
		# La posicion FINAL es la meta -> victoria real
		_victoria()
	elif paso_por_meta:
		# Paso por la meta pero no termino ahi -> fallo
		var razon = "El robot paso por la meta pero no se detuvo ahi. Sobran tarjetas en tu secuencia!"
		_msg(razon, "error")
		_animacion_error(); _reproducir_tono(snd_error)
		await get_tree().create_timer(0.8).timeout
		_mostrar_derrota(razon)
	else:
		var razon = "No llegaste a la meta. Prueba otra secuencia!"
		_msg(razon, "error")
		_animacion_error(); _reproducir_tono(snd_error)
		await get_tree().create_timer(0.8).timeout
		_mostrar_derrota(razon)

# ══════════════════════════════════════════════════════════════
# ANIMACIONES
# ══════════════════════════════════════════════════════════════
func _animacion_error() -> void:
	var original_pos = robot_control.position
	var tw = create_tween()
	tw.tween_property(robot_control, "position", original_pos + Vector2(8, 0), 0.05)
	tw.tween_property(robot_control, "position", original_pos + Vector2(-8, 0), 0.05)
	tw.tween_property(robot_control, "position", original_pos + Vector2(6, 0), 0.05)
	tw.tween_property(robot_control, "position", original_pos + Vector2(-6, 0), 0.05)
	tw.tween_property(robot_control, "position", original_pos + Vector2(3, 0), 0.04)
	tw.tween_property(robot_control, "position", original_pos, 0.04)

	var cuerpo = robot_control.get_node_or_null("Cuerpo")
	if cuerpo:
		var tw2 = create_tween()
		tw2.tween_property(cuerpo, "modulate", Color(1, 0.3, 0.3), 0.1)
		tw2.tween_property(cuerpo, "modulate", Color.WHITE, 0.3)

	var tw3 = create_tween().set_loops(2)
	tw3.tween_property(lbl_mensaje, "modulate:a", 0.3, 0.15)
	tw3.tween_property(lbl_mensaje, "modulate:a", 1.0, 0.15)

func _animacion_victoria() -> void:
	var tw = create_tween().set_loops(3)
	tw.tween_property(robot_control, "position:y", robot_control.position.y - 15, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(robot_control, "position:y", robot_control.position.y, 0.15).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var cuerpo = robot_control.get_node_or_null("Cuerpo")
	if cuerpo:
		var tw2 = create_tween().set_loops(3)
		tw2.tween_property(cuerpo, "scale", Vector2(1.15, 1.15), 0.15)
		tw2.tween_property(cuerpo, "scale", Vector2.ONE, 0.15)

# ══════════════════════════════════════════════════════════════
# RESET / LIMPIAR
# ══════════════════════════════════════════════════════════════
func limpiar() -> void:
	if ejecutando: return
	if EstadoJuego.modo == "facil": reset_nivel(); return
	secuencia = []; _seq_clear(); _actualizar_left()
	_msg("Secuencia borrada.", "info")

func reset_nivel() -> void:
	if ejecutando: return
	secuencia = []; muros_destruidos = []; motor.muros_destruidos = muros_destruidos
	_seq_clear(); _tablero(); _actualizar_left(); _bloquear(false)
	pos_robot = desafio.inicio; dir_robot = desafio.dir

	await get_tree().process_frame
	await get_tree().process_frame
	_colocar_robot(pos_robot, true)
	_msg("Reiniciado! " + ("Toca una tarjeta." if EstadoJuego.modo == "facil" \
		 else "Arma tu secuencia."), "info")

# ══════════════════════════════════════════════════════════════
# VICTORIA - Pantalla de felicitaciones
# ══════════════════════════════════════════════════════════════
func _victoria() -> void:
	EstadoJuego.marcar_completado(EstadoJuego.nivel_actual)
	_reproducir_tono(snd_win)
	_animacion_victoria()
	_msg("META ALCANZADA! Felicidades! (%d tarjetas)" % secuencia.size(), "ok")
	await get_tree().create_timer(1.2).timeout
	_mostrar_pantalla_victoria()

func _mostrar_pantalla_victoria() -> void:
	var niveles = EstadoJuego.get_niveles()
	var hay_mas = EstadoJuego.nivel_actual < niveles.size() - 1
	var overlay = _crear_overlay()

	# Panel central
	var panel = _crear_panel_central(380, 340)
	overlay.add_child(panel)

	var vb = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	# Titulo
	var titulo = Label.new()
	titulo.text = "Felicidades!"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", COL_OK)
	vb.add_child(titulo)

	# Subtitulo
	var sub = Label.new()
	sub.text = "Completaste \"%s\"" % desafio.nombre
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.176, 0.11, 0.035))
	vb.add_child(sub)

	# Info tarjetas
	var info = Label.new()
	info.text = "Usaste %d tarjeta%s" % [secuencia.size(), "" if secuencia.size() == 1 else "s"]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 14)
	info.add_theme_color_override("font_color", Color(0.55, 0.48, 0.38))
	vb.add_child(info)

	# Separador
	var sep = HSeparator.new()
	sep.add_theme_color_override("separator_color", Color(0.85, 0.8, 0.7))
	vb.add_child(sep)

	# Boton: Repetir
	var btn_repetir = _crear_boton_overlay("Repetir", Color(0.85, 0.55, 0.1))
	btn_repetir.pressed.connect(func():
		overlay.queue_free()
		reset_nivel()
	)
	vb.add_child(btn_repetir)

	if hay_mas:
		# Siguiente nivel
		var btn_siguiente = _crear_boton_overlay("Siguiente nivel", COL_OK)
		btn_siguiente.pressed.connect(func():
			overlay.queue_free()
			EstadoJuego.nivel_actual += 1
			EstadoJuego.ir_a(EstadoJuego.ESCENA_JUEGO)
		)
		vb.add_child(btn_siguiente)
	else:
		# Ultimo nivel completado
		var lbl_fin = Label.new()
		if EstadoJuego.en_tutorial:
			lbl_fin.text = "Tutorial completado! Los desafios ya estan desbloqueados."
		else:
			lbl_fin.text = "Completaste todos los desafios!"
		lbl_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_fin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_fin.add_theme_font_size_override("font_size", 14)
		lbl_fin.add_theme_color_override("font_color", COL_OK)
		vb.add_child(lbl_fin)

	# Boton: Volver al menu
	var btn_volver_menu = _crear_boton_overlay("Volver al menu", COL_INFO)
	btn_volver_menu.pressed.connect(func():
		overlay.queue_free()
		EstadoJuego.ir_a(EstadoJuego.ESCENA_INICIO)
	)
	vb.add_child(btn_volver_menu)

	# Animacion de entrada
	_animar_overlay(overlay, panel)

# ══════════════════════════════════════════════════════════════
# DERROTA - Pantalla de reintentar
# ══════════════════════════════════════════════════════════════
func _mostrar_derrota(razon: String) -> void:
	var overlay = _crear_overlay()

	var panel = _crear_panel_central(380, 280)
	overlay.add_child(panel)

	var vb = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	# Titulo
	var titulo = Label.new()
	titulo.text = "No se pudo!"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", COL_ERROR)
	vb.add_child(titulo)

	# Razon del fallo
	var lbl_razon = Label.new()
	lbl_razon.text = razon
	lbl_razon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_razon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_razon.add_theme_font_size_override("font_size", 14)
	lbl_razon.add_theme_color_override("font_color", Color(0.55, 0.48, 0.38))
	vb.add_child(lbl_razon)

	# Separador
	var sep = HSeparator.new()
	sep.add_theme_color_override("separator_color", Color(0.85, 0.8, 0.7))
	vb.add_child(sep)

	# Boton: Reintentar
	var btn_reintentar = _crear_boton_overlay("Reintentar", COL_GIRAR)
	btn_reintentar.pressed.connect(func():
		overlay.queue_free()
		reset_nivel()
	)
	vb.add_child(btn_reintentar)

	# Boton: Volver a desafios
	var btn_volver_menu = _crear_boton_overlay("Volver a desafios", COL_INFO)
	btn_volver_menu.pressed.connect(func():
		overlay.queue_free()
		EstadoJuego.ir_a(EstadoJuego.ESCENA_DESAFIOS)
	)
	vb.add_child(btn_volver_menu)

	_animar_overlay(overlay, panel)

# ══════════════════════════════════════════════════════════════
# HELPERS PARA OVERLAYS
# ══════════════════════════════════════════════════════════════
# ══════════════════════════════════════════════════════════════
# POPUP DE MECANICA (tutorial)
# ══════════════════════════════════════════════════════════════
func _mostrar_popup_mecanica() -> void:
	var overlay = _crear_overlay()

	var panel = _crear_panel_central(420, 260)
	overlay.add_child(panel)

	var vb = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)

	# Titulo del tutorial
	var titulo = Label.new()
	titulo.text = "Tutorial %d: %s" % [desafio.id, desafio.nombre]
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 22)
	titulo.add_theme_color_override("font_color", Color(0.29, 0.565, 0.851))
	vb.add_child(titulo)

	# Separador
	var sep = HSeparator.new()
	sep.add_theme_color_override("separator_color", Color(0.85, 0.8, 0.7))
	vb.add_child(sep)

	# Texto de la mecanica
	var lbl_mecanica = Label.new()
	lbl_mecanica.text = desafio.mecanica
	lbl_mecanica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_mecanica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_mecanica.add_theme_font_size_override("font_size", 15)
	lbl_mecanica.add_theme_color_override("font_color", Color(0.25, 0.2, 0.12))
	vb.add_child(lbl_mecanica)

	# Boton
	var btn = _crear_boton_overlay("A jugar!", Color(0.357, 0.659, 0.357))
	btn.pressed.connect(func(): overlay.queue_free())
	vb.add_child(btn)

	_animar_overlay(overlay, panel)

# ══════════════════════════════════════════════════════════════
# HELPERS PARA OVERLAYS
# ══════════════════════════════════════════════════════════════
func _crear_overlay() -> ColorRect:
	var overlay = ColorRect.new()
	overlay.name = "Overlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0, 0, 0, 0.55)
	overlay.z_index = 100
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	return overlay

func _crear_panel_central(ancho: int, alto: int) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(ancho, alto)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -ancho / 2.0
	panel.offset_top = -alto / 2.0
	panel.offset_right = ancho / 2.0
	panel.offset_bottom = alto / 2.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH

	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.98, 0.95)
	sb.border_color = Color(0.82, 0.76, 0.66)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(20)
	sb.shadow_color = Color(0, 0, 0, 0.2)
	sb.shadow_size = 12
	sb.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", sb)
	return panel

func _crear_boton_overlay(texto: String, color: Color) -> Button:
	var btn = Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(260, 48)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color.WHITE)

	var sb = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(8)
	btn.add_theme_stylebox_override("normal", sb)

	var sb_hover = sb.duplicate()
	sb_hover.bg_color = color.lightened(0.15)
	btn.add_theme_stylebox_override("hover", sb_hover)

	var sb_pressed = sb.duplicate()
	sb_pressed.bg_color = color.darkened(0.1)
	btn.add_theme_stylebox_override("pressed", sb_pressed)

	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return btn

func _animar_overlay(overlay: Control, panel: Control) -> void:
	overlay.modulate.a = 0
	panel.scale = Vector2(0.85, 0.85)
	panel.pivot_offset = panel.size / 2.0
	var tw = create_tween().set_parallel()
	tw.tween_property(overlay, "modulate:a", 1.0, 0.25)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ══════════════════════════════════════════════════════════════
# MENSAJE
# ══════════════════════════════════════════════════════════════
func _msg(txt: String, tipo: String) -> void:
	lbl_mensaje.text = txt
	lbl_mensaje.add_theme_font_size_override("font_size", 14)
	match tipo:
		"info":  lbl_mensaje.add_theme_color_override("font_color", COL_INFO)
		"error": lbl_mensaje.add_theme_color_override("font_color", COL_ERROR)
		"ok":    lbl_mensaje.add_theme_color_override("font_color", COL_OK)
	lbl_mensaje.modulate.a = 0
	var tw = create_tween()
	tw.tween_property(lbl_mensaje, "modulate:a", 1.0, 0.2)
