extends GutTest
## CONTRAT — LES CHARMES : trois pouvoirs à recharge, qui agissent sur une Prairie. Logique pure.
##
## À créer : `src/regles/charmes.gd`, `class_name Charmes extends RefCounted`.
## Dépend de `Prairie` (voir tests/extension/test_elements.gd).
##
## - `Charmes.new(prairie: Prairie)` ; la prairie reste accessible par `var prairie: Prairie`.
## - Trois charmes, et leur temps de recharge en secondes :
##       "souffle" 4.0   "averse" 8.0   "etincelle" 2.0
## - `lancer(nom: String, case: Vector2i, direction := Vector2i.ZERO) -> bool`
##     * faux, sans aucun effet, si le nom est inconnu ou si le charme se recharge encore ;
##     * sinon le charme agit, sa recharge repart de sa valeur pleine, et la réponse est vrai.
##     * "souffle" : `prairie.vent = direction` pendant 5.0 s, puis le vent retombe à Vector2i.ZERO.
##       Un souffle de direction ZERO est refusé (faux, pas de recharge). La case est ignorée.
##     * "averse" : arrose les 9 cases du carré 3×3 centré sur la case (hors grille : rien).
##     * "etincelle" : allume la case. PENDANT un souffle actif, allume AUSSI la case voisine sous le vent
##       (case + vent). L'étincelle compte comme lancée même si rien ne prend feu.
## - `avancer(dt: float)` : fait courir les recharges et la durée du souffle (jamais en dessous de zéro).
##   Quand la durée du souffle tombe à zéro, le vent retombe à ZERO.
## - `restant(nom: String) -> float` : le temps de recharge restant (0.0 = prêt ; 0.0 aussi pour un nom inconnu).
## - `souffle_actif() -> bool`.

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
	assert_false(c.souffle_actif())


func test_nom_inconnu_refuse():
	var c := _charmes()
	assert_false(c.lancer("eclair", Vector2i(1, 1)))


func test_etincelle_allume_et_se_recharge():
	var c := _charmes()
	assert_true(c.lancer("etincelle", Vector2i(3, 3)))
	assert_eq(c.prairie.case(3, 3), F)
	assert_eq(c.restant("etincelle"), 2.0)
	assert_false(c.lancer("etincelle", Vector2i(1, 1)))
	assert_eq(c.prairie.case(1, 1), S)
	c.avancer(1.5)
	assert_almost_eq(c.restant("etincelle"), 0.5, 0.0001)
	c.avancer(1.0)
	assert_eq(c.restant("etincelle"), 0.0)
	assert_true(c.lancer("etincelle", Vector2i(1, 1)))
	assert_eq(c.prairie.case(1, 1), F)


func test_etincelle_sur_la_roche_compte_quand_meme():
	var c := _charmes()
	c.prairie.poser(2, 2, Prairie.ROCHE)
	assert_true(c.lancer("etincelle", Vector2i(2, 2)))
	assert_eq(c.restant("etincelle"), 2.0)


func test_averse_arrose_un_carre():
	var c := _charmes()
	c.prairie.allumer(3, 3)
	assert_true(c.lancer("averse", Vector2i(3, 3)))
	for y in range(2, 5):
		for x in range(2, 5):
			assert_eq(c.prairie.case(x, y), M, "(%d,%d)" % [x, y])
	assert_eq(c.prairie.case(1, 3), S)
	assert_eq(c.prairie.case(5, 3), S)
	assert_eq(c.restant("averse"), 8.0)


func test_averse_au_bord():
	var c := _charmes(3, 3)
	assert_true(c.lancer("averse", Vector2i(0, 0)))
	assert_eq(c.prairie.case(0, 0), M)
	assert_eq(c.prairie.case(1, 1), M)
	assert_eq(c.prairie.case(2, 2), S)


func test_souffle_pose_le_vent_cinq_secondes():
	var c := _charmes()
	assert_true(c.lancer("souffle", Vector2i.ZERO, Vector2i(0, 1)))
	assert_eq(c.prairie.vent, Vector2i(0, 1))
	assert_true(c.souffle_actif())
	assert_eq(c.restant("souffle"), 4.0)
	c.avancer(4.9)
	assert_eq(c.prairie.vent, Vector2i(0, 1))
	c.avancer(0.2)
	assert_eq(c.prairie.vent, Vector2i.ZERO)
	assert_false(c.souffle_actif())


func test_souffle_sans_direction_refuse():
	var c := _charmes()
	assert_false(c.lancer("souffle", Vector2i.ZERO, Vector2i.ZERO))
	assert_eq(c.restant("souffle"), 0.0)
	assert_false(c.souffle_actif())


func test_resouffler_change_la_direction_et_relance_la_duree():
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


func test_recharges_independantes_et_jamais_negatives():
	var c := _charmes()
	c.lancer("averse", Vector2i(1, 1))
	c.lancer("etincelle", Vector2i(5, 5))
	c.avancer(3.0)
	assert_eq(c.restant("etincelle"), 0.0)
	assert_almost_eq(c.restant("averse"), 5.0, 0.0001)
	c.avancer(100.0)
	assert_eq(c.restant("averse"), 0.0)
