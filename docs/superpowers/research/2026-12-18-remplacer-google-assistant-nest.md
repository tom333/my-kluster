# Remplacer Google Assistant et l'enceinte Nest par un assistant vocal local (état au 2026-12-18)

> **Cadrage.** Home Assistant (HA 2026.12.2, machine séparée `192.168.88.201`) **reste** la couche
> domotique. On cherche à remplacer **Google Assistant et l'enceinte Google Nest** par une chaîne
> vocale locale qui : (1) pilote HA à la voix, (2) fait des recherches longues avec sources (façon
> Perplexity), (3) lit la veille (Miniflux + mémoire txtai existants), (4) joue la musique (Music
> Assistant tourne déjà), et gère minuteurs, alarmes et questions courantes comme une Nest.
>
> **Méthode.** Sources primaires uniquement : dépôts GitHub lus via `gh api` (README, docs,
> releases, dates de push), docs et blog officiels de HA, fiches produit des fabricants. Rien n'a été
> installé ni lancé. **[NV]** = non vérifié (affirmation tirée d'une seule source secondaire, ou à
> mesurer chez nous). Les latences sont des **estimations**, sauf mention d'une mesure publiée.
>
> Documents liés : `2026-12-16-assistant-personnel.md` (survey des assistants) et
> `2026-12-18-comparatif-zeroclaw-anythingllm-nanobot.md` (comparatif des agents).

---

## 0. En bref

- **Aucun achat n'est nécessaire pour commencer.** Les deux ReSpeaker sur Raspberry Pi déjà possédés
  font de bons satellites avec **Linux Voice Assistant (LVA)**, le successeur officiel de
  `wyoming-satellite`. `wyoming-satellite` est **archivé** : son README renvoie vers LVA. L'image
  **PiCompose** fournit un système prêt à flasher pour Pi Zero 2 W + ReSpeaker 2-Mic v1 ou v2, avec
  LVA et le lecteur Music Assistant (Sendspin) déjà inclus.
- **Le STT français n'a plus besoin du GPU.** `wyoming-faster-whisper` v3.13 (15/12/2026) choisit
  par défaut pour `fr` **Fluid Speech Pro**, une variante de Parakeet TDT 0.6B v3 : **0,35 s pour une
  commande de 3 s sur un Raspberry Pi 5**, et un WER de 4,7 % sur des commandes courtes propres (mesures
  publiées par le projet). Le GPU reste ainsi libre pour Qwen4.
- **Le cerveau, c'est HA Assist** : les phrases locales passent en premier (pas de LLM), puis vient
  l'intégration officielle `llama_cpp` (HA ≥ 2026.8) branchée sur `llm.tgu.ovh` pour le reste.
  Chaque satellite peut avoir **deux mots de réveil, chacun lié à son propre pipeline** (depuis
  HA 2025.10). On en profite pour séparer deux usages : « Ok Nabu » pour la maison (rapide) et
  « Hey Jarvis » pour le cerveau long (recherche et veille), délégué à un agent.
- **La recherche longue doit être asynchrone.** Avec un seul slot LLM, une recherche de plusieurs
  minutes bloque le pilotage vocal. L'agent répond donc « je cherche » tout de suite, puis livre le
  résultat par annonce TTS sur le satellite (`assist_satellite.announce`) et/ou sur Telegram.
- **Le point le plus dur, c'est la musique, pas la voix.** Le haut-parleur du HAT ReSpeaker ne
  remplace pas une Nest Audio. Il faut brancher une enceinte active sur le jack 3,5 mm. Si
  l'utilisateur a une **Nest Mini (2e gén.)**, le PCB Onju peut la « libérer », mais il n'a pas
  d'annulation d'écho matérielle et n'est plus maintenu activement.

---

## 1. Inventaire et contraintes connues

| Élément | État |
|---|---|
| HA | 2026.12.2 sur machine dédiée ; Music Assistant, Zigbee2MQTT, Kodi ; 7 automatisations dont « Voix - Musique partout », « Voix - YouTube sur Kodi » |
| Assist | essayé (satellite sur un portable, faster-whisper, Piper, Extended OpenAI Conversation) → **indisponible aujourd'hui** (probablement pointé sur LocalAI, décommissionné le 12/12) [NV] |
| LLM | llama-swap `llm.tgu.ovh` / `localai.tgu.ovh`, **un seul modèle** Qwen4-35B-A3B (Strata), **un seul slot**, `ttl: 1800` (déchargé après 30 min, **rechargement ~45 s**), clé `localai-api-key`, `STRATA_ALLOWED_HOSTS` à compléter pour tout nouveau nom d'appel |
| Satellites possédés | **2 × ReSpeaker sur Raspberry Pi « nano »** (très probablement Pi Zero 2 W + ReSpeaker 2-Mics Pi HAT, modèle exact à identifier, § 2.2) |
| À remplacer | 1 enceinte Google Nest (modèle exact à préciser : Nest Mini 2e gén. ou Nest Audio ? Ça change l'option Onju, § 2.1) |
| Existant réutilisable | Miniflux + RSSHub + veille Dkron (`apps/veille`), txtai (MCP SSE), bot Telegram (`sendMessage`), SearXNG [NV : déployé ?] |

**Deux contraintes viennent de la plateforme LLM :**
1. **`ttl: 1800` ne convient pas à la voix.** Une commande vocale après 30 min de silence attend
   ~45 s le rechargement. Deux solutions : un `ttl` plus long (ou 0), ou une requête de maintien périodique (keep-alive).
   C'est un arbitrage VRAM/électricité contre réactivité (les runs Dagster minimind évincent déjà le
   modèle).
