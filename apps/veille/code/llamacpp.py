"""Watcher moteurs d'inférence : Strata, llamAmpere et llama.cpp (leur amont).

Usage : python3 llamacpp.py [--jours N]
llama.cpp tague chaque commit (b12xxx, ~20 par jour) : le flux RSS brut est illisible.
Ici : releases GitHub depuis le dernier tag vu → préfiltre déterministe par mots-clés
(ce qui touche un backend CUDA, un serveur, Qwen/MoE, le cache KV, les outils…) → UN appel
LLM avec le profil → Telegram. Les releases de Strata (moteur en production) et de llamAmpere
(moteur concurrent au banc) sont toujours rapportées. État : /data/etat/llamacpp.json
(dernier tag par dépôt).
"""

import datetime as dt
import json
import os
import re
import sys

import commun

SENTINELLE = "RIEN_DE_NEUF"
DEPOTS = {
    "llamacpp": "ggml-org/llama.cpp",
    "strata": "Niko1221/Strata",
    "llamampere": "JakeATX/llamAmpere",
}
MOTEURS = ("strata", "llamampere")  # releases toujours rapportées, sans préfiltre
# Dans une note de release de moteur (souvent > 30 000 car.) : les lignes qui nous concernent.
CHEZ_NOUS = re.compile(
    r"qwen|q4.?lite|\bmoe\b|expert|ampere|sm_?86|3060|\b12 ?g[bo]\b", re.I
)
# Ce qui peut toucher un moteur CUDA, le serveur ou Qwen4-35B-A3B (MoE) chez nous.
GARDE = re.compile(
    r"cuda|cublas|mmq|mma|flash.?att|kv.?cache|\bkv\b|qwen|\bmoe\b|expert|gguf|quant|q4_0|q4_k|imatrix"
    r"|server|tool.?call|grammar|jinja|template|chat|specul|draft|\bmtp\b|\bswa\b|context"
    r"|rope|sampl|embedd|rerank|batch|\boom\b|vram|memory leak|multimodal|mmproj|vision",
    re.I,
)
# Un titre qui ne parle que d'un AUTRE backend : hors sujet, quel que soit le reste.
AUTRE_BACKEND = re.compile(
    r"metal|apple|macos|\bios\b|\bhip\b|rocm|musa|sycl|vulkan|opencl|webgpu|cann|openvino"
    r"|zdnn|\brpc\b|android|kleidi|\barm\b|aarch64|riscv|wasm|s390|ppc|\bcpu\b",
    re.I,
)
CONSIGNE = (
    "CONTRAT DE SORTIE. Texte brut Telegram en français, sans Markdown. Blocs séparés par une "
    "ligne '———'. Chaque item porte son lien EXACT sur une ligne '🔗 '. N'invente ni version "
    "ni chiffre. Sous 3000 caractères. Aucune introduction ni conclusion.\n\n"
    "PROFIL DE L'UTILISATEUR :\n%s\n\n"
    "Tu reçois des releases récentes de Strata, de llamAmpere et de llama.cpp (déjà "
    "préfiltrées : titre + description de la PR). Le modèle de référence est Qwen4-35B-A3B. "
    "Strata est le moteur en production ; llamAmpere (fork de llama.cpp pour cartes Ampere) "
    "est le moteur concurrent au banc. llama.cpp n'est pas déployé : un changement llama.cpp "
    "est un gain FUTUR, s'il redescend dans llamAmpere.\n"
    "🧰 Strata et 🧰 llamAmpere — pour CHAQUE release : version, ce qui change concrètement "
    "pour Qwen4-35B-A3B sur RTX 3060 12 Go (débit, mémoire, contexte long, appel d'outils, "
    "API), s'il doit mettre à jour. Une release qui ne touche que d'autres modèles ou d'autres "
    "cartes : une ligne « rien pour Qwen4 ».\n"
    "🔧 llama.cpp — max 5 items qui changent VRAIMENT quelque chose pour un moteur CUDA sur "
    "RTX 3060 servant Qwen4-35B-A3B (MoE, experts en RAM) en appel d'outils. Chaque item : une "
    "ligne de titre avec emoji qui nomme le changement, puis une phrase « chez nous : » (effet "
    "concret, réglage à toucher, risque). Exemple de forme, à ne pas recopier : « 🧩 Parseur PEG "
    "des arguments d'outils » / « chez nous : appels d'outils Qwen4 plus fiables quand llamAmpere "
    "se recale ; risque : schémas plus stricts ». Ignore les items périphériques (refactor, CI, "
    "autres backends, conversion de modèles qu'il n'utilise pas). Le titre exact de la PR "
    "n'est pas requis, le lien l'est.\n"
    "Si rien ne mérite d'être rapporté dans aucune section : réponds exactement %s."
)


