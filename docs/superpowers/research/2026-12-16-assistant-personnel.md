# Assistant personnel auto-hébergé : remplacer Hermes Agent (état au 2026-12-16)

> Recherche documentaire uniquement : rien n'a été installé ni testé. Les chiffres d'activité
> (étoiles, dernier push, releases) ont été lus le 2026-12-16 via l'API GitHub. Les empreintes
> mémoire sont **auto-déclarées par les projets** sauf mention contraire : à mesurer avant de
> conclure.

## Contexte et contraintes rappelées

- LLM imposé : llama-swap, **un seul modèle** (Qwen4-35B-A3B via Strata, alias `current`),
  appels d'outils natifs, contexte 128K, **un seul slot**, sur une RTX 3060 12 Go. Repli cloud
  optionnel.
  - Conséquence 1 : tout ce qui lance des requêtes en parallèle (sous-agents, « dreaming » ou
    consolidation de mémoire en tâche de fond, connexions concurrentes) fait la queue derrière
    l'utilisateur, et derrière la veille Dkron (6h40-8h, 20h).
  - Conséquence 2 : un préambule système de plus de 15k tokens ralentit chaque tour
    (prompt-processing) et dégrade le suivi de consigne.
  - Conséquence 3 : tout nouveau nom d'hôte appelant doit être ajouté à `STRATA_ALLOWED_HOSTS`,
    sinon on obtient une 403.
- Déjà en place : Miniflux + RSSHub, veille Dkron (`apps/veille`) qui publie sur Telegram,
  txtai (MCP SSE), Home Assistant, Paseo, Claude Code. Applis désactivées réactivables :
  `searxng`, `kokoro-tts`, `wyoming-whisper`, `wyoming-piper`, `openwebui`.
- Hermes a été retiré le 2026-11-14 faute d'usage. Il n'a pas été retiré pour un défaut
  technique : la question clé n'est donc pas « quel outil a le plus de fonctions », mais
  « lequel servira vraiment ». Il faut viser la **friction minimale** : une note vocale Telegram
  qui marche à coup sûr, et rien qui casse en silence.

## Tableau comparatif

Légende : ✅ natif et documenté · ⚠️ partiel, via contournement, expérimental ou non vérifié · ❌ absent ou incompatible.
Colonnes : **Rech.** = recherche web avec sources · **Voix** = STT/TTS (local possible ?) · **TG** = Telegram entrant et sortant · **MCP** = client MCP (HA) · **Veille** = cron + mémoire longue · **Léger** = CPU/RAM · **Google** = Gmail/Agenda/Drive · **LLM local** = compatible llama-swap, un slot.

