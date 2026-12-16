class_name Balise
extends Node3D
## UNE BALISE DE SIGNAL (solution de référence du banc) : sa zone est créée par script.

signal allumee(id: String)

const RAYON := 2.0

@export var id := ""
var est_allumee := false


func _ready() -> void:
	var zone := Area3D.new()
	zone.name = "Zone"
	zone.position = Vector3(0, 1, 0)
	var forme := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RAYON
	forme.shape = sphere
	zone.add_child(forme)
	add_child(zone)
	zone.body_entered.connect(_entree)


func _entree(corps: Node3D) -> void:
	if est_allumee or not corps.is_in_group("heros") or not corps.get("lanterne"):
		return
	est_allumee = true
	allumee.emit(id)
