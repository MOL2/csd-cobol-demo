#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# run.sh - Chaine batch de nuit (equivalent d'un JCL a trois etapes)
#   ETAPE 1 : CSDPREP   controle des commandes, reservation du stock,
#                       lignes de preparation, compte rendu
#   ETAPE 2 : CSDBONS   bons de preparation pour les operateurs
#   ETAPE 3 : CSDEXPRT  export CSV du stock mis a jour
#   ETAPE 4 : CSDCHARG  chargement du stock dans le fichier indexe lu
#                       par l'ecran de consultation (./ecran.sh)
#
# Usage : ./run.sh [AAAAMMJJ]
#   isCOBOL si iscrun est installe (licence Veryant), sinon GnuCOBOL.
#   Forcer avec COBOL=iscobol ou COBOL=gnucobol.
# La date est celle des livraisons traitees (defaut 20261206). Elle est
# transmise aux programmes par une carte parametre (fichier PARAM).
# ---------------------------------------------------------------------------
set -u
cd "$(dirname "$0")"
. scripts/cobol.sh

export CSD_DATE_TRAITEMENT="${1:-20261206}"
mkdir -p out

# Affectation des fichiers logiques (le role des cartes DD dans un JCL).
# Chaque variable porte le nom de l'ASSIGN TO du programme : isCOBOL la lit
# grace a iscobol.file.env_naming=true (iscobol.properties).
export ARTICLES=data/ARTICLES.DAT
export MAGASINS=data/MAGASINS.DAT
export COMMANDES=data/COMMANDES.DAT
export ARTMAJ=out/ARTICLES-MAJ.DAT
export PREPA=out/PREPA.DAT
export REJETS=out/REJETS.DAT
export RAPPORT=out/RAPPORT.TXT
export BONS=out/BONS.TXT
export STOCKCSV=out/STOCK.csv
export ARTIDX=out/ARTICLES.IDX

echo "=== ETAPE 1 : CSDPREP (livraisons du $CSD_DATE_TRAITEMENT, $COBOL) ==="
lancer CSDPREP
rc=$?
echo "=== ETAPE 1 terminee, code retour $rc ==="
# RC 0 = OK, 4 = OK avec rejets (avertissement), au-dela = arret de la chaine
if [ "$rc" -gt 4 ]; then
  echo "Chaine arretee : CSDPREP en erreur" >&2
  exit "$rc"
fi

echo "=== ETAPE 2 : CSDBONS ==="
lancer CSDBONS || { echo "Chaine arretee : CSDBONS en erreur" >&2; exit 16; }

echo "=== ETAPE 3 : CSDEXPRT ==="
lancer CSDEXPRT || { echo "Chaine arretee : CSDEXPRT en erreur" >&2; exit 16; }

echo "=== ETAPE 4 : CSDCHARG ==="
lancer CSDCHARG || { echo "Chaine arretee : CSDCHARG en erreur" >&2; exit 16; }

echo "=== Chaine terminee. Resultats dans out/ ==="
exit "$rc"
