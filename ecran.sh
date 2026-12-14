#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# ecran.sh - Ecran de consultation du stock (programme CSDSTOCK)
#   Lit le fichier indexe out/ARTICLES.IDX, produit par l'etape 4 de la
#   chaine (CSDCHARG). Lancer ./run.sh avant, s'il n'existe pas encore.
#   isCOBOL si iscrun est installe, sinon GnuCOBOL (COBOL=... pour forcer).
# ---------------------------------------------------------------------------
set -u
cd "$(dirname "$0")"
. scripts/cobol.sh

export ARTIDX=out/ARTICLES.IDX
if [ ! -e "$ARTIDX" ]; then
  echo "Fichier indexe absent : lancement de la chaine batch d'abord."
  ./run.sh > /dev/null
fi

case "$COBOL" in
  # -t : mode texte (CHARVA) au lieu de la fenetre graphique par defaut
  iscobol) CLASSPATH="bin/iscobol${CLASSPATH:+:$CLASSPATH}" \
           iscrun -t -c iscobol.properties CSDSTOCK ;;
  gnucobol) ./bin/gnucobol/csdstock ;;
esac
