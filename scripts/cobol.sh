# ---------------------------------------------------------------------------
# cobol.sh - choix du compilateur, partage par run.sh et tests/test.sh
#   isCOBOL (Veryant) si iscrun est installe (licence payante) : programmes
#   compiles en classes Java, executes par iscrun avec iscobol.properties.
#   Sinon GnuCOBOL (gratuit). Forcer avec COBOL=iscobol ou COBOL=gnucobol.
#
#   Le code est en COBOL 85 standard : pas de RETURN-CODE ni de variable
#   d'environnement lue par le programme. La date de traitement passe par
#   une carte parametre (fichier PARAM) et chaque etape ecrit son code
#   retour dans un fichier (CODERET), que lancer() rend au shell.
# ---------------------------------------------------------------------------
if [ -z "${COBOL:-}" ]; then
  if command -v iscrun > /dev/null; then COBOL=iscobol; else COBOL=gnucobol; fi
fi
case "$COBOL" in
  iscobol)
    if ! command -v iscrun > /dev/null; then
      echo "isCOBOL (iscrun) introuvable : il demande une licence Veryant." >&2
      echo "Lancer sans COBOL=iscobol pour utiliser GnuCOBOL (gratuit)." >&2
      exit 16
    fi
    [ -f bin/iscobol/CSDPREP.class ] || make -s build >&2
    # -c : fichier de configuration isCOBOL
    executer() { CLASSPATH="bin/iscobol${CLASSPATH:+:$CLASSPATH}" \
                 iscrun -c iscobol.properties "$1"; }
    ;;
  gnucobol)
    [ -x bin/gnucobol/csdprep ] || make -s build-gnucobol >&2
    executer() { "./bin/gnucobol/$(echo "$1" | tr 'A-Z' 'a-z')"; }
    ;;
  *)
    echo "COBOL inconnu : $COBOL (iscobol ou gnucobol)" >&2; exit 16 ;;
esac

# lancer PROGRAMME : ecrit la carte parametre, lance l'etape, rend son
# code retour (16 si l'etape s'est arretee sans l'ecrire).
lancer() {
  _dir=$(mktemp -d)
  printf '%s\n' "${CSD_DATE_TRAITEMENT:-}" > "$_dir/PARAM"
  PARAM="$_dir/PARAM" CODERET="$_dir/CODERET" executer "$1"
  _rc=16
  if [ -s "$_dir/CODERET" ]; then
    _rc=$(tr -dc '0-9' < "$_dir/CODERET")
    _rc=$((10#${_rc:-16}))
  fi
  rm -rf "$_dir"
  return "$_rc"
}
