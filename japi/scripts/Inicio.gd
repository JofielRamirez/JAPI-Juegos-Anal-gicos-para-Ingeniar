# ==============================================================
# Inicio.gd  —  Pantalla de inicio
# JAPI: Juegos Analogicos para Ingeniar
# ==============================================================
extends Control

@onready var card_facil:   PanelContainer = $Contenido/FilaModos/CardFacil
@onready var card_dificil: PanelContainer = $Contenido/FilaModos/CardDificil
@onready var btn_tutorial: Button = $Contenido/BotonesFila/BtnTutorial
@onready var btn_desafios: Button = $Contenido/BotonesFila/BtnDesafios
@onready var btn_custom:   Button = $Contenido/BotonesFila/BtnCustom
@onready var btn_skin:     Button = $Esquina/BtnSkin
@onready var btn_rep_tut:  Button = $Esquina/BtnRepTutorial
@onready var btn_creditos: Button = $Esquina/BtnCreditos
@onready var logo_img:     TextureRect = $Contenido/LogoFila/LogoImg
@onready var lbl_logo:     Label = $Contenido/LogoFila/LblLogo

func _ready() -> void:
	_actualizar_seleccion()
	_actualizar_botones()
	_cargar_logo()

func _cargar_logo() -> void:
	var path = "res://assets/images/logo.png"
	if ResourceLoader.exists(path):
		logo_img.texture = load(path)
		logo_img.visible = true
	else:
		logo_img.visible = false

func _on_card_facil_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		EstadoJuego.modo = "facil"
		_actualizar_seleccion()

func _on_card_dificil_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		EstadoJuego.modo = "dificil"
		_actualizar_seleccion()

func _actualizar_seleccion() -> void:
	var activo   = _estilo(Color(0.910, 0.518, 0.290), 4, Color(1.0, 0.95, 0.88))
	var inactivo = _estilo(Color(0.820, 0.760, 0.660), 2, Color(1.0, 1.0, 1.0))
	card_facil.add_theme_stylebox_override("panel",
		activo if EstadoJuego.modo == "facil" else inactivo)
	card_dificil.add_theme_stylebox_override("panel",
		activo if EstadoJuego.modo == "dificil" else inactivo)

func _actualizar_botones() -> void:
	if EstadoJuego.tutorial_completado:
		btn_desafios.disabled = false
		btn_desafios.text = "JUGAR DESAFIOS"
		btn_desafios.custom_minimum_size = Vector2(320, 58)
		_estilizar_boton(btn_desafios, Color(0.910, 0.518, 0.290), 22)
		btn_tutorial.visible = false
		btn_rep_tut.visible = true
		btn_custom.visible = true
		_estilizar_boton(btn_custom, Color(0.5, 0.25, 0.65), 15)
	else:
		btn_tutorial.visible = true
		btn_tutorial.text = "COMENZAR TUTORIAL"
		btn_tutorial.custom_minimum_size = Vector2(320, 58)
		_estilizar_boton(btn_tutorial, Color(0.357, 0.659, 0.357), 22)
		btn_desafios.disabled = true
		btn_desafios.text = "DESAFIOS"
		btn_desafios.custom_minimum_size = Vector2(320, 48)
		_estilizar_boton(btn_desafios, Color(0.7, 0.7, 0.7), 18)
		btn_rep_tut.visible = false
		btn_custom.visible = false

	# Skin boton en esquina
	var skin = EstadoJuego.get_skin()
	btn_skin.text = "Skin: %s" % skin.nombre
	_estilizar_boton_esquina(btn_skin, skin.cuerpo)

	# Repetir tutorial en esquina
	_estilizar_boton_esquina(btn_rep_tut, Color(0.6, 0.65, 0.7))

	# Creditos
	_estilizar_boton_esquina(btn_creditos, Color(0.55, 0.5, 0.45))

func _estilizar_boton(btn: Button, color: Color, font_sz: int) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(8)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", font_sz)
	var sb_hover = sb.duplicate()
	sb_hover.bg_color = color.lightened(0.15)
	btn.add_theme_stylebox_override("hover", sb_hover)
	var sb_pressed = sb.duplicate()
	sb_pressed.bg_color = color.darkened(0.1)
	btn.add_theme_stylebox_override("pressed", sb_pressed)
	if btn.disabled:
		var sb_dis = sb.duplicate()
		sb_dis.bg_color = Color(0.82, 0.8, 0.77)
		btn.add_theme_stylebox_override("disabled", sb_dis)
		btn.add_theme_color_override("font_disabled_color", Color(0.6, 0.58, 0.55))

