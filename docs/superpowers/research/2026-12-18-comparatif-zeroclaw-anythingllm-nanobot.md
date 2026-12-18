# Comparatif détaillé : ZeroClaw, AnythingLLM, nanobot (état au 2026-12-18)

> Recherche documentaire sur **sources primaires** uniquement (dépôts GitHub via `gh api` : README,
> docs, code, Dockerfile, chart/manifestes, releases des 3 derniers mois, issues, avis de sécurité ;
> docs officielles). Rien n'a été installé ni lancé. Toute empreinte mémoire citée est **annoncée par
> le projet**, jamais mesurée ici. Ce document revérifie et corrige le survey
> `2026-12-16-assistant-personnel.md` (voir § 0).
>
> Légende : ✅ natif et documenté · ⚠️ partiel, contournement, ou non vérifié · ❌ absent.
> **[NV]** = non vérifié (seul un test peut trancher).

## Synthèse

| Critère | ZeroClaw (Rust) | AnythingLLM (Node) | nanobot (Python) |
|---|---|---|---|
| Version / date | v0.9.1 (13/12/2026), pré-1.0 | v1.21.0 (11/12/2026) | v0.5.1 (14/12/2026), pré-1.0 |
| Licence | Apache-2.0 (+ CLA) | MIT | MIT |
| Étoiles / contributeurs | 33,8k / 529 | 69,4k / ~324 | 50,8k / bus factor ≈ 2 |
| Cadence | ~1 release/mois, breaking changes à chaque version | toutes les 2-4 semaines | toutes les 1-2 semaines, breaking changes fréquents |
| Issues ouvertes | 772 (289 « bug »), 577 PR | 292, 7 PR | 240 (16 « bug »), 418 PR |
| Nature | Agent autonome, démon unique, multi-agents, SOP | Chat + RAG par workspace + agent outillé | Agent autonome léger, passerelle unique |
| Recherche web citée (SearXNG) | ⚠️ SearXNG natif, pas de mode « réponse citée » | ⚠️ SearXNG natif (défaut = You.com cloud !), citations web non documentées | ✅ SearXNG natif ; couper `useJinaReader` (fuite vers Jina par défaut) |
| Voix entrée (note vocale TG) | ✅ STT `custom`/`local_whisper` (speaches OK) | ✅ whisper-small intégré ou `generic-openai` | ✅ via `apiBase` d'un fournisseur (Groq par défaut) [NV en local] |
| Voix sortie | ✅ `sendVoice` (bulle) via TTS OpenAI-compatible (Kokoro) | ✅ `sendAudio` (fichier, pas bulle) via Kokoro | ❌ pas de TTS (#7217 ouvert) |
| Telegram | ✅ long polling, peer groups, approbations par boutons | ✅ complet en entrée, **pas d'envoi spontané**, mono-utilisateur | ✅ polling, `allowFrom`/appairage, push des automatisations |
| MCP client | ✅ stdio/http/sse, octroi **par agent** (refus par défaut), chargement différé | ✅ stdio/sse/streamable/http, global à l'instance | ✅ stdio/sse/streamableHttp, global, découverte différée |
| OAuth MCP | ❌ (PR #12449 ouverte) | ❌ en-têtes statiques seulement | ✅ `auth: "oauth"` + `oauthClientMetadataUrl` (le mode qu'utilise HA) [NV avec HA] |
| Home Assistant MCP | ⚠️ via `Authorization: Bearer <jeton longue durée>` [NV] | ⚠️ idem [NV] | ✅/⚠️ OAuth CIMD ou jeton longue durée [NV] |
| Tâches planifiées → Telegram | ✅ `delivery.mode = "announce"` | ❌ résultats dans l'UI / push navigateur | ✅ réponse dans le chat d'origine |
| Mémoire | SQLite (défaut)/Postgres/Qdrant, `MEMORY.md` ; pas de LLM de fond par défaut | RAG LanceDB + mémoires (20/workspace) | Markdown + « Dream » (LLM toutes les 2 h **par défaut**) |
| Gmail / Agenda | ⚠️ outil `google_workspace` via CLI `gws` (absente de l'image) ; Gmail IMAP | ✅ compétences natives via Google Apps Script (mono-utilisateur) | ⚠️ preset MCP `workspace-mcp` (app OAuth GCP à créer) ; canal e-mail IMAP |
| Léger | ⚠️ binaire ~59 MiB, aucun service externe ; RAM non chiffrée ; fuite RSS ouverte (#8642) | ⚠️ ~129 + ~57 Mo au repos annoncés ; image **1,15 Go** (Chromium, embeddings) | ✅/⚠️ ~149 MiB annoncés ; **aucune image officielle** |
| Préambule (slot unique) | mesuré par le projet : 11 887 tokens (défaut), 2 902 (jeu minimal) | KV cache raté à chaque tour (#7680) ; taille [NV] | gabarits courts, schémas MCP différés ; taille [NV] |
| Interface web | chat, mémoire, config, crons ; appairage ou **OIDC** | la plus complète (docs, RAG, réglages, logs, PWA) ; mot de passe ou multi-utilisateur | chat, automations, MCP, réglages, PWA ; jeton ou **auth par en-tête de proxy** |
| Config / GitOps | ✅ TOML (ConfigMap) + surcharge `ZEROCLAW_*` | ⚠️ env + UI qui réécrit `.env` et le JSON MCP | ⚠️ `config.json` réécrit par l'UI ; `${VAR}` pour les secrets |
| Déploiement k8s | `deploy-k8s/` officiel (OpenShift), pas de Helm | chart Helm dans le dépôt (non publié) + manifeste | ❌ ni Helm ni manifeste, image à construire |
| Sécurité | profils `readonly/supervised/full`, approbations ; sandbox OS absente du build publié ; 3 avis récents (shell, workspace, plugins) | pas de shell ; approbations ; ~25 avis dont RCE/XSS critiques en 2026 ; **télémétrie PostHog active par défaut** | bwrap, SSRF stricte, `restrictToWorkspace` ; 8 avis dont 2 critiques ; pas d'approbation par outil |

## 0. Corrections du survey du 2026-12-16

| Affirmation du 16/12 | Verdict | Source |
|---|---|---|
| ZeroClaw « < 5 Mo de RAM » | ❌ **Faux** : aucune source primaire ; binaire x86_64 ~59 MiB + ~4,7 MiB d'hôte WASM ; manifeste k8s 64Mi requis / 512Mi limite ; fuite RSS ouverte | `docs/book/src/philosophy/minimal.md`, `deploy-k8s/`, issue #8642 |
| ZeroClaw « TTS Piper » | ❌ **Trompeur** : le fournisseur `piper` parle l'API OpenAI `/v1/audio/speech`, pas le serveur HTTP natif de Piper (#13472) | `crates/zeroclaw-providers/src/tts.rs` |
| ZeroClaw « Agenda/Drive via MCP » | ⚠️ Incomplet : outil natif `google_workspace`, mais il appelle la CLI `gws` absente de l'image | `crates/zeroclaw-tools/src/google_workspace.rs` |
| ZeroClaw « sandbox Landlock/Bubblewrap » | ⚠️ Trompeur : options de compilation absentes du build publié ; `auto` → Firejail sinon `none` | `docs/book/src/security/sandboxing.md` |
| ZeroClaw `supervised`, `mcp_bundles` refus par défaut, schéma v4, guide Hermes, versions/étoiles | ✅ Confirmés | `security/autonomy.md`, `tools/mcp.md`, `getting-started/switch-from-hermes.md` |
| AnythingLLM « Whisper local en processus enfant depuis la 1.20 » | ⚠️ Arrivé en **1.21.0** (PR #7417) | releases |
| AnythingLLM « TTS Kokoro et Piper » pour Telegram | ❌ Piper est **dans le navigateur** (WASM) ; côté serveur : openai, elevenlabs, generic-openai, kokoro | `server/utils/TextToSpeech/index.js` |
| AnythingLLM « livraison TG des tâches planifiées non vérifiée » | ❌ Vérifié : **pas** de livraison Telegram (UI + push navigateur) | `server/jobs/helpers/scheduled-job-helper.js` |
| AnythingLLM « Google via MCP » | ❌ Gmail et Agenda sont des **compétences natives** (Apps Script) depuis v1.12.1 | docs `/agent/usage/gmail-agent` |
| AnythingLLM `voice_response_mode`, MCP timeout, SearXNG, ~129/57 Mo, v1.21.0, 69k ★ | ✅ Confirmés (mémoire = chiffres du projet, PR #7419) | `server/utils/telegramBot/index.js` |
| nanobot « une release par semaine » | ⚠️ Plutôt 1-2 semaines, avec des trous de 2 mois en 2026 | releases |
| nanobot STT Groq par défaut, pas de TTS, ~149 Mio, presets MCP Google, Dream, bwrap, SSRF, `allowFrom`, v0.5.1, 50,8k ★ | ✅ Confirmés | `docs/configuration.md`, `docs/memory.md` |
| « HA MCP = OAuth/PKCE seulement, jetons longue durée non documentés » | ⚠️ **À nuancer** : la doc HA ne présente que l'OAuth (avec *Client ID Metadata Documents*, pas d'enregistrement dynamique RFC 7591), mais les vues `/api/mcp` sont des `HomeAssistantView` sans `requires_auth = False`, donc l'auth Bearer standard de HA s'applique et **un jeton longue durée devrait être accepté** [NV] | [doc HA](https://www.home-assistant.io/integrations/mcp_server/), [`mcp_server/http.py`](https://github.com/home-assistant/core/blob/dev/homeassistant/components/mcp_server/http.py) |

Conséquence de la dernière ligne : le blocage « pas d'OAuth MCP » de ZeroClaw et d'AnythingLLM
n'est probablement **pas** rédhibitoire pour HA ; il le reste pour d'autres serveurs MCP OAuth-only.
Et même si la PR OAuth de ZeroClaw (#12449) fusionne, elle vise l'enregistrement dynamique, que HA
ne propose pas : l'OAuth natif HA ne marcherait pas mieux. nanobot est le seul à implémenter le mode
CIMD (`oauthClientMetadataUrl`, #7103, 09/12) attendu par HA.

## 1. Fonctionnalités

### ZeroClaw
- **Agent** : démon `zeroclaw daemon`, multi-agents (`agents.<alias>`), sous-agents (`spawn_subagent`, `delegate`), moteur SOP (déclencheurs cron, webhook, MQTT, calendrier, git). Heartbeat désactivé par défaut.
- **Outils natifs** ([`tools/overview.md`](https://github.com/zeroclaw-labs/zeroclaw/blob/master/docs/book/src/tools/overview.md)) : `shell`, fichiers, `http_request` (allowlist de domaines), `web_search_tool`, `web_fetch`, `browser` (opt-in `[browser] automation_enabled`), `memory_recall`/`memory_store`, `ask_user`, `cron_*`, `knowledge`, `read_image`.
- **Recherche** : `[web_search] search_provider` = duckduckgo (défaut), brave, tavily, **searxng** (`searxng_instance_url`, `searxng_tls_ca_cert_path`), jina, firecrawl… Pas de mode « réponse citée » : la qualité des citations dépend du prompt. Issue #5316 (finir la config SearXNG) ouverte.
- **Mémoire** : `memory.backend` = sqlite (défaut) / postgres / qdrant / markdown / lucid ; `embedding_provider = "none"` par défaut ; `consolidation_extract_facts` **désactivé** par défaut → aucun appel LLM en tâche de fond. Fichiers `SOUL.md`, `USER.md`, `MEMORY.md`.
- **Cron** : `zeroclaw cron add` ou jobs déclaratifs ; `delivery.mode = "announce"`, `channel = "telegram.<alias>"` pousse le résultat sur Telegram (`crates/zeroclaw-config/src/schema.rs`, `DeliveryConfigDecl`). Les crons respectent le profil de risque : tout ce qui demanderait approbation est **refusé** → profil dédié aux crons.
- **Voix** ([`channels/voice.md`](https://github.com/zeroclaw-labs/zeroclaw/blob/master/docs/book/src/channels/voice.md), [`providers/transcription.md`](https://github.com/zeroclaw-labs/zeroclaw/blob/master/docs/book/src/providers/transcription.md)) : `[transcription] enabled = true` puis `agents.<a>.transcription_provider` ∈ groq, openai, deepgram, assemblyai, google, `local_whisper`, `custom` (`uri`, `bearer_token` ; multipart `file` → `{text}`). TTS `providers.tts.<type>.<alias>` (openai avec `uri` surchargeable → Kokoro-FastAPI, elevenlabs, google, edge, piper-en-API-OpenAI), choisi par `tts_provider`.
- **Telegram** ([`channels/telegram.md`](https://github.com/zeroclaw-labs/zeroclaw/blob/master/docs/book/src/channels/telegram.md)) : long polling ; notes vocales transcrites ; réponse vocale par peer group `output_modality = "voice"` ou `"mirror"`, envoyée en `sendVoice` (bulle) si le TTS rend de l'opus/ogg (`telegram.rs`) ; groupes et topics (`trusted_groups`, `mention_only`, `per_user_session`) ; `/model` avec sélecteur inline ; approbations par boutons inline ; streaming par brouillons (`draft_update_interval_ms`).
  - Bugs ouverts : **#10863 (S1)** une note vocale rejetée de façon persistante (413 du STT) peut bloquer les messages suivants ; **#10626** le TTS lit le Markdown et les emoji (constaté avec Kokoro).
- **Multimodal** : images (`read_image`, `tool_result_image_policy`).

### AnythingLLM
- **Chat + RAG par workspace** : embedder `native` (`Xenova/all-MiniLM-L6-v2`, CPU dans le conteneur), LanceDB intégré (pgvector, Qdrant en option), `/proof` pour voir les documents cités.
- **Agent** : mode « Automatic » (tool calls natifs sans `@agent`), Agent Flows sans code. Outils (`server/utils/agents/aibitat/plugins`) : recherche web, scraping, fichiers locaux, création pdf/docx/xlsx/pptx, SQL, **gmail, google-calendar**, outlook, graphiques, résumé, mémoires, tâches planifiées, images, question à l'utilisateur. **Pas de shell.**
- **Recherche** : 18 moteurs dont `searxng-engine` (`AGENT_SEARXNG_API_URL`), duckduckgo, tavily, brave… Défaut **You.com** (cloud) depuis 1.16.2. UX de citations web non documentée ([doc](https://docs.anythingllm.com)).
- **Mémoire** : 20 mémoires par workspace + 5 globales injectées dans le prompt ; extraction auto désactivée par défaut (sinon LLM en tâche de fond ; intervalle 3 h dans la doc mais `15m` dans `docker/.env.example`).
- **Tâches planifiées** (≥ 1.13) : cron, outils autorisés au choix, `SCHEDULED_JOB_MAX_CONCURRENT=1`, `SCHEDULED_JOB_TIMEOUT_MS=300000`. Résultats : historique UI + push navigateur (HTTPS requis). **Pas de Telegram.**
- **Voix** : `WHISPER_PROVIDER` = local (whisper-small intégré) | openai | generic-openai (`WHISPER_GENERIC_OPEN_AI_BASE_URL` → speaches). TTS serveur : `TTS_PROVIDER=kokoro` (`TTS_KOKORO_ENDPOINT`, `TTS_KOKORO_VOICE_MODEL`), openai, generic-openai, elevenlabs.
- **Telegram** (≥ 1.11.2, [doc](https://docs.anythingllm.com/channels/telegram)) : texte, photos (vision), notes vocales, documents ; `/switch /new /history /status /reset /proof /model /help` ; `@agent` ; approbations par boutons (`TOOL_CALL_APPROVAL_TIMEOUT_MS`) ; `voice_response_mode` = `text_only` (défaut) / `mirror` / `always_voice`, réponse en `sendAudio` (fichier audio, pas bulle). Long polling, **un seul bot, aucun envoi spontané**. Groupes : question ouverte (#6949).

### nanobot
- **Agent** : passerelle unique `nanobot gateway` (UI web, terminal, canaux), sous-agents natifs (`agents.defaults.maxConcurrentSubagents`, 4 par défaut), mode `/goal`.
- **Outils** : fichiers, shell (`exec`, sessions tmux), `web_search`/`web_fetch`, images, automatisations, `apply_patch`. Pas de navigateur intégré (presets MCP Browserbase/Firecrawl).
- **Recherche** ([guide](https://github.com/HKUDS/nanobot/blob/main/docs/guides/configure-web-search.md)) : DDG par défaut, `maxResults` 1-10 ; brave, tavily, jina, kagi, exa, serper, **searxng** (`baseUrl` ou `SEARXNG_BASE_URL`)… Sans clé/URL, **bascule silencieuse sur DDG** (`agent/tools/web.py`). `fetch.useJinaReader` = `true` par défaut : les URL lues partent chez Jina → mettre `false`.
- **Mémoire** ([`docs/memory.md`](https://github.com/HKUDS/nanobot/blob/main/docs/memory.md)) : Markdown, sans vecteurs ni RAG documentaire. `SOUL.md`, `USER.md`, `memory/MEMORY.md` injectés à chaque tour ; `memory/wiki/` à la demande ; résumés dans `memory/history.jsonl` ; « Dream » réécrit la mémoire **toutes les 2 h par défaut** (LLM), versionné Git (`/dream-log`, `/dream-restore`). Mémoire commune à tous les chats.
- **Automatisations** ([`docs/automations.md`](https://github.com/HKUDS/nanobot/blob/main/docs/automations.md)) : création en langage naturel, date unique / intervalle / cron avec fuseau IANA, réponse **dans le chat d'origine** (Telegram compris), historique vide à chaque exécution ; déclencheurs locaux `nanobot trigger trg_xxx "msg"`.
- **Voix** : transcription seule (`transcription.provider` = groq par défaut, `whisper-large-v3` ; openai, openrouter, assemblyai…, `api_base` par fournisseur). **Pas de TTS** (#4010, #7217). Le canal Telegram sait envoyer un `.ogg` en bulle (`send_voice`) : un MCP TTS produisant un ogg serait un contournement [NV].
- **Telegram** : polling (ou webhook HTTPS), `allowFrom` / appairage, `groupPolicy` = `mention` par défaut, `streaming: true` (édition en direct), `inlineKeyboards` faux par défaut, `richMessages`.
- **Multimodal** : images, PDF, Office, vidéo ≤ 20 MiB (non analysée) ; bug #7365 (blocs `image_url` dans les messages d'outil vers endpoints OpenAI-compatibles).

## 2. Extensibilité

| | ZeroClaw | AnythingLLM | nanobot |
|---|---|---|---|
| Transports MCP | stdio, `http` (Streamable, `Mcp-Session-Id`), `sse` (HTTPS imposé) | stdio, `sse` (défaut si `type` omis), `streamable`, `http` ; outils seulement | stdio, `sse`, `streamableHttp` |
| Auth MCP | en-têtes statiques chiffrés ; OAuth = PR #12449 (DCR) | en-têtes statiques (`requestInit.headers`) | en-têtes ou `auth: "oauth"` (DCR ou `oauthClientMetadataUrl`), jetons dans `auth/mcp.json`, bouton **Connect** de l'UI |
| Portée | **par agent** via `mcp_bundles` (refus par défaut), `allowed_tools`/`excluded_tools`/`deny_all_tools`, `tool_filter_groups` | globale à l'instance (#3855) ; `anythingllm.suppressedTools`, reranker 15 outils | globale ; `enabledTools` par serveur |
| Préambule MCP | `mcp.deferred_loading` (noms seuls + `tool_search`) | schémas filtrés par reranker | découverte différée `tool_search`/`call_tool` (v0.5.0, #6824) |
| Timeouts | `tool_timeout_secs` (≤ 600) | `anythingllm.timeout` (60 s) | `toolTimeout` (30 s) |
| Bugs MCP ouverts | #12767 : panne passagère au démarrage = serveur perdu | démarrage paresseux (page Skills ou 1er `@agent`) | #5138 arrêt des serveurs stdio |
| Skills / plugins | `skills/<name>/`, bundles `shared/skills/`, skills Python ; plugins **WASM** (WIT) pour outils/canaux/mémoire | compétences Node (`plugin.json` + `handler.js`), Community Hub | Agent Skills `SKILL.md` (`.agents/skills/`), points d'entrée Python `nanobot.tools`, paquets de canaux |
| API exposée | gateway : `POST /webhook` (SSE), WebSocket chat, JSON Patch de config, OpenRPC, A2A ([`gateway/api.md`](https://github.com/zeroclaw-labs/zeroclaw/blob/master/docs/book/src/gateway/api.md)) | REST `/api/v1` + Swagger `/api/docs`, endpoint OpenAI-compatible, `/v1/mcp-servers`, clés à portée (1.21) | WebSocket (`docs/websocket.md`), SDK Python `nanobot-ai`, ACP ; **API REST `nanobot serve` retirée en v0.4.2** |
| Webhooks entrants | ✅ | ❌ | ❌ (déclencheurs locaux seulement) |

Sources : [`tools/mcp.md`](https://github.com/zeroclaw-labs/zeroclaw/blob/master/docs/book/src/tools/mcp.md), [PR #12449](https://github.com/zeroclaw-labs/zeroclaw/pull/12449), `server/utils/MCP/hypervisor/index.js` (AnythingLLM), [nanobot configuration.md#mcp](https://github.com/HKUDS/nanobot/blob/main/docs/configuration.md#mcp-model-context-protocol), [nanobot mcp-presets.md](https://github.com/HKUDS/nanobot/blob/main/docs/mcp-presets.md).

## 3. Interface web

- **ZeroClaw** : chat, navigation mémoire, édition de config (badge 💉 si une valeur est surchargée par l'environnement), crons, inspection des outils, contrôles vocaux depuis v0.9.1. Auth : code d'appairage → jeton bearer `zc_…` (`gateway.require_pairing = true` dans l'image) ; depuis v0.9.0 **OIDC** optionnel (`[gateway.dashboard_sign_in] oidc = [...]`, PKCE, cookie HttpOnly, multi-utilisateurs). **Pas d'auth par en-tête** (`X-Forwarded-User` ignoré) → derrière oauth2-proxy, double barrière ; `trust_forwarded_headers` à activer ([`security/authentication.md`](https://github.com/zeroclaw-labs/zeroclaw/blob/master/docs/book/src/security/authentication.md)). PWA non documentée ; client terminal `zerocode` (WSS).
- **AnythingLLM** : l'interface la plus complète (chat, gestion documentaire, réglages LLM/voix/agents/MCP/canaux, journaux, exports), PWA. Auth : mono-utilisateur avec mot de passe (`AUTH_TOKEN` + `JWT_SECRET`) ou multi-utilisateur à rôles (irréversible ; **Telegram, tâches planifiées, Gmail et Agenda ne marchent qu'en mono-utilisateur**). « Simple SSO » = jeton à usage unique via `GET /api/v1/users/{id}/issue-auth-token`, pas d'OIDC ni d'auth par en-tête ([doc sécurité](https://docs.anythingllm.com/features/security-and-access)).
- **nanobot** : chats multiples, espace à 4 volets, diffs, Automations, Apps/MCP, réglages, approbation d'appairage, PWA (guide `ios-pwa-status-bar.md`). Mono-utilisateur. Écoute sur `0.0.0.0` refusée sans `tokenIssueSecret` ou `token`. **`trustedProxyAuth`** : `trustedPeerCidrs` (IP du proxy, `0.0.0.0/0` refusé) + `assertionHeader` (ex. `X-Auth-Request-User`) → s'intègre directement derrière oauth2-proxy ([`docs/websocket.md`](https://github.com/HKUDS/nanobot/blob/main/docs/websocket.md)). Ports 8765 (UI/WS), 18790 (`/health`).

Captures d'écran : non examinées.

## 4. Déploiement

| | ZeroClaw | AnythingLLM | nanobot |
|---|---|---|---|
| Image | `ghcr.io/zeroclaw-labs/zeroclaw:latest` (distroless, sans shell), `:vX.Y.Z`, `:debian` ; amd64/arm64 ; uid 65534 | `mintplexlabs/anythingllm:1.21.0`, ubuntu noble + Node 24, amd64/arm64, **~1,15 Go compressés** ; uid 1000 ; variante `:pg` | **aucune officielle** (Docker Hub non maintenu par le projet, `docs/deployment.md`) ; Dockerfile `uv:python3.12-bookworm-slim` + étape node:24, `--build-arg NANOBOT_CHANNELS=telegram`, uid 1000, bwrap inclus |
| Taille image | [NV] (API packages refusée) | 1 155 Mo (amd64) | [NV] |
| Port | 42617 | 3001 | 8765 + 18790 |
| État persistant | `/zeroclaw-data` (config `/zeroclaw-data/.zeroclaw/config.toml`) | `/app/server/storage` (SQLite Prisma 7, LanceDB, documents, `plugins/`) + `/app/server/.env` | `/home/nanobot/.nanobot` (`config.json`, `workspace/`, SQLite, `auth/`) |
| Services externes | aucun | aucun (Chromium embarqué : `--cap-add SYS_ADMIN` ou `ANYTHINGLLM_CHROMIUM_ARGS="--no-sandbox,--disable-setuid-sandbox"`) | aucun |
| k8s officiel | `deploy-k8s/` (OpenShift Route, ConfigMap `config.toml` en lecture seule, Secret, emptyDir à remplacer par PVC) | chart Helm dans le dépôt `cloud-deployments/helm/charts/anythingllm` (non publié, PVC 8 Gi, `Recreate`, `envFrom`) + `cloud-deployments/k8/manifest.yaml` | ❌ (docker-compose : limite 1 Go / 1 CPU, réserve 256 Mo / 0,25 CPU ; `render.yaml`) |
| RAM annoncée | aucun chiffre primaire ; manifeste 64Mi/512Mi ; fuite #8642 | ~129 Mo serveur + ~57 Mo collecteur au repos (PR #7419) | ~149 MiB pour 8 sessions (README) |
| Montées de version | `zeroclaw config migrate` ; breaking changes listés à chaque release | migrations Prisma au démarrage | breaking changes presque à chaque version (JSONL→SQLite en 0.4.0, `apiType`→`api`, `serve` retiré) ; rollback = sauvegarde à froid |

Le binaire Rust de ZeroClaw est présenté comme léger, mais **aucune** des trois empreintes n'est
mesurée de façon indépendante.

## 5. Configuration

- **ZeroClaw** : TOML ; surcharge par variables `ZEROCLAW_<chemin__double_underscore>` (ex. `ZEROCLAW_channels__telegram__home__bot_token`), jamais écrites sur disque, nom inconnu = refus de démarrer ([`reference/env-vars.md`](https://github.com/zeroclaw-labs/zeroclaw/blob/master/docs/book/src/reference/env-vars.md)). **Le meilleur pour GitOps** : ConfigMap + Sealed Secrets en env. Piège : `/bind` Telegram et l'UI écrivent dans `config.toml` → en lecture seule, pré-déclarer `[peer_groups.x] external_peers = ["<id>"]`.
  - LLM local ([`providers/custom.md`](https://github.com/zeroclaw-labs/zeroclaw/blob/master/docs/book/src/providers/custom.md)) : `[providers.models.llamacpp.<a>]` ou `custom.<a>` avec `uri`, `model` ; **`native_tools = true` obligatoire** (sinon outils décrits en XML dans le prompt) ; `think`, `chat_template_kwargs`.
  - `runtime_profiles.<p>` : `parallel_tools = false` par défaut, `max_tool_iterations` (10), `max_history_messages` (50), `max_context_tokens` (32 000 par défaut → à monter), `compact_context`, `max_system_prompt_chars` (0 = illimité).
  - Préambule ([`tools/choosing-a-tool-set.md`](https://github.com/zeroclaw-labs/zeroclaw/blob/master/docs/book/src/tools/choosing-a-tool-set.md)) : 43 outils = 11 887 tokens fixes ; `[tools] optional = []` → 11 outils, 2 902 tokens (+ MCP).
  - Couper le streaming : `stream_mode` par canal / `draft_update_interval_ms` [NV pour la clé exacte].
- **AnythingLLM** : variables d'environnement + UI qui réécrit `.env` (priorité env vs `.env` [NV]) ; MCP dans `STORAGE_DIR/plugins/anythingllm_mcp_servers.json`, réécrit par l'UI. GitOps médiocre (copie depuis ConfigMap au démarrage, à tester).
  - LLM : `LLM_PROVIDER='generic-openai'`, `GENERIC_OPEN_AI_BASE_PATH`, `GENERIC_OPEN_AI_MODEL_PREF`, `GENERIC_OPEN_AI_API_KEY`, `GENERIC_OPEN_AI_MODEL_TOKEN_LIMIT`, `GENERIC_OPEN_AI_MAX_TOKENS`, `GENERIC_OPEN_AI_CUSTOM_HEADERS` ; streaming off : `GENERIC_OPENAI_STREAMING_DISABLED="true"` (sans underscore dans `OPENAI`) ; tool calls natifs par défaut, repli « UnTooled » `PROVIDER_DISABLE_NATIVE_TOOL_CALLING="generic-openai"` ; `AGENT_MAX_TOOL_CALLS=10` ; parallélisme non réglable.
  - **Issue #7680 (ouverte 15/12)** : préfixe de prompt instable (`{datetime}`, RAG dans le message système, historique glissant, outils re-triés) → KV cache llama.cpp raté à chaque tour. Atténuation : retirer `{datetime}`, `AGENT_SKILL_RERANKER_ENABLED=false`. Point dur pour un slot unique.
- **nanobot** : `config.json` unique (camelCase), réécrit par l'UI ; `${VAR}` résolu en mémoire (compatible Sealed Secrets) ; pas de surcharge générique `NANOBOT_*` (seulement `NANOBOT_MAX_CONCURRENT_REQUESTS`, `NANOBOT_STREAM_IDLE_TIMEOUT_S`, `NANOBOT_OPENAI_COMPAT_TIMEOUT_S`, `NANOBOT_WEB_TOKEN`). GitOps moyen (initContainer qui copie un ConfigMap vers le PVC [NV]).
  - LLM : `providers.custom.apiBase`, `modelPresets.<nom>.{provider, model, contextWindowTokens}`, `agents.defaults.modelPreset` ; `extraBody` accepte `"parallel_tool_calls": false` et `chat_template_kwargs` (testé dans `tests/providers/test_extra_body_config.py`) ; `thinkingStyle: "enable_thinking"`. Streaming vers le modèle non désactivable (seulement par canal).
  - Préambule : gabarits courts (identity ~1 Ko, tool_contract 1,3 Ko, SOUL/USER/AGENTS < 1 Ko chacun) + schémas MCP différés ; total avec outils intégrés [NV].
  - **À couper pour le slot unique** : `agents.defaults.dream.enabled: false`, `idleCompactAfterMinutes: 0`, `maxConcurrentSubagents: 1`, `NANOBOT_MAX_CONCURRENT_REQUESTS=1` ; titres de topics = appel LLM non désactivable (sauf `telegram.autoTopicTitle`, faux par défaut).

## 6. Sécurité

- **ZeroClaw** ([`security/autonomy.md`](https://github.com/zeroclaw-labs/zeroclaw/blob/master/docs/book/src/security/autonomy.md)) : profils `readonly` / `supervised` (défaut) / `full`, `auto_approve`, `always_ask`, `excluded_tools` (aussi par canal), `approval_route`, refus après 120 s. Telegram : allowlist par peer groups (ID numériques), `"*"` déconseillé. SSRF, secrets chiffrés au repos, reçus d'appels signés. **Sandbox OS absente de l'image publiée.** Avis : [GHSA-cmrm-r89p-x8pf](https://github.com/zeroclaw-labs/zeroclaw/security/advisories) (élevé, 10/12, contournement allowlist shell), GHSA-c465-588p-7gpc (moyen, 03/12, sortie de workspace), GHSA-93f6-34w8-5g98 (élevé, 05/09, plugins). La doc admet que crons/SOP tournent sous le compte du démon et peuvent modifier `config.toml`. Télémétrie : rien trouvé (Prometheus/OTel opt-in) — absence non prouvée formellement.
- **AnythingLLM** : pas de shell ; approbations des outils d'écriture (carte éditable pour mail), `AGENT_AUTO_APPROVED_SKILLS` ; fichiers limités à un répertoire, pas de sandbox. Telegram : un inconnu reçoit un code à 6 chiffres à valider dans l'UI (`approved_users`). Pas de défense anti-injection dédiée. ~25 [avis](https://github.com/Mintplex-Labs/anything-llm/security/advisories), tous corrigés, dont en 2026 : XSS→RCE via réponse LLM streamée (CVE-2026-32626, critique), RCE par argument ripgrep (CVE-2026-48116), SQLi sql-agent (CVE-2026-32628), CORS (CVE-2026-32617), fuite de clé (CVE-2026-24477), 3 avis en septembre. **Télémétrie PostHog activée par défaut** → `DISABLE_TELEMETRY="true"` ; `/api/utils/metrics` sans auth → `DISABLE_METRICS_ENDPOINT="true"`.
- **nanobot** : `tools.restrictToWorkspace`, `tools.exec.sandbox: "bwrap"` (pas de repli hors sandbox, réseau ouvert), `exec.denyPatterns`/`allowPatterns` ; **pas d'approbation humaine par outil** documentée. SSRF stricte (loopback, RFC1918, CGNAT/Tailscale) sur `web_fetch` et MCP HTTP → `tools.ssrfWhitelist: ["192.168.88.201/32", …]` pour HA/txtai. Injection : un simple gabarit `_snippets/untrusted_content.md`. 8 [avis](https://github.com/HKUDS/nanobot/security/advisories) : 2 critiques (contournement `is_allowed` par `|` en 03/2026 ; SSRF WebFetch en 09/2026), puis élevés (injection via relevé e-mail, WebSocket, sortie de sandbox par choix de shell et workspace hors périmètre le 08/11). Pas de télémétrie documentée ; la vraie fuite par défaut est Jina Reader.

## 7. Maturité

| | ZeroClaw | AnythingLLM | nanobot |
|---|---|---|---|
| Âge | créé 13/02/2026 | 2023 | créé 01/02/2026 |
| Communauté | 33,8k ★, 5,1k forks, 529 contributeurs (77 sur la v0.9.1) | 69,4k ★, ~324 contributeurs | 50,8k ★, 8,8k forks |
| Bus factor | large | **1** (timothycarambat 2 265 commits, suivant 542) | **≈ 2** (2 326 et 1 957 commits, suivant 47) ; PR réservées aux collaborateurs |
| Releases 3 mois | v0.8.6 (18/10), v0.8.7 (27/10), v0.9.0 (12/11), v0.9.1 (13/12) | 1.18 → 1.21.0 (11/12) | 28/10, 06/11, 21/11, 07/12 (0.5.0), 14/12 (0.5.1) |
| Issues (30 j) | 173 créées / 161 fermées, stock lourd (772) | 623 créées depuis 18/09, 574 fermées | 153 créées depuis 18/11, 97 fermées |
| Docs | mdBook très dense (ADR, profils, bundles) : précise mais complexe | riche, quelques pages maigres | ~12 000 lignes, à jour mais touffue |
| Bugs ouverts notables | #10863 (voix bloquante S1), #8642 (RSS), #12767 (MCP au démarrage) | #7680 (cache KV), #6949, #3855 | #7084 (contexte qui fuit entre chats), #7100, #7311, #5138 |

## 8. Adéquation avec la stack

| Besoin | ZeroClaw | AnythingLLM | nanobot |
|---|---|---|---|
| Perplexity (SearXNG, cité) | ⚠️ SearXNG natif, citations au prompt | ⚠️ SearXNG natif, citations non documentées | ✅ SearXNG natif, citations dans l'UI (TG [NV]) |
| Voix in/out | ✅ speaches + Kokoro en bulle (bugs #10863, #10626) | ✅/⚠️ whisper + Kokoro, en fichier audio | ⚠️ entrée seule |
| Telegram | ✅ allowlist ID, approbations, push | ⚠️ entrée complète, pas de push, mono-utilisateur | ✅ allowlist, push des automatisations |
| MCP + HA | ⚠️ HA via jeton longue durée [NV], txtai OK | ⚠️ idem, txtai/Miniflux OK | ✅/⚠️ OAuth CIMD compatible HA sur le papier [NV], `ssrfWhitelist` requis |
| Veille avec mémoire | ✅ crons → TG, mémoire SQLite ; interroger Miniflux/txtai | ⚠️ pas de livraison TG → garder Dkron | ✅/⚠️ automatisations → TG ; Dream à couper |
| Léger | ⚠️ Rust, sans dépendance, mais non mesuré + fuite RSS | ⚠️ ~190 Mo au repos mais image 1,15 Go | ✅/⚠️ ~149 MiB annoncés, image à construire |
| Gmail / Agenda | ⚠️ `gws` CLI (image custom) ou IMAP | ✅ Apps Script natif, écriture sous approbation | ⚠️ preset workspace-mcp (app OAuth GCP) |

**Pièces réutilisées (communes aux trois)** : llama-swap `current` (ajouter le nom d'hôte appelant à
`STRATA_ALLOWED_HOSTS`), app `searxng` réactivée en ClusterIP, speaches (ou passerelle HTTP devant
`wyoming-whisper`, Wyoming n'étant pas HTTP), `kokoro-tts` réactivée (API OpenAI), txtai (MCP SSE),
`miniflux-mcp`, HA `/api/mcp`, Sealed Secrets, Ingress LAN-only + oauth2-proxy, aucun Ingress
public (Telegram en long polling). La veille Dkron reste en place.

Esquisses :
- **ZeroClaw** : pod + PVC `/zeroclaw-data`, `config.toml` en ConfigMap, secrets `ZEROCLAW_*` ; fournisseur `llamacpp` `native_tools = true`, `[tools] optional = []`, `max_context_tokens` relevé ; `[web_search] search_provider = "searxng"` ; `[transcription]` custom → speaches ; TTS openai `uri` → kokoro ; agent Telegram en `supervised` sans `shell` ; profil `readonly` pour les crons ; MCP txtai (sse), miniflux (stdio), HA (http + `Authorization: Bearer`).
- **AnythingLLM** : chart Helm du dépôt (source git), PVC, `envFrom` SealedSecret, mono-utilisateur + mot de passe ; `generic-openai`, `AGENT_SEARXNG_API_URL`, `TTS_PROVIDER=kokoro` + `mirror` ; durcissement `DISABLE_TELEMETRY`, `DISABLE_METRICS_ENDPOINT`, `DISABLE_SWAGGER_DOCS`, `AGENT_SKILL_RERANKER_ENABLED=false`, `{datetime}` retiré.
- **nanobot** : image `localhost:32000/nanobot` construite, PVC `/home/nanobot/.nanobot`, `trustedProxyAuth` (Traefik .250/32 + `X-Auth-Request-User`) ; `providers.custom.apiBase` + `extraBody.parallel_tool_calls: false` ; Dream off, `idleCompactAfterMinutes: 0`, `maxConcurrentSubagents: 1`, `NANOBOT_MAX_CONCURRENT_REQUESTS=1`, `useJinaReader: false`, `ssrfWhitelist` en /32.

## Ce qui reste à vérifier en test

1. **Taille réelle du préambule** avec Qwen4 pour chacun (tokens du 1er prompt dans les logs llama-swap), et taux de réutilisation du cache KV d'un tour à l'autre (AnythingLLM #7680).
2. **HA `/api/mcp` avec un jeton longue durée** en `Authorization: Bearer` (ZeroClaw, AnythingLLM) et l'OAuth CIMD de nanobot face à l'IndieAuth de HA (le `client_id` doit être une URL de même domaine que le callback).
3. **Boucle vocale** : note vocale FR → speaches/whisper-small → réponse Kokoro ; bulle (`sendVoice`) contre fichier (`sendAudio`) ; lecture du Markdown (#10626) ; note trop longue → blocage (#10863).
4. **Qualité des citations** SearXNG sur Telegram (liens réels, pas inventés).
5. **RAM réelle** au repos et en charge (Beszel / `kubectl top`), surtout la fuite RSS ZeroClaw (#8642) et Chromium/embeddings d'AnythingLLM.
6. Les tâches planifiées respectent-elles le slot unique (pas d'appel concurrent pendant un échange) ?
7. GitOps : config en lecture seule (ZeroClaw ConfigMap ; copie init pour AnythingLLM/nanobot) sans casser l'UI.
8. Transcription française du whisper-small intégré d'AnythingLLM.
9. Taille des images ZeroClaw et nanobot.

## Recommandation

**Essayer ZeroClaw en premier.** C'est le seul des trois qui coche à la fois la réponse vocale en bulle
Telegram, la livraison des crons sur Telegram, une portée MCP par agent avec refus par défaut, une
config TOML + variables d'environnement directement compatible GitOps, aucun LLM en tâche de fond par
défaut, et un préambule **réglable et chiffré** (2,9k tokens en jeu minimal), ce qui compte le plus
avec un slot unique. Ses risques : pré-1.0 (breaking changes mensuels → épingler la version, Renovate
en revue manuelle), bugs vocaux ouverts (#10863, #10626), avis récents sur le shell (couper `shell`
côté Telegram), RAM non chiffrée, pas d'OAuth MCP.

**nanobot en second** si HA en OAuth ou l'interface web derrière oauth2-proxy (auth par en-tête)
priment, ou si ZeroClaw s'avère trop touffu. À accepter : pas de voix sortante, image à construire,
Dream à couper, bus factor de 2.

**AnythingLLM seulement si** le besoin n°1 devient « Gmail/Agenda + RAG documentaire dans une belle
UI » : c'est le seul avec Google natif sans GCP, mais il ne pousse rien sur Telegram, son image pèse
1,15 Go, il a la télémétrie active par défaut et un historique de CVE critiques, et le cache KV raté
à chaque tour pénalise le slot unique.

### Protocole d'essai d'une heure (ZeroClaw, hors cluster)

Pré-requis : ajouter le nom d'appel utilisé à `STRATA_ALLOWED_HOSTS` ; un bot Telegram de test ;
speaches et Kokoro joignables (ou STT/TTS désactivés pour la 1re passe) ; éviter 6h40-8h et 20h.

| Min | Étape | Mesure / critère |
|---|---|---|
| 0-10 | `podman run` de `ghcr.io/zeroclaw-labs/zeroclaw:v0.9.1` avec un volume `/zeroclaw-data` et un `config.toml` minimal : fournisseur `llamacpp` (`uri` llama-swap, `model = "current"`, `native_tools = true`), `[tools] optional = []`, `max_context_tokens` ≥ 64000, agent `supervised` sans `shell`, `[web_search]` searxng | démarre ; RSS au repos (`podman stats`) |
| 10-20 | Message « bonjour » depuis l'UI puis Telegram (peer pré-déclaré) | tokens du 1er prompt dans les logs llama-swap (cible < 15k) ; latence |
| 20-30 | Recherche citée : « dernières nouvelles de X, avec sources » | nombre d'appels d'outils, liens réels vérifiés |
| 30-40 | MCP : txtai (sse) « ai-je déjà lu sur Y ? » ; HA `/api/mcp` avec jeton longue durée, « quelle est la température du salon ? » | réussite, 401 éventuel |
| 40-50 | Note vocale FR de 10 s, `output_modality = "mirror"` ; puis une note de 3 min | transcription correcte, bulle vocale, pas de blocage (#10863) |
| 50-60 | `zeroclaw cron add` d'une tâche dans 2 min avec `delivery.mode = "announce"` vers Telegram ; relevé final de RSS | message reçu ; RSS après la session |

Critère de passage : 5/5 scénarios réussis, préambule < 15k tokens, RSS < 300 Mo, aucun appel LLM
concurrent observé. Sinon, rejouer le même protocole avec nanobot (sans l'étape TTS).

## Sources

ZeroClaw — https://github.com/zeroclaw-labs/zeroclaw (branche `master`) :
- `docs/book/src/` : `channels/telegram.md`, `channels/voice.md`, `channels/email.md`, `providers/transcription.md`, `providers/custom.md`, `tools/mcp.md`, `tools/overview.md`, `tools/choosing-a-tool-set.md`, `tools/skills.md`, `gateway/api.md`, `security/autonomy.md`, `security/sandboxing.md`, `security/authentication.md`, `setup/container.md`, `reference/env-vars.md`, `philosophy/minimal.md`, `getting-started/switch-from-hermes.md`
- Code : `crates/zeroclaw-channels/src/telegram.rs`, `crates/zeroclaw-providers/src/tts.rs`, `crates/zeroclaw-tools/src/google_workspace.rs`, `crates/zeroclaw-config/src/schema.rs`, `crates/zeroclaw-config/fixtures/v4.toml`, `Dockerfile`, `deploy-k8s/`
- https://github.com/zeroclaw-labs/zeroclaw/security/advisories · issues/PR #12449, #13472, #10863, #10626, #8642, #12767, #5316 · releases v0.8.6 → v0.9.1

AnythingLLM — https://github.com/Mintplex-Labs/anything-llm :
- `docker/.env.example`, `docker/Dockerfile`, `cloud-deployments/helm/charts/anythingllm/values.yaml`, `cloud-deployments/k8/manifest.yaml`, `server/utils/telegramBot/`, `server/utils/MCP/hypervisor/index.js`, `server/utils/TextToSpeech/index.js`, `server/utils/AiProviders/genericOpenAi/index.js`, `server/models/telemetry.js`, `server/jobs/helpers/scheduled-job-helper.js`
- Releases v1.16.2 → v1.21.0 · https://github.com/Mintplex-Labs/anything-llm/security/advisories · issues #7680, #6949, #3855
- https://docs.anythingllm.com : `/channels/telegram`, `/scheduled-jobs/overview`, `/scheduled-jobs/configuration`, `/features/memories`, `/mcp-compatibility/docker`, `/features/security-and-access`, `/configuration`, `/agent/usage/gmail-agent`, `/agent/usage/google-calendar-agent`, `/agent/custom/introduction`
- https://hub.docker.com/r/mintplexlabs/anythingllm/tags

nanobot — https://github.com/HKUDS/nanobot :
- `docs/configuration.md`, `docs/mcp-presets.md`, `docs/memory.md`, `docs/automations.md`, `docs/websocket.md`, `docs/deployment.md`, `docs/architecture.md`, `docs/guides/configure-web-search.md`, `Dockerfile`, `docker-compose.yml`, `pyproject.toml`
- Code : `nanobot/providers/transcription.py`, `nanobot/agent/tools/web.py`, `nanobot/channels/telegram/runtime.py`, `tests/providers/test_extra_body_config.py`
- Releases v0.4.0 → v0.5.1 · https://github.com/HKUDS/nanobot/security/advisories · issues/PR #4010, #7217, #7103, #6824, #7365, #7084, #7100, #7311, #5138, #5256

Home Assistant :
- https://www.home-assistant.io/integrations/mcp_server/ (OAuth 2.0 + PKCE, Client ID Metadata Documents, pas de RFC 7591)
- https://github.com/home-assistant/core/blob/dev/homeassistant/components/mcp_server/http.py (vues `/api/mcp` sans `requires_auth = False`)
