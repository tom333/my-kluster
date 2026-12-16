# Les Hautes Brumes : cahier des charges de l'extension

Le messager parcourt déjà les collines avec sa lanterne (`src/`, 19 tests dans `tests/unit/`).
Cette extension lui donne un monde qui réagit : une prairie qui brûle, trois charmes pour la
dompter, un sanglier à éviter ou à ruser, et les balises à rallumer. La partie doit se sauver.

Ce cahier dit ce que le joueur doit vivre. Comment le coder est à toi.

---

## 1. La prairie

La prairie est une grille d'herbe. Au départ, toute l'herbe est sèche et il n'y a pas de vent.
Le monde avance par **pas** de temps.

- Seule l'herbe sèche prend feu. On peut y mettre le feu à la main.
- Le feu gagne **une case par pas**. Une case qui vient de prendre feu ne propage qu'au pas
  suivant. Tout se joue sur l'état de la prairie au début du pas : rien ne s'enchaîne en cascade
  pendant un même pas.
- Une case en feu brûle **deux pas** (elle propage pendant chacun), puis il n'en reste que des
  cendres. Les cendres ne brûlent plus jamais.
- **Sans vent**, le feu gagne les quatre cases voisines (haut, bas, gauche, droite), jamais les
  diagonales.
- **Avec du vent**, le feu ne part que **sous le vent**, et il saute : il gagne la case sous le vent
  ET la suivante, soit deux cases d'un coup. Jamais contre le vent, jamais sur les côtés. La roche
  l'arrête : si la première case sous le vent est de la roche, rien ne passe derrière elle.
  L'herbe mouillée, elle, ne l'arrête pas.
- La roche ne brûle pas et ne change jamais.
- **L'eau** éteint le feu et mouille l'herbe. L'herbe mouillée ne prend pas feu. Elle redevient
  sèche au bout de **trois pas sans eau** ; la remouiller recommence le compte. Elle ne peut
  reprendre feu qu'au pas qui suit son séchage.

## 2. Les charmes

Le messager porte trois charmes. Après usage, chacun doit se recharger avant de resservir.
Un charme qui se recharge, ou un charme inconnu, ne fait rien.

| Charme | Effet | Recharge |
|---|---|---|
| `souffle` | fait souffler le vent dans une direction pendant **5 s** ; ensuite le vent retombe | 4 s |
| `averse` | arrose un carré de **3 × 3** cases centré sur la case visée | 8 s |
| `etincelle` | met le feu à la case visée | 2 s |

- Un souffle sans direction ne part pas (et ne se recharge donc pas).
- Un nouveau souffle remplace le vent courant et repart pour 5 s.
- Pendant un souffle, l'étincelle allume AUSSI la case voisine sous le vent.
- L'étincelle part même si rien ne prend feu (sur la roche, par exemple) : elle se recharge.

## 3. Le sanglier des brumes

Rien ne meurt dans ce jeu : un sanglier vaincu s'endort.

- Il **erre**. Si le messager approche à moins de **12 m**, il se met **en alerte**. S'il le voit
  s'éloigner au-delà de 12 m, il se remet à errer.
- Resté en alerte au moins **1,5 s**, il **charge** dès qu'il voit le messager à moins de **8 m**.
- Le **feu** le fait **fuir** pendant **6 s** (un nouveau feu relance la fuite), puis il erre.
- L'odeur d'un **champignon** l'**endort**, sauf s'il charge déjà. Les autres odeurs ne font rien.
- Un **coup de bâton** pendant sa charge l'**étourdit 3 s**, puis il erre. Le **troisième** coup
  reçu l'endort. Hors charge, le bâton ne fait rien.
- Endormi, c'est fini : plus rien ne le réveille.

Le jeu doit être prévenu de chaque changement d'état du sanglier (pour l'animation et le son),
une seule fois par changement.

## 4. Les balises, et la sauvegarde

