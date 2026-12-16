class_name Prairie
extends RefCounted
## LA PRAIRIE : feu, eau et vent sur une grille d'herbe (solution de référence du banc).

enum { HERBE_SECHE, HERBE_MOUILLEE, ROCHE, FEU, CENDRE }

const PAS_DE_FEU := 2
const PAS_DE_SECHAGE := 3

var largeur: int
var hauteur: int
var vent := Vector2i.ZERO
var _cases: PackedInt32Array
var _compteurs: PackedInt32Array  # pas brûlés (FEU) ou pas sans eau (HERBE_MOUILLEE)


func _init(l: int, h: int) -> void:
	largeur = l
	hauteur = h
	_cases.resize(l * h)
	_cases.fill(HERBE_SECHE)
	_compteurs.resize(l * h)
	_compteurs.fill(0)


func _dedans(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < largeur and y < hauteur


func case(x: int, y: int) -> int:
	return _cases[y * largeur + x] if _dedans(x, y) else ROCHE


func poser(x: int, y: int, etat: int) -> void:
	if _dedans(x, y):
		_cases[y * largeur + x] = etat
		_compteurs[y * largeur + x] = 0


func allumer(x: int, y: int) -> bool:
	if case(x, y) != HERBE_SECHE:
		return false
	poser(x, y, FEU)
	return true


func arroser(x: int, y: int) -> void:
	if case(x, y) in [FEU, HERBE_SECHE, HERBE_MOUILLEE]:
		poser(x, y, HERBE_MOUILLEE)


func pas() -> void:
	var avant := _cases.duplicate()
	var cibles := {}
	for y in hauteur:
		for x in largeur:
			if avant[y * largeur + x] != FEU:
				continue
			var vers: Array[Vector2i] = []
			if vent == Vector2i.ZERO:
				vers = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
			else:
				vers = [vent]
				var v1 := Vector2i(x, y) + vent
				if not (_dedans(v1.x, v1.y) and avant[v1.y * largeur + v1.x] == ROCHE) and _dedans(v1.x, v1.y):
					vers.append(vent * 2)
			for d in vers:
				var c := Vector2i(x, y) + d
				if _dedans(c.x, c.y) and avant[c.y * largeur + c.x] == HERBE_SECHE:
					cibles[c.y * largeur + c.x] = true
	for i in _cases.size():
		match avant[i]:
			FEU:
				_compteurs[i] += 1
				if _compteurs[i] >= PAS_DE_FEU:
					_cases[i] = CENDRE
					_compteurs[i] = 0
			HERBE_MOUILLEE:
				_compteurs[i] += 1
				if _compteurs[i] >= PAS_DE_SECHAGE:
					_cases[i] = HERBE_SECHE
					_compteurs[i] = 0
	for i in cibles:
		_cases[i] = FEU
		_compteurs[i] = 0


func en_dictionnaire() -> Dictionary:
	return {largeur = largeur, hauteur = hauteur, vent = [vent.x, vent.y], cases = Array(_cases),
		compteurs = Array(_compteurs)}


static func du_dictionnaire(d: Dictionary) -> Prairie:
	var p := Prairie.new(int(d.largeur), int(d.hauteur))
	p.vent = Vector2i(int(d.vent[0]), int(d.vent[1]))
	for i in p._cases.size():
		p._cases[i] = int(d.cases[i])
		p._compteurs[i] = int(d.compteurs[i])
	return p