| Candidat | Rech. | Voix | TG | MCP | Veille/cron/mémoire | Léger | Google | LLM local | Activité (12/2026) |
|---|---|---|---|---|---|---|---|---|---|
| **ZeroClaw** (Rust) | ✅ SearXNG, DDG, Brave, Tavily, Jina… | ✅ STT whisper local / endpoint custom ; TTS Piper, Edge, OpenAI | ✅ | ✅ stdio/http/sse, octroi par agent | ✅ `zeroclaw cron` + SOP ; SQLite/Postgres/Qdrant | ✅ binaire unique, < 5 Mo RAM annoncés | ⚠️ e-mail IMAP natif ; Agenda et Drive via MCP | ✅ tout endpoint OpenAI-compatible, chaînes de repli | v0.9.1 le 13/12, ~1 release par mois, 33,8k ★ |
| **AnythingLLM** (Node) | ✅ SearXNG, DDG, Tavily… (agent) | ✅ Whisper local, Kokoro, Piper ; **réponse vocale TG en miroir** | ✅ bot avec notes vocales | ✅ | ⚠️ tâches planifiées agent (livraison TG non vérifiée) ; RAG par workspace | ⚠️ ~130 Mo + ~57 Mo RSS au repos (annoncé) | ⚠️ via MCP | ✅ fournisseur générique OpenAI | v1.21.0 le 11/12, 1 release par mois, 69k ★ |
| **nanobot** (Python) | ✅ DDG par défaut, SearXNG, Brave, Tavily | ⚠️ STT via un fournisseur (Groq par défaut ; `apiBase` custom possible) ; ❌ TTS | ✅ | ✅ + presets (dont Google Workspace local) | ✅ automatisations + mémoire « Dream » | ✅ ~149 Mio pour la passerelle (annoncé) | ✅ preset MCP Google Workspace | ✅ vLLM/LM Studio/custom | v0.5.1 le 14/12, 1 release par semaine, 50,8k ★ |
| **OpenClaw** (TS) | ✅ 16 fournisseurs dont SearXNG | ✅ STT whisper-cli/sherpa local ; TTS via endpoint OpenAI-compatible | ✅ | ✅ (stdio/SSE/HTTP, OAuth) | ✅ automatisations, Gmail Pub/Sub, mémoire SQLite hybride | ❌ > 1 Go RAM (1,52 Go mesurés par un tiers) | ⚠️ déclencheurs Gmail natifs ; reste via `gogcli`/MCP | ⚠️ supporté, mais gros préambule ; « lean mode » à activer | releases quotidiennes, 396k ★ |
| **Hermes Agent** (Py+Node) | ✅ | ✅ faster-whisper local, Piper, NeuTTS, bulle vocale TG | ✅ | ✅ | ✅ cron + mémoire + recherche de sessions | ⚠️ Python 3.14 + Node | ⚠️ via MCP/skills | ⚠️ 64K minimum ; préambule > 25k tokens rapporté avec les MCP | v1.0.4 le 14/12, 273k ★ |
| **Moltis** (Rust) | ✅ (outil WASM web-search) | ⚠️ STT whisper.cpp/sherpa, TTS Piper/Coqui ; **transcription TG annoncée « future »** | ✅ | ✅ stdio + HTTP/SSE | ✅ cron, CalDAV, mémoire vectorielle et FTS | ✅ binaire unique | ⚠️ Gmail cité | ✅ | release le 23/10, 3k ★ (petite communauté) |
| **PicoClaw** (Go) | ✅ SearXNG, Brave, Tavily | ⚠️ STT whisper ; pas de TTS documenté | ✅ | ✅ | ✅ cron | ✅ 10-20 Mo | ❌ | ✅ vLLM/Ollama | ⚠️ dernière release v0.3.1 le 03/07, commits sur main en août |
| **NullClaw** (Zig) | ✅ SearXNG, DDG, Brave… | ⚠️ STT (Groq ou custom) | ✅ | ✅ | ✅ cron, 10 moteurs de mémoire | ✅ ~1 Mo | ❌ | ✅ | ⚠️ dernière release le 29/05, 8,3k ★ |
| **IronClaw** (Rust, NEAR AI) | ⚠️ | ❌ | ✅ (canal WASM) | ✅ | ✅ cron et heartbeat | ⚠️ chiffres contradictoires | ❌ | ⚠️ orienté NEAR AI Cloud | ⚠️ dernière release le 29/09 |
| **NanoClaw** (TS) | ⚠️ | ⚠️ | ✅ (branche `channels`) | ✅ | ✅ | ⚠️ un conteneur par session | ⚠️ | ❌ Claude Agent SDK par défaut | v2026.11.0 le 20/11 |
| **Agent Zero** (Py, Docker) | ✅ SearXNG intégré | ✅ Whisper et Kokoro intégrés | ✅ | ✅ | ✅ planificateur | ❌ image de plusieurs Go | ⚠️ MCP | ⚠️ préambule lourd, multi-agents | v2.16 le 17/11, 20k ★ |
| **Open WebUI** | ✅ **meilleure UX « Perplexity »** (citations) | ✅ Whisper local, TTS OpenAI-compatible (Kokoro) | ❌ | ✅ natif | ✅ automatisations (v0.14), mémoires | ❌ ~1-1,5 Go | ⚠️ CalDAV seulement ; Google via MCP | ✅ | v0.14.0 le 07/12, 161k ★ |
| **LibreChat** | ✅ SearXNG + reranker | ✅ | ❌ | ✅ | ⚠️ mémoire, pas de cron | ❌ MongoDB + Meilisearch | ⚠️ MCP | ✅ | v0.8.9 le 17/11 |
| **Goose** (Rust) | ⚠️ via MCP | ❌ (pas sur TG) | ⚠️ passerelle TG **expérimentale** | ✅ (MCP natif) | ⚠️ recettes planifiées | ✅ | ⚠️ MCP | ✅ | v1.63.0 le 10/12 (orienté dev) |
| **n8n** (workflow) | ⚠️ à câbler | ⚠️ à câbler (HTTP vers whisper) | ✅ trigger + envoi | ✅ nœud client MCP | ✅ RSS, Schedule, déterministe | ⚠️ ~200-400 Mo (ordre de grandeur, non vérifié) | ✅ **nœuds OAuth natifs** | ✅ | très actif ; licence fair-code |
| **HA Assist + `llama_cpp`** | ❌ | ✅ Wyoming whisper/piper | ⚠️ | n/a (HA *est* le serveur MCP) | ❌ | ✅ (déjà là) | ❌ | ✅ intégration officielle depuis 2026.8 | officiel |
| Letta / Khoj / Leon / Vane | — | — | — | — | — | — | — | — | ⚠️ Letta : dernière release en mai · ❌ Khoj : figé depuis mars-août · ❌ Leon 2.0 non publié · Vane (ex-Perplexica) : release en avril, recherche seule |

