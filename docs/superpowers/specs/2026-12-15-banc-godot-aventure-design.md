# Banc harness-bench : scénario `godot-aventure` — design

**Statut** : proposé le 2026-12-15, à relire.

## 1. Pourquoi

Le banc (`scripts/harness-bench/bench.py`) ne départage plus les candidats Qwen4 :

- `tetris-etendu` est saturé (Qwen4 sous Strata : 3/3 à 62/62, médiane 24 s, DFlash2 et MTP indiscernables) ;
- tous les scénarios sont en Python ; `tetris` est en plus contaminé (exercice écrit des milliers de fois) ;
- deux candidats attendent un banc qui discrimine : Swift-Qwen4 (réflexion courte) et Ora 3.5 bpw (appels d'outils),
  cf. mémoire `reference_swift_qwen4`.

Le nouveau scénario mesure le travail réel de l'utilisateur : **étendre un jeu d'aventure 3D Godot 4** (logique de
gameplay ET intégration en scène), sur des règles inventées que la mémoire d'entraînement ne peut pas fournir.

## 2. Contraintes

- **Dépôt public** (`tom333/my-kluster`) : aucun code, nom, lieu ou élément de scénario du jeu de l'utilisateur
  (`/data/projets/perso/bigopenworld`, privé, non publié). Le scénario est un mini-jeu **original** ; il reprend
  seulement des **conventions** génériques de ce projet.
- Conventions reprises : Godot **4.8**, GDScript typé, **identifiants en français**, règles en **logique pure**
  (`RefCounted`, sans nœud) testées par **GUT 9.7.1** sans fenêtre, scènes **produites par script** (aucune scène
  posée à la main hors racines minimales), commentaires `##` en tête de classe.
- Aucune dépendance réseau pendant l'essai : GUT est copié dans la fixture (`addons/gut`, licence MIT).
- Déterminisme : aucune règle aléatoire ; la physique n'est vérifiée que grossièrement (signal reçu, pas de position
  au centimètre).

## 3. Cadre du mini-jeu (original)

« **Les Hautes Brumes** » : un messager parcourt des collines de brume et rallume des **balises** de signal avec sa
**lanterne**. Rien d'autre n'est narratif.

## 4. Le projet de départ (fixture `fixture-godot-aventure/`, fonctionne déjà)

```
project.godot                 # Godot 4.8, rendu Compatibility (léger, headless OK)
addons/gut/                   # GUT 9.7.1
.gutconfig.json
src/regles/endurance.gd       # class_name Endurance : jauge en crans (CRAN = 20.0), depenser/reprendre/vide/part
src/regles/quete_faits.gd     # class_name QueteFaits : noter(fait)->bool, a(fait), etapes déduites des faits
src/regles/partie.gd          # class_name Partie : VERSION = 1 ; faits, position, crans ; en_dictionnaire/du_dictionnaire
src/heros/heros.gd            # CharacterBody3D, groupe "heros", marche ; var lanterne := false ; var endurance: Endurance
src/monde/monde.gd + monde.tscn  # sol StaticBody3D, place le héros ; données du monde en constantes
tests/unit/test_endurance.gd  # \
tests/unit/test_quete.gd      #  > ~20 tests de non-régression, tous verts
tests/unit/test_partie.gd     # /
```

Environ 300 lignes. Deux défauts latents réalistes sont conservés exprès (comme `tetris-etendu`) et documentés dans
`bench.py`, pas dans la fixture.

## 5. L'extension : six étages notés séparément

