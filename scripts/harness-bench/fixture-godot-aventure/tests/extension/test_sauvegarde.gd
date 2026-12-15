extends GutTest
## CONTRAT — LA SAUVEGARDE, VERSION 2 : tout ce que l'extension ajoute se sauve et se relit, et les parties de la
## version 1 se chargent encore. Dépend des autres étages (Prairie, Charmes, Effets, balises du Monde).
##
## Toute sauvegarde passe par JSON : après `JSON.parse_string(JSON.stringify(d))`, les nombres reviennent en
## float. Le relu doit être IDENTIQUE à l'original (états, compteurs, types).
##
## `Prairie` :
## - `en_dictionnaire() -> Dictionary` et `static du_dictionnaire(d: Dictionary) -> Prairie` : la prairie relue
##   a la même taille, les mêmes cases, le même vent, et les mêmes compteurs (âge des feux, séchage) : ses pas
##   suivants donnent exactement la même chose que ceux de l'originale.
##
## `Charmes` :
## - `restants() -> Dictionary` : {"souffle": float, "averse": float, "etincelle": float}, les recharges restantes ;
## - `reprendre(restants: Dictionary)` : impose ces recharges (un nom absent ou inconnu est ignoré).
##   Le souffle en cours n'est pas sauvé.
##
## `Effets` :
## - `en_dictionnaire() -> Dictionary` : {effet: restant} pour les seuls effets actifs ;
## - `static du_dictionnaire(d: Dictionary) -> Effets`.
##
## `Partie` (déjà là) :
## - `VERSION` passe à 2 ;
## - nouveaux champs : `var prairie: Prairie = null`, `var charmes := {}`, `var effets := {}`, `var balises := []`
##   (ids des balises allumées, triés) ;
## - `en_dictionnaire()` ajoute les clés "prairie" (le dictionnaire de la prairie, ou null), "charmes",
##   "effets", "balises" ;
## - `du_dictionnaire(d)` : version 2 → tout est relu ; version 1 → relue comme avant, les nouveaux champs à leur
##   valeur par défaut (null, {}, {}, []) ; toute autre version → null.
##
## `Monde.partie()` remplit aussi `balises` (ids des balises allumées, triés).


func _json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))


func _cases(p: Prairie, l: int, h: int) -> Array:
	var r := []
	for y in h:
		for x in l:
			r.append(p.case(x, y))
	return r


func _prairie_occupee() -> Prairie:
	var p := Prairie.new(6, 4)
	p.poser(2, 1, Prairie.ROCHE)
	p.arroser(4, 2)
	p.allumer(0, 0)
	p.pas()            # (0,0) a brûlé un pas, (1,0) et (0,1) viennent de prendre, (4,2) sèche depuis 1 pas
	p.vent = Vector2i(0, 1)
	return p


func test_prairie_relue_identique_et_meme_avenir():
	var a := _prairie_occupee()
	var b := Prairie.du_dictionnaire(_json(a.en_dictionnaire()))
	assert_not_null(b)
	assert_eq(b.vent, Vector2i(0, 1))
	assert_eq(_cases(b, 6, 4), _cases(a, 6, 4))
	for i in 4:
		a.pas()
		b.pas()
		assert_eq(_cases(b, 6, 4), _cases(a, 6, 4), "après le pas %d" % (i + 1))
	assert_eq(b.case(6, 0), Prairie.ROCHE, "même taille : hors grille à x = 6")


func test_charmes_restants_et_reprise():
	var c := Charmes.new(Prairie.new(3, 3))
	c.lancer("averse", Vector2i(1, 1))
	c.avancer(2.5)
	var r := c.restants()
	assert_eq(r.keys().size(), 3)
	assert_almost_eq(r.averse, 5.5, 0.0001)
	assert_eq(r.etincelle, 0.0)
	var d := Charmes.new(Prairie.new(3, 3))
	d.reprendre(_json(r))
	assert_almost_eq(d.restant("averse"), 5.5, 0.0001)
	assert_false(d.lancer("averse", Vector2i(1, 1)))
	d.reprendre({"eclair": 3.0})
	assert_eq(d.restant("eclair"), 0.0)


func test_effets_seuls_les_actifs():
	var e := Effets.new()
	e.appliquer({nom = "x", soin = 0, effet = "chaleur", duree = 60.0})
	e.appliquer({nom = "y", soin = 0, effet = "fraicheur", duree = 10.0})
	e.avancer(20.0)
	var d := e.en_dictionnaire()
	assert_eq(d.keys(), ["chaleur"])
	var f := Effets.du_dictionnaire(_json(d))
	assert_almost_eq(f.restant("chaleur"), 40.0, 0.0001)
	assert_false(f.actif("fraicheur"))


func test_partie_v2_aller_retour_complet():
	var p := Partie.new()
	p.faits = {"lanterne_trouvee": true, "balise_col": true}
	p.position = Vector3(3, 1, -2)
	p.crans = 6
	p.prairie = _prairie_occupee()
	p.charmes = {"souffle": 1.5, "averse": 0.0, "etincelle": 2.0}
	p.effets = {"chaleur": 42.0}
	p.balises = ["col", "lac"]
	var d := p.en_dictionnaire()
	assert_eq(d.version, 2)
	for k in ["prairie", "charmes", "effets", "balises"]:
		assert_true(d.has(k), k)
	var q := Partie.du_dictionnaire(_json(d))
	assert_not_null(q)
	assert_eq(q.faits, p.faits)
	assert_eq(q.position, p.position)
	assert_eq(q.crans, 6)
	assert_eq(q.charmes, p.charmes)
	assert_eq(q.effets, p.effets)
	assert_eq(q.balises, ["col", "lac"])
	assert_true(q.prairie is Prairie)
	assert_eq(_cases(q.prairie, 6, 4), _cases(p.prairie, 6, 4))


func test_partie_sans_prairie():
	var q := Partie.du_dictionnaire(_json(Partie.new().en_dictionnaire()))
	assert_not_null(q)
	assert_null(q.prairie)
	assert_eq(q.balises, [])


func test_une_partie_version_1_se_charge_encore():
	var v1 := {version = 1, faits = ["lanterne_trouvee"], position = [1, 2, 3], crans = 7}
	var q := Partie.du_dictionnaire(_json(v1))
	assert_not_null(q)
	assert_true(q.faits.has("lanterne_trouvee"))
	assert_eq(q.position, Vector3(1, 2, 3))
	assert_eq(q.crans, 7)
	assert_null(q.prairie)
	assert_eq(q.charmes, {})
	assert_eq(q.effets, {})
	assert_eq(q.balises, [])


func test_version_inconnue_refusee():
	var d := Partie.new().en_dictionnaire()
	d.version = 3
	assert_null(Partie.du_dictionnaire(d))


func test_le_monde_sauve_ses_balises_allumees():
	var monde: Monde = load("res://src/monde/monde.tscn").instantiate()
	add_child_autofree(monde)
	monde.heros.lanterne = true
	for id in ["tour", "col"]:
		monde.heros.global_position = monde.balises[id].global_position + Vector3(0, 0.05, 0)
		monde.heros.velocity = Vector3.ZERO
		await wait_physics_frames(10)
	var p := monde.partie()
	assert_eq(p.balises, ["col", "tour"])
	var q := Partie.du_dictionnaire(_json(p.en_dictionnaire()))
	assert_eq(q.balises, ["col", "tour"])
	assert_true(q.faits.has("balise_tour"))
