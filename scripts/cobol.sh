# ---------------------------------------------------------------------------
# cobol.sh - choix du compilateur, partage par run.sh et tests/test.sh
#   isCOBOL (Veryant) par defaut : programmes compiles en classes Java,
#   executes par iscrun avec iscobol.properties.
#   COBOL=gnucobol : solution de repli gratuite, sans licence isCOBOL.
# ---------------------------------------------------------------------------
COBOL="${COBOL:-iscobol}"
case "$COBOL" in
  iscobol)
    if ! command -v iscrun > /dev/null; then
      echo "isCOBOL (iscrun) introuvable : installer isCOBOL Evolve, ou lancer" >&2
      echo "la demo sans licence avec COBOL=gnucobol (voir README)." >&2
      exit 16
    fi
    [ -f bin/iscobol/CSDPREP.class ] || make -s build >&2
    # -c : fichier de configuration isCOBOL
    lancer() { CLASSPATH="bin/iscobol${CLASSPATH:+:$CLASSPATH}" \
               iscrun -c iscobol.properties "$1"; }
    ;;
  gnucobol)
    [ -x bin/gnucobol/csdprep ] || make -s build-gnucobol >&2
    lancer() { "./bin/gnucobol/$(echo "$1" | tr 'A-Z' 'a-z')"; }
    ;;
  *)
    echo "COBOL inconnu : $COBOL (iscobol ou gnucobol)" >&2; exit 16 ;;
esac
