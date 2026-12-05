#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# run.sh - Chaine batch de nuit CSD (equivalent d'un JCL a trois etapes)
#   ETAPE 1 : CSDPREP   controle des commandes, reservation du stock,
#                       lignes de preparation, compte rendu
#   ETAPE 2 : CSDBONS   bons de preparation pour les operateurs
#   ETAPE 3 : CSDEXPRT  export CSV du stock mis a jour
# Usage : ./run.sh [AAAAMMJJ]   (date de livraison traitee, defaut 20261206)
# ---------------------------------------------------------------------------
set -u
cd "$(dirname "$0")"

export CSD_DATE_TRAITEMENT="${1:-20261206}"
mkdir -p out

# Affectation des fichiers logiques (le role des cartes DD dans un JCL)
export DD_ARTICLES=data/ARTICLES.DAT
export DD_COMMANDES=data/COMMANDES.DAT
export DD_ARTMAJ=out/ARTICLES-MAJ.DAT
export DD_PREPA=out/PREPA.DAT
export DD_REJETS=out/REJETS.DAT
export DD_RAPPORT=out/RAPPORT.TXT
export DD_BONS=out/BONS.TXT
export DD_STOCKCSV=out/STOCK.csv

[ -x bin/csdprep ] && [ -x bin/csdbons ] && [ -x bin/csdexprt ] || make -s build

echo "=== ETAPE 1 : CSDPREP (date de livraison $CSD_DATE_TRAITEMENT) ==="
./bin/csdprep
rc=$?
echo "=== ETAPE 1 terminee, code retour $rc ==="
# RC 0 = OK, 4 = OK avec rejets (avertissement), au-dela = arret de la chaine
if [ "$rc" -gt 4 ]; then
  echo "Chaine arretee : CSDPREP en erreur" >&2
  exit "$rc"
fi

echo "=== ETAPE 2 : CSDBONS ==="
./bin/csdbons || { echo "Chaine arretee : CSDBONS en erreur" >&2; exit 16; }

echo "=== ETAPE 3 : CSDEXPRT ==="
./bin/csdexprt || { echo "Chaine arretee : CSDEXPRT en erreur" >&2; exit 16; }

echo "=== Chaine terminee. Resultats dans out/ ==="
exit "$rc"
