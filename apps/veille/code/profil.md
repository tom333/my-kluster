# Profil — ma stack, par rôle (2026-12-25)

Ce fichier est injecté dans chaque appel LLM de la veille. Il sert à JUGER la pertinence
d'une nouvelle (« ça touche quoi chez moi ? ») et à REPÉRER les alternatives (« qui joue le
même rôle et gagne du terrain ? »). Il ne sert jamais à exclure un sujet : un outil qui
remplace l'un des composants ci-dessous est précisément ce que je veux voir.

## Matériel
- Un PC `pc` : RTX 3060 **12 Go VRAM**, un seul GPU, partagé entre LLM, image, 3D.
- Cluster Kubernetes MicroK8s **single-node** sur ce PC, GitOps ArgoCD, NAS NFS.

## Inférence LLM locale
- Serveur : **llama-swap** (proxy OpenAI-compatible, un modèle à la fois, déchargé après
  30 min) devant le moteur **Strata** (q4-lite). LocalAI retiré le 2026-12-12.
- **Modèle de référence** (unique) : **Qwen4-35B-A3B** (MoE, 3 Md actifs, quant GSQ-RCO
  IQ3_XXS, experts en RAM), 128K de contexte, ~1 800 tok/s d'ingestion, ~110 tok/s de
  génération. Tout nouveau modèle se juge face à lui.
- Moteur concurrent au banc : **llamAmpere** (fork de llama.cpp pour cartes Ampere, pack
  Qwen4 ATX 3,5 bpw). En contexte long (94K) : génération 97 tok/s contre 88 pour Strata,
  lecture plus rapide. Les releases de Strata ET de llamAmpere m'intéressent toutes.
- Banc : Terminal-Bench 4.1 via Harbor avec le harnais pi (15 tâches, 1 h chacune).
- Ce qui ferait changer : meilleur en code + appel d'outils fiable sur 12 Go de VRAM,
  ou un moteur plus rapide que Strata et llamAmpere pour ce modèle (ik_llama, SGLang…).

## Agents et harnais de codage
- Harnais retenu : **pi** (nu, aider, opencode testés au banc) ; **Claude Code** au quotidien ;
  **Paseo** orchestre les agents de code. Critères : comment le harnais pousse
  l'information au modèle, taille du préambule, format d'édition, support des serveurs
  OpenAI-compatibles locaux.

## Data et orchestration
- Orchestrateur : **Dagster** (K8sRunLauncher, DuckLake). Kestra testé puis retiré.
- Données : **DuckDB** / DuckLake, **Polars**, **marimo**, JupyterHub, MLflow, RustFS
  (S3), Qdrant, PostgreSQL. Python outillé par uv et ruff.
- Mémoire sémantique : **txtai** (archive des digests, relue par la veille).

## Veille elle-même
- **Miniflux** (lecteur et état lu/non-lu) + **RSSHub**, planification **Dkron**,
  sortie **Telegram** (mobile et web). Un outil qui ferait mieux ce travail m'intéresse.

## Génération d'assets 3D
- Chaîne : concept 2D (**Klein** via **ComfyUI**) → maillage (**TRELLIS.2**, cible
  15 000 faces) → finition **Blender** (cuisson AO). Le temps se perd dans les reprises
  (géométrie fausse, texture décalée), pas dans le débit. Tout doit tenir en 10 Go de VRAM.

## Jeux
- Moteurs : **Unreal Engine** (jeux récents), **Godot** (jeux passés).

## Auto-hébergement
- Médias : stack ***arr** (Radarr, Sonarr, Prowlarr, Bazarr, Lidarr, recyclarr), Jellyfin.
- Infra : Traefik, cert-manager, Sealed Secrets, oauth2-proxy, CrowdSec, Beszel,
  Renovate, Ansible. Dev : code-server, Termix.
