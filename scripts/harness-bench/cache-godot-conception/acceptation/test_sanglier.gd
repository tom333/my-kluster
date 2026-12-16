extends GutTest
## ACCEPTATION CACHÉE — le sanglier des brumes (CAHIER.md §3). Déposé au moment de noter seulement.
## Ne vérifie que ce que le cahier dit, par l'interface imposée. Les distances pile sur un seuil
## (12 m, 8 m) ne sont PAS testées : le cahier dit « moins de », on reste loin du bord.

const E := Sanglier.Etat

var changements := []


func _sanglier() -> Sanglier:
	changements = []
	var s := Sanglier.new()
	s.etat_change.connect(func(a, n): changements.append([a, n]))
	return s


func _en_charge(s: Sanglier) -> void:
	s.voir(10.0)
	s.avancer(1.6)
	s.voir(5.0)


func test_erre_au_depart():
	assert_eq(_sanglier().etat, E.ERRE)


func test_alerte_puis_retour_a_l_errance():
	var s := _sanglier()
	s.voir(15.0)
	assert_eq(s.etat, E.ERRE)
	s.voir(11.0)
	assert_eq(s.etat, E.ALERTE)
	s.voir(14.0)
	assert_eq(s.etat, E.ERRE)
	assert_eq(changements, [[E.ERRE, E.ALERTE], [E.ALERTE, E.ERRE]])


func test_charge_apres_un_temps_d_alerte_et_de_pres():
	var s := _sanglier()
	s.voir(10.0)
	s.avancer(1.0)
	s.voir(5.0)
	assert_eq(s.etat, E.ALERTE, "1 s d'alerte seulement")
	s.avancer(0.6)
	s.voir(9.5)
	assert_eq(s.etat, E.ALERTE, "trop loin pour charger")
	s.voir(7.0)
	assert_eq(s.etat, E.CHARGE)


func test_le_temps_seul_ne_fait_pas_charger():
	var s := _sanglier()
	s.voir(5.0)
	s.avancer(10.0)
	assert_eq(s.etat, E.ALERTE)


func test_une_nouvelle_alerte_recommence_le_compte():
	var s := _sanglier()
	s.voir(10.0)
	s.avancer(2.0)
	s.voir(20.0)
	s.voir(10.0)
	s.avancer(1.0)
	s.voir(5.0)
	assert_eq(s.etat, E.ALERTE)


func test_le_feu_fait_fuir_six_secondes_et_se_relance():
	var s := _sanglier()
	_en_charge(s)
	s.feu_proche()
	assert_eq(s.etat, E.FUIT)
	s.voir(3.0)
	assert_eq(s.etat, E.FUIT)
	s.avancer(5.0)
	s.feu_proche()
	s.avancer(5.0)
	assert_eq(s.etat, E.FUIT, "relancée par le second feu")
	s.avancer(1.5)
	assert_eq(s.etat, E.ERRE)
	assert_eq(changements.slice(-2), [[E.CHARGE, E.FUIT], [E.FUIT, E.ERRE]])


func test_le_champignon_endort():
	var s := _sanglier()
	s.odeur("baie")
	assert_eq(s.etat, E.ERRE)
	s.voir(10.0)
	s.odeur("champignon")
	assert_eq(s.etat, E.ENDORMI)


func test_pas_de_champignon_qui_tienne_en_pleine_charge():
	var s := _sanglier()
	_en_charge(s)
	s.odeur("champignon")
	assert_eq(s.etat, E.CHARGE)


func test_le_baton_etourdit_trois_secondes_et_le_troisieme_coup_endort():
	var s := _sanglier()
	_en_charge(s)
	s.coup_de_baton()
	assert_eq(s.etat, E.ETOURDI)
	s.coup_de_baton()  # hors charge : ne compte pas
	s.avancer(2.8)
	assert_eq(s.etat, E.ETOURDI)
	s.avancer(0.4)
	assert_eq(s.etat, E.ERRE)
	_en_charge(s)
	s.coup_de_baton()
	assert_eq(s.etat, E.ETOURDI, "deuxième coup")
	s.avancer(3.2)
	_en_charge(s)
	s.coup_de_baton()
	assert_eq(s.etat, E.ENDORMI, "troisième coup")
	assert_eq(changements[-1], [E.CHARGE, E.ENDORMI])


func test_endormi_c_est_fini():
	var s := _sanglier()
	s.odeur("champignon")
	var n := changements.size()
	s.feu_proche()
	s.voir(1.0)
	s.avancer(100.0)
	s.coup_de_baton()
	assert_eq(s.etat, E.ENDORMI)
	assert_eq(changements.size(), n)


func test_aucun_signal_sans_changement():
	var s := _sanglier()
	s.voir(30.0)
	s.avancer(5.0)
	s.coup_de_baton()
	s.odeur("baie")
	assert_eq(changements, [])
