# ==============================================================
# EstadoJuego.gd  —  Autoload "EstadoJuego"
# JAPI: Juegos Analogicos para Ingeniar
# ==============================================================
extends Node

var modo: String = "facil"
var nivel_actual: int = 0
var en_tutorial: bool = false
var en_custom: bool = false
var tutorial_completado: bool = false
var completados_tutorial: Array = []
var completados: Array = []
var skin_actual: String = "robot"    # robot, gato, alien, ninja, flor
var custom_levels: Array = []

const ESCENA_INICIO   = "res://scenes/Inicio.tscn"
const ESCENA_DESAFIOS = "res://scenes/Desafios.tscn"
const ESCENA_JUEGO    = "res://scenes/Juego.tscn"
const ESCENA_EDITOR   = "res://scenes/Editor.tscn"
const SAVE_PATH       = "user://save.dat"
const CUSTOM_PATH     = "user://custom_levels.dat"

# Skins disponibles: cada una define colores para el robot
const SKINS: Dictionary = {
	"robot": {"nombre": "Robot", "cuerpo": Color(0.96, 0.78, 0.26), "ojos": Color.WHITE, "pupila": Color(0.1, 0.05, 0.0), "flecha": Color(0.85, 0.2, 0.15), "antena": Color(0.85, 0.31, 0.24)},
	"gato":  {"nombre": "Gato", "cuerpo": Color(0.85, 0.55, 0.3), "ojos": Color(0.95, 0.95, 0.7), "pupila": Color(0.15, 0.4, 0.1), "flecha": Color(0.6, 0.35, 0.15), "antena": Color(0.95, 0.6, 0.7)},
	"alien": {"nombre": "Alien", "cuerpo": Color(0.45, 0.85, 0.45), "ojos": Color(0.1, 0.1, 0.1), "pupila": Color(0.8, 0.0, 0.0), "flecha": Color(0.2, 0.6, 0.2), "antena": Color(0.6, 1.0, 0.6)},
	"ninja": {"nombre": "Ninja", "cuerpo": Color(0.2, 0.2, 0.25), "ojos": Color.WHITE, "pupila": Color(0.0, 0.0, 0.0), "flecha": Color(0.7, 0.1, 0.1), "antena": Color(0.4, 0.4, 0.45)},
	"flor":  {"nombre": "Flor", "cuerpo": Color(1.0, 0.65, 0.75), "ojos": Color.WHITE, "pupila": Color(0.3, 0.15, 0.3), "flecha": Color(0.85, 0.3, 0.5), "antena": Color(0.4, 0.75, 0.3)},
}

func guardar() -> void:
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"completados": completados,
			"completados_tutorial": completados_tutorial,
			"tutorial_completado": tutorial_completado,
			"skin_actual": skin_actual,
		}))
		f.close()

func cargar() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f:
			var r = JSON.parse_string(f.get_as_text())
			f.close()
			if r is Dictionary:
				completados = r.get("completados", [])
				completados_tutorial = r.get("completados_tutorial", [])
				tutorial_completado = r.get("tutorial_completado", false)
				skin_actual = r.get("skin_actual", "robot")
	_cargar_custom()

func _cargar_custom() -> void:
	if FileAccess.file_exists(CUSTOM_PATH):
		var f = FileAccess.open(CUSTOM_PATH, FileAccess.READ)
		if f:
			var r = JSON.parse_string(f.get_as_text())
			f.close()
			if r is Array:
				custom_levels = r

func guardar_custom() -> void:
	var f = FileAccess.open(CUSTOM_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(custom_levels))
		f.close()

func nivel_desbloqueado(idx: int) -> bool:
	if en_custom: return true
	if en_tutorial:
		return idx == 0 or completados_tutorial.has(idx - 1)
	else:
		return idx == 0 or completados.has(idx - 1)

func marcar_completado(idx: int) -> void:
	if en_custom: return
	if en_tutorial:
		if not completados_tutorial.has(idx):
			completados_tutorial.append(idx)
		if completados_tutorial.size() >= Datos.TUTORIAL.size():
			tutorial_completado = true
	else:
		if not completados.has(idx):
			completados.append(idx)
	guardar()

func get_niveles() -> Array:
	if en_custom: return custom_levels
	return Datos.TUTORIAL if en_tutorial else Datos.DESAFIOS

func get_skin() -> Dictionary:
	return SKINS.get(skin_actual, SKINS["robot"])

func ir_a(escena: String) -> void:
	get_tree().change_scene_to_file(escena)

func _ready() -> void:
	cargar()