func _estilizar_boton_esquina(btn: Button, color: Color) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = color.lightened(0.5)
	sb.border_color = color.lightened(0.2)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(4)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_color_override("font_color", color.darkened(0.3))
	btn.add_theme_font_size_override("font_size", 11)
	var sbh = sb.duplicate()
	sbh.bg_color = color.lightened(0.4)
	btn.add_theme_stylebox_override("hover", sbh)

func _estilo(borde: Color, ancho: int, fondo: Color) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(ancho)
	s.set_corner_radius_all(18)
	s.shadow_color = Color(0, 0, 0, 0.12)
	s.shadow_size = 6
	return s

func _on_btn_tutorial() -> void:
	EstadoJuego.en_tutorial = true
	EstadoJuego.en_custom = false
	EstadoJuego.nivel_actual = 0
	EstadoJuego.ir_a(EstadoJuego.ESCENA_DESAFIOS)

func _on_btn_desafios() -> void:
	EstadoJuego.en_tutorial = false
	EstadoJuego.en_custom = false
	EstadoJuego.nivel_actual = 0
	EstadoJuego.ir_a(EstadoJuego.ESCENA_DESAFIOS)

func _on_btn_custom() -> void:
	EstadoJuego.ir_a(EstadoJuego.ESCENA_EDITOR)

func _on_btn_rep_tutorial() -> void:
	EstadoJuego.en_tutorial = true
	EstadoJuego.en_custom = false
	EstadoJuego.nivel_actual = 0
	EstadoJuego.ir_a(EstadoJuego.ESCENA_DESAFIOS)

# ══════════════════════════════════════════════════════════════
# SELECTOR DE SKIN CON PREVIEW
# ══════════════════════════════════════════════════════════════
func _on_btn_skin() -> void:
	var overlay = _crear_overlay()

	var panel = _crear_panel_central(440, 380)
	overlay.add_child(panel)

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var titulo = Label.new()
	titulo.text = "Elige tu personaje"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 22)
	titulo.add_theme_color_override("font_color", Color(0.176, 0.11, 0.035))
	vb.add_child(titulo)

	var grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)

	for key in EstadoJuego.SKINS:
		var skin = EstadoJuego.SKINS[key]
		var es_actual = key == EstadoJuego.skin_actual

		var card = VBoxContainer.new()
		card.add_theme_constant_override("separation", 4)
		card.custom_minimum_size = Vector2(72, 100)

		# Preview del robot (cuadrado coloreado con ojitos)
		var preview = PanelContainer.new()
		preview.custom_minimum_size = Vector2(56, 56)
		var ps = StyleBoxFlat.new()
		ps.bg_color = skin.cuerpo
		ps.border_color = skin.flecha if es_actual else Color(0.7, 0.7, 0.7)
		ps.set_border_width_all(3 if es_actual else 1)
		ps.set_corner_radius_all(10)
		preview.add_theme_stylebox_override("panel", ps)

		# Ojitos dentro del preview
		var ojos_hb = HBoxContainer.new()
		ojos_hb.alignment = BoxContainer.ALIGNMENT_CENTER
		ojos_hb.add_theme_constant_override("separation", 6)
		for _i in range(2):
			var ojo = ColorRect.new()
			ojo.custom_minimum_size = Vector2(10, 12)
			ojo.color = skin.ojos
			ojos_hb.add_child(ojo)
		preview.add_child(ojos_hb)
		card.add_child(preview)

		# Nombre
		var lbl = Label.new()
		lbl.text = skin.nombre
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.2, 0.15, 0.08))
		card.add_child(lbl)

		if es_actual:
			var sel = Label.new()
			sel.text = "Actual"
			sel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sel.add_theme_font_size_override("font_size", 9)
			sel.add_theme_color_override("font_color", skin.flecha)
			card.add_child(sel)

		# Click
		preview.mouse_filter = Control.MOUSE_FILTER_STOP
		preview.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		preview.gui_input.connect(func(ev: InputEvent, k = key):
			if ev is InputEventMouseButton and ev.pressed:
				EstadoJuego.skin_actual = k
				EstadoJuego.guardar()
				overlay.queue_free()
				_actualizar_botones()
		)

		grid.add_child(card)

	var btn_cerrar = Button.new()
	btn_cerrar.text = "Cerrar"
	btn_cerrar.custom_minimum_size = Vector2(120, 38)
	btn_cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_cerrar.add_theme_font_size_override("font_size", 14)
	btn_cerrar.pressed.connect(func(): overlay.queue_free())
	vb.add_child(btn_cerrar)

	overlay.modulate.a = 0
	var tw = create_tween()
	tw.tween_property(overlay, "modulate:a", 1.0, 0.2)