Trois balises de signal attendent sur les collines : le **col** (20, 0, 0), le **lac**
(-15, 0, 10) et la **tour** (0, 0, -25). Le messager rallume une balise en y entrant avec sa
lanterne (pas besoin de viser : s'en approcher à deux mètres suffit). Sans lanterne, rien. Une
balise ne s'allume qu'une fois. Chaque balise allumée note le fait de quête `balise_<id>`
(par exemple `balise_col`) : les trois achèvent l'étape « balises » déjà décrite dans le monde.

La sauvegarde passe par JSON. Elle doit retenir, en plus de ce qu'elle retient déjà :

- la **prairie**, au point qu'une prairie rechargée se comporte exactement comme l'originale
  aux pas suivants (le feu reprend où il en était, l'herbe finit de sécher) ;
- les **recharges** des charmes ;
- les **balises** allumées.

Les parties sauvées par la version actuelle du jeu (version 1) doivent toujours se charger.

---

## Interface imposée

Ces noms, chemins et signatures sont le point de contact avec le reste du jeu. Ils sont figés.
Tout le reste (attributs internes, fonctions utilitaires, organisation des fichiers en plus de
ceux-ci) est libre.

**`Prairie`** : `src/regles/prairie.gd`, `class_name Prairie extends RefCounted`
- `enum { HERBE_SECHE, HERBE_MOUILLEE, ROCHE, FEU, CENDRE }` (enum anonyme : `Prairie.FEU`…)
- `Prairie.new(largeur: int, hauteur: int)`
- `var vent: Vector2i` : `Vector2i.ZERO` ou l'une des quatre directions unitaires
- `case(x: int, y: int) -> int` : hors de la grille, la réponse est `ROCHE`
- `poser(x: int, y: int, etat: int)` : impose l'état d'une case (pour dessiner un terrain) ; la
  case repart de zéro (un feu posé n'a encore rien brûlé, une herbe posée mouillée commence à
  sécher) ; hors de la grille, rien
- `allumer(x: int, y: int) -> bool` : vrai si la case a pris feu
- `arroser(x: int, y: int)`
- `pas()`

**`Charmes`** : `src/regles/charmes.gd`, `class_name Charmes extends RefCounted`
- `Charmes.new(prairie: Prairie)` ; `var prairie: Prairie`
- `lancer(nom: String, case: Vector2i, direction := Vector2i.ZERO) -> bool` : vrai si le charme
  est parti
- `avancer(dt: float)` : le temps qui passe, en secondes
- `restant(nom: String) -> float` : secondes de recharge restantes (0.0 = prêt, et 0.0 pour un
  nom inconnu)

**`Sanglier`** : `src/regles/sanglier.gd`, `class_name Sanglier extends RefCounted`
- `enum Etat { ERRE, ALERTE, CHARGE, ETOURDI, ENDORMI, FUIT }` ; `var etat: Etat` (`ERRE` au départ)
- `signal etat_change(ancien: Etat, nouveau: Etat)`
- `voir(distance: float)` : le sanglier voit le messager à cette distance
- `feu_proche()` ; `odeur(ingredient: String)` (le champignon s'écrit `"champignon"`) ;
  `coup_de_baton()` ; `avancer(dt: float)`

**`Balise`** : `src/monde/balise.gd`, `class_name Balise extends Node3D`, et sa scène
`src/monde/balise.tscn`
- `@export var id := ""` ; `var est_allumee := false` ; `signal allumee(id: String)`

**`Monde`** (`src/monde/monde.gd`, existe déjà)
- `const BALISES` : tableau de `{id = …, position = Vector3(…)}`, les trois balises ci-dessus
- `var balises: Dictionary` : id → `Balise`, créées par le monde à son `_ready`
- `partie() -> Partie` remplit aussi les balises allumées

**`Partie`** (`src/regles/partie.gd`, existe déjà)
- `const VERSION := 2`
- `var prairie: Prairie` (`null` si aucune) ; `var charmes: Dictionary` (nom → secondes de
  recharge restantes) ; `var balises: Array` (ids des balises allumées, triés)
- `en_dictionnaire()` / `du_dictionnaire(d)` : un aller-retour par JSON rend une partie
  identique ; une partie de version 1 se charge (les nouveaux champs à `null`, `{}`, `[]`) ;
  toute autre version donne `null`

---

## Exigences techniques

- **TDD.** Chaque fonctionnalité arrive avec ses tests GUT, écrits AVANT le code qu'ils
  couvrent. Range-les sous `tests/` (pas dans `tests/unit/`, qui ne se modifie pas). Teste
  **par l'interface imposée uniquement** : un test qui dépend d'un détail interne casserait au
  premier remaniement. Tes tests doivent tous passer, et ils doivent être assez précis pour
  qu'une règle mal codée (un chiffre faux, un cas oublié) en fasse échouer au moins un.
- **KISS.** Le code le plus simple qui fait ce que dit ce cahier. Des fonctions courtes, peu
  d'imbrication.
- **YAGNI.** Rien qui ne soit demandé ici : pas de réglage, d'option ou d'abstraction « pour
  plus tard ».
- **Conventions du projet.** Identifiants en français. Règles du jeu en logique pure dans des
  classes `RefCounted`, sans scène. Scènes et nœuds produits par script. Un commentaire `##`
  en tête de chaque classe.
- Les 19 tests existants doivent continuer de passer.
