class_name Partie
extends RefCounted
## LA PARTIE SAUVÉE, version 2 (solution de référence du banc) ; relit encore la version 1.

const VERSION := 2

var faits := {}
var position := Vector3.ZERO
var crans := 5
var prairie: Prairie = null
var charmes := {}
var effets := {}
var balises := []


func en_dictionnaire() -> Dictionary:
	return {version = VERSION, faits = faits.keys(), position = [position.x, position.y, position.z], crans = crans,
		prairie = prairie.en_dictionnaire() if prairie != null else null, charmes = charmes, effets = effets,
		balises = balises}


static func du_dictionnaire(d: Dictionary) -> Partie:
	var version = d.get("version")
	if not (version is int or version is float) or int(version) not in [1, 2] or float(version) != int(version):
		return null
	if not (d.get("faits") is Array) or not (d.get("position") is Array):
		return null
	var v: Array = d.position
	if v.size() != 3:
		return null
	var p := Partie.new()
	for f in d.faits:
		p.faits[str(f)] = true
	p.position = Vector3(v[0], v[1], v[2])
	p.crans = int(d.get("crans", 5))
	if int(version) == 2:
		if d.get("prairie") is Dictionary:
			p.prairie = Prairie.du_dictionnaire(d.prairie)
		for k in d.get("charmes", {}):
			p.charmes[str(k)] = float(d.charmes[k])
		for k in d.get("effets", {}):
			p.effets[str(k)] = float(d.effets[k])
		for b in d.get("balises", []):
			p.balises.append(str(b))
	return p