# ══════════════════════════════════════════════════════════════
# CREDITOS
# ══════════════════════════════════════════════════════════════
func _on_btn_creditos() -> void:
	var overlay = _crear_overlay()

	var panel = _crear_panel_central(420, 400)
	overlay.add_child(panel)

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	var titulo = Label.new()
	titulo.text = "Creditos"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 26)
	titulo.add_theme_color_override("font_color", Color(0.91, 0.518, 0.29))
	vb.add_child(titulo)

	var sub = Label.new()
	sub.text = "JAPI - Juegos Analogicos para Ingeniar"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.55, 0.48, 0.38))
	vb.add_child(sub)

	var sep = HSeparator.new()
	sep.add_theme_color_override("separator_color", Color(0.85, 0.8, 0.7))
	vb.add_child(sep)

	var lbl_equipo = Label.new()
	lbl_equipo.text = "Hecho por:"
	lbl_equipo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_equipo.add_theme_font_size_override("font_size", 14)
	lbl_equipo.add_theme_color_override("font_color", Color(0.35, 0.28, 0.18))
	vb.add_child(lbl_equipo)

	for miembro in ["Jofiel Ramirez", "Lenin Baku", "Arturo Bazan"]:
		var lbl = Label.new()
		lbl.text = miembro
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color(0.176, 0.11, 0.035))
		vb.add_child(lbl)

	var sep2 = HSeparator.new()
	sep2.add_theme_color_override("separator_color", Color(0.85, 0.8, 0.7))
	vb.add_child(sep2)

	var lbl_asesor = Label.new()
	lbl_asesor.text = "Asesor: Guadalupe Ramos"
	lbl_asesor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_asesor.add_theme_font_size_override("font_size", 14)
	lbl_asesor.add_theme_color_override("font_color", Color(0.35, 0.28, 0.18))
	vb.add_child(lbl_asesor)

	var lbl_inst = Label.new()
	lbl_inst.text = "Somos estudiantes de UABC y miembros\ndel Club de Ciencias de CETis 25"
	lbl_inst.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_inst.add_theme_font_size_override("font_size", 12)
	lbl_inst.add_theme_color_override("font_color", Color(0.5, 0.45, 0.38))
	vb.add_child(lbl_inst)

	# Foto del equipo
	var foto_path = "res://assets/images/foto_equipo.png"
	if ResourceLoader.exists(foto_path):
		var foto = TextureRect.new()
		foto.texture = load(foto_path)
		foto.custom_minimum_size = Vector2(300, 160)
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		foto.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(foto)

	var btn_cerrar = Button.new()
	btn_cerrar.text = "Cerrar"
	btn_cerrar.custom_minimum_size = Vector2(120, 38)
	btn_cerrar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_cerrar.add_theme_font_size_override("font_size", 14)
	btn_cerrar.pressed.connect(func(): overlay.queue_free())
	vb.add_child(btn_cerrar)

	overlay.modulate.a = 0
	var tw = create_tween()
	tw.tween_property(overlay, "modulate:a", 1.0, 0.2)

# ══════════════════════════════════════════════════════════════
# HELPERS OVERLAY
# ══════════════════════════════════════════════════════════════
func _crear_overlay() -> ColorRect:
	var ov = ColorRect.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.color = Color(0, 0, 0, 0.55)
	ov.z_index = 100
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(ov)
	return ov

func _crear_panel_central(ancho: int, alto: int) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(ancho, alto)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -ancho / 2.0; panel.offset_top = -alto / 2.0
	panel.offset_right = ancho / 2.0; panel.offset_bottom = alto / 2.0
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.98, 0.95)
	sb.border_color = Color(0.82, 0.76, 0.66)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(20)
	sb.shadow_color = Color(0, 0, 0, 0.2)
	sb.shadow_size = 12
	sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	return panel
