# Veille : texte complet et anti-répétition — design

Date : 2026-12-12 · Périmètre : `apps/veille/code/digest.py`, `commun.py`, `themes.json`

## Pourquoi

La veille tourne sur Qwen4-35B-A3B (Strata, via llama-swap) depuis le 12/12 au soir :
ingestion ~2 000 tok/s, contexte 128K. Elle ne s'en sert pas encore :

1. **Elle ne lit que 700 caractères par item** (`sans_html(content)[:700]`). Une note de
   release GitHub en fait souvent 50 000 à 220 000 dans le flux ; un article de blog n'a
   parfois qu'un chapeau dans le RSS.
2. **Elle se répète, mais par sujet, pas par lien.** Mesure sur les 30 derniers jours
   (459 blocs de digest dans txtai) : 870 liens distincts, seulement 12 rapportés deux jours
   différents. En revanche les mêmes sujets reviennent avec une version mineure de plus :
   « 🔧 llama.cpp » 26 fois, « 🐍 Python Data » 14, « 🤖 Godot » 11, « 🧠 Hermes Agent » 9.
   Un filtre par URL ne changerait rien ; il faut une comparaison sémantique.
3. **txtai n'a aucun lecteur** (0 recherche sur 3 jours de logs, seulement `/add` et
   `/upsert`). La veille y écrit chaque digest mais ne le consulte jamais.

## Ce qui change

### 1. Texte complet

Pour chaque entrée Miniflux candidate :

- si le contenu du flux, sans HTML, fait au moins 1 500 caractères, on le garde ;
- sinon, on demande l'article extrait à Miniflux :
  `GET /v1/entries/{id}/fetch-content?update_content=false` (extraction intégrée de
  Miniflux 2.3.3 ; mesuré à 1,3 s ; aucune dépendance ajoutée, la veille reste en stdlib) ;
- en cas d'échec ou de délai dépassé (20 s), on retombe sur le contenu du flux.

Les récupérations se font en parallèle, 4 à la fois (`concurrent.futures`, stdlib).

**Budget de contexte.** Chaque item est tronqué à `min(6 000, 200 000 // nb_items)`
caractères : environ 60 000 tokens au pire (60 items), soit ~30 s d'ingestion. Le
contexte de 128K garde la marge pour le profil, la consigne et la sortie.

### 2. Anti-répétition : l'historique du thème, lu dans txtai

**Révisé après calibration (12/12).** La première idée, une recherche de similarité txtai
par item avec un seuil, ne tient pas : sur 4 thèmes et 2 jours d'entrées réelles, une vraie
répétition (release canary d'Hermes) score 0,42, moins que des paires sans rapport
(0,45 à 0,56) ; avec le titre seul, idem. Le modèle d'embeddings ne sépare pas les cas,
aucun seuil n'est fiable.

À la place : txtai fournit **le texte des digests déjà envoyés pour ce thème sur 14 jours**
(requête SQL par `source`, `job` et `date`, sans similarité), les plus récents d'abord,
plafonné à 30 000 caractères. Mesuré : 2 000 à 26 000 caractères selon le thème, soit au
plus ~7 000 tokens. Le modèle reçoit `{"deja_envoye": "...", "items": [...]}` et juge
lui-même ce qui est déjà vu : pas de seuil.

Ajout au contrat de sortie : *ne rapporte pas à nouveau un sujet présent dans
`deja_envoye` (même projet, modèle ou outil), sauf changement substantiel depuis (version
majeure, fonctionnalité nouvelle, chiffre nouveau) ; dans ce cas, dis en une phrase ce
qui a changé et depuis quelle date. Une version mineure ou un build quotidien n'est pas
un changement substantiel.*

### 3. Mode brouillon

`digest.py THEME --brouillon` : tout le traitement, mais le digest est **affiché** au
lieu d'être envoyé ; ni Telegram, ni txtai, ni marquage lu. Sert à valider sans polluer
Telegram ni l'historique, et à comparer avant/après sur les mêmes entrées.

### 4. Corrections au passage

- `themes.json` / `data-ia` : retirer la section « 🧠 Hermes Agent » (Hermes retiré le
  14/11, il occupe encore 9 blocs sur 30 jours). Supprimer aussi son flux dans Miniflux.
- Docstrings et messages qui parlent encore de « gemma » ou « LocalAI » → « le modèle »,
  « llama-swap ».

## Erreurs

| Panne | Comportement |
|---|---|
| `fetch-content` échoue sur un item | contenu du flux, compté dans le bilan (`texte complet 41/60`) |
| txtai injoignable | digest sans historique, mentionné dans le bilan ; pas d'alerte Telegram (ce n'est pas bloquant) |
| contexte trop long malgré la troncature | erreur du modèle → alerte existante ; la troncature est calculée pour ne pas l'atteindre |

## Hors périmètre

- `llamacpp.py`, `modeles.py`, `emploi_nc.py` : jobs distincts, à traiter après mesure.
- Recherche web et approfondissement (Local Deep Research + SearXNG) : étape 2, design
  séparé.
- Lecture de txtai par Claude Code (MCP) : indépendant.

## Critères de réussite

1. **Mesurés, sur 7 jours après déploiement**, avec le script de mesure du 12/12
   (blocs txtai de source `veille`) : le nombre de blocs par sujet récurrent baisse
   nettement (référence : llama.cpp 26, Python Data 14, Godot 11 sur 30 jours).
2. Tout sujet déjà vu qui est quand même rapporté dit ce qui a changé et depuis quand.
3. Durée du job `veille-matin` sous 5 min (référence 20 h, sur Qwen4 : 46 s).
4. En brouillon, sur les mêmes entrées, l'avant/après montre au moins un fait tiré du
   texte complet que l'extrait de 700 caractères ne contenait pas.
5. Zéro échec du job sur la semaine.

## Risques

- **Le modèle ignore l'historique** : vérifié en brouillon avant mise en service, sur des
  entrées dont le sujet figure dans `deja_envoye`.
- **Concurrence GPU** : la veille lit plus, donc occupe la carte plus longtemps. À
  surveiller avec les sessions pi/opencode (une requête à la fois).
- **Sites qui bloquent l'extraction** (Cloudflare) : repli sur le flux, sans effet pire
  qu'aujourd'hui.
