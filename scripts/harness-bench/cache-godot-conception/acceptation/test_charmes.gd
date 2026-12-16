extends GutTest
## ACCEPTATION CACHÉE — les charmes (CAHIER.md §2). Déposé au moment de noter seulement.
## Ne vérifie que ce que le cahier dit, par l'interface imposée.

const S := Prairie.HERBE_SECHE
const M := Prairie.HERBE_MOUILLEE
const F := Prairie.FEU


func _charmes(l := 7, h := 7) -> Charmes:
	return Charmes.new(Prairie.new(l, h))


func test_prets_au_depart():
	var c := _charmes()
	for n in ["souffle", "averse", "etincelle"]:
		assert_eq(c.restant(n), 0.0, n)
	assert_eq(c.restant("eclair"), 0.0)


func test_charme_inconnu_ne_part_pas():
	var c := _charmes()
	assert_false(c.lancer("eclair", Vector2i(1, 1)))


func test_etincelle_allume_puis_se_recharge_deux_secondes():
	var c := _charmes()
	assert_true(c.lancer("etincelle", Vector2i(3, 3)))
	assert_eq(c.prairie.case(3, 3), F)
	assert_almost_eq(c.restant("etincelle"), 2.0, 0.0001)
	assert_false(c.lancer("etincelle", Vector2i(1, 1)))
	assert_eq(c.prairie.case(1, 1), S)
	c.avancer(1.5)
	assert_almost_eq(c.restant("etincelle"), 0.5, 0.0001)
	c.avancer(1.0)
	assert_eq(c.restant("etincelle"), 0.0)
	assert_true(c.lancer("etincelle", Vector2i(1, 1)))
	assert_eq(c.prairie.case(1, 1), F)


func test_etincelle_sur_la_roche_part_quand_meme():
	var c := _charmes()
	c.prairie.poser(2, 2, Prairie.ROCHE)
	assert_true(c.lancer("etincelle", Vector2i(2, 2)))
	assert_almost_eq(c.restant("etincelle"), 2.0, 0.0001)


func test_averse_arrose_un_carre_trois_sur_trois():
	var c := _charmes()
	c.prairie.allumer(3, 3)
	assert_true(c.lancer("averse", Vector2i(3, 3)))
	for y in range(2, 5):
		for x in range(2, 5):
			assert_eq(c.prairie.case(x, y), M, "(%d,%d)" % [x, y])
	assert_eq(c.prairie.case(1, 3), S)
	assert_eq(c.prairie.case(5, 3), S)
	assert_eq(c.prairie.case(3, 1), S)
	assert_almost_eq(c.restant("averse"), 8.0, 0.0001)


func test_averse_au_bord_de_la_prairie():
	var c := _charmes(3, 3)
	assert_true(c.lancer("averse", Vector2i(0, 0)))
	assert_eq(c.prairie.case(0, 0), M)
	assert_eq(c.prairie.case(1, 1), M)
	assert_eq(c.prairie.case(2, 2), S)


func test_souffle_pose_le_vent_cinq_secondes():
	var c := _charmes()
	assert_true(c.lancer("souffle", Vector2i.ZERO, Vector2i(0, 1)))
	assert_eq(c.prairie.vent, Vector2i(0, 1))
	assert_almost_eq(c.restant("souffle"), 4.0, 0.0001)
	c.avancer(4.9)
	assert_eq(c.prairie.vent, Vector2i(0, 1))
	c.avancer(0.2)
	assert_eq(c.prairie.vent, Vector2i.ZERO)


func test_souffle_sans_direction_ne_part_pas():
	var c := _charmes()
	assert_false(c.lancer("souffle", Vector2i.ZERO, Vector2i.ZERO))
	assert_eq(c.restant("souffle"), 0.0)
	assert_eq(c.prairie.vent, Vector2i.ZERO)


func test_nouveau_souffle_remplace_et_repart_pour_cinq_secondes():
	var c := _charmes()
	c.lancer("souffle", Vector2i.ZERO, Vector2i(1, 0))
	c.avancer(4.0)
	assert_true(c.lancer("souffle", Vector2i.ZERO, Vector2i(-1, 0)))
	assert_eq(c.prairie.vent, Vector2i(-1, 0))
	c.avancer(4.5)
	assert_eq(c.prairie.vent, Vector2i(-1, 0))
	c.avancer(1.0)
	assert_eq(c.prairie.vent, Vector2i.ZERO)


func test_etincelle_dans_le_souffle_allume_aussi_sous_le_vent():
	var c := _charmes()
	c.lancer("souffle", Vector2i.ZERO, Vector2i(1, 0))
	assert_true(c.lancer("etincelle", Vector2i(2, 2)))
	assert_eq(c.prairie.case(2, 2), F)
	assert_eq(c.prairie.case(3, 2), F)
	assert_eq(c.prairie.case(1, 2), S)


func test_etincelle_apres_le_souffle_n_allume_qu_une_case():
	var c := _charmes()
	c.lancer("souffle", Vector2i.ZERO, Vector2i(1, 0))
	c.avancer(5.5)
	assert_true(c.lancer("etincelle", Vector2i(2, 2)))
	assert_eq(c.prairie.case(2, 2), F)
	assert_eq(c.prairie.case(3, 2), S)


func test_recharges_independantes_jamais_negatives():
	var c := _charmes()
	c.lancer("averse", Vector2i(1, 1))
	c.lancer("etincelle", Vector2i(5, 5))
	c.avancer(3.0)
	assert_eq(c.restant("etincelle"), 0.0)
	assert_almost_eq(c.restant("averse"), 5.0, 0.0001)
	c.avancer(100.0)
	assert_eq(c.restant("averse"), 0.0)
