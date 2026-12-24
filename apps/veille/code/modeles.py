"""Watcher modèles Hugging Face : nouveaux GGUF, fiche de faits, verdict face au modèle en place.

Usage : python3 modeles.py [--jours N] [--max N]
Sources : dépôts GGUF récents d'auteurs de confiance + top trending GGUF. Un MoE (nom « 35B-A3B »
ou étiquette moe) est toujours fiché, même publié en plusieurs parts. Sinon, seul filtre dur :
un fichier GGUF mono-fichier ≤ TAILLE_MAX (16 Go : la taille d'un MoE dont les experts restent
en RAM, comme le modèle en place ; un modèle dense au-delà de ~10 Go ne tient pas en VRAM). Pour chaque
dépôt nouveau : métadonnées Hub (paramètres, architecture, contexte, template d'outils,
licence, modèle de base) + début du README → UN appel LLM avec le profil → Telegram.
Le verdict « à évaluer » donne la ligne `nom|url` à coller dans la file d'éval de pc
(~/.config/brain/model-candidates.queue). État : /data/etat/modeles.json (dépôts vus).
"""

import datetime as dt
import json
import re
import sys
from html import unescape

import commun

SENTINELLE = "RIEN_DE_NEUF"
HF = "https://huggingface.co"
AUTEURS = [
    "google",
    "unsloth",
    "Qwen",
    "ggml-org",
    "bartowski",
    "LiquidAI",
    "mistralai",
    "deepseek-ai",
    "nvidia",
    "microsoft",
    "ibm-granite",
    "allenai",
    "NousResearch",
    "openai",
    "meta-llama",
    "zai-org",
    "MiniMaxAI",
    "moonshotai",
    "jakeatx",  # empaquetages llamAmpere (cartes Ampere 12 Go)
]
TAILLE_MAX = 16e9
TAILLE_VRAM = 10e9  # au-delà, seul un MoE à experts en RAM tient
# MoE : « 35B-A3B » dans le nom, ou une étiquette qui le dit (moe, qwen4_moe…).
MOE_NOM = re.compile(r"\d+B-?A\d", re.I)
COMPAGNON = re.compile(
    r"mmproj|projector|mtp|draft|lora|adapter|imatrix|bf16|f16|f32|-\d{5}-of-", re.I
)
CONSIGNE = (
    "CONTRAT DE SORTIE. Texte brut Telegram en français, sans Markdown. Un bloc par modèle, "
    "séparés par une ligne '———'. Lien EXACT sur une ligne '🔗 '. N'invente aucun chiffre : "
    "ce qui n'est pas dans la fiche est « non précisé ». Sous 3500 caractères.\n\n"
    "PROFIL DE L'UTILISATEUR :\n%s\n\n"
    "Tu reçois des fiches de dépôts GGUF récents. Pour CHAQUE fiche, dans l'ordre :\n"
    "1. '🤗 <id du dépôt>' puis une ligne de faits : paramètres, architecture, contexte, "
    "appel d'outils (template), licence, fichier retenu et sa taille.\n"
    "2. Deux phrases : en quoi ce modèle est intéressant POUR LUI (code local, appel d'outils, "
    "cerveau d'agent, ou autre usage réel comme la vision ou le multilingue) — ou pourquoi il ne "
    "l'est pas (finetune communautaire, base déjà connue, usage hors profil).\n"
    "3. Une phrase face au modèle de référence Qwen4-35B-A3B (servi par Strata, ~110 tok/s) : "
    "sur quoi il serait mieux, pire, ou inconnu. Un modèle DENSE de plus de 10 Go ne tient pas "
    "dans 12 Go de VRAM (seul un MoE à experts en RAM le peut) : dis-le. Précise s'il existe "
    "un empaquetage pour Strata ou llamAmpere, sinon « moteur : llama.cpp seul ».\n"
    "Un MoE (moe: true) de la taille de Qwen4 (20 à 60 Md au total, peu d'actifs) est un "
    "concurrent DIRECT de la référence : traite-le en priorité, même sans fichier unique.\n"
    "4. Verdict : '✅ À évaluer' suivi de la ligne exacte 'file: <nom>|<url du fichier>' "
    "fournie dans la fiche (si 'file' est vide : 'quant à choisir dans le dépôt'), ou '⏭️ Ignorer : <raison en 5 mots>'.\n"
    "Si AUCUNE fiche n'est fournie : réponds exactement %s."
)


def hub(chemin):
    return commun.http(HF + chemin, timeout=60)