2. **Un seul slot.** Une requête d'agent longue (recherche, veille) monopolise le modèle. Une commande
   vocale qui passe par le LLM attend derrière. D'où la priorité aux **phrases locales sans LLM**
   pour la domotique (§ 4).

---

## 2. Matériel (A)

### 2.1 Tableau comparatif

| Matériel | Prix (source) | Micros / traitement | Sortie audio (musique) | Mot de réveil | Logiciel / firmware | Activité 12/2026 | Verdict |
|---|---|---|---|---|---|---|---|
| **ReSpeaker 2-Mics Pi HAT + Pi Zero 2 W** (possédés) | 0 € (déjà là) | 2 micros, codec simple (WM8960 en v1, TLV320AIC3104 en v2), **pas de DSP**, AEC logicielle seulement (PulseAudio/PipeWire `module-echo-cancel`) | Jack 3,5 mm + connecteur JST XH2.54 haut-parleur. Qualité = celle de l'enceinte branchée | Local sur le Pi (openWakeWord ou microWakeWord via LVA) | **LVA** (ESPHome API) ; image **PiCompose** | LVA v2.2.1 (10/12/2026), PiCompose push 17/12/2026 | ✅ **Étape 1** |
| **HA Voice Preview Edition** (Nabu Casa) | 59 $ au lancement (blog HA déc. 2024) | 2 micros + **XMOS XU316** (AEC, réduction de bruit) | Petit haut-parleur interne + **jack 3,5 mm** vers enceinte active | Sur l'appareil (microWakeWord) | Firmware ESPHome officiel, releases 26.6 → 26.9 → **26.11.0 (13/11/2026)** | Actif ; **aucun successeur annoncé** trouvé | ✅ Référence « clé en main » si on achète |
| **FutureProofHomes Satellite1** (HAT + Core Board) | 79,99 $ en précommande (CNX, mai 2025) ; prix actuel non trouvé [NV] | 4 micros + **XMOS XU316** | **Ampli TAS2780 jusqu'à 25 W** (haut-parleur non fourni) + jack 3,5 mm ; lecture Music Assistant | Sur l'appareil (microWakeWord) | Firmware ESPHome v0.2.2 (15/12/2026) ; le HAT se pose **aussi sur un Pi Zero 2 W** avec LVA | Actif | ✅ **Le meilleur candidat « vraie enceinte musique »** |
| **ReSpeaker XVF3800** (+ XIAO ESP32-S3) | 54,90 $ sans XIAO (fiche Seeed) | 4 micros, **XVF3800** (AEC, beamforming, réduction de bruit) | Sortie pour **haut-parleur 5 W** + jack 3,5 mm | Sur l'appareil | Firmware ESPHome communautaire `formatBCE/Respeaker-ESPHome-integration` (2026.12.6 le 17/12/2026, alarmes quotidiennes incluses) | Très actif | ✅ Bon micro, petit ampli |
| **ReSpeaker Lite** (+ XIAO ESP32-S3) | ~25-35 $ [NV] | 2 micros, XU316 | Petit haut-parleur / jack | Sur l'appareil | même dépôt formatBCE | Actif | ⚠️ LVA signale un **problème avec le Pi Zero 2 W** ; OK en firmware ESPHome autonome |
| **ESP32-S3-Box-3** | ~45-50 $ [NV] | 2 micros, AEC logicielle d'Espressif | Haut-parleur minuscule | Sur l'appareil | `esphome/wake-word-voice-assistants` (26.6.1, 09/06/2026) | Maintenu, peu de releases | ⚠️ Écran tactile sympa, nul pour la musique |
| **Onju Voice** (PCB de remplacement pour **Google Nest Mini 2e gén.**) | PCB à commander (PCBWay) + soudure | 2 micros INMP441, **pas de DSP ni d'AEC** | Le haut-parleur d'origine de la Nest Mini (ampli MAX98357A) | microWakeWord « expérimental » (config ESPHome de tetele) | ESPHome `tetele/onju-voice-satellite` (dernier push **16/01/2025**) ; `onju-v2` (push 13/04/2026) vise un serveur maison type OpenClaw, pas HA | ⚠️ peu actif ; v1 marqué *deprecated* | ⚠️ Joli recyclage de la Nest Mini, mais bricolage + qualité micro inférieure aux XMOS |
| **Willow** (ESP32-S3-Box) | — | — | — | — | `toverainc/willow` 0.4.3 (21/07/2026), dernier push 01/11/2026 | Ralenti | ❌ écosystème parallèle à HA, moins pertinent depuis ESPHome Voice |
| **Pi 4/5 + micro USB XMOS + enceinte active** | 60-120 € [NV] | selon le micro (ReSpeaker Lite/XVF3800 en USB) | La meilleure : n'importe quelle enceinte active ou ampli | Local (LVA) | LVA + Sendspin/Snapcast | — | ✅ Option « salon » la plus musicale |

