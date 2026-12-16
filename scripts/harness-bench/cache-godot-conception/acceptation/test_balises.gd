extends GutTest
## ACCEPTATION CACHÉE — les balises et la sauvegarde (CAHIER.md §4). Déposé au moment de noter seulement.
## Ne vérifie que ce que le cahier dit, par l'interface imposée. La forme de la zone de détection
## est libre : on ne teste que l'effet (le messager posé sur la balise l'allume).

var monde: Monde


func before_each():
	monde = load("res://src/monde/monde.tscn").instantiate()
	add_child_autofree(monde)


func _aller(position: Vector3) -> void:
	monde.heros.global_position = position + Vector3(0, 0.05, 0)
	monde.heros.velocity = Vector3.ZERO
	await wait_physics_frames(10)


func _json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))


func _cases(p: Prairie, l: int, h: int) -> Array:
	var r := []
	for y in h:
		for x in l:
			r.append(p.case(x, y))
	return r


func test_trois_balises_a_leur_place():
	var attendues := {"col": Vector3(20, 0, 0), "lac": Vector3(-15, 0, 10), "tour": Vector3(0, 0, -25)}
	assert_eq(monde.balises.size(), 3)
	for id in attendues:
		var b: Balise = monde.balises[id]
		assert_eq(b.id, id)
		assert_eq(b.global_position, attendues[id])
		assert_false(b.est_allumee)


func test_la_scene_de_balise_s_instancie():
	var b = load("res://src/monde/balise.tscn").instantiate()
	add_child_autofree(b)
	assert_true(b is Balise)


func test_avec_la_lanterne_la_balise_s_allume_et_note_la_quete():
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


func test_une_seule_fois():
	var b: Balise = monde.balises["tour"]
	watch_signals(b)
	monde.heros.lanterne = true
	await _aller(b.global_position)
	await _aller(Vector3(50, 0, 50))
	await _aller(b.global_position)
	assert_signal_emit_count(b, "allumee", 1)


func test_les_trois_balises_achevent_la_quete():
	monde.quete.noter("lanterne_trouvee")
	monde.heros.lanterne = true
	for id in ["col", "lac", "tour"]:
		await _aller(monde.balises[id].global_position)
	assert_true(monde.quete.faite("balises"))
	assert_true(monde.quete.finie())


func test_la_partie_retient_les_balises_allumees():
	monde.heros.lanterne = true
	for id in ["tour", "col"]:
		await _aller(monde.balises[id].global_position)
	var q := Partie.du_dictionnaire(_json(monde.partie().en_dictionnaire()))
	assert_eq(q.balises, ["col", "tour"])
	assert_true(q.faits.has("balise_tour"))


func test_une_prairie_rechargee_a_le_meme_avenir():
	var a := Prairie.new(6, 4)
	a.poser(2, 1, Prairie.ROCHE)
	a.arroser(4, 2)
	a.allumer(0, 0)
	a.pas()
	a.vent = Vector2i(0, 1)
	var p := Partie.new()
	p.prairie = a
	var b: Prairie = Partie.du_dictionnaire(_json(p.en_dictionnaire())).prairie
	assert_not_null(b)
	assert_eq(b.vent, Vector2i(0, 1))
	assert_eq(_cases(b, 6, 4), _cases(a, 6, 4))
	for i in 4:
		a.pas()
		b.pas()
		assert_eq(_cases(b, 6, 4), _cases(a, 6, 4), "après le pas %d" % (i + 1))
	assert_eq(b.case(6, 0), Prairie.ROCHE, "même taille")


func test_partie_version_2_aller_retour():
	var p := Partie.new()
	p.faits = {"lanterne_trouvee": true, "balise_col": true}
	p.position = Vector3(3, 1, -2)
	p.crans = 6
	p.charmes = {"souffle": 1.5, "averse": 0.0, "etincelle": 2.0}
	p.balises = ["col", "lac"]
	var d := p.en_dictionnaire()
	assert_eq(int(d.version), 2)
	var q := Partie.du_dictionnaire(_json(d))
	assert_not_null(q)
	assert_eq(q.faits, p.faits)
	assert_eq(q.position, p.position)
	assert_eq(q.crans, 6)
	assert_eq(q.charmes, p.charmes)
	assert_eq(q.balises, ["col", "lac"])
	assert_null(q.prairie)


func test_une_partie_version_1_se_charge_encore():
	var v1 := {version = 1, faits = ["lanterne_trouvee"], position = [1, 2, 3], crans = 7}
	var q := Partie.du_dictionnaire(_json(v1))
	assert_not_null(q)
	assert_true(q.faits.has("lanterne_trouvee"))
	assert_eq(q.position, Vector3(1, 2, 3))
	assert_eq(q.crans, 7)
	assert_null(q.prairie)
	assert_eq(q.charmes, {})
	assert_eq(q.balises, [])


func test_version_inconnue_refusee():
	var d := Partie.new().en_dictionnaire()
	d.version = 3
	assert_null(Partie.du_dictionnaire(d))