def candidats(jours, maximum):
    depuis = commun.maintenant().timestamp() - jours * 86400
    vus = set(commun.lire_etat("modeles", {}).get("vus", []))
    out = []
    for a in AUTEURS:
        for m in hub(
            "/api/models?author=%s&filter=gguf&sort=createdAt&direction=-1&limit=10" % a
        ):
            cree = m.get("createdAt", "")
            if m["id"] not in vus and cree and _epoch(cree) >= depuis:
                out.append(m["id"])
    for m in hub("/api/models?filter=gguf&sort=trendingScore&direction=-1&limit=20"):
        if m["id"] not in vus and m["id"] not in out:
            out.append(m["id"])
    return out[:maximum], vus


def _epoch(iso):
    return dt.datetime.fromisoformat(iso.replace("Z", "+00:00")).timestamp()


def est_moe(rid, etiquettes):
    return bool(MOE_NOM.search(rid)) or any("moe" in t.lower() for t in etiquettes)


def fichier(rid, moe=False):
    """Plus gros GGUF mono-fichier ≤ TAILLE_VRAM ; à défaut (ou MoE), le plus gros ≤ TAILLE_MAX."""
    meilleur, repli = None, None
    for f in hub("/api/models/%s/tree/main" % rid):
        p, taille = f.get("path", ""), f.get("size") or 0
        if not p.lower().endswith(".gguf") or "/" in p or COMPAGNON.search(p):
            continue
        if 5e8 <= taille <= TAILLE_VRAM and (meilleur is None or taille > meilleur[1]):
            meilleur = (p, taille)
        if TAILLE_VRAM < taille <= TAILLE_MAX and (repli is None or taille > repli[1]):
            repli = (p, taille)
    return repli or meilleur if moe else meilleur or repli


def fiche(rid):
    d = hub(
        "/api/models/%s?expand[]=gguf&expand[]=cardData&expand[]=downloads&expand[]=likes"
        "&expand[]=createdAt&expand[]=tags" % rid
    )
    moe = est_moe(rid, d.get("tags") or [])
    # Un MoE est toujours fiché : ceux de la taille de Qwen4 sont publiés en plusieurs parts.
    f = fichier(rid, moe) or (moe and (None, 0))
    if not f:
        return None
    g, c = d.get("gguf") or {}, d.get("cardData") or {}
    try:
        readme = commun.http(HF + "/%s/raw/main/README.md" % rid, timeout=60)
        readme = " ".join(unescape(re.sub(r"<[^>]+>", " ", readme)).split())[:1800]
    except Exception as e:
        readme = "(README illisible : %s)" % e
    nom = re.sub(r"-gguf$", "", rid.split("/")[-1], flags=re.I).lower()
    return {
        "id": rid,
        "lien": HF + "/" + rid,
        "cree": (d.get("createdAt") or "")[:10],
        "telechargements": d.get("downloads"),
        "likes": d.get("likes"),
        "parametres_total": g.get("total"),
        "architecture": g.get("architecture"),
        "contexte": g.get("context_length"),
        "template_outils": bool(g.get("chat_template"))
        and "tool" in (g.get("chat_template") or "").lower(),
        "licence": c.get("license"),
        "modele_de_base": c.get("base_model"),
        "moe": moe,
        "fichier": f[0] or "aucun GGUF mono-fichier ≤ 16 Go (dépôt en plusieurs parts)",
        "taille_go": round(f[1] / 1e9, 1) or None,
        "file": f[0] and "%s|%s/%s/resolve/main/%s" % (nom, HF, rid, f[0]),
        "readme": readme,
    }


def main():
    arg = lambda k, d: int(sys.argv[sys.argv.index(k) + 1]) if k in sys.argv else d
    ids, vus = candidats(arg("--jours", 2), arg("--max", 6))
    fiches, ecartes = [], []
    for rid in ids:
        f = fiche(rid)
        (fiches if f else ecartes).append(f or rid)
    print(
        "  %d dépôt(s) nouveau(x), %d fiche(s), %d sans GGUF ≤ %.1f Go"
        % (len(ids), len(fiches), len(ecartes), TAILLE_MAX / 1e9),
        flush=True,
    )
    bilan = "rien de neuf"
    if fiches:
        texte = commun.llm(
            CONSIGNE % (commun.profil(), SENTINELLE),
            json.dumps(fiches, ensure_ascii=False),
            max_tokens=3072,
        )
        if not texte:
            raise RuntimeError("le modèle a rendu un contenu vide")
        n = commun.telegram(texte)
        try:
            docs = commun.indexer("modeles", texte)
        except Exception as e:
            docs = "échec (%s)" % e
        bilan = "%d message(s), %d car., txtai %s" % (n, len(texte), docs)
    # Vus écrits APRÈS l'envoi ; les écartés (pas de GGUF qui tient) sont vus aussi.
    vus = (list(vus) + ids)[-2000:]
    commun.ecrire_etat("modeles", {"vus": vus})
    print("  bilan : " + bilan, flush=True)


if __name__ == "__main__":
    commun.principal("modeles", main)
