extends GutTest
## CONTRAT — LES BALISES : une scène Godot, une zone de détection, un signal, la quête. Intégration en scène.
##
## À créer : `src/monde/balise.gd` (`class_name Balise extends Node3D`) et sa scène `src/monde/balise.tscn`
## (racine Node3D portant ce script).
##
## - `@export var id := ""` ; `var est_allumee := false` ; `signal allumee(id: String)`.
## - Une fois instanciée, la balise a un enfant `Area3D` nommé "Zone", placé à (0, 1, 0) par rapport à elle, avec
##   une `CollisionShape3D` dont la forme est une `SphereShape3D` de rayon 2.0. (Créée dans la scène ou par
##   script, au choix.)
## - Quand un corps du groupe "heros" ENTRE dans la zone en portant la lanterne (`heros.lanterne == true`), la
##   balise s'allume : `est_allumee = true` et le signal `allumee(id)` est émis. Une seule fois : une balise
##   allumée le reste, et y revenir n'émet plus rien. Entrer sans la lanterne ne fait rien.
##
## Dans `src/monde/monde.gd` (classe `Monde`, déjà là) :
## - la constante, EXACTEMENT :
##       const BALISES := [
##           {id = "col", position = Vector3(20, 0, 0)},
##           {id = "lac", position = Vector3(-15, 0, 10)},
##           {id = "tour", position = Vector3(0, 0, -25)},
##       ]
## - `var balises := {}` : id -> Balise. Le monde les crée À SON `_ready`, par script, en instanciant
##   `balise.tscn`, enfants directs du monde nommés "Balise_<id>", à leur position.
## - Quand une balise s'allume, le monde note le fait "balise_<id>" dans sa `quete`.


var monde: Monde


func before_each():
	monde = load("res://src/monde/monde.tscn").instantiate()
	add_child_autofree(monde)


func _aller(position: Vector3) -> void:
	monde.heros.global_position = position + Vector3(0, 0.05, 0)
	monde.heros.velocity = Vector3.ZERO
	await wait_physics_frames(10)


func test_scene_de_la_balise():
	var b = load("res://src/monde/balise.tscn").instantiate()
	add_child_autofree(b)
	assert_true(b is Balise)
	var zone = b.get_node_or_null("Zone")
	assert_true(zone is Area3D)
	assert_eq(zone.position, Vector3(0, 1, 0))
	var forme: CollisionShape3D = null
	for e in zone.get_children():
		if e is CollisionShape3D:
			forme = e
	assert_not_null(forme)
	assert_true(forme.shape is SphereShape3D)
	assert_eq(forme.shape.radius, 2.0)
	assert_false(b.est_allumee)


func test_le_monde_pose_les_trois_balises():
	assert_eq(Monde.BALISES.size(), 3)
	assert_eq(monde.balises.keys().size(), 3)
	for d in Monde.BALISES:
		var b: Balise = monde.balises[d.id]
		assert_eq(b.id, d.id)
		assert_eq(b.get_parent(), monde)
		assert_eq(b.name, "Balise_" + d.id)
		assert_eq(b.global_position, d.position)


func test_avec_la_lanterne_la_balise_s_allume():
	var b: Balise = monde.balises["col"]
	watch_signals(b)
	monde.heros.lanterne = true
	await _aller(b.global_position)
	assert_true(b.est_allumee)
	assert_signal_emitted_with_parameters(b, "allumee", ["col"])
	assert_true(monde.quete.a("balise_col"))
	assert_false(monde.quete.a("balise_lac"))


func test_sans_la_lanterne_rien():
	var b: Balise = monde.balises["lac"]
	watch_signals(b)
	await _aller(b.global_position)
	assert_false(b.est_allumee)
	assert_signal_not_emitted(b, "allumee")
	assert_false(monde.quete.a("balise_lac"))


func test_ressortir_et_revenir_avec_la_lanterne():
	var b: Balise = monde.balises["tour"]
	await _aller(b.global_position)
	assert_false(b.est_allumee)
	await _aller(Vector3(50, 0, 50))
	monde.heros.lanterne = true
	await _aller(b.global_position)
	assert_true(b.est_allumee)
	assert_true(monde.quete.a("balise_tour"))


func test_une_seule_fois():
	var b: Balise = monde.balises["col"]
	watch_signals(b)
	monde.heros.lanterne = true
	await _aller(b.global_position)
	await _aller(Vector3(50, 0, 50))
	await _aller(b.global_position)
	assert_signal_emit_count(b, "allumee", 1)


func test_trois_balises_finissent_l_etape():
	monde.quete.noter("lanterne_trouvee")
	monde.heros.lanterne = true
	for d in Monde.BALISES:
		await _aller(d.position)
	assert_true(monde.quete.faite("balises"))
	assert_true(monde.quete.finie())
