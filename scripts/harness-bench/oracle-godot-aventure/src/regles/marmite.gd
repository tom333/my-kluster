class_name Marmite
extends RefCounted
## LA MARMITE (solution de référence du banc).

const SOINS := {"baie": 1, "champignon": 1, "truite": 3, "piment_de_roche": 0, "menthe_givree": 0}
const NOMS := {"baie": "Baies tièdes", "champignon": "Champignons sautés", "truite": "Truite grillée",
	"piment_de_roche": "Piment brûlant", "menthe_givree": "Menthe glacée"}
const PAR_INGREDIENT := 60.0
const PLAFOND := 180.0


func cuire(ingredients: Array) -> Dictionary:
	if ingredients.is_empty() or ingredients.size() > 4:
		return {}
	var soin := 0
	var chauds := 0
	var froids := 0
	for i in ingredients:
		if not SOINS.has(i):
			return {}
		soin += SOINS[i]
		chauds += 1 if i == "piment_de_roche" else 0
		froids += 1 if i == "menthe_givree" else 0
	if chauds > 0 and froids > 0:
		return {nom = "Bouillie ratée", soin = 1, effet = "", duree = 0.0}
	var effet := ""
	var duree := 0.0
	if chauds > 0:
		effet = "chaleur"
		duree = minf(PAR_INGREDIENT * chauds, PLAFOND)
	elif froids > 0:
		effet = "fraicheur"
		duree = minf(PAR_INGREDIENT * froids, PLAFOND)
	var types := {}
	for i in ingredients:
		types[i] = true
	var nom: String = NOMS[ingredients[0]] if types.size() == 1 else "Ragoût"
	return {nom = nom, soin = soin, effet = effet, duree = duree}
