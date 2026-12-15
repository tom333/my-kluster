class_name Endurance
extends RefCounted
## L'ENDURANCE : la jauge que la course et l'escalade consomment, comptée en crans de CRAN points.
## Vide, le messager lâche prise ; elle revient au repos.
## Logique pure : tests/unit/test_endurance.gd.

const CRAN := 20.0

var maximum: float
var valeur: float


func _init(crans: int = 5) -> void:
	maximum = crans * CRAN
	valeur = maximum


## Faux si la réserve ne suffisait pas (elle est alors vidée).
func depenser(quantite: float) -> bool:
	if vide():
		return false
	var assez := valeur >= quantite
	valeur = maxf(valeur - quantite, 0.0)
	return assez


func reprendre(quantite: float) -> void:
	valeur = minf(valeur + quantite, maximum)


func vide() -> bool:
	return valeur <= 0.0


## La part restante, entre 0 et 1 (pour la jauge à l'écran).
func part() -> float:
	return valeur / maximum


func crans() -> int:
	return int(maximum / CRAN)
