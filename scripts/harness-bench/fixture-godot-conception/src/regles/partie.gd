class_name Partie
extends RefCounted
## LA PARTIE SAUVÉE : les faits de la quête, la position du messager, ses crans d'endurance.
## La conversion en dictionnaire est pure (tests/unit/test_partie.gd) ; l'écriture JSON se fait ailleurs.

const VERSION := 1

var faits := {}
var position := Vector3.ZERO
var crans := 5


func en_dictionnaire() -> Dictionary:
	return {version = VERSION, faits = faits.keys(), position = [position.x, position.y, position.z], crans = crans}


## Nul si le dictionnaire n'est pas une partie (autre version, champ manquant) : mieux vaut une nouvelle partie
## qu'une partie à moitié relue.
static func du_dictionnaire(d: Dictionary) -> Partie:
	if d.get("version") != VERSION or not (d.get("faits") is Array) or not (d.get("position") is Array):
		return null
	var v: Array = d.position
	if v.size() != 3:
		return null
	var p := Partie.new()
	for f in d.faits:
		p.faits[str(f)] = true
	p.position = Vector3(v[0], v[1], v[2])
	p.crans = int(d.get("crans", 5))
	return p
