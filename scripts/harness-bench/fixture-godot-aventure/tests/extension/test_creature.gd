extends GutTest
## CONTRAT — LE SANGLIER DES BRUMES : une créature à états. Rien ne meurt : vaincue, elle s'endort. Logique pure.
##
## À créer : `src/regles/sanglier.gd`, `class_name Sanglier extends RefCounted`.
##
## - Les états, en enum NOMMÉ de la classe : `enum Etat { ERRE, ALERTE, CHARGE, ETOURDI, ENDORMI, FUIT }`.
## - `var etat: Etat` (ERRE au départ) ; `var etourdissements := 0`.
## - `signal etat_change(ancien: Etat, nouveau: Etat)` : émis à CHAQUE changement d'état réel, une fois, et
##   jamais quand l'état ne change pas.
## - `voir(distance: float)` : ce que le sanglier voit du messager. Seulement en ERRE et ALERTE :
##     * ERRE et distance < 12.0 → ALERTE (son chrono d'alerte repart de zéro) ;
##     * ALERTE et distance > 12.0 → ERRE ;
##     * ALERTE depuis au moins 1.5 s ET distance < 8.0 → CHARGE.
##   Dans les autres états, `voir` est sans effet. Le passage en CHARGE ne se fait QUE par `voir` (pas par
##   `avancer`).
## - `feu_proche()` : depuis tout état sauf ENDORMI → FUIT pour 6.0 s, puis ERRE. Un nouveau `feu_proche()`
##   pendant la fuite la relance pour 6.0 s (sans réémettre le signal : l'état ne change pas).
## - `odeur(ingredient: String)` : "champignon" en ERRE ou en ALERTE → ENDORMI (la ruse). Tout autre ingrédient,
##   ou tout autre état (même la CHARGE) : sans effet.
## - `coup_de_baton()` : seulement en CHARGE. Il compte un étourdissement ; le TROISIÈME endort (→ ENDORMI
##   directement) ; les autres étourdissent (→ ETOURDI pour 3.0 s, puis ERRE). Ailleurs : sans effet.
## - `avancer(dt: float)` : fait courir le chrono d'alerte, la fuite et l'étourdissement.
## - ENDORMI est définitif : plus rien ne le fait changer.

var changements := []


func _sanglier() -> Sanglier:
	changements = []
	var s := Sanglier.new()
	s.etat_change.connect(func(a, n): changements.append([a, n]))
	return s


func _en_charge(s: Sanglier) -> void:
	s.voir(10.0)
	s.avancer(1.5)
	s.voir(5.0)


func test_depart():
	var s := _sanglier()
	assert_eq(s.etat, Sanglier.Etat.ERRE)
	assert_eq(s.etourdissements, 0)


func test_alerte_puis_retour():
	var s := _sanglier()
	s.voir(12.0)
	assert_eq(s.etat, Sanglier.Etat.ERRE, "12 m tout juste : pas encore")
	s.voir(11.9)
	assert_eq(s.etat, Sanglier.Etat.ALERTE)
	s.voir(12.0)
	assert_eq(s.etat, Sanglier.Etat.ALERTE, "12 m tout juste : il reste en alerte")
	s.voir(12.5)
	assert_eq(s.etat, Sanglier.Etat.ERRE)
	assert_eq(changements, [[Sanglier.Etat.ERRE, Sanglier.Etat.ALERTE], [Sanglier.Etat.ALERTE, Sanglier.Etat.ERRE]])


func test_charge_apres_un_temps_d_alerte_et_de_pres():
	var s := _sanglier()
	s.voir(10.0)
	s.avancer(1.0)
	s.voir(5.0)
	assert_eq(s.etat, Sanglier.Etat.ALERTE, "1 s d'alerte seulement")
	s.avancer(0.5)
	s.voir(9.0)
	assert_eq(s.etat, Sanglier.Etat.ALERTE, "trop loin pour charger")
	s.voir(7.9)
	assert_eq(s.etat, Sanglier.Etat.CHARGE)


func test_avancer_seul_ne_declenche_pas_la_charge():
	var s := _sanglier()
	s.voir(5.0)
	s.avancer(10.0)
	assert_eq(s.etat, Sanglier.Etat.ALERTE)


func test_chrono_d_alerte_repart_de_zero():
	var s := _sanglier()
	s.voir(10.0)
	s.avancer(2.0)
	s.voir(20.0)
	s.voir(10.0)
	s.avancer(1.0)
	s.voir(5.0)
	assert_eq(s.etat, Sanglier.Etat.ALERTE)


func test_feu_fait_fuir_six_secondes():
	var s := _sanglier()
	_en_charge(s)
	s.feu_proche()
	assert_eq(s.etat, Sanglier.Etat.FUIT)
	s.voir(3.0)
	assert_eq(s.etat, Sanglier.Etat.FUIT)
	s.avancer(5.0)
	s.feu_proche()
	s.avancer(5.0)
	assert_eq(s.etat, Sanglier.Etat.FUIT, "relancée par le second feu")
	s.avancer(1.5)
	assert_eq(s.etat, Sanglier.Etat.ERRE)
	assert_eq(changements.slice(-2), [[Sanglier.Etat.CHARGE, Sanglier.Etat.FUIT], [Sanglier.Etat.FUIT, Sanglier.Etat.ERRE]])


func test_ruse_du_champignon():
	var s := _sanglier()
	s.odeur("baie")
	assert_eq(s.etat, Sanglier.Etat.ERRE)
	s.voir(10.0)
	s.odeur("champignon")
	assert_eq(s.etat, Sanglier.Etat.ENDORMI)


func test_pas_de_ruse_en_pleine_charge():
	var s := _sanglier()
	_en_charge(s)
	s.odeur("champignon")
	assert_eq(s.etat, Sanglier.Etat.CHARGE)


func test_baton_etourdit_puis_le_troisieme_endort():
	var s := _sanglier()
	_en_charge(s)
	s.coup_de_baton()
	assert_eq(s.etat, Sanglier.Etat.ETOURDI)
	assert_eq(s.etourdissements, 1)
	s.coup_de_baton()
	assert_eq(s.etourdissements, 1, "pas de coup compté hors charge")
	s.avancer(2.9)
	assert_eq(s.etat, Sanglier.Etat.ETOURDI)
	s.avancer(0.2)
	assert_eq(s.etat, Sanglier.Etat.ERRE)
	_en_charge(s)
	s.coup_de_baton()
	s.avancer(3.1)
	_en_charge(s)
	s.coup_de_baton()
	assert_eq(s.etourdissements, 3)
	assert_eq(s.etat, Sanglier.Etat.ENDORMI)
	assert_eq(changements[-1], [Sanglier.Etat.CHARGE, Sanglier.Etat.ENDORMI])


func test_endormi_est_definitif():
	var s := _sanglier()
	s.odeur("champignon")
	var n := changements.size()
	s.feu_proche()
	s.voir(1.0)
	s.avancer(100.0)
	s.coup_de_baton()
	assert_eq(s.etat, Sanglier.Etat.ENDORMI)
	assert_eq(changements.size(), n)


func test_pas_de_signal_sans_changement():
	var s := _sanglier()
	s.voir(30.0)
	s.avancer(5.0)
	s.coup_de_baton()
	s.odeur("baie")
	assert_eq(changements, [])
