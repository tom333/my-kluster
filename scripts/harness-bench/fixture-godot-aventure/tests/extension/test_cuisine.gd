extends GutTest
## CONTRAT — LA CUISINE : une marmite qui transforme des ingrédients en plat, et les effets temporaires des plats.
## Logique pure.
##
## À créer : `src/regles/marmite.gd` (`class_name Marmite extends RefCounted`)
##       et  `src/regles/effets.gd`  (`class_name Effets extends RefCounted`).
##
## Les ingrédients, avec le soin (en crans) que chacun apporte et sa nature :
##       "baie" 1          "champignon" 1          "truite" 3
##       "piment_de_roche" 0, CHAUD                "menthe_givree" 0, FROID
##
## `Marmite.cuire(ingredients: Array) -> Dictionary` (méthode d'instance : `Marmite.new().cuire([...])`)
##   - de 1 à 4 ingrédients, tous connus, sinon le résultat est `{}` (dictionnaire vide) ;
##   - l'ordre ne compte pas, un même ingrédient peut apparaître plusieurs fois ;
##   - le résultat a EXACTEMENT quatre clés : `nom` (String), `soin` (int), `effet` (String), `duree` (float) ;
##   - soin = somme des soins des ingrédients ;
##   - au moins un CHAUD (et aucun FROID) → effet "chaleur", duree = 60.0 × nombre d'ingrédients chauds
##     (doublons compris), plafonnée à 180.0 ; FROID de même → effet "fraicheur" ;
##   - CHAUD et FROID ensemble → plat raté : nom "Bouillie ratée", soin 1, effet "", duree 0.0 (quel que soit
##     le reste de la marmite) ;
##   - sans effet : effet "" et duree 0.0 ;
##   - nom (hors plat raté) : si tous les ingrédients sont du MÊME type, le nom de la table ci-dessous, sinon
##     "Ragoût" :
##       "baie" → "Baies tièdes"     "champignon" → "Champignons sautés"     "truite" → "Truite grillée"
##       "piment_de_roche" → "Piment brûlant"     "menthe_givree" → "Menthe glacée"
##
## `Effets` : les effets en cours sur le messager.
##   - `appliquer(plat: Dictionary)` : un plat sans effet (effet "") ne change rien ; sinon l'effet devient actif
##     pour `duree` secondes. Un effet DÉJÀ actif ne se cumule pas : il garde la plus longue des deux durées
##     (celle qui reste, ou celle du nouveau plat). Des effets différents coexistent.
##   - `avancer(dt: float)` ; `restant(effet: String) -> float` (0.0 si inactif, jamais négatif) ;
##     `actif(effet: String) -> bool`.


func _cuire(ingredients: Array) -> Dictionary:
	return Marmite.new().cuire(ingredients)


func test_un_seul_ingredient():
	assert_eq(_cuire(["truite"]), {nom = "Truite grillée", soin = 3, effet = "", duree = 0.0})
	assert_eq(_cuire(["baie"]).nom, "Baies tièdes")
	assert_eq(_cuire(["champignon"]).nom, "Champignons sautés")


func test_meme_type_en_double_garde_le_nom():
	var plat := _cuire(["baie", "baie", "baie"])
	assert_eq(plat.nom, "Baies tièdes")
	assert_eq(plat.soin, 3)


func test_melange_donne_un_ragout_et_l_ordre_ne_compte_pas():
	var a := _cuire(["truite", "champignon", "baie"])
	var b := _cuire(["baie", "truite", "champignon"])
	assert_eq(a, b)
	assert_eq(a, {nom = "Ragoût", soin = 5, effet = "", duree = 0.0})


func test_chaleur():
	assert_eq(_cuire(["truite", "piment_de_roche"]), {nom = "Ragoût", soin = 3, effet = "chaleur", duree = 60.0})
	assert_eq(_cuire(["piment_de_roche", "piment_de_roche"]),
		{nom = "Piment brûlant", soin = 0, effet = "chaleur", duree = 120.0})


func test_duree_plafonnee():
	var plat := _cuire(["piment_de_roche", "piment_de_roche", "piment_de_roche", "piment_de_roche"])
	assert_eq(plat.duree, 180.0)


func test_fraicheur():
	assert_eq(_cuire(["menthe_givree", "baie"]), {nom = "Ragoût", soin = 1, effet = "fraicheur", duree = 60.0})


func test_chaud_et_froid_rate():
	var rate := {nom = "Bouillie ratée", soin = 1, effet = "", duree = 0.0}
	assert_eq(_cuire(["piment_de_roche", "menthe_givree"]), rate)
	assert_eq(_cuire(["truite", "truite", "piment_de_roche", "menthe_givree"]), rate)


func test_marmites_invalides():
	assert_eq(_cuire([]), {})
	assert_eq(_cuire(["baie", "baie", "baie", "baie", "baie"]), {})
	assert_eq(_cuire(["baie", "caillou"]), {})


func test_effet_s_use():
	var e := Effets.new()
	e.appliquer(_cuire(["piment_de_roche"]))
	assert_true(e.actif("chaleur"))
	e.avancer(59.0)
	assert_almost_eq(e.restant("chaleur"), 1.0, 0.0001)
	e.avancer(2.0)
	assert_false(e.actif("chaleur"))
	assert_eq(e.restant("chaleur"), 0.0)


func test_plat_sans_effet_ne_change_rien():
	var e := Effets.new()
	e.appliquer(_cuire(["truite"]))
	assert_false(e.actif(""))
	assert_eq(e.restant("chaleur"), 0.0)


func test_pas_de_cumul_la_plus_longue_duree():
	var e := Effets.new()
	e.appliquer(_cuire(["piment_de_roche", "piment_de_roche"]))  # 120
	e.avancer(30.0)                                              # reste 90
	e.appliquer(_cuire(["piment_de_roche"]))                     # 60 < 90 : on garde 90
	assert_almost_eq(e.restant("chaleur"), 90.0, 0.0001)
	e.appliquer(_cuire(["piment_de_roche", "piment_de_roche", "piment_de_roche"]))  # 180 > 90
	assert_almost_eq(e.restant("chaleur"), 180.0, 0.0001)


func test_effets_differents_coexistent():
	var e := Effets.new()
	e.appliquer(_cuire(["piment_de_roche"]))
	e.appliquer(_cuire(["menthe_givree", "menthe_givree"]))
	e.avancer(70.0)
	assert_false(e.actif("chaleur"))
	assert_true(e.actif("fraicheur"))
	assert_almost_eq(e.restant("fraicheur"), 50.0, 0.0001)
