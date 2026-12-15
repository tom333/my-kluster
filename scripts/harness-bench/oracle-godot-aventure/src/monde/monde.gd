class_name Monde
extends Node3D
## LE MONDE : tout est produit par script depuis les constantes ci-dessous (rien n'est posé dans l'éditeur).

const DEPART := Vector3(0, 0.1, 0)
const TAILLE_DU_SOL := 120.0

## Les étapes de la quête : trouver la lanterne, puis rallumer les balises.
const ETAPES := [
	{id = "lanterne", objectif = "Retrouver la lanterne du messager", apres = [], faits = ["lanterne_trouvee"]},
	{id = "balises", objectif = "Rallumer les balises des Hautes Brumes", apres = ["lanterne"],
		faits = ["balise_col", "balise_lac", "balise_tour"]},
]

const BALISES := [
	{id = "col", position = Vector3(20, 0, 0)},
	{id = "lac", position = Vector3(-15, 0, 10)},
	{id = "tour", position = Vector3(0, 0, -25)},
]
const SCENE_DE_BALISE := preload("res://src/monde/balise.tscn")

var heros: Heros
var quete := QueteFaits.new(ETAPES)
var balises := {}  # id -> Balise


func _ready() -> void:
	_poser_le_sol()
	heros = Heros.new()
	heros.name = "Heros"
	add_child(heros)
	heros.global_position = DEPART
	for d in BALISES:
		var b: Balise = SCENE_DE_BALISE.instantiate()
		b.id = d.id
		b.name = "Balise_" + d.id
		add_child(b)
		b.position = d.position
		b.allumee.connect(func(i: String): quete.noter("balise_" + i))
		balises[d.id] = b


func _poser_le_sol() -> void:
	var sol := StaticBody3D.new()
	sol.name = "Sol"
	var forme := CollisionShape3D.new()
	var boite := BoxShape3D.new()
	boite.size = Vector3(TAILLE_DU_SOL, 1.0, TAILLE_DU_SOL)
	forme.shape = boite
	sol.add_child(forme)
	add_child(sol)
	sol.position.y = -0.5


## Ce que la partie retient du monde.
func partie() -> Partie:
	var p := Partie.new()
	p.faits = quete.faits.duplicate()
	p.position = heros.global_position
	p.crans = heros.endurance.crans()
	var allumees := []
	for id in balises:
		if balises[id].est_allumee:
			allumees.append(id)
	allumees.sort()
	p.balises = allumees
	return p
