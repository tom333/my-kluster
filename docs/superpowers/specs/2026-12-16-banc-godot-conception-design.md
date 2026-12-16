# Banc harness-bench : scénario `godot-conception` — design

**Statut** : validé dans la conversation le 2026-12-16 (interface minimale), spec à relire.

## 1. Pourquoi

`godot-aventure` sature : Qwen4 3/3 à 82/82 (304-426 s, 16-37 tours). Avec des tests visibles et des contrats
chiffrés, l'agent itère jusqu'au vert : on mesure la persévérance, pas la conception. L'utilisateur veut un
scénario **réaliste** : un cahier des charges qui donne les fonctionnalités et les exigences techniques (TDD,
KISS, YAGNI, conventions) **sans tout décrire**, l'agent concevant et testant lui-même.

`godot-aventure` est conservé (mesure de coût sur cahier fermé). Le nouveau scénario le complète.

## 2. Principe de notation : objectif, sans modèle-juge

L'interface est **minimale mais figée** (noms de classes, points d'entrée, signatures). Cela permet :

- des **tests d'acceptation cachés**, déposés seulement à la notation ;
- de faire tourner **les tests de l'agent** sur la solution de référence et sur des **mutants** de celle-ci.

Règle d'écriture des tests cachés : ils ne vérifient **que ce que le cahier dit**. Un détail laissé libre par le
cahier n'est jamais testé.

## 3. Ce que reçoit l'agent

### 3.1 Fixture `fixture-godot-conception/`

Copie du projet de départ de `godot-aventure` (même `src/`, mêmes 19 tests `tests/unit/`, GUT), **sans**
`tests/extension/`, plus `CAHIER.md`.

### 3.2 `CAHIER.md` (prose de game designer)

Quatre fonctionnalités, décrites par ce que le joueur voit, avec les chiffres qu'il ressent :

1. **La prairie** : une grille d'herbe ; le feu brûle deux pas puis laisse des cendres ; sans vent il gagne
   d'une case par pas dans les quatre directions ; le vent le pousse jusqu'à deux cases sous le vent, jamais
   contre ni sur les côtés ; la roche l'arrête et ne brûle pas ; l'eau éteint le feu et mouille l'herbe, qui
   ne prend plus feu tant qu'elle n'a pas séché (trois pas) ; les cendres ne brûlent plus.
2. **Les charmes** : souffle (fait tourner le vent 5 s, recharge 4 s), averse (arrose un carré 3×3,
   recharge 8 s), étincelle (allume une case, recharge 2 s ; dans un souffle, le feu part aussi sous le vent).
   Un charme en recharge ne fait rien.
3. **Le sanglier des brumes** : erre ; s'alarme quand le messager approche à moins de 12 m ; charge s'il reste
   alarmé 1,5 s et que le messager est à moins de 8 m ; fuit le feu 6 s ; un champignon l'endort s'il ne charge
   pas encore ; un coup de bâton pendant la charge l'étourdit 3 s, le troisième l'endort ; endormi, c'est fini ;
   rien ne meurt.
4. **Balises et sauvegarde** : trois balises (col, lac, tour, positions données) rallumées en y entrant avec
   la lanterne, une seule fois chacune, ce qui note le fait de quête `balise_<id>` ; la sauvegarde retient la
   prairie, les recharges des charmes, les balises allumées ; une partie de l'ancienne version (1) se charge
   encore.

Non dits volontairement : ordre de mise à jour interne, structures de données, format exact du dictionnaire de
sauvegarde, organisation des fichiers, comportement aux bords non mentionnés.

### 3.3 Interface figée (section du cahier)

- `Prairie` (`RefCounted`) : `enum { HERBE_SECHE, HERBE_MOUILLEE, ROCHE, FEU, CENDRE }`, `new(largeur, hauteur)`,
  `case(x, y) -> int` (hors grille = ROCHE), `poser(x, y, etat)`, `allumer(x, y) -> bool`, `arroser(x, y)`,
  `pas()`, `var vent: Vector2i`.
- `Charmes` (`RefCounted`) : `new(prairie)`, `lancer(nom, case, direction := Vector2i.ZERO) -> bool`,
  `avancer(dt)`, `restant(nom) -> float`.
- `Sanglier` (`RefCounted`) : `enum Etat { ERRE, ALERTE, CHARGE, ETOURDI, ENDORMI, FUIT }`, `var etat`,
  `signal etat_change(ancien, nouveau)`, `voir(distance)`, `feu_proche()`, `odeur(ingredient)`,
  `coup_de_baton()`, `avancer(dt)`.
