# ==============================================================
# Desafios.gd  —  Pantalla de seleccion estilo mapa de niveles
# JAPI: Juegos Analogicos para Ingeniar
# ==============================================================
extends Control

@onready var scroll:     ScrollContainer = $Scroll
@onready var mapa:       Control         = $Scroll/Mapa
@onready var btn_volver: Button          = $TopBar/BtnVolver
@onready var lbl_titulo: Label           = $TopBar/LblTitulo
@onready var lbl_modo:   Label           = $TopBar/LblModo

const C_FACIL   = Color(0.357, 0.659, 0.357)
const C_MEDIO   = Color(0.910, 0.518, 0.290)
const C_DIFICIL = Color(0.851, 0.310, 0.239)
const C_TUTORIAL = Color(0.29, 0.565, 0.851)
const C_LOCK    = Color(0.72, 0.70, 0.67)
const C_DONE    = Color(0.35, 0.68, 0.35)

const NODO_SIZE := 80
const MARGEN := 50

func _ready() -> void:
	_estilizar_volver()

	if EstadoJuego.en_tutorial:
		lbl_titulo.text = "Tutorial"
		lbl_titulo.add_theme_color_override("font_color", C_TUTORIAL)
		lbl_modo.visible = false
	elif EstadoJuego.en_custom:
		lbl_titulo.text = "Mis Desafios"
		lbl_titulo.add_theme_color_override("font_color", Color(0.5, 0.25, 0.65))
		lbl_modo.visible = false
	else:
		lbl_titulo.text = "Desafios"
		lbl_titulo.add_theme_color_override("font_color", C_MEDIO)
		lbl_modo.visible = true
		if EstadoJuego.modo == "facil":
			lbl_modo.text = "Modo Facil"
			lbl_modo.add_theme_color_override("font_color", C_FACIL)
		else:
			lbl_modo.text = "Modo Dificil"
			lbl_modo.add_theme_color_override("font_color", C_DIFICIL)

	_construir_mapa()

func _estilizar_volver() -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.92, 0.89, 0.84)
	sb.border_color = Color(0.82, 0.76, 0.66)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(6)
	btn_volver.add_theme_stylebox_override("normal", sb)
	btn_volver.add_theme_color_override("font_color", Color(0.45, 0.38, 0.28))
	btn_volver.add_theme_font_size_override("font_size", 13)
	var sbh = sb.duplicate()
	sbh.bg_color = Color(0.88, 0.84, 0.78)
	btn_volver.add_theme_stylebox_override("hover", sbh)

func _construir_mapa() -> void:
	for h in mapa.get_children(): h.queue_free()
	var niveles = EstadoJuego.get_niveles()
	if niveles.is_empty(): return

	# Calcular espacio disponible
	var viewport_size = get_viewport_rect().size
	var available_w = viewport_size.x - MARGEN * 2
	var available_h = viewport_size.y - 80 - MARGEN * 2  # 80 para top bar

	var cols = 3
	var total_rows = ceil(float(niveles.size()) / cols)

	# Spacing dinamico para llenar la pantalla
	var spacing_x = max(140, available_w / cols)
	var spacing_y = max(100, available_h / max(total_rows, 1))

	var posiciones: Array[Vector2] = []

	for i in range(niveles.size()):
		var fila = i / cols
		var col_idx = i % cols
		if fila % 2 == 1:
			col_idx = cols - 1 - col_idx
		var px = MARGEN + col_idx * spacing_x + spacing_x / 2.0
		var py = MARGEN + fila * spacing_y + spacing_y / 2.0
		posiciones.append(Vector2(px, py))

	# Tamanio del mapa
	var max_x := 0.0
	var max_y := 0.0
	for p in posiciones:
		max_x = max(max_x, p.x)
		max_y = max(max_y, p.y)
	mapa.custom_minimum_size = Vector2(max_x + MARGEN + NODO_SIZE, max_y + MARGEN + NODO_SIZE + 30)

	# Dibujar lineas de conexion
	var lineas = _LineasMapa.new()
	lineas.posiciones = posiciones
	lineas.niveles = niveles
	lineas.parent_ref = self
	mapa.add_child(lineas)

	# Dibujar nodos de nivel
	for i in range(niveles.size()):
		var nodo = _crear_nodo_nivel(niveles[i], i, posiciones[i])
		mapa.add_child(nodo)