## Fiches candidats

### ZeroClaw — `zeroclaw-labs/zeroclaw` (Apache-2.0, Rust)
- **Activité** : 33,8k ★, push le jour même, releases v0.8.6 (18/10) → v0.9.0 (12/11) → v0.9.1 (13/12). Pas encore en 1.0 et le schéma de config est déjà en v4 : prévoir de la casse aux montées de version.
- **Fonctions** : 30+ canaux dont Telegram (appairage, `peer_groups`, messages riches). STT `local_whisper` ou endpoint custom (multipart → `{text}`, donc compatible speaches/faster-whisper). TTS Piper, Edge, OpenAI, ElevenLabs. Client MCP stdio/http/sse, avec un **octroi par agent qui refuse par défaut** (`mcp_bundles`) et des filtres d'outils. Recherche configurable (DDG par défaut, SearXNG, Brave, Tavily…). `zeroclaw cron add` plus un moteur SOP (cron, webhook, MQTT) à portes d'approbation. Mémoire SQLite, PostgreSQL ou Qdrant. Tableau de bord web.
- **Empreinte** : binaire unique, image `ghcr.io/zeroclaw-labs/zeroclaw` distroless ou `:debian`, état dans `/zeroclaw-data`. Moins de 5 Mo de RAM selon le projet et des comparatifs tiers (non mesuré ici).
- **Sécurité** : autonomie `supervised` par défaut (risque moyen → approbation dans le chat, risque élevé → bloqué). Sandbox Landlock/Bubblewrap/Docker, plugins WASM à capacités, « tool receipts » signés.
- **Risques** : projet jeune et documentation dense (SOP, profils de risque, bundles). Les crons sans surveillance s'arrêtent aux portes d'approbation : il faut un profil de risque dédié aux tâches planifiées. Il existe un guide officiel « Switch from Hermes Agent » (SOUL.md, MEMORY.md et skills copiables, crons à recréer). Taille du préambule avec Qwen4 : **à mesurer**.

