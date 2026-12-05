#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# run.sh - Chaine batch de nuit CSD (equivalent d'un JCL a trois etapes)
#   ETAPE 1 : CSDPREP   controle des commandes, reservation du stock,
#                       lignes de preparation, compte rendu
#   ETAPE 2 : CSDBONS   bons de preparation pour les operateurs
#   ETAPE 3 : CSDEXPRT  export CSV du stock mis a jour
#
# Usage : ./run.sh [AAAAMMJJ]            avec GnuCOBOL (par defaut)
#         COBOL=iscobol ./run.sh [AAAAMMJJ]  avec isCOBOL (Veryant, JVM)
# La date est celle des livraisons traitees (defaut 20261206).
# ---------------------------------------------------------------------------
set -u
cd "$(dirname "$0")"

COBOL="${COBOL:-gnucobol}"
export CSD_DATE_TRAITEMENT="${1:-20261206}"
mkdir -p out

# Affectation des fichiers logiques (le role des cartes DD dans un JCL).
# Le nom de la variable est le nom de l'ASSIGN TO du programme :
#  - GnuCOBOL lit directement ces variables d'environnement ;
#  - isCOBOL les lit avec iscobol.file.env_naming=true (iscobol.properties).
export ARTICLES=data/ARTICLES.DAT
export COMMANDES=data/COMMANDES.DAT
export ARTMAJ=out/ARTICLES-MAJ.DAT
export PREPA=out/PREPA.DAT
export REJETS=out/REJETS.DAT
export RAPPORT=out/RAPPORT.TXT
export BONS=out/BONS.TXT
export STOCKCSV=out/STOCK.csv

case "$COBOL" in
  gnucobol)
    [ -x bin/csdprep ] && [ -x bin/csdbons ] && [ -x bin/csdexprt ] || make -s build
    lancer() { "./bin/$(echo "$1" | tr 'A-Z' 'a-z')"; }
    ;;
  iscobol)
    [ -f bin/iscobol/CSDPREP.class ] || make -s build-iscobol
    # -c : fichier de configuration isCOBOL (proprietes)
    lancer() { CLASSPATH="bin/iscobol${CLASSPATH:+:$CLASSPATH}" \
               iscrun -c iscobol.properties "$1"; }
    ;;
  *)
    echo "COBOL inconnu : $COBOL (gnucobol ou iscobol)" >&2; exit 16 ;;
esac

echo "=== ETAPE 1 : CSDPREP (date de livraison $CSD_DATE_TRAITEMENT, $COBOL) ==="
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

echo "=== Chaine terminee. Resultats dans out/ ==="
exit "$rc"
