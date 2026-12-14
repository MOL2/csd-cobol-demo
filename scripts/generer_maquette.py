#!/usr/bin/env python3
"""Genere docs/maquette.html : maquette web de l'outil, alimentee par les
sorties reelles du batch COBOL (tests/attendu) et les donnees d'entree.
Usage : python3 scripts/generer_maquette.py
"""
import json, pathlib

RACINE = pathlib.Path(__file__).resolve().parent.parent
ZONES = {
    "BOU": ("Boucherie", "0 à 2 °C"), "CHA": ("Charcuterie", "0 à 4 °C"),
    "FRU": ("Fruits et légumes", "4 à 6 °C"), "LAI": ("Crèmerie", "2 à 4 °C"),
    "TRA": ("Traiteur", "0 à 3 °C"),
}
MOTIFS = {"E01": "Magasin non renseigné", "E02": "Quantité non numérique",
          "E03": "Quantité nulle", "E04": "Date de livraison hors traitement",
          "E05": "Article inconnu", "E06": "Magasin inconnu",
          "E07": "Ligne en double (déjà servie)"}

def lignes(chemin):
    return [l.rstrip("\n") for l in (RACINE / chemin).read_text(encoding="utf-8").splitlines() if l.strip()]

def articles(chemin):
    res = {}
    for l in lignes(chemin):
        l = l.ljust(60)
        res[l[0:6]] = {"code": l[0:6], "libelle": l[6:36].strip(), "rayon": l[36:39],
                       "stock": int(l[39:45]), "seuil": int(l[45:51]), "prix": int(l[51:57]) / 100}
    return res

avant = articles("data/ARTICLES.DAT")
apres = articles("tests/attendu/ARTICLES-MAJ.DAT")
stock = []
for code, a in apres.items():
    stock.append({**a, "stockInitial": avant[code]["stock"],
                  "aCommander": max(0, 2 * a["seuil"] - a["stock"]) if a["stock"] < a["seuil"] else 0})

prepa = []
for l in lignes("tests/attendu/PREPA.DAT"):
    l = l.ljust(50)
    art = apres.get(l[13:19], {})
    prepa.append({"magasin": l[0:5], "commande": l[5:13], "article": l[13:19],
                  "libelle": art.get("libelle", "?"), "rayon": l[19:22],
                  "demande": int(l[22:27]), "servi": int(l[27:32]), "statut": l[32],
                  "montant": int(l[33:42]) / 100})

rejets = []
for l in lignes("tests/attendu/REJETS.DAT"):
    l = l.ljust(80)
    code = l[40:43]
    rejets.append({"commande": l[0:8], "magasin": l[8:13], "date": l[13:21],
                   "article": l[21:27], "quantite": l[27:32], "code": code,
                   "motif": MOTIFS.get(code, l[44:].strip())})

donnees = {"dateLivraison": "06/12/2026", "codeRetour": 4, "zones": ZONES,
           "stock": stock, "prepa": prepa, "rejets": rejets,
           "lignesLues": len(lignes("data/COMMANDES.DAT"))}

modele = (RACINE / "scripts" / "maquette_modele.html").read_text(encoding="utf-8")
page = modele.replace("/*__DONNEES__*/", "const DONNEES = " + json.dumps(donnees, ensure_ascii=False) + ";")
(RACINE / "docs" / "maquette.html").write_text(page, encoding="utf-8")
print("docs/maquette.html genere :", len(prepa), "lignes de preparation,", len(rejets), "rejets,", len(stock), "articles")