### AnythingLLM — `Mintplex-Labs/anything-llm` (MIT, Node)
- **Activité** : 69k ★, une release par mois (v1.21.0 le 11/12).
- **Fonctions** : bot Telegram complet. Les notes vocales sont transcrites, et le mode `voice_response_mode` (`text_only` / `mirror` / `always_voice`) fait répondre en vocal. Whisper local (lancé dans un processus enfant éphémère depuis la 1.20), TTS Kokoro et Piper, client MCP (délais par serveur, reprise des transports fermés), recherche agent via SearXNG et d'autres moteurs, tâches planifiées créées par l'agent (`create-scheduled-job`, cron), RAG par workspace.
- **Empreinte** : ~129 Mo RSS pour le serveur et ~57 Mo pour le collecteur au repos, chiffres des notes de version 1.20/1.21. L'image Docker reste grosse (non mesurée).
- **Risques** : c'est un « chat + RAG + agent » plus qu'un agent autonome. Pas de shell par défaut, ce qui est un plus côté sécurité. Le prompt d'agent est modeste. La livraison des tâches planifiées vers Telegram n'est pas vérifiée. Les intégrations Google passent par MCP.

### nanobot — `HKUDS/nanobot` (MIT, Python ≥ 3.11)
- **Activité** : 50,8k ★, une release par semaine (v0.5.0 le 07/12, v0.5.1 le 14/12).
- **Fonctions** : passerelle Python unique avec WebUI (~149 Mio annoncés pour 8 sessions), 15+ messageries dont Telegram, client MCP avec presets (dont un serveur Google Workspace local), recherche DDG/SearXNG/Brave/Tavily/Jina/Kagi, automatisations planifiées, mémoire « Dream ».
- **Voix** : seulement la transcription des notes vocales, via un fournisseur (Groq par défaut ; on peut pointer `providers.openai.apiBase` vers un speaches local). **Pas de TTS.**
- **Sécurité** : `restrictToWorkspace`, `tools.exec.sandbox = "bwrap"`, garde SSRF, `allowFrom` par canal.
- **Risques** : cadence très rapide, donc beaucoup de changements entre versions. La consolidation de mémoire en tâche de fond consomme le slot GPU unique.

### OpenClaw — `openclaw/openclaw` (MIT, TypeScript)
- **Activité** : 396k ★, releases quotidiennes, écosystème énorme (ClawHub, apps compagnons, manifeste Kubernetes officiel avec PVC de 10 Gi, NFS non supporté).
- **Fonctions** : tout y est. Doc dédiée aux modèles locaux : seuil de 16K tokens à la sélection automatique, recettes llama.cpp à 64K, « lean mode » qui retire 8 outils pour alléger le préambule.
- **Risques** : plus d'1 Go de RAM. Historique sécurité lourd en 2026 : CVE-2026-25253 (RCE en un clic, corrigée en janvier-février) et campagne ClawHavoc de skills malveillants sur ClawHub. Les outils tournent sur l'hôte sauf si la sandbox est configurée. C'est le choix « maximum de fonctions », pas le choix « léger et sûr ».

### Hermes Agent — `NousResearch/hermes-agent` (MIT)
- **Activité** : v1.0.4 (14/12), 273k ★, versions canary quotidiennes.
- **Couverture** : la plus complète en voix (faster-whisper local, bulle vocale Opus sur Telegram, `/voice on`).
- **Inconvénients** : préambule supérieur à 25k tokens rapporté avec les MCP, 64K de contexte minimum, Python 3.14 + Node.
- **Avis** : il a déjà été retiré faute d'usage, et ce n'était pas un manque de fonctions. Le réinstaller ne règle pas la cause.

### Moltis — `moltis-org/moltis` (MIT, Rust)
- **Points forts** : la posture sécurité la plus soignée du lot (sandbox Docker ou Podman par session, WASM, passkeys, coffre à secrets, filtre SSRF, signatures Sigstore). STT et TTS locaux (whisper.cpp, sherpa-onnx, Piper, Coqui), cron, CalDAV, Gmail.
- **Points faibles** : 3k ★, une release toutes les 3 à 6 semaines (la dernière le 23/10). La page voix classe « auto-transcrire les notes vocales Telegram » en *Future Enhancements*, donc à vérifier. Sa sandbox à base de conteneurs se marie mal avec un pod Kubernetes, car il faudrait du Docker-in-Docker.