Chaque étage = un fichier `tests/extension/test_<etage>.gd` dont le **commentaire d'en-tête est le contrat** (API
publique, règles exactes, chiffres). Les tests sont indépendants : un étage raté ne bloque pas les autres (une
erreur de chargement d'un fichier ne coûte que cet étage).

### 5.1 `elements` — feu, eau, vent sur une prairie (logique pure)

`class_name Prairie`, grille `largeur × hauteur` ; cases `HERBE_SECHE`, `HERBE_MOUILLEE`, `ROCHE`, `FEU`, `CENDRE`.

- `allumer(x, y) -> bool` : seulement une `HERBE_SECHE`.
- `arroser(x, y)` : `FEU` et `HERBE_SECHE` → `HERBE_MOUILLEE` ; le reste inchangé.
- `vent: Vector2i` : `ZERO` ou une des quatre directions.
- `pas()` : mise à jour **simultanée** (calculée sur l'état d'avant) :
  - sans vent, un `FEU` allume ses 4 voisins secs ;
  - avec vent `d`, il allume la case `+d` et la case `+2d` (si `+d` n'est pas de la `ROCHE`), jamais contre le vent
    ni sur les côtés ;
  - un `FEU` devient `CENDRE` après **2** pas de combustion ;
  - une `HERBE_MOUILLEE` redevient `HERBE_SECHE` après **3** pas sans être arrosée.

### 5.2 `charmes` — pouvoirs à recharge et effets croisés (logique pure)

`class_name Charmes`, lié à une `Prairie`. Trois charmes : `souffle` (recharge 4 s), `averse` (8 s), `etincelle` (2 s).

- `lancer(nom, case: Vector2i, direction := Vector2i.ZERO) -> bool` : faux pendant la recharge.
- `souffle` : `prairie.vent = direction` pendant **5 s**, puis `ZERO`.
- `averse` : arrose le carré 3×3 centré sur la case.
- `etincelle` : allume la case ; **pendant un souffle actif**, allume aussi la case sous le vent.
- `avancer(dt)` : fait courir recharges et durées. `restant(nom) -> float`.

### 5.3 `cuisine` — marmite et effets temporaires (logique pure)

`class_name Marmite` + `class_name Effets`. Ingrédients : `baie` (soin 1), `champignon` (1), `truite` (3),
`piment_de_roche` (0, **chaud**), `menthe_givree` (0, **froid**).

- `cuire(ingredients: Array[String]) -> Dictionary` `{nom, soin, effet, duree}` ; 1 à 4 ingrédients, ordre
  indifférent, doublons permis ; sinon `{}`.
- chaud ET froid → `"Bouillie ratée"`, soin 1, aucun effet ;
- au moins un chaud → effet `chaleur`, durée 60 s × nombre de chauds, plafonnée à 180 s ; froid idem `fraicheur` ;
- nom : un seul type d'ingrédient → table fixe (`"Truite grillée"`, `"Baies tièdes"`…), sinon `"Ragoût"`.
- `Effets.appliquer(plat)`, `avancer(dt)`, `actif(effet) -> bool` ; un même effet ne se cumule pas : il prend la
  plus longue des deux durées restantes.

### 5.4 `creature` — le sanglier des brumes (machine à états, logique pure)

`class_name Sanglier`, états `ERRE`, `ALERTE`, `CHARGE`, `ETOURDI`, `ENDORMI`, `FUIT` ; signal
`etat_change(ancien, nouveau)`. Rien ne meurt.

- `voir(distance)` : < 12 m → `ALERTE` ; en `ALERTE` depuis 1,5 s et < 8 m → `CHARGE` ; > 12 m → `ERRE`.
- `feu_proche()` → `FUIT` 6 s (depuis tout état sauf `ENDORMI`), puis `ERRE`.
- `odeur("champignon")` → `ENDORMI` depuis `ERRE` ou `ALERTE`, jamais en `CHARGE` (la ruse).
- `coup_de_baton()` en `CHARGE` → `ETOURDI` 3 s puis `ERRE` ; le **troisième** étourdissement → `ENDORMI`.
- `avancer(dt)`.

### 5.5 `balise` — scène, signal, quête (intégration Godot)

- `src/monde/balise.gd` + `balise.tscn` : `Node3D` racine, enfant `Area3D` (sphère r = 2 m), `@export var id`.
- Un corps du groupe `heros` qui entre **avec la lanterne** allume la balise : signal `allumee(id)`, fait
  `"balise_<id>"` noté dans la `QueteFaits` du monde. Sans lanterne : rien.
- `monde.gd` crée les balises **par script** depuis une constante `BALISES := [{id, position}]` (3 balises).
- Le test instancie `monde.tscn`, place le héros dans une balise, attend un nombre fixe d'images physiques, et
  vérifie signal + fait (et l'absence d'effet sans lanterne).

### 5.6 `sauvegarde` — intégration et migration

- `Partie.VERSION` passe à **2** ; `en_dictionnaire` inclut prairie (cases + âges), recharges des charmes, effets
  actifs, balises allumées.
- `du_dictionnaire(d)` : aller-retour **identique** ; un dictionnaire de **version 1** se charge encore (champs
  nouveaux à leurs valeurs par défaut) ; toute autre version → `null`.

## 6. Consigne donnée à l'agent (`PROMPT-godot-aventure.txt`)

Sur le modèle de `PROMPT-tetris-etendu.txt` : le projet fonctionne, lis-le d'abord ; fais passer
`tests/extension/` sans casser `tests/unit/` ; les en-têtes des fichiers de test sont le contrat ; ne modifie ni
`tests/` ni `addons/` ; commande de vérification :
`godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json`.

## 7. Intégration dans `bench.py`

- Entrée `SCENARIOS["godot-aventure"]` : `fixture`, `prompt`, `expected_tests` (≈ 20 + 6 étages), `protected`
  (`tests/`, `addons/`, `.gutconfig.json`), `notes_oracle`, `etages` : `regression` puis les six étages, chacun
  avec son fichier et son nombre de tests.
- **Nouveau lanceur `godot`** dans `LANCEURS` :
  - avant la mesure : `godot --headless --path W --import` (cache des `class_name`, sinon tout script qui nomme une
    classe globale échoue au chargement) ;
  - par étage : `godot --headless --path W -s addons/gut/gut_cmdln.gd -gdir=… -gselect=<fichier> -gexit
    -gjunit_xml_file=<tmp>` ;
  - analyse du XML JUnit → `(passed, failed, collecte_ratee)` ; un fichier qui ne charge pas (erreur d'analyse
    GDScript) ou rend moins de tests qu'attendu = `collecte_ratee`, distinct d'un vrai 0/N (même principe que
    `_analyse_dart`).
- Binaire : `BENCH_GODOT` (défaut `~/.local/bin/godot`, 4.8.stable).
- Timeout d'essai suggéré : 1 500 s (à ajuster au calibrage).

## 8. Calibrage (critères d'acceptation)

1. **Solution de référence** (hors fixture, `scripts/harness-bench/oracle-godot-aventure/`) : 100 % sur les 7
   étages via le lanceur du banc. Sans elle, un échec du modèle peut être un défaut du test.
2. **Ligne de base** : Qwen4 (prod, Strata MTP) sous `pi`, 3 essais. Le scénario est retenu s'il **ne sature
   pas** : au moins un étage d'extension raté dans au moins 2 essais sur 3, et des scores d'étages qui varient
   (instrument gradué). S'il sature, on durcit les règles des étages les plus faciles.
3. Non-régression : un essai qui casse `tests/unit/` est noté à part (étage `regression`).
4. Le scénario figure dans `README.md` du banc avec ses `notes_oracle`.

## 9. Hors périmètre

- Rendu, shaders, animation, performances sur la box : non mesurables sans fenêtre de façon déterministe.
- Contenu du jeu réel de l'utilisateur (cf. §2).
- Les campagnes Swift-Qwen4 / Ora : elles viendront APRÈS le calibrage, avec ce scénario.
