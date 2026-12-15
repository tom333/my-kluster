class_name QueteFaits
extends RefCounted
## LA QUÊTE PAR FAITS : on note des FAITS (« lanterne_trouvee », « balise_col »…) ; les étapes s'en DÉDUISENT.
## Un fait arrivé en avance compte quand même. Une étape a des préalables (`apres`) et des faits requis (`faits`).
## Logique pure : tests/unit/test_quete.gd.

var etapes: Array  # de {id: String, objectif: String, apres: Array, faits: Array}
var faits := {}    # fait -> true


func _init(les_etapes: Array) -> void:
	etapes = les_etapes


## Faux si le fait était déjà noté.
func noter(fait: String) -> bool:
	if faits.has(fait):
		return false
	faits[fait] = true
	return true


func a(fait: String) -> bool:
	return faits.has(fait)


func etape(id: String) -> Dictionary:
	for e in etapes:
		if e.id == id:
			return e
	return {}


## Une étape est faite quand tous ses faits sont là, que ses préalables le soient ou non.
func faite(id: String) -> bool:
	var e := etape(id)
	if e.is_empty():
		return false
	for f in e.faits:
		if not a(f):
			return false
	return true


## Les étapes à faire maintenant : pas faites, et tous leurs préalables faits. Dans l'ordre de la liste.
func ouvertes() -> Array[String]:
	var r: Array[String] = []
	for e in etapes:
		if faite(e.id):
			continue
		var pret := true
		for p in e.apres:
			if not faite(p):
				pret = false
				break
		if pret:
			r.append(e.id)
	return r


## L'objectif de la première étape ouverte (vide quand tout est fait).
func objectif() -> String:
	var o := ouvertes()
	return etape(o[0]).objectif if not o.is_empty() else ""


func finie() -> bool:
	for e in etapes:
		if not faite(e.id):
			return false
	return true
