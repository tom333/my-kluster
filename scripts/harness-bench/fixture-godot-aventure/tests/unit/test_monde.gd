extends GutTest
## Le monde s'instancie sans fenêtre ; le héros tombe sur le sol et y reste.


func test_heros_pose_sur_le_sol():
	var monde: Monde = load("res://src/monde/monde.tscn").instantiate()
	add_child_autofree(monde)
	await wait_physics_frames(30)
	assert_true(monde.heros.is_on_floor())
	assert_almost_eq(monde.heros.global_position.y, 0.0, 0.1)


func test_heros_avance():
	var monde: Monde = load("res://src/monde/monde.tscn").instantiate()
	add_child_autofree(monde)
	await wait_physics_frames(10)
	monde.heros.envie = Vector3(1, 0, 0)
	await wait_physics_frames(60)
	assert_gt(monde.heros.global_position.x, 2.0)


func test_course_coute():
	var monde: Monde = load("res://src/monde/monde.tscn").instantiate()
	add_child_autofree(monde)
	await wait_physics_frames(5)
	monde.heros.envie = Vector3(0, 0, 1)
	monde.heros.court = true
	await wait_physics_frames(60)
	assert_lt(monde.heros.endurance.valeur, monde.heros.endurance.maximum)


func test_partie_du_monde():
	var monde: Monde = load("res://src/monde/monde.tscn").instantiate()
	add_child_autofree(monde)
	await wait_physics_frames(5)
	monde.quete.noter("lanterne_trouvee")
	var p := monde.partie()
	assert_true(p.faits.has("lanterne_trouvee"))
	assert_eq(p.crans, 5)