**À retenir :**
- La qualité **micro** (écho, distance, musique en fond) dépend surtout de la présence d'un DSP
  **XMOS** (VPE, Satellite1, ReSpeaker Lite/XVF3800). Les HAT 2-Mics n'en ont pas : ils marchent bien
  dans une pièce calme, moins bien pendant que la musique joue (à mesurer).
- La qualité **musique** dépend uniquement du haut-parleur. Aucun satellite ESP32 n'égale une Nest
  Audio d'origine. Il faut une enceinte active sur jack, ou un Satellite1 avec un vrai haut-parleur
  passif sur son ampli de 25 W.
- Pas de nouveau matériel « Nest killer » open source trouvé pour 2026. L'idée d'un VPE nouvelle
  génération sur ESP32-S31 ne vient que d'une question sur le forum, sans annonce [NV].

### 2.2 Les deux ReSpeaker sur Pi : état en décembre 2026

**Identifier le matériel exact** (à lancer sur chaque Pi) :

```sh
cat /proc/device-tree/model          # « Raspberry Pi Zero 2 W Rev 1.0 » attendu
free -m                              # 512 Mo sur un Zero 2 W
sudo apt install -y i2c-tools && sudo i2cdetect -y 1
#   0x1a  → ReSpeaker 2-Mics HAT v1   (codec WM8960)
#   0x18  → ReSpeaker 2-Mics HAT v2.0 (codec TLV320AIC3104)
#   0x35 / 0x3b → HAT 4-Mics/6-Mics (codec AC108) [NV pour les adresses]
aplay -l && arecord -l               # nom de la carte (« seeed2micvoicec » en v1)
```

Les adresses I²C 0x1a et 0x18 viennent de la doc PiCompose (`docs/hardware_2mic_v1.md`,
`docs/hardware_2mic_v2.md`). Les deux révisions sont **visuellement identiques**. Le pilote v1 ne
produit pas de carte son fonctionnelle sur du matériel v2, d'où l'importance de l'identification.

