extends GutTest
## CONTRAT — LA PRAIRIE : feu, eau et vent sur une grille d'herbe. Logique pure.
##
## À créer : `src/regles/prairie.gd`, `class_name Prairie extends RefCounted`.
##
## - Les états d'une case, en enum ANONYME de la classe (donc `Prairie.FEU`…) :
##       enum { HERBE_SECHE, HERBE_MOUILLEE, ROCHE, FEU, CENDRE }
## - `Prairie.new(largeur: int, hauteur: int)` : toutes les cases en HERBE_SECHE, `vent = Vector2i.ZERO`.
## - `case(x, y) -> int` : l'état ; HORS de la grille, la réponse est ROCHE (jamais d'erreur).
## - `poser(x, y, etat)` : impose un état (pour construire un terrain) ; hors grille, sans effet.
##   Une case posée en FEU ou en HERBE_MOUILLEE démarre son compteur à zéro (voir plus bas).
## - `allumer(x, y) -> bool` : une HERBE_SECHE devient FEU (vrai) ; toute autre case : faux, rien ne change.
## - `arroser(x, y)` : FEU et HERBE_SECHE deviennent HERBE_MOUILLEE ; une HERBE_MOUILLEE arrosée remet son compteur
##   de séchage à zéro ; ROCHE et CENDRE ne changent pas.
## - `var vent: Vector2i` : ZERO, ou une des quatre directions (1,0) (-1,0) (0,1) (0,-1).
## - `pas()` : un pas de temps. La mise à jour est SIMULTANÉE : tout se calcule sur l'état d'AVANT le pas.
##     * Un FEU (au début du pas) propage :
##         - sans vent : à ses 4 voisins orthogonaux ;
##         - avec un vent d : à la case +d, et à la case +2d SAUF si la case +d est de la ROCHE.
##           Jamais contre le vent, jamais sur les côtés.
##       Propager = une case qui était HERBE_SECHE au début du pas devient FEU. Rien d'autre ne prend feu.
##     * Un FEU brûle 2 pas : il propage pendant chacun d'eux et devient CENDRE à la fin de son 2e pas.
##       Une case qui prend feu pendant un pas n'a encore brûlé aucun pas : elle propage au pas SUIVANT.
##     * Une HERBE_MOUILLEE redevient HERBE_SECHE à la fin de son 3e pas sans être arrosée.
##       Pendant ce pas-là, elle était encore mouillée : elle ne peut pas prendre feu au même pas.
##     * ROCHE et CENDRE ne changent jamais.

const S := Prairie.HERBE_SECHE
const M := Prairie.HERBE_MOUILLEE
const R := Prairie.ROCHE
const F := Prairie.FEU
const C := Prairie.CENDRE


func test_depart_tout_sec_et_hors_grille_roche():
	var p := Prairie.new(4, 3)
	assert_eq(p.case(0, 0), S)
	assert_eq(p.case(3, 2), S)
	assert_eq(p.case(-1, 0), R)
	assert_eq(p.case(4, 0), R)
	assert_eq(p.case(0, 3), R)
	assert_eq(p.vent, Vector2i.ZERO)


func test_allumer_seulement_l_herbe_seche():
	var p := Prairie.new(3, 1)
	p.poser(1, 0, R)
	p.poser(2, 0, M)
	assert_true(p.allumer(0, 0))
	assert_eq(p.case(0, 0), F)
	assert_false(p.allumer(0, 0))
	assert_false(p.allumer(1, 0))
	assert_false(p.allumer(2, 0))
	assert_false(p.allumer(9, 9))
	assert_eq(p.case(2, 0), M)


func test_sans_vent_quatre_voisins_pas_les_diagonales():
	var p := Prairie.new(5, 5)
	p.allumer(2, 2)
	p.pas()
	for v in [Vector2i(1, 2), Vector2i(3, 2), Vector2i(2, 1), Vector2i(2, 3)]:
		assert_eq(p.case(v.x, v.y), F, "voisin %s" % v)
	for v in [Vector2i(1, 1), Vector2i(3, 3), Vector2i(1, 3), Vector2i(3, 1)]:
		assert_eq(p.case(v.x, v.y), S, "diagonale %s" % v)


func test_mise_a_jour_simultanee():
	var p := Prairie.new(5, 1)
	p.allumer(0, 0)
	p.pas()
	# (1,0) vient de prendre : il ne propage pas dans le même pas.
	assert_eq(p.case(1, 0), F)
	assert_eq(p.case(2, 0), S)
	p.pas()
	assert_eq(p.case(2, 0), F)
	assert_eq(p.case(3, 0), S)


func test_feu_brule_deux_pas_puis_cendre():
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
	for i in 6:
		p.pas()
		vus.append([p.case(0, 0), p.case(1, 0), p.case(2, 0), p.case(3, 0)])
	assert_eq(vus[0], [F, F, S, S])
	assert_eq(vus[1], [C, F, F, S])
	assert_eq(vus[2], [C, C, F, F])
	assert_eq(vus[3], [C, C, C, F])
	assert_eq(vus[4], [C, C, C, C])


func test_vent_saute_une_case_et_jamais_contre():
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


func test_roche_sous_le_vent_bloque_le_saut():
	var p := Prairie.new(5, 1)
	p.vent = Vector2i(1, 0)
	p.poser(1, 0, R)
	p.allumer(0, 0)
	p.pas()
	assert_eq(p.case(1, 0), R)
	assert_eq(p.case(2, 0), S)


func test_herbe_mouillee_sous_le_vent_ne_bloque_pas_le_saut():
	var p := Prairie.new(5, 1)
	p.vent = Vector2i(1, 0)
	p.poser(1, 0, M)
	p.allumer(0, 0)
	p.pas()
	assert_eq(p.case(1, 0), M)
	assert_eq(p.case(2, 0), F)


func test_arroser():
	var p := Prairie.new(4, 1)
	p.allumer(0, 0)
	p.poser(1, 0, R)
	p.poser(2, 0, C)
	p.arroser(0, 0)
	p.arroser(1, 0)
	p.arroser(2, 0)
	p.arroser(3, 0)
	p.arroser(8, 8)
	assert_eq(p.case(0, 0), M)
	assert_eq(p.case(1, 0), R)
	assert_eq(p.case(2, 0), C)
	assert_eq(p.case(3, 0), M)


func test_sechage_apres_trois_pas_et_arrosage_remet_a_zero():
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


func test_herbe_qui_seche_ne_prend_pas_au_meme_pas():
	var p := Prairie.new(2, 1)
	p.poser(1, 0, M)
	p.pas()
	p.pas()
	p.allumer(0, 0)
	p.pas()  # 3e pas de (1,0) : elle sèche à la fin, elle était mouillée au début
	assert_eq(p.case(1, 0), S)
	p.pas()  # (0,0) brûle son 2e pas et propage à l'herbe redevenue sèche
	assert_eq(p.case(1, 0), F)
	assert_eq(p.case(0, 0), C)