### PicoClaw, NullClaw, IronClaw, NanoClaw
- **PicoClaw** (Go, 30k ★) : 10-20 Mo, MCP et Telegram. Mais plus de release depuis le 03/07 et le dernier commit sur main date d'août : **essoufflement**.
- **NullClaw** (Zig, ~1 Mo) : impressionnant sur le papier, mais dernière release le 29/05 et communauté de niche.
- **IronClaw** (NEAR AI) : sandbox WASM et défense anti-injection explicite, mais dernière release le 29/09 et l'outil est orienté NEAR AI Cloud.
- **NanoClaw** : exécute Claude via le Claude Agent SDK par défaut, ce qui **contredit la contrainte du LLM local**. Écarté.

### Interfaces de chat (Open WebUI, LibreChat) et autres
- **Open WebUI** : la meilleure expérience « Perplexity » (citations, SearXNG, STT/TTS) et des automatisations planifiées depuis la v0.13/0.14. Mais pas de Telegram et ~1-1,5 Go de RAM. Il est déjà désactivé dans le dépôt (problème des deux noms d'hôte). Utile comme *interface* de recherche, pas comme assistant mobile.
- **LibreChat** : MCP et recherche web avec reranker, mais il faut MongoDB et Meilisearch, et il n'a pas Telegram. Trop lourd pour l'usage.
- **Agent Zero** : tout intégré (SearXNG, Kokoro, Whisper, Telegram, planificateur), mais image de plusieurs Go et agent multi-niveaux qui consomme beaucoup de tokens. Mauvais choix pour un slot unique.
- **Goose** : excellent client MCP, mais c'est un agent de dev et sa passerelle Telegram est expérimentale, sans voix. Fait doublon avec Claude Code et Paseo.
- **n8n** : pas un assistant, mais le meilleur pour les **flux déterministes** : Gmail et Agenda en OAuth natif, trigger Telegram, RSS, client MCP. Il ne sert que si la veille Dkron doit être remplacée, ce qui n'est pas nécessaire.
- **Home Assistant** : serveur MCP officiel (`/api/mcp`, Streamable HTTP, **OAuth 2.0 + PKCE** ; les jetons longue durée ne sont pas documentés, donc un client headless doit savoir faire l'OAuth). Intégration `llama_cpp` officielle depuis **2026.8** : Assist peut piloter les entités exposées avec le modèle local, sans agent tiers.
- **Letta** (dernière release en mai), **Khoj** (figé), **Leon** (2.0 non publiée) : à surveiller tout au plus.

## Recommandation : top 3

1. **ZeroClaw** (choix principal). C'est le seul candidat qui coche à la fois léger (binaire Rust), Telegram + STT local + TTS Piper, client MCP propre (octroi par agent), recherche SearXNG, cron et mémoire, avec une sécurité restrictive par défaut. Il fournit en plus un guide de migration depuis Hermes. Le risque est sa jeunesse (pré-1.0) : figer la version (Renovate en revue manuelle) et mesurer le préambule avec Qwen4 avant d'ouvrir le bot.
2. **AnythingLLM** (choix « clé en main », plus prudent). La boucle note vocale Telegram → Whisper local → réponse vocale Kokoro/Piper est native et réglable en miroir. MCP, SearXNG et tâches planifiées sont inclus, et le serveur est sobre au repos. Moins autonome (pas de shell), ce qui va bien avec un usage d'assistant et réduit la surface d'attaque. À préférer si l'objectif n°1 est « que je l'utilise vraiment depuis le téléphone ».
3. **nanobot** (choix Python). Très actif, léger, preset MCP Google Workspace, sandbox bwrap. Il manque la réponse vocale et la transcription doit être pointée vers un serveur local. Bon second si ZeroClaw s'avère trop complexe à configurer.

Écartés pour ce cas : OpenClaw (RAM et historique sécurité), Hermes (déjà rejeté à l'usage), NanoClaw (Claude imposé), Agent Zero et LibreChat (poids), PicoClaw et NullClaw (activité en baisse).

**Avant tout déploiement**, un test discriminant d'une heure : avec le binaire ou l'image en local (pas sur le cluster), envoyer 5 requêtes types au modèle `current` (recherche citée, action HA, lecture d'agenda, note vocale, question sur la veille) et relever pour chacune les tokens du préambule (`/props` ou logs de llama-swap), le nombre d'appels d'outils et la latence. Retenir celui qui reste sous ~15k tokens de préambule et réussit 5/5.

## Architecture proposée

```
Téléphone (Telegram : texte + notes vocales)
        │
        ▼
 ns assistant : ZeroClaw (1 pod, PVC 1Gi, profil de risque "supervised")
   ├── LLM ──────► llama-swap `current` (Qwen4-35B-A3B, 1 slot)  ── repli : cloud (OpenRouter/Anthropic)
   │                 └─ ajouter l'hôte appelant à STRATA_ALLOWED_HOSTS
   ├── STT ──────► speaches (faster-whisper, API OpenAI, CPU, small/medium FR)   [ou wyoming-whisper réactivé]
   ├── TTS ──────► Piper (natif ZeroClaw) ou Kokoro-FastAPI (app `kokoro-tts` à réactiver, voix FR à vérifier)
   ├── Recherche ► SearXNG (app `searxng` à réactiver, ClusterIP seulement) + web_fetch → réponse citée
   └── MCP (bundle par agent, lecture seule par défaut)
         ├── Home Assistant  /api/mcp/assist  (Device control seulement ; OAuth)
         ├── Google Workspace MCP (taylorwilsdon, Streamable HTTP, scopes readonly d'abord)
         ├── txtai (SSE existant) → mémoire longue / dédup « déjà vu ? »
         └── Miniflux MCP (lecture : non-lus, recherche par catégorie)

Veille : RESTE sur Dkron (apps/veille), qui publie déjà sur Telegram.
        L'assistant ne fait que l'interroger à la demande (Miniflux + txtai), pas de second planificateur.
Maison : HA Assist + intégration `llama_cpp` (2026.8) + Wyoming whisper/piper pour la voix dans la maison.
```

Points d'attention :
- **Slot unique** : désactiver tout ce qui appelle le LLM en tâche de fond (consolidation de mémoire, sous-agents, « heartbeat »). Ne planifier aucune tâche de l'assistant à 6h40-8h ni à 20h, créneaux de la veille et de minimind.
- **Exposition** : pas d'Ingress public pour l'agent. Telegram fonctionne en long polling sortant. Le tableau de bord n'est accessible qu'en LAN, derrière oauth2-proxy.
- **Injection de prompt** : les pages web, les mails et les flux RSS sont des entrées non fiables. Pas de shell dans le profil Telegram, outils d'écriture (envoi de mail, action HA « Home Assistant » admin) soumis à approbation, scopes Google en lecture seule tant que l'usage n'est pas prouvé.
- **Secrets** : jeton du bot, OAuth Google et OAuth HA dans `sealed/`. Le bot Telegram de la veille peut être réutilisé, ou un bot dédié créé pour séparer les flux.
- **Critère de succès** (leçon Hermes) : compter les messages entrants par semaine dans les logs. Moins de 5 par semaine au bout d'un mois → retirer.

## Autres usages auxquels penser

1. **La voix dans la maison plutôt que sur Telegram** : HA Assist + `llama_cpp` (2026.8) + Wyoming whisper/piper (applis déjà dans le dépôt en `.disable`) + un satellite (Voice PE ou ESP32). Pour « allume / éteins / quelle température », c'est plus rapide qu'une note vocale et sans agent tiers.
2. **Brief du matin, sans LLM agentique** : un job Dkron de plus à 7h30, hors créneau veille, qui lit l'agenda Google et les mails non lus via Google Workspace MCP ou l'API, résume en un appel au modèle et envoie sur Telegram. Même schéma que la veille : déterministe, testable, et pas de nouvelle plateforme.
3. **Pont vers Paseo** : depuis Telegram, « lance un agent sur le dépôt X pour faire Y ». L'assistant crée l'agent ou une planification via le MCP Paseo, et Claude Code fait le travail lourd. L'assistant reste un routeur léger et le slot GPU local n'est pas mobilisé pour du code.
4. **Ops cluster en lecture seule** : un serveur MCP Kubernetes avec un ServiceAccount en lecture seule (get/list/logs) + Beszel, pour demander « pourquoi ce pod redémarre ? » depuis le téléphone. Jamais de droits d'écriture via Telegram.
5. **Godot** : `hi-godot/godot-ai` (actif) ou `Coding-Solo/godot-mcp` (dernier push en avril) branché sur Claude Code ou Paseo pour piloter l'éditeur et lancer les scènes. Utile aussi pour les bancs `godot-*` existants. Ces serveurs relèvent du poste de dev, pas de l'assistant.

## Sources

Dépôts (métadonnées lues via l'API GitHub le 2026-12-16) :
- https://github.com/zeroclaw-labs/zeroclaw · docs : `docs/book/src/tools/mcp.md`, `channels/voice.md`, `providers/transcription.md`, `tools/overview.md`, `setup/container.md`, `getting-started/switch-from-hermes.md`, `sop/fan-in/cron.md`
- https://www.zeroclaw.com/compare/hermes-agent
- https://github.com/Mintplex-Labs/anything-llm (releases v1.20/v1.21 ; `server/utils/telegramBot/index.js` ; `server/jobs/run-scheduled-job.js`)
- https://github.com/HKUDS/nanobot (`docs/configuration.md`)
- https://github.com/openclaw/openclaw · https://docs.openclaw.ai/tools/web · https://docs.openclaw.ai/gateway/local-models · https://docs.openclaw.ai/nodes/audio · https://docs.openclaw.ai/gateway/config-agents/messages-and-talk · https://docs.openclaw.ai/install/kubernetes · https://docs.openclaw.ai/reference/token-use
- https://github.com/NousResearch/hermes-agent · https://hermesagent.com/docs/user-guide/features/voice-mode
- https://github.com/moltis-org/moltis · https://docs.moltis.org/voice.html
- https://github.com/sipeed/picoclaw · https://github.com/nullclaw/nullclaw · https://github.com/nearai/ironclaw · https://github.com/nanocoai/nanoclaw
- https://github.com/agent0ai/agent-zero · https://github.com/aaif-goose/goose (`documentation/docs/experimental/remote-access/telegram-gateway.md`)
- https://github.com/open-webui/open-webui (releases v0.13.x-v0.14.0) · https://github.com/LibreChat-AI/LibreChat · https://github.com/n8n-io/n8n
- https://github.com/letta-ai/letta · https://github.com/khoj-ai/khoj · https://github.com/leon-ai/leon · https://github.com/ItzCrazyKns/Vane
- https://www.home-assistant.io/integrations/mcp_server/ · https://www.home-assistant.io/integrations/llama_cpp
- https://github.com/taylorwilsdon/google_workspace_mcp · https://github.com/openclaw/gogcli
- https://github.com/searxng/searxng · https://github.com/ihor-sokoliuk/mcp-searxng · https://github.com/speaches-ai/speaches · https://github.com/remsky/Kokoro-FastAPI · https://github.com/OHF-Voice/piper1-gpl (rhasspy/piper archivé) · https://github.com/tssujt/miniflux-mcp
- https://github.com/hi-godot/godot-ai · https://github.com/Coding-Solo/godot-mcp

Secondaires (à pondérer) :
- https://github.com/T31K/awesome-openclaw-alternatives (tableau RAM/binaires)
- https://dev.to/carryologist/homelab-bakeoff-openclaw-outperforms-hermes-with-hermes-models-18g4 (préambule Hermes > 25k tokens)
- https://learn.arm.com/learning-paths/laptops-and-desktops/macos-hermes-gemma4-llamacpp/1_architecture/ (64K minimum pour Hermes)
- https://www.darkreading.com/cyber-risk/malicious-openclaw-skills-clawhub-threaten-ai-supply-chain · https://adversa.ai/blog/openclaw-security-101-vulnerabilities-hardening-2026/ (sécurité OpenClaw)