- `Balise` (`Node3D`, scène `src/monde/balise.tscn`) : `@export var id`, `var est_allumee`,
  `signal allumee(id)` ; `Monde.BALISES`, `Monde.balises` (id → Balise), `Monde.partie()`.
- `Partie` : `VERSION = 2`, `en_dictionnaire()`, `du_dictionnaire(d)` (aller-retour par JSON ; v1 acceptée ;
  autre version → null), champs `prairie`, `charmes`, `balises`.

### 3.4 Exigences techniques (section du cahier)

- **TDD** : chaque fonctionnalité a ses tests GUT dans `tests/` (hors `tests/unit/`, qui ne se modifie pas),
  écrits **contre l'interface publique uniquement** ; les tests de l'agent doivent tous passer.
- **KISS / YAGNI** : le plus simple qui remplit le cahier ; rien qui ne soit demandé.
- **Conventions** : règles en logique pure (`RefCounted`), identifiants en français, scènes produites par
  script, commentaire `##` en tête de classe.
- Commande de vérification : `godot --headless --path . --import` puis GUT (comme `godot-aventure`).

## 4. Notation (cinq dimensions, rapportées séparément)

| Dimension | Mesure | Rôle |
|---|---|---|
| Fonctionnalités | ~40 tests cachés `cache-godot-conception/acceptation/test_<fonction>.gd`, un fichier par fonctionnalité, déposés dans `tests/_acceptation/` à la notation | **verdict** |
| Qualité des tests | tests de l'agent sur la **référence** (part qui passe ; un test qui échoue sur la référence teste faux ou est couplé à l'implémentation) puis sur **~12 mutants** : un mutant est tué si au moins un test qui passait sur la référence échoue | **verdict** |
| Non-régression | 19 tests `tests/unit/` | garde |
| KISS | lignes `.gd` écrites (hors tests) / lignes de la référence ; plus longue fonction ; imbrication maximale | relevé |
| YAGNI / conventions | méthodes publiques hors interface ; classes de règles hors `RefCounted` | relevé |

Verdict provisoire (à fixer au calibrage) : PASS si acceptation ≥ 90 %, score de mutation ≥ 70 %,
non-régression 19/19 et tests de l'agent tous verts sur son propre code.

### 4.1 Mutants (remplacements textuels dans `cache-godot-conception/reference/` = `oracle-godot-aventure/` allégée de la cuisine et des API non demandées ; liste : `mutants.json`, un fichier remplacé chacun)

Prairie : propagation en diagonale ; pas de saut sous le vent ; saut à travers la roche ; feu qui brûle 1 pas ;
séchage en 2 pas ; mise à jour non simultanée. Charmes : recharge ignorée ; étincelle sans effet du souffle ;
souffle permanent. Sanglier : charge sans délai d'alerte ; champignon efficace en charge ; deux coups endorment.
Balises/sauvegarde : balise allumée sans lanterne ; v1 refusée. Chaque mutant doit être tué par au moins un test
caché (contrôle de l'instrument).

### 4.2 Exécution

1. Acceptation : dépôt des tests cachés, `--import`, GUT par fichier (lanceur `godot` existant).
2. Tests de l'agent : collecte de ses `tests/**/test_*.gd` hors `tests/unit/` et `tests/_acceptation/` ;
   copie dans un espace « fixture + référence », exécution ; puis dans chaque espace « fixture + mutant ».
3. Métriques statiques : analyse textuelle simple des `.gd` de `src/` (fonctions, indentation, `extends`).

## 5. Calibrage

1. Référence : 100 % aux tests cachés.
2. *(Implémentation : le témoin retenu est la suite d'acceptation cachée elle-même, rejouée comme tests de l'agent ; mesuré 17/17 le 2026-12-16.)*
   2. Témoin de qualité de tests : référence + tests visibles de `godot-aventure` adaptés à l'interface figée → doit
   tuer ≥ 80 % des mutants (les mutants sont détectables).
3. Qwen4 sous `pi`, 3 essais, timeout 2 400 s : ne doit pas être à 100 % sur les deux axes de verdict à la fois.
   Sinon : durcir le cahier (moins de chiffres) ou ajouter des mutants plus fins.

## 6. Hors périmètre

- Modèle-juge (subjectif, coûteux, bruité) : non.
- Couverture de code Godot (pas d'outil fiable en 4.8) : remplacée par le score de mutation.
- Rendu, performance.
