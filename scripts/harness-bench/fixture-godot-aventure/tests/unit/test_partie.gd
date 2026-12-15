extends GutTest


func test_aller_retour():
	var p := Partie.new()
	p.faits = {"lanterne_trouvee": true, "balise_col": true}
	p.position = Vector3(1.5, 2.0, -3.25)
	p.crans = 7
	var q := Partie.du_dictionnaire(p.en_dictionnaire())
	assert_not_null(q)
	assert_eq(q.faits, p.faits)
	assert_eq(q.position, p.position)
	assert_eq(q.crans, 7)


func test_passe_par_json():
	var p := Partie.new()
	p.faits = {"lanterne_trouvee": true}
	p.position = Vector3(4, 0, 2)
	var d = JSON.parse_string(JSON.stringify(p.en_dictionnaire()))
	var q := Partie.du_dictionnaire(d)
	assert_not_null(q)
	assert_eq(q.position, Vector3(4, 0, 2))


func test_autre_version_refusee():
	var d := Partie.new().en_dictionnaire()
	d.version = 99
	assert_null(Partie.du_dictionnaire(d))


func test_position_tronquee_refusee():
	var d := Partie.new().en_dictionnaire()
	d.position = [1, 2]
	assert_null(Partie.du_dictionnaire(d))
