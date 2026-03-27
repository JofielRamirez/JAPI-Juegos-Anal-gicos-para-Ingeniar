# ==============================================================
# Motor.gd  —  Logica pura de movimiento (sin UI)
# JAPI: Juegos Analogicos para Ingeniar
# ==============================================================
class_name Motor
extends RefCounted

class ResultadoCarta:
	var pos: Vector2i = Vector2i.ZERO
	var dir: String = "S"
	var error: String = ""
	var victoria: bool = false
	var mensajes: Array = []
	var muros_destruidos: Array = []

var desafio: Dictionary = {}
var muros_destruidos: Array = []

const DIRS = ["N","E","S","W"]
const VEC = {"N":Vector2i(0,-1),"S":Vector2i(0,1),"E":Vector2i(1,0),"W":Vector2i(-1,0)}

func girar_der(d: String) -> String: return DIRS[(DIRS.find(d)+1)%4]
func girar_izq(d: String) -> String: return DIRS[(DIRS.find(d)+3)%4]

func get_tipo(col: int, fila: int) -> String:
	if col < 0 or col >= desafio.cols or fila < 0 or fila >= desafio.rows:
		return "__OOB__"
	if muros_destruidos.has(Vector2i(col, fila)):
		return "n"
	return desafio.tablero[fila * desafio.cols + col]

func es_meta(p: Vector2i) -> bool:
	return p == desafio.meta

func aplicar_carta(carta_id: String, pos: Vector2i, dir: String) -> ResultadoCarta:
	var res = ResultadoCarta.new()
	res.pos = pos
	res.dir = dir

	match carta_id:
		"gd": res.dir = girar_der(dir)
		"gi": res.dir = girar_izq(dir)
		"av1","av2","av3","ret":
			var pasos = Datos.CARTAS[carta_id].pasos
			var vec = VEC[dir] if carta_id != "ret" else -VEC[dir]
			_mover(res, pos, dir, vec, pasos, false)
		"nadar":
			# NADAR solo funciona si la casilla siguiente es agua
			var siguiente = pos + VEC[dir]
			var tipo_sig = get_tipo(siguiente.x, siguiente.y)
			if tipo_sig != "a":
				res.error = "No hay agua enfrente! Nadar solo sirve para cruzar agua."
			else:
				_mover(res, pos, dir, VEC[dir], 1, true)
		"saltar":
			# SALTAR solo funciona si hay un hoyo en la casilla siguiente
			var siguiente = pos + VEC[dir]
			var tipo_sig = get_tipo(siguiente.x, siguiente.y)
			if tipo_sig != "h":
				res.error = "No hay hoyo enfrente! Saltar solo sirve para cruzar hoyos."
			else:
				var dest = pos + VEC[dir] * 2
				var tipo_dest = get_tipo(dest.x, dest.y)
				if tipo_dest == "__OOB__": res.error = "Saltarias fuera del tablero!"
				elif tipo_dest == "w": res.error = "Hay un muro al otro lado del hoyo!"
				elif tipo_dest == "f": res.error = "Saltaste al fuego!"
				elif tipo_dest == "a": res.error = "Aterrizaste en agua!"
				elif tipo_dest == "h": res.error = "Hay otro hoyo al otro lado!"
				else:
					res.pos = dest
					res.mensajes.append("Salto!")
					_especial(res, res.pos, dir)
		"romper":
			var dest = pos + VEC[dir]
			var tipo = get_tipo(dest.x, dest.y)
			if tipo == "w":
				muros_destruidos.append(dest)
				res.muros_destruidos.append(dest)
				res.pos = dest
				res.mensajes.append("Muro destruido!")
				if es_meta(res.pos): res.victoria = true
			else: res.error = "No hay muro enfrente!"
		"trampo":
			# TRAMPOLIN solo funciona si estas parado en una casilla de trampolin
			var tipo_actual = get_tipo(pos.x, pos.y)
			if tipo_actual != "t":
				res.error = "No estas en un trampolin! Solo funciona sobre la casilla de trampolin."
			else:
				_trampolin(res, pos, dir, 3)
	return res

func _mover(res: ResultadoCarta, pos: Vector2i, dir: String, vec: Vector2i, pasos: int, nadar: bool) -> void:
	var p = pos
	for _i in range(pasos):
		var np = p + vec
		var tipo = get_tipo(np.x, np.y)
		if tipo == "__OOB__": res.error = "Te saliste del tablero!"; return
		if tipo == "w":       res.error = "Chocaste con un muro!";   return
		if tipo == "f":       res.error = "Te quemaste en el fuego!"; return
		if tipo == "h":       res.error = "Caiste en el hoyo!";       return
		if tipo == "a" and not nadar:
			res.error = "Caiste al agua! Necesitas NADAR"
			return
		p = np
		res.pos = p
		if _especial(res, p, dir): return
		if es_meta(p): res.victoria = true; return

func _especial(res: ResultadoCarta, pos: Vector2i, dir: String) -> bool:
	var tipo = get_tipo(pos.x, pos.y)
	if tipo == "p" and desafio.portal_dest != null:
		res.pos = desafio.portal_dest
		res.mensajes.append("Portal!")
		if es_meta(res.pos): res.victoria = true
		return true
	if tipo == "t":
		var r2 = ResultadoCarta.new()
		_trampolin(r2, pos, dir, 3)
		res.pos = r2.pos; res.error = r2.error; res.victoria = r2.victoria
		res.mensajes.append("Trampolin!")
		return true
	return false

func _trampolin(res: ResultadoCarta, pos: Vector2i, dir: String, pasos: int) -> void:
	var p = pos
	for _i in range(pasos):
		var np = p + VEC[dir]
		var tipo = get_tipo(np.x, np.y)
		if tipo == "__OOB__" or tipo == "w": break
		if tipo == "f": res.error = "El trampolin te lanzo al fuego!"; return
		if tipo == "h": res.error = "El trampolin te lanzo al hoyo!";  return
		if tipo == "a": res.error = "Aterrizaste en agua!";            return
		p = np
		if tipo == "p" and desafio.portal_dest != null:
			p = desafio.portal_dest; res.mensajes.append("Portal!"); break
		if es_meta(p): res.victoria = true; res.pos = p; return
	res.pos = p
