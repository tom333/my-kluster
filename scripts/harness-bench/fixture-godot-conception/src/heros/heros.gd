class_name Heros
extends CharacterBody3D
## LE MESSAGER : marche, court (au prix de l'endurance), tombe. Sa forme de collision est créée par script.
## Aucune entrée clavier ici : `envie` est posée par le contrôleur (ou par un test).

const MARCHE := 4.0
const COURSE := 6.5
const GRAVITE := 14.0
const COUT_COURSE := 10.0  # par seconde
const REPRISE := 15.0      # par seconde, au repos

var envie := Vector3.ZERO  # direction voulue, horizontale, longueur <= 1
var court := false
var lanterne := false      # porte-t-il la lanterne allumée ?
var endurance := Endurance.new()


func _ready() -> void:
	add_to_group("heros")
	var forme := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	forme.shape = capsule
	forme.position.y = 0.85
	add_child(forme)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITE * delta
	var vitesse := MARCHE
	if court and envie != Vector3.ZERO and endurance.depenser(COUT_COURSE * delta):
		vitesse = COURSE
	elif not court:
		endurance.reprendre(REPRISE * delta)
	velocity.x = envie.x * vitesse
	velocity.z = envie.z * vitesse
	move_and_slide()