**Pilotes avec le Raspberry Pi OS actuel** (d'après PiCompose) :
- **v1 (WM8960)** : le pilote `snd-soc-wm8960` est déjà dans le noyau Raspberry Pi OS. Il suffit de
  l'overlay `respeaker-2mic-v1_0` (Seeed `seeed-linux-dtoverlays`) et de `dtparam=i2c_arm=on`.
  ⚠️ Le volume `Headphone` démarre à −121 dB (quasi muet) : il faut régler le mixeur, ce que le
  paquet PiCompose fait.
- **v2.0 (TLV320AIC3104)** : pilote mainline `snd-soc-tlv320aic3x` déjà présent, overlay
  `respeaker-2mic-v2_0`. ⚠️ `HP DAC` est à −23,5 dB par défaut, donc la carte paraît marcher mais
  reste inaudible. Là encore, le paquet PiCompose règle le mixeur.
- **4-Mics / 6-Mics (AC108)** : codec absent du noyau, **plus pris en charge par PiCompose**.
  L'ancien pilote DKMS `respeaker/seeed-voicecard` n'est plus maintenu (dernier push 04/2023) ; le
  fork `HinTak/seeed-voicecard` est actif (push 19/10/2026) mais reste un module hors arbre à
  recompiler à chaque noyau. Si les HAT sont des 4-Mics, l'étape 1 devient nettement plus pénible.

**Quel logiciel de satellite :**
- `rhasspy/wyoming-satellite` : **archivé**. Avis de dépréciation : « replaced by Linux Voice
  Assistant that uses the ESPHome protocol, which supports the newest features (media player, stop
  wake word, start/continue conversation, timers) ». Son ancien tutoriel visait justement Pi Zero 2 W
  + 2-Mic HAT.
- **Linux Voice Assistant** (`OHF-Voice/linux-voice-assistant`, projet Open Home Foundation, v2.2.1
  du 10/12/2026). Il se présente à HA comme un **appareil ESPHome** (découverte mDNS) et fait le mot
  de réveil **en local** (openWakeWord ou microWakeWord). Il gère 2 mots de réveil à la fois, un
  « stop word », les minuteurs, les annonces, la **continuation de conversation**, un lecteur musique
  séparé de la voix et le **ducking** de la musique quand l'assistant parle. Prérequis annoncés :
  CPU 1 GHz, **512 Mo de RAM minimum**, donc **un Zero 2 W passe juste**. Images Docker
  `linux/arm/v7`, `aarch64` et `amd64`. Le README cite le « reSpeaker 2-Mics Pi HAT V2.0 » comme
  option économique, avec « a much more basic audio codec chip ».
- **PiCompose** (`florian-asche/PiCompose`, push 17/12/2026) : images Raspberry Pi OS prêtes à
  flasher, **`PiCompose_2MicHat-v1_Linux-Voice-Assistant`** et **`…v2…`**. Elles contiennent les
  pilotes, PipeWire, Docker, LVA, le **Music Assistant Local Audio (Sendspin)**, Snapcast et un proxy
  Bluetooth, avec mises à jour automatiques. Matériel nommé : Zero 2 W(H), 3 B/B+, 4 B (64 bits).
  C'est **le chemin le plus court**.
- **Mot de réveil sur le Pi ou sur le serveur ?** Sur le Pi, comme le fait LVA. openWakeWord et
  microWakeWord tournent localement sur Zero 2 W (c'était déjà le cas d'usage du tutoriel
  wyoming-satellite). Le serveur ne reçoit l'audio qu'après le réveil. HA 2026.12 ajoute en *Labs*
  une **seconde vérification côté serveur** (app « Voice Support »), limitée aux modèles microWakeWord
  « Hey Jarvis », « Okay Nabu » et « Hey Mycroft ». ⚠️ Bug signalé dans le README de LVA : si
  l'intégration Voice Support est active **sans** cette vérification, la réponse arrive après
  ~15 s (home-assistant/core#193459). Il faut donc la désactiver tant qu'on ne s'en sert pas.

**Les Pi comme lecteurs Music Assistant (pour remplacer la Nest en musique)** :
- **Oui.** PiCompose embarque le **Local Audio add-on** de Music Assistant (lecteur **Sendspin**, le
  protocole synchronisé de MA ; `music-assistant/local-audio-addon`, push 06/12/2026) **et** Snapcast.
  LVA baisse ou met en pause cette musique pendant qu'il parle (doc `docs/docker`). Alternative :
  squeezelite (fournisseur Squeezebox de MA) [NV sur Zero 2 W + LVA simultanés].
- **Qualité** : le HAT sort sur jack 3,5 mm (niveau casque) et JST (petit haut-parleur). Pour la
  musique, il faut **brancher une enceinte active sur le jack**, par exemple une petite enceinte de
  bureau alimentée ou une barre de son en entrée AUX. Un petit haut-parleur nu sur le JST suffit
  pour la voix, pas pour la musique.
- **RAM** : LVA + Sendspin + PipeWire sur 512 Mo, c'est serré. Rien de mesuré publiquement sur
  Zero 2 W avec les deux ensemble [NV]. À surveiller à l'étape 1 (`free -m`, swap).

---

## 3. Chaîne vocale (B)

| Étage | Recommandé | Alternatives | Français | Où ça tourne | Latence (source) |
|---|---|---|---|---|---|
| **Mot de réveil** | microWakeWord (« Okay Nabu », « Hey Jarvis », « Hey Mycroft ») via LVA | openWakeWord (`dscripka/openWakeWord`, dernière release v0.6.0 en **02/2024**, `wyoming-openwakeword` push 10/2025 : peu actif) | Pas de mot de réveil français officiel ; mot personnalisé possible (doc LVA « custom wake words ») [NV] | Sur le satellite | ~0 réseau |
| **STT** | **`wyoming-faster-whisper` v3.13 en `--stt-library auto`** → pour `fr` : **Fluid Speech Pro** (Parakeet TDT 0.6B v3 affiné, int8 ONNX, CC BY 4.0) ; mode `--sherpa-streaming` **qui streame en français** (modèles Kroko) | faster-whisper large-v3-turbo sur GPU ; **speaches** (OpenAI-compatible, v0.9.0-rc.3, dernier tag 12/2025) + `wyoming_openai` (v0.11.0, 09/12/2026) ; `onnx-asr` (Canary-1b-v2) ; **Speech-to-Phrase** (Kaldi, **français pris en charge**, ne reconnaît que les phrases des entités/intents : ultra rapide, sans LLM) | ✅ WER 4,7 % sur commandes courtes propres et 6,7 % avec bruit à 5 dB SNR (13 langues, mesure du projet) | **CPU** du serveur (pas besoin de GPU) | **0,35 s pour 3 s d'audio sur Pi 5** (mesure du projet) ; sur le serveur pc, encore moins [NV] |
| **Conversation / intent** | HA Assist « **préférer le traitement local** » (phrases + `custom_sentences`, fuzzy matcher) puis repli LLM `llama_cpp` | Extended OpenAI Conversation 2.0.3 (10/2025) ; `acon96/home-llm` v0.5.2 ; Webhook Conversation (→ agent) | Intents HA en français ✅ ; fuzzy matcher amélioré **d'abord en anglais seulement** (blog Voice chapter 11) | HA + GPU (LLM) | Local : <0,1 s ; LLM : § 4 |
| **TTS** | **Piper** (`OHF-Voice/piper1-gpl` v1.9.2, 15/12/2026 ; l'ancien `rhasspy/piper` est archivé), voix `fr_FR-*` récentes (`tom`, `upmc`… [NV sur la liste exacte]) | **Kokoro** : **une seule voix française `ff_siwis`, note B-, <11 h de données** (VOICES.md) → moins bon que Piper en FR ; Kokoro-FastAPI v0.10.0 | ⚠️ Les voix `fr_FR-gilles-low`, `mls_1840-low`, `siwis-low` **perdent les voyelles nasales** (« bon ») d'après VOICES.md de piper1-gpl : les éviter | CPU du serveur | **TTS en streaming** depuis HA 2025.10 : début de parole ~0,5 s au lieu de 5 s ; Piper le gère (blog Voice chapter 11) |
| **Lecture** | media player de LVA / ESPHome ; Music Assistant pour la musique | — | — | Satellite | — |

**Latence de bout en bout (estimée, à mesurer à l'étape 1) :**

| Chemin | Détail | Estimation |
|---|---|---|
| Commande domotique **sans LLM** (« allume la cuisine ») | fin de parole (VAD) ~0,5 s + STT ~0,3-0,5 s + intent local + TTS streaming ~0,5 s | **~1,5-2 s** (proche d'une Nest) |
| Commande ou question **via Qwen4** (modèle chargé) | + prompt Assist (consignes + entités exposées : quelques milliers de tokens, prompt-cache réutilisé d'un tour à l'autre) + 1-2 tours d'outils + premiers mots streamés | **~3-8 s** [NV : débit prompt/génération de Qwen4-A3B sur la 3060 jamais mesuré dans ce contexte] |
| Idem, **modèle déchargé** (`ttl` expiré) | + rechargement Strata | **+45 s** ❌ |
| Idem, **slot occupé** par une recherche d'agent | attente de la fin de la requête en cours | **secondes à minutes** ❌ |
| **Recherche / veille** (agent) | 10-60 requêtes web/txtai, plusieurs tours LLM | **30 s à 5 min** → **asynchrone obligatoire** |

---

## 4. Cerveau et articulation (C)

### 4.1 Briques HA disponibles (vérifiées dans la doc officielle)

- **`llama_cpp`** (HA ≥ **2026.8**, qualité Bronze) : agent de conversation sur **n'importe quel
  serveur OpenAI-compatible** (URL de base + clé facultative, donc compatible `llm.tgu.ovh` avec
  `localai-api-key`). Jeux d'outils : « Device control » (entités exposées seulement) ; « Home
  Assistant » (tout, **admins uniquement, pas pour les satellites**). Les *sentence triggers* passent
  **avant** l'agent. Streaming et AI Task non mentionnés dans la page de l'intégration [NV]. Un
  correctif 2026.12 traite des « tool call deltas » dans les morceaux de flux llama.cpp, ce qui laisse
  penser que le streaming est géré [NV].
- **Deux mots de réveil → deux pipelines par satellite** (HA 2025.10, blog Voice chapter 11).
- **TTS en streaming** depuis la réponse LLM (2025.10) ; seuil d'environ 60 caractères avant le début
  de la parole, signalé sur le forum [NV].
- **Client MCP** (`mcp`, HA ≥ 2025.2) : ajoute les outils d'un serveur MCP externe à l'agent LLM
  d'Assist. Transports Streamable HTTP puis SSE. **Auth : OAuth seulement** dans la doc (pas d'en-tête
  statique), ce qui convient à un serveur sans auth sur le LAN ou derrière OAuth. Outils seulement
  (pas de prompts ni de ressources). Brancher **txtai** (MCP SSE) là-dessus permettrait de poser des
  questions sur la veille directement depuis Assist [NV : auth de txtai].
- **Ask Question / annonces** : `assist_satellite.announce` et l'action « Ask Question » (réponses à
  choix fermé, utilisables avec Speech-to-Phrase). C'est le canal pour qu'un agent externe **parle
  plus tard** sur l'enceinte.
- **Outils IA 2026.12** : l'assistant peut aussi configurer HA (intégrations, zones, automatisations
  lues, statistiques…), sans demander confirmation. La doc recommande un **assistant séparé** pour
  ce jeu d'outils, à ne jamais exposer sur un satellite.
- **Serveur MCP** de HA (Settings › System › AI en 2026.12, avec option lecture seule) : c'est par là
  que l'agent externe pilote ou lit la maison.

### 4.2 Ponts vers un agent complet

| Pont | Principe | État | Fit |
|---|---|---|---|
| **Webhook Conversation** (`EuleMitKeule/webhook-conversation`, HACS, HA ≥ 2026.4) | Agent de conversation HA = un webhook (n8n ou tout service HTTP). Envoie contexte + entités exposées, **streaming des réponses**, **timeout 1-300 s**, peut aussi servir de STT/TTS/AI Task | 57 ★, push 07/09/2026 | ✅ Pont le plus direct vers ZeroClaw (`POST /webhook` en SSE) ou un petit relais maison [NV sur la compatibilité exacte du format] |
| **Agent exposant `/v1/chat/completions`** branché comme serveur `llama_cpp` (ou « OpenAI-compatible ») dans HA | HA croit parler à un LLM ; c'est un agent | AnythingLLM a un endpoint OpenAI-compatible ; **Thane** (`nugget/thane-ai-agent`, Go, mémoire SQLite, push 17/12/2026, 13 ★) aussi | ⚠️ L'agent reçoit les outils HA dans la requête et doit les gérer ou les ignorer [NV] |
| **OVOS Persona Server** | HA (intégration Ollama) → serveur de personas OVOS → LLM + « solvers » | Doc OVOS 2025 | ⚠️ Ajoute une pile entière pour peu de gain |
| **Home Generative Agent** (`goruck/home-generative-agent`, 391 ★, push 18/12/2026) | Agent LangGraph *dans* HA : contrôle, mémoire pgvector, caméras, automatisations en langage naturel | Actif | ⚠️ Riche, mais exige pgvector ; ce n'est pas un agent de recherche web |
| **Retour asynchrone** | L'agent répond « je cherche » ; à la fin, il appelle HA (`assist_satellite.announce` sur le satellite d'origine) et/ou envoie sur **Telegram** | Briques standard | ✅ **Indispensable** pour la recherche et la veille |

Aucun projet « tout fait » trouvé qui combine *pipeline vocal HA → agent de recherche long → rappel
vocal différé*. La combinaison Webhook Conversation (ou un relais) + annonce reste à câbler soi-même.

### 4.3 Architectures possibles

| # | Architecture | Domotique | Recherche / veille | Latence domotique | Complexité | Verdict |
|---|---|---|---|---|---|---|
| C1 | **Assist seul** : phrases locales + `llama_cpp` (Qwen4) + MCP txtai/SearXNG dans HA | ✅ | ⚠️ questions courtes sur la veille ; recherche « Perplexity » limitée par le timeout du pipeline et l'absence de boucle d'agent | 1,5-2 s local / 3-8 s LLM | Faible | ✅ **Étape 2** |
| C2 | **C1 + 2ᵉ mot de réveil → agent** via Webhook Conversation ; l'agent accuse réception, puis annonce le résultat et l'envoie sur Telegram | ✅ (pipeline 1) | ✅ (pipeline 2, asynchrone) | idem C1 | Moyenne | ✅ **Cible** |
| C3 | **Tout via l'agent** (l'agent est l'agent de conversation unique et pilote HA par MCP) | ⚠️ chaque « allume » passe par une boucle d'agent | ✅ | 5-15 s [NV] | Moyenne | ❌ trop lent, et sature le slot unique |
| C4 | **Assistant vocal autonome** hors HA (OVOS, onju-v2/OpenClaw, Moli…) | via MCP/API | selon le produit | variable | Élevée | ❌ fait doublon avec Assist, qui fait déjà le travail vocal |

---

## 5. Alternatives intégrées (D)

| Produit | Nature | Activité 12/2026 | Français | Fit |
|---|---|---|---|---|
| **HA Assist + LVA/ESPHome** | Pile vocale officielle (OHF), satellites, minuteurs, alarmes (firmware formatBCE), annonces, 2 pipelines | Très actif (releases mensuelles) | ✅ intents FR, STT FR (Fluid), Piper FR | ✅ **Retenu** |
| **OpenVoiceOS / Neon** (successeurs de Mycroft) | Assistant vocal complet avec « skills » et personas LLM | `ovos-core` 2.1.1 (**11/2025**), installeur actif (push 17/12/2026) ; NeonCore 26.8.3 (08/2026) | Aucune ressource FR 2026 trouvée [NV] | ⚠️ Deuxième écosystème à maintenir, sans gain sur HA |
| **Rhasspy 3** | — | **Archivé** (12/2023) | — | ❌ |
| **Willow** | Satellites ESP32-S3-Box + serveur d'inférence | 0.4.3 (07/2026), ralenti | [NV] | ❌ |
| **Leon** | Assistant personnel | 17,8k ★, **en route vers une « 2.0 alpha »**, web app « not ready yet » (README) | [NV] | ❌ pas prêt |
| **OpenJarvis** (Stanford) | Framework d'agents local-first (`jarvis gui`, moniteurs planifiés avec mémoire), desktop v1.0.5 (11/11/2026) | Actif | [NV] | ⚠️ cerveau d'agent possible pour C2, **pas une pile vocale** (le README ne mentionne pas de voix) |
| **onju-v2 (« OnjuClaw »)** | Nest Mini modifiée → serveur ASR/LLM/TTS → agent OpenClaw | Push 13/04/2026 | Selon les modèles | ⚠️ Contourne HA ; pensé pour Mac/mlx et ElevenLabs |
| **Keep**, **Project Aurora**, **Nuxiva** | Assistants « foyer » tout-en-un (mémoire, voix, Telegram…) | Très jeunes (13-43 ★) | Aurora : EN/TR ; Nuxiva : README FR | ❌ trop jeunes pour remplacer une Nest au quotidien |
| **Moli OS** (`rudy-io/moli-os`, Rust, 159 ★, FR) | Domotique « agent-native » avec assistant, satellites ESPHome, MCP | Très actif (100 commits en 1 mois) | ✅ natif FR | ❌ hors sujet ici (remplace HA, pas la Nest) ; à garder en veille |

---

## 6. Architecture recommandée

```
 [Satellite ReSpeaker/Pi Zero 2 W : LVA + Sendspin]   (plus tard : VPE / Satellite1 au salon)
        │ ESPHome API (mot de réveil local : « Okay Nabu » | « Hey Jarvis »)
        ▼
 Home Assistant 2026.12 (192.168.88.201)
  ├─ STT : wyoming-faster-whisper v3.13, auto → Fluid Speech Pro (fr), CPU
  ├─ TTS : Piper (piper1-gpl), voix fr_FR récente (pas *-low siwis/gilles/mls), streaming
  ├─ Pipeline « Maison » (Okay Nabu) :
  │     phrases locales d'abord (sentence triggers « Voix - Musique partout », « YouTube sur Kodi »…)
  │     → repli LLM : intégration llama_cpp → https://llm.tgu.ovh/v1 (Qwen4, clé localai-api-key)
  │        outils : Device control + MCP txtai (questions sur la veille) [+ SearXNG MCP en lecture]
  ├─ Pipeline « Cerveau » (Hey Jarvis) :
  │     Webhook Conversation → agent (ZeroClaw/nanobot, cf. comparatif du 18/12)
  │       réponse immédiate : « Je cherche, je te le dis dans un moment »
  │       agent : SearXNG + lecture de pages + txtai + Miniflux → synthèse sourcée
  │       livraison : assist_satellite.announce (résumé oral) + Telegram (texte + liens)
  └─ Music Assistant → lecteurs Sendspin des satellites + Kodi
```

**Règles de conception :**
1. **Domotique sans LLM d'abord.** Il faut couvrir les 20 commandes du quotidien avec des phrases
   locales : rapides, sans GPU, et elles ne se battent pas pour le slot unique. Le LLM sert de
   filet.
2. **Ne jamais bloquer le pipeline vocal sur une recherche.** L'agent accuse réception en moins de 3 s
   et rend le résultat plus tard (annonce + Telegram).
3. **Slot unique** : une recherche en cours rend la domotique LLM lente pendant ce temps. Acceptable
   si l'étape 1 est faite correctement. Sinon, il faudrait un 2ᵉ slot llama-server (VRAM ?) ou un
   petit modèle dédié à la domotique [NV].
4. **`ttl` de llama-swap** : à relever (ou keep-alive aux heures d'éveil), sinon +45 s sur la
   première commande. Ajouter le nom d'appel de HA dans `STRATA_ALLOWED_HOSTS` s'il est nouveau.
5. **Sécurité** : jeu d'outils « Home Assistant » (admin) **jamais** sur un pipeline vocal ; l'agent
   externe passe par le serveur MCP de HA en **lecture seule** au départ.

---

## 7. Plan d'essai par étapes

**Étape 0 : identifier (10 min, sans risque)**
- Sur chaque Pi : `cat /proc/device-tree/model`, `free -m`, `i2cdetect -y 1` (0x1a = v1, 0x18 = v2),
  `aplay -l`.
- Noter le modèle exact de la Nest (Mini 2e gén. ou Audio) et l'enceinte active disponible pour le
  jack.

**Étape 1 : satellites et chaîne locale, sans rien acheter**
1. Flasher **PiCompose `…2MicHat-vX_Linux-Voice-Assistant`** sur un des deux Pi (garder l'autre
   intact pour comparer). Adopter l'appareil ESPHome dans HA.
2. Dans HA : remplacer le STT par `wyoming-faster-whisper` **v3.13** en `--stt-library auto
   --language fr` (Fluid Speech Pro), Piper (piper1-gpl) avec une voix `fr_FR` non `-low`.
   **Désactiver l'intégration Voice Support** (bug des 15 s).
3. Pipeline « Maison » **sans LLM** (agent par défaut de HA) : mesurer le temps entre fin de phrase et
   début de réponse sur 10 commandes, au calme puis avec musique.
4. Brancher une enceinte active sur le jack, ajouter le lecteur Sendspin dans Music Assistant, tester
   « Voix - Musique partout » et le ducking. Surveiller `free -m` (512 Mo).
5. Minuteurs et alarmes : minuteurs vocaux natifs (la liste « Timer list » de 2026.12) ; alarme du
   matin = automatisation HA + annonce, ou un satellite ESPHome formatBCE plus tard.
   **Critère de sortie** : ≥ 9 commandes sur 10 comprises et une réponse en moins de 2,5 s sans LLM.

**Étape 2 : LLM local en repli (C1)**
1. Remplacer Extended OpenAI Conversation (cassé) par **`llama_cpp`** → `https://llm.tgu.ovh/v1` +
   clé. Cocher « préférer le traitement local ». Exposer une liste d'entités **courte**.
2. Régler `ttl` de llama-swap, et vérifier `STRATA_ALLOWED_HOSTS`.
3. Ajouter **MCP txtai** comme jeu d'outils, pour tester « quoi de neuf sur X cette semaine ? »
   [NV : compatibilité auth].
4. Mesurer : latence avec modèle chargé, part des commandes qui partent au LLM, erreurs d'appel
   d'outils de Qwen4.

**Étape 3 : pipeline « Cerveau » asynchrone (C2)**
1. Déployer l'agent retenu dans le comparatif du 18/12 (ZeroClaw ou nanobot) avec SearXNG, txtai et
   Telegram.
2. Webhook Conversation (ou un mini-relais de ~50 lignes) sur le 2ᵉ mot de réveil « Hey Jarvis » :
   accusé de réception immédiat, puis annonce et Telegram.
3. Tester 5 vraies questions de recherche et « fais-moi la veille du jour » à l'oral.

**Étape 4 : décider du matériel (seulement si l'étape 1 déçoit)**
- Micro insuffisant avec de la musique → **HA Voice PE** (~59 $) ou **ReSpeaker XVF3800**
  (~55 $ + XIAO), branchés sur l'enceinte active.
- Envie d'une vraie enceinte de salon → **Satellite1** (ampli 25 W + haut-parleur passif) ou Pi 4 +
  micro XMOS USB + enceinte active.
- Nest Mini à recycler → Onju (bricolage, sans AEC). À ne faire que par goût du projet.

---

## 8. Sources

**Satellites et matériel**
- LVA : https://github.com/OHF-Voice/linux-voice-assistant (README, `docs/features.md`) — v2.2.1, 10/12/2026
- Dépréciation de wyoming-satellite : https://github.com/rhasspy/wyoming-satellite (archivé)
- PiCompose : https://github.com/florian-asche/PiCompose — `docs/hardware_2mic_v1.md`, `docs/hardware_2mic_v2.md`
- Pilotes ReSpeaker : https://github.com/HinTak/seeed-voicecard, https://github.com/respeaker/seeed-voicecard
- HA Voice PE : https://www.home-assistant.io/voice-pe/, firmware https://github.com/esphome/home-assistant-voice-pe (26.11.0) ; prix 59 $ : https://www.cnx-software.com/2024/12/20/59-voice-preview-edition-adds-an-offline-smart-speaker-to-your-home-assistant-server/
- Satellite1 : https://github.com/FutureProofHomes/Satellite1-ESPHome (v0.2.2) ; prix et ampli : https://www.cnx-software.com/2025/05/16/satellite1-dev-kit-is-an-home-assistant-compatible-diy-voice-assistant-with-esp32-s3-module-xmos-xu316-audio-processor/
- ReSpeaker XVF3800 : https://www.seeedstudio.com/ReSpeaker-XVF3800-USB-Mic-Array-p-6488.html ; firmware https://github.com/formatBCE/Respeaker-Lite-ESPHome-integration
- ESP32-S3-Box-3 : https://github.com/esphome/wake-word-voice-assistants
- Onju : https://github.com/justLV/onju-voice, https://github.com/justLV/onju-v2, https://github.com/tetele/onju-voice-satellite
- Willow : https://github.com/toverainc/willow

**Chaîne vocale**
- STT : https://github.com/OHF-Voice/wyoming-faster-whisper (v3.13.0, sections « Which Backend auto Picks » et tableau WER)
- Speech-to-Phrase : https://github.com/OHF-Voice/speech-to-phrase
- onnx-asr : https://github.com/istupakov/onnx-asr ; speaches : https://github.com/speaches-ai/speaches ; wyoming_openai : https://github.com/roryeckel/wyoming_openai
- Piper : https://github.com/OHF-Voice/piper1-gpl (`docs/VOICES.md`) ; Kokoro : https://huggingface.co/hexgrad/Kokoro-82M/blob/main/VOICES.md
- Wake word : https://github.com/dscripka/openWakeWord, https://github.com/kahrendt/microWakeWord

**HA et cerveau**
- HA 2026.12 : https://www.home-assistant.io/blog/2026/12/02/release-202612/
- Voice chapter 11 (2 mots de réveil/pipelines, TTS en streaming) : https://www.home-assistant.io/blog/2025/10/22/voice-chapter-11
- `llama_cpp` : https://www.home-assistant.io/integrations/llama_cpp/
- Client MCP : https://www.home-assistant.io/integrations/mcp/
- Webhook Conversation : https://github.com/EuleMitKeule/webhook-conversation
- Extended OpenAI Conversation : https://github.com/jekalmin/extended_openai_conversation ; home-llm : https://github.com/acon96/home-llm
- Home Generative Agent : https://github.com/goruck/home-generative-agent ; Thane : https://github.com/nugget/thane-ai-agent
- Music Assistant : https://github.com/music-assistant/server (2.11.0), Local Audio : https://github.com/music-assistant/local-audio-addon ; Snapcast : https://github.com/badaix/snapcast

**Alternatives**
- OVOS : https://github.com/OpenVoiceOS/ovos-core, https://openvoiceos.github.io/ovos-technical-manual/150-personas ; Neon : https://github.com/NeonGeckoCom/NeonCore
- Rhasspy 3 (archivé) : https://github.com/rhasspy/rhasspy3 ; Leon : https://github.com/leon-ai/leon ; OpenJarvis : https://github.com/open-jarvis/OpenJarvis
- Keep : https://github.com/maciekd/Keep ; Aurora : https://github.com/kemkum53/project-aurora ; Nuxiva : https://github.com/AprileNunzio/Nuxiva ; Moli OS : https://github.com/rudy-io/moli-os
