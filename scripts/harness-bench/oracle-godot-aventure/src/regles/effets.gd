class_name Effets
extends RefCounted
## LES EFFETS EN COURS (solution de référence du banc).

var _restants := {}


func appliquer(plat: Dictionary) -> void:
	var e: String = plat.get("effet", "")
	if e == "":
		return
	_restants[e] = maxf(restant(e), float(plat.duree))


func avancer(dt: float) -> void:
	for e in _restants.keys():
		_restants[e] = maxf(_restants[e] - dt, 0.0)
		if _restants[e] <= 0.0:
			_restants.erase(e)


func restant(effet: String) -> float:
	return _restants.get(effet, 0.0)


func actif(effet: String) -> bool:
	return restant(effet) > 0.0


func en_dictionnaire() -> Dictionary:
	return _restants.duplicate()


static func du_dictionnaire(d: Dictionary) -> Effets:
	var e := Effets.new()
	for k in d:
		if float(d[k]) > 0.0:
			e._restants[str(k)] = float(d[k])
	return e
