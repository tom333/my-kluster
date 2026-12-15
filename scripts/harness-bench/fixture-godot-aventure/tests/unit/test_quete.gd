extends GutTest


func _quete() -> QueteFaits:
	return QueteFaits.new(Monde.ETAPES)


func test_depart_lanterne_seule_ouverte():
	var q := _quete()
	assert_eq(q.ouvertes(), ["lanterne"] as Array[String])
	assert_eq(q.objectif(), "Retrouver la lanterne du messager")


func test_noter_deux_fois():
	var q := _quete()
	assert_true(q.noter("lanterne_trouvee"))
	assert_false(q.noter("lanterne_trouvee"))


func test_balises_apres_la_lanterne():
	var q := _quete()
	q.noter("lanterne_trouvee")
	assert_eq(q.ouvertes(), ["balises"] as Array[String])


func test_fait_en_avance_compte():
	var q := _quete()
	for f in ["balise_col", "balise_lac", "balise_tour"]:
		q.noter(f)
	assert_true(q.faite("balises"))
	assert_eq(q.ouvertes(), ["lanterne"] as Array[String])


func test_finie_et_objectif_vide():
	var q := _quete()
	for f in ["lanterne_trouvee", "balise_col", "balise_lac", "balise_tour"]:
		q.noter(f)
	assert_true(q.finie())
	assert_eq(q.objectif(), "")


func test_etape_inconnue():
	var q := _quete()
	assert_false(q.faite("dragon"))
	assert_eq(q.etape("dragon"), {})
