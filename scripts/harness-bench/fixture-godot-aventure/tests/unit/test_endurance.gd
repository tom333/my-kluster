extends GutTest


func test_pleine_au_depart():
	var e := Endurance.new(5)
	assert_eq(e.maximum, 100.0)
	assert_eq(e.part(), 1.0)
	assert_eq(e.crans(), 5)


func test_depense_ordinaire():
	var e := Endurance.new(1)
	assert_true(e.depenser(5.0))
	assert_eq(e.valeur, 15.0)


func test_depense_trop_vide_la_jauge():
	var e := Endurance.new(1)
	assert_false(e.depenser(30.0))
	assert_true(e.vide())


func test_vide_refuse_toute_depense():
	var e := Endurance.new(1)
	e.depenser(20.0)
	assert_false(e.depenser(0.1))


func test_reprise_plafonnee():
	var e := Endurance.new(2)
	e.depenser(10.0)
	e.reprendre(500.0)
	assert_eq(e.valeur, 40.0)