func _crear_nodo_nivel(d: Dictionary, idx: int, pos: Vector2) -> Control:
	var bloq = not EstadoJuego.nivel_desbloqueado(idx)
	var lista_comp = EstadoJuego.completados_tutorial if EstadoJuego.en_tutorial else EstadoJuego.completados
	if EstadoJuego.en_custom: lista_comp = []
	var comp = lista_comp.has(idx)

	var contenedor = Control.new()
	contenedor.position = pos - Vector2(NODO_SIZE / 2, NODO_SIZE / 2)
	contenedor.custom_minimum_size = Vector2(NODO_SIZE, NODO_SIZE)
	contenedor.size = Vector2(NODO_SIZE, NODO_SIZE)

	# Circulo de fondo
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(NODO_SIZE, NODO_SIZE)
	panel.size = Vector2(NODO_SIZE, NODO_SIZE)

	var color: Color
	if bloq:
		color = C_LOCK
	elif comp:
		color = C_DONE
	elif EstadoJuego.en_tutorial:
		color = C_TUTORIAL
	else:
		color = _cdif(d.get("dificultad", "medio"))

	var sb = StyleBoxFlat.new()
	sb.bg_color = color if not bloq else Color(0.88, 0.86, 0.83)
	sb.border_color = color.darkened(0.2) if not bloq else Color(0.75, 0.73, 0.7)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(NODO_SIZE / 2)
	sb.shadow_color = Color(0, 0, 0, 0.15) if not bloq else Color(0, 0, 0, 0.05)
	sb.shadow_size = 6 if not bloq else 2
	panel.add_theme_stylebox_override("panel", sb)

	var vb = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 0)

	var num = Label.new()
	num.text = str(d.get("id", idx + 1))
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.add_theme_font_size_override("font_size", 22)
	num.add_theme_color_override("font_color", Color.WHITE if not bloq else Color(0.65, 0.63, 0.6))
	vb.add_child(num)

	if comp:
		var check = Label.new()
		check.text = "OK"
		check.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		check.add_theme_font_size_override("font_size", 9)
		check.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
		vb.add_child(check)

	panel.add_child(vb)
	contenedor.add_child(panel)

	# Nombre debajo del circulo
	var lbl_nombre = Label.new()
	lbl_nombre.text = d.get("nombre", "Nivel %d" % (idx + 1))
	lbl_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_nombre.position = Vector2(-30, NODO_SIZE + 4)
	lbl_nombre.size = Vector2(NODO_SIZE + 60, 20)
	lbl_nombre.add_theme_font_size_override("font_size", 11)
	lbl_nombre.add_theme_color_override("font_color", Color(0.35, 0.28, 0.18) if not bloq else Color(0.6, 0.58, 0.55))
	contenedor.add_child(lbl_nombre)

	# Interaccion
	if not bloq:
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		panel.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed:
				EstadoJuego.nivel_actual = idx
				EstadoJuego.ir_a(EstadoJuego.ESCENA_JUEGO)
		)
		panel.mouse_entered.connect(func():
			var tw = create_tween().set_trans(Tween.TRANS_BACK)
			tw.tween_property(panel, "scale", Vector2(1.12, 1.12), 0.12)
			panel.pivot_offset = Vector2(NODO_SIZE / 2, NODO_SIZE / 2)
		)
		panel.mouse_exited.connect(func():
			var tw = create_tween().set_trans(Tween.TRANS_BACK)
			tw.tween_property(panel, "scale", Vector2.ONE, 0.12)
		)

	return contenedor

class _LineasMapa extends Control:
	var posiciones: Array[Vector2] = []
	var niveles: Array = []
	var parent_ref: Control = null

	func _draw() -> void:
		for i in range(posiciones.size() - 1):
			var bloq_next = false
			if parent_ref:
				bloq_next = not EstadoJuego.nivel_desbloqueado(i + 1)
			var col = Color(0.75, 0.7, 0.6) if not bloq_next else Color(0.85, 0.83, 0.8)
			var ancho = 3.0 if not bloq_next else 2.0
			draw_line(posiciones[i], posiciones[i + 1], col, ancho, true)
			# Puntitos decorativos en la linea
			var mid = (posiciones[i] + posiciones[i + 1]) / 2.0
			draw_circle(mid, 3, col)

func _cdif(d: String) -> Color:
	match d:
		"facil":   return C_FACIL
		"medio":   return C_MEDIO
		"dificil": return C_DIFICIL
	return C_FACIL

func _on_btn_volver_pressed() -> void:
	EstadoJuego.ir_a(EstadoJuego.ESCENA_INICIO)
