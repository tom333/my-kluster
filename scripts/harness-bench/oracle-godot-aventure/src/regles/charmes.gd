class_name Charmes
extends RefCounted
## LES CHARMES : souffle, averse, étincelle (solution de référence du banc).

const RECHARGES := {"souffle": 4.0, "averse": 8.0, "etincelle": 2.0}
const DUREE_DU_SOUFFLE := 5.0

var prairie: Prairie
var _recharges := {"souffle": 0.0, "averse": 0.0, "etincelle": 0.0}
var _souffle := 0.0


func _init(p: Prairie) -> void:
	prairie = p


func restant(nom: String) -> float:
	return _recharges.get(nom, 0.0)


func souffle_actif() -> bool:
	return _souffle > 0.0


func lancer(nom: String, case: Vector2i, direction := Vector2i.ZERO) -> bool:
	if not RECHARGES.has(nom) or restant(nom) > 0.0:
		return false
	match nom:
		"souffle":
			if direction == Vector2i.ZERO:
				return false
			prairie.vent = direction
			_souffle = DUREE_DU_SOUFFLE
		"averse":
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					prairie.arroser(case.x + dx, case.y + dy)
		"etincelle":
			prairie.allumer(case.x, case.y)
			if souffle_actif():
				var v := case + prairie.vent
				prairie.allumer(v.x, v.y)
	_recharges[nom] = RECHARGES[nom]
	return true


func avancer(dt: float) -> void:
	for n in _recharges:
		_recharges[n] = maxf(_recharges[n] - dt, 0.0)
	if _souffle > 0.0:
		_souffle = maxf(_souffle - dt, 0.0)
		if _souffle <= 0.0:
			prairie.vent = Vector2i.ZERO


func restants() -> Dictionary:
	return _recharges.duplicate()


func reprendre(r: Dictionary) -> void:
	for n in r:
		if _recharges.has(n):
			_recharges[n] = float(r[n])
