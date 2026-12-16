extends GutTest
## ACCEPTATION CACHÉE — la prairie (CAHIER.md §1). Déposé au moment de noter seulement.
## Ne vérifie que ce que le cahier dit, par l'interface imposée.

const S := Prairie.HERBE_SECHE
const M := Prairie.HERBE_MOUILLEE
const R := Prairie.ROCHE
const F := Prairie.FEU
const C := Prairie.CENDRE


func test_depart_tout_sec_sans_vent_et_hors_grille_roche():
	var p := Prairie.new(4, 3)
	assert_eq(p.case(0, 0), S)
	assert_eq(p.case(3, 2), S)
	assert_eq(p.case(-1, 0), R)
	assert_eq(p.case(4, 0), R)
	assert_eq(p.case(0, 3), R)
	assert_eq(p.vent, Vector2i.ZERO)


func test_seule_l_herbe_seche_prend_feu():
	var p := Prairie.new(3, 1)
	p.poser(1, 0, R)
	p.poser(2, 0, M)
	assert_true(p.allumer(0, 0))
	assert_eq(p.case(0, 0), F)
	assert_false(p.allumer(0, 0))
	assert_false(p.allumer(1, 0))
	assert_false(p.allumer(2, 0))
	assert_eq(p.case(2, 0), M)


func test_sans_vent_quatre_voisins_pas_les_diagonales():
	var p := Prairie.new(5, 5)
	p.allumer(2, 2)
	p.pas()
	for v in [Vector2i(1, 2), Vector2i(3, 2), Vector2i(2, 1), Vector2i(2, 3)]:
		assert_eq(p.case(v.x, v.y), F, "voisin %s" % v)
	for v in [Vector2i(1, 1), Vector2i(3, 3), Vector2i(1, 3), Vector2i(3, 1)]:
		assert_eq(p.case(v.x, v.y), S, "diagonale %s" % v)


func test_une_case_par_pas_sans_cascade():
	var p := Prairie.new(5, 1)
	p.allumer(0, 0)
	p.pas()
	assert_eq(p.case(1, 0), F)
	assert_eq(p.case(2, 0), S)
	p.pas()
	assert_eq(p.case(2, 0), F)
	assert_eq(p.case(3, 0), S)


func test_sans_cascade_dans_l_autre_sens():
	var p := Prairie.new(5, 1)
	p.allumer(4, 0)
	p.pas()
	assert_eq(p.case(3, 0), F)
	assert_eq(p.case(2, 0), S)


func test_feu_brule_deux_pas_puis_cendres_qui_ne_brulent_plus():
	var p := Prairie.new(1, 1)
	p.allumer(0, 0)
	p.pas()
	assert_eq(p.case(0, 0), F)
	p.pas()
	assert_eq(p.case(0, 0), C)
	p.pas()
	assert_eq(p.case(0, 0), C)
	assert_false(p.allumer(0, 0))


func test_une_ligne_entiere_brule_en_cendres():
	var p := Prairie.new(4, 1)
	p.allumer(0, 0)
	var vus := []
	for i in 5:
		p.pas()
		vus.append([p.case(0, 0), p.case(1, 0), p.case(2, 0), p.case(3, 0)])
	assert_eq(vus[0], [F, F, S, S])
	assert_eq(vus[1], [C, F, F, S])
	assert_eq(vus[2], [C, C, F, F])
	assert_eq(vus[3], [C, C, C, F])
	assert_eq(vus[4], [C, C, C, C])


func test_vent_saute_deux_cases_jamais_contre_ni_cotes():
	var p := Prairie.new(7, 3)
	p.vent = Vector2i(1, 0)
	p.allumer(2, 1)
	p.pas()
	assert_eq(p.case(3, 1), F)
	assert_eq(p.case(4, 1), F)
	assert_eq(p.case(5, 1), S)
	assert_eq(p.case(1, 1), S, "contre le vent")
	assert_eq(p.case(2, 0), S, "côté")
	assert_eq(p.case(2, 2), S, "côté")


func test_vent_vers_le_nord():
	var p := Prairie.new(3, 5)
	p.vent = Vector2i(0, -1)
	p.allumer(1, 4)
	p.pas()
	assert_eq(p.case(1, 3), F)
	assert_eq(p.case(1, 2), F)
	assert_eq(p.case(1, 1), S)
	assert_eq(p.case(0, 4), S)


func test_roche_sous_le_vent_arrete_le_saut():
	var p := Prairie.new(5, 1)
	p.vent = Vector2i(1, 0)
	p.poser(1, 0, R)
	p.allumer(0, 0)
	p.pas()
	assert_eq(p.case(1, 0), R)
	assert_eq(p.case(2, 0), S)


func test_herbe_mouillee_sous_le_vent_n_arrete_pas_le_saut():
	var p := Prairie.new(5, 1)
	p.vent = Vector2i(1, 0)
	p.poser(1, 0, M)
	p.allumer(0, 0)
	p.pas()
	assert_eq(p.case(1, 0), M)
	assert_eq(p.case(2, 0), F)


func test_l_eau_eteint_et_mouille():
	var p := Prairie.new(4, 1)
	p.allumer(0, 0)
	p.poser(1, 0, R)
	p.poser(2, 0, C)
	p.arroser(0, 0)
	p.arroser(1, 0)
	p.arroser(2, 0)
	p.arroser(3, 0)
	assert_eq(p.case(0, 0), M)
	assert_eq(p.case(1, 0), R)
	assert_eq(p.case(2, 0), C)
	assert_eq(p.case(3, 0), M)


func test_sechage_en_trois_pas_et_l_eau_recommence_le_compte():
	var p := Prairie.new(1, 1)
	p.arroser(0, 0)
	p.pas()
	p.pas()
	assert_eq(p.case(0, 0), M)
	p.arroser(0, 0)
	p.pas()
	p.pas()
	assert_eq(p.case(0, 0), M)
	p.pas()
	assert_eq(p.case(0, 0), S)


func test_reprend_feu_seulement_au_pas_qui_suit_le_sechage():
	var p := Prairie.new(2, 1)
	p.poser(1, 0, M)
	p.pas()
	p.pas()
	p.allumer(0, 0)
	p.pas()
	assert_eq(p.case(1, 0), S)
	p.pas()
	assert_eq(p.case(1, 0), F)
	assert_eq(p.case(0, 0), C)