def releases(depot, dernier_tag, depuis_iso, maximum=300):
    """Releases plus récentes que `dernier_tag` (ou que `depuis_iso` sans état)."""
    h = {"Authorization": "Bearer " + os.environ["GITHUB_TOKEN"]}
    out, page = [], 1
    while len(out) < maximum:
        lot = commun.http(
            "https://api.github.com/repos/%s/releases?per_page=100&page=%d"
            % (depot, page),
            headers=h,
            timeout=60,
        )
        if not lot:
            break
        for r in lot:
            if r["tag_name"] == dernier_tag or r["published_at"] < depuis_iso:
                return out
            out.append(r)
        page += 1
    return out


def pr_texte(corps):
    """Titre + description de la PR (bloc <details>), sans la liste des binaires."""
    m = re.search(r"<details open>(.*?)</details>", corps or "", re.S)
    t = (m.group(1) if m else corps or "").strip()
    t = re.sub(r"^Title:\s*", "", t)
    return " ".join(t.split())[:600]


def notes_moteur(corps):
    """Début de la note + les lignes qui citent notre modèle ou notre carte."""
    corps = re.sub(r"<[^>]+>", " ", corps or "")  # logos et balises HTML
    nous = [l.strip() for l in corps.splitlines() if CHEZ_NOUS.search(l)]
    return {
        "debut": " ".join(corps.split())[:1500],
        "lignes_qwen4_ou_3060": " | ".join(nous)[:2000],
    }


def main():
    jours = int(sys.argv[sys.argv.index("--jours") + 1]) if "--jours" in sys.argv else 2
    depuis_iso = (commun.maintenant() - dt.timedelta(days=jours)).strftime(
        "%Y-%m-%dT%H:%M:%SZ"
    )
    etat = commun.lire_etat("llamacpp", {})
    neuf = {k: releases(v, etat.get(k), depuis_iso) for k, v in DEPOTS.items()}
    gardes = [
        r
        for r in neuf["llamacpp"]
        if GARDE.search(pr_texte(r["body"]))
        and not AUTRE_BACKEND.search(pr_texte(r["body"])[:120])
    ]
    print(
        "  llama.cpp : %d release(s), %d gardée(s) ; Strata : %d ; llamAmpere : %d"
        % (
            len(neuf["llamacpp"]),
            len(gardes),
            len(neuf["strata"]),
            len(neuf["llamampere"]),
        ),
        flush=True,
    )
    bilan = "rien de neuf"
    if gardes or any(neuf[m] for m in MOTEURS):
        items = {
            m: [
                {
                    "version": r["tag_name"],
                    "date": r["published_at"][:10],
                    "lien": r["html_url"],
                    "notes": notes_moteur(r["body"]),
                }
                for r in neuf[m]
            ]
            for m in MOTEURS
        }
        items["llamacpp"] = [
            {
                "tag": r["tag_name"],
                "date": r["published_at"][:10],
                "lien": r["html_url"],
                "pr": pr_texte(r["body"]),
            }
            for r in gardes
        ]
        texte = commun.llm(
            CONSIGNE % (commun.profil(), SENTINELLE),
            json.dumps(items, ensure_ascii=False),
        )
        if not texte:
            raise RuntimeError("le modèle a rendu un contenu vide")
        if SENTINELLE in texte[:80] and len(texte) < 120:
            bilan = "silence (rien de notable)"
        else:
            n = commun.telegram(texte)
            try:
                docs = commun.indexer("llamacpp", texte)
            except Exception as e:
                docs = "échec (%s)" % e
            bilan = "%d message(s), %d car., txtai %s" % (n, len(texte), docs)
    # État écrit APRÈS l'envoi : un envoi raté rejoue les mêmes releases au run suivant.
    for k in DEPOTS:
        if neuf[k]:
            etat[k] = neuf[k][0]["tag_name"]
    commun.ecrire_etat("llamacpp", etat)
    print("  bilan : " + bilan, flush=True)


if __name__ == "__main__":
    commun.principal("llamacpp", main)
