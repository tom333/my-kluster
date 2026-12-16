class_name Sanglier
extends RefCounted
## LE SANGLIER DES BRUMES (solution de référence du banc).

enum Etat { ERRE, ALERTE, CHARGE, ETOURDI, ENDORMI, FUIT }

signal etat_change(ancien: Etat, nouveau: Etat)

const ALERTE_AVANT_CHARGE := 1.5
const VUE := 12.0
const PORTEE_DE_CHARGE := 8.0
const FUITE := 6.0
const ETOURDISSEMENT := 3.0
const COUPS_POUR_ENDORMIR := 3

var etat := Etat.ERRE
var etourdissements := 0
var _chrono := 0.0


func _passer(nouveau: Etat, chrono := 0.0) -> void:
	_chrono = chrono
	if nouveau == etat:
		return
	var ancien := etat
	etat = nouveau
	etat_change.emit(ancien, nouveau)


func voir(distance: float) -> void:
	match etat:
		Etat.ERRE:
			if distance < VUE:
				_passer(Etat.ALERTE)
		Etat.ALERTE:
			if distance > VUE:
				_passer(Etat.ERRE)
			elif _chrono >= ALERTE_AVANT_CHARGE and distance < PORTEE_DE_CHARGE:
				_passer(Etat.CHARGE)


func feu_proche() -> void:
	if etat != Etat.ENDORMI:
		_passer(Etat.FUIT, FUITE)


func odeur(ingredient: String) -> void:
	if ingredient == "champignon" and etat in [Etat.ERRE, Etat.ALERTE]:
		_passer(Etat.ENDORMI)


func coup_de_baton() -> void:
	if etat != Etat.CHARGE:
		return
	etourdissements += 1
	if etourdissements >= COUPS_POUR_ENDORMIR:
		_passer(Etat.ENDORMI)
	else:
		_passer(Etat.ETOURDI, ETOURDISSEMENT)


func avancer(dt: float) -> void:
	match etat:
		Etat.ALERTE:
			_chrono += dt
		Etat.FUIT, Etat.ETOURDI:
			_chrono -= dt
			if _chrono <= 0.0:
				_passer(Etat.ERRE)
