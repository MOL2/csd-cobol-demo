#!/usr/bin/env bash
# Tests de non-regression : on rejoue la chaine sur les donnees d'exemple
# et on compare chaque sortie a la sortie de reference (tests/attendu).
# Compilateur : isCOBOL s'il est installe, sinon GnuCOBOL (voir scripts/cobol.sh).
set -u
cd "$(dirname "$0")/.."
. scripts/cobol.sh
echo "Compilateur : $COBOL"
ok=0; ko=0
check() { if [ "$1" = "0" ]; then echo "  OK   $2"; ok=$((ok+1)); else echo "  KO   $2"; ko=$((ko+1)); fi; }

echo "Test 1 : chaine complete sur les donnees d'exemple"
./run.sh 20261206 > /dev/null; rc=$?
[ "$rc" = "4" ]; check $? "code retour 4 (rejets presents)"
for f in RAPPORT.TXT BONS.TXT PREPA.DAT REJETS.DAT ARTICLES-MAJ.DAT STOCK.csv; do
  diff -q "out/$f" "tests/attendu/$f" > /dev/null; check $? "$f identique a la reference"
done

tmp=$(mktemp -d)
export CSD_DATE_TRAITEMENT=20261206 COMMANDES=data/COMMANDES.DAT MAGASINS=data/MAGASINS.DAT
export ARTMAJ=$tmp/a PREPA=$tmp/p REJETS=$tmp/r RAPPORT=$tmp/t

echo "Test 2 : fichier articles non trie -> arret code 16"
sort -r data/ARTICLES.DAT > "$tmp/articles_desordre.dat"
ARTICLES=$tmp/articles_desordre.dat lancer CSDPREP > /dev/null 2>&1; rc=$?
[ "$rc" = "16" ]; check $? "code retour 16"

echo "Test 3 : fichier articles absent -> arret code 16"
ARTICLES=$tmp/inexistant.dat lancer CSDPREP > /dev/null 2>&1; rc=$?
[ "$rc" = "16" ]; check $? "code retour 16"

echo "Test 4 : autre date de livraison -> toutes les lignes rejetees E04"
ARTICLES=data/ARTICLES.DAT CSD_DATE_TRAITEMENT=20261207 lancer CSDPREP > /dev/null
n=$(grep -c " E04 " "$tmp/r"); t=$(grep -c . data/COMMANDES.DAT)
# les lignes en erreur de quantite sont rejetees avant le controle de date
[ "$n" = "$((t-2))" ]; check $? "$n lignes rejetees E04 sur $t"

echo "Test 5 : les sources sont du COBOL 85 standard"
if command -v cobc > /dev/null; then
  for p in CSDPREP CSDBONS CSDEXPRT CSDCHARG; do
    cobc -fsyntax-only -std=cobol85 -I copy "src/$p.cbl" > /dev/null 2>&1
    check $? "$p compile avec cobc -std=cobol85"
  done
  # SCREEN SECTION : hors COBOL 85, dialecte ACUCOBOL (proche d'isCOBOL)
  cobc -fsyntax-only -std=acu -I copy src/CSDSTOCK.cbl > /dev/null 2>&1
  check $? "CSDSTOCK compile avec cobc -std=acu"
else
  echo "  --   cobc absent, controle COBOL 85 non fait"
fi

echo "Test 6 : chargement du fichier indexe, article en double -> code 4"
cat data/ARTICLES.DAT data/ARTICLES.DAT > "$tmp/articles_doubles.dat"
ARTMAJ=$tmp/articles_doubles.dat ARTIDX=$tmp/idx lancer CSDCHARG > /dev/null; rc=$?
[ "$rc" = "4" ]; check $? "code retour 4 (doublons ignores)"

echo "Test 7 : ecran de consultation pilote au clavier (tmux)"
if [ "$COBOL" = "gnucobol" ] && command -v tmux > /dev/null; then
  ecran() { tmux capture-pane -p -t csdtest; }
  tmux new-session -d -s csdtest -x 80 -y 24 \
    "ARTIDX=out/ARTICLES.IDX TERM=xterm ./bin/gnucobol/csdstock; echo ECRAN-FERME; sleep 5"
  sleep 1
  tmux send-keys -t csdtest "200110" Enter; sleep 1
  ecran | grep -q "Reblochon Savoie AOP x6"; check $? "lecture par cle : 200110 affiche"
  ecran | grep -q "SOUS LE SEUIL"; check $? "etat sous le seuil (stock 10, seuil 20)"
  tmux send-keys -t csdtest "+" Enter; sleep 1
  ecran | grep -q "200220 Tomme"; check $? "+ : article suivant 200220"
  tmux send-keys -t csdtest "999999" Enter; sleep 1
  ecran | grep -q "Article 999999 inconnu"; check $? "code inconnu signale"
  tmux send-keys -t csdtest "FIN" Enter; sleep 1
  ecran | grep -q "ECRAN-FERME"; check $? "FIN quitte l'ecran"
  tmux kill-session -t csdtest 2> /dev/null
else
  echo "  --   tmux absent (ou isCOBOL), test de l'ecran non fait"
fi

echo "Test 8 : magasin absent du referentiel -> rejet E06, rien prepare"
printf '%-40s\n' C0000201MAG092026120610010100005 > "$tmp/cmd_mag.dat"
ARTICLES=data/ARTICLES.DAT COMMANDES=$tmp/cmd_mag.dat lancer CSDPREP > /dev/null; rc=$?
[ "$rc" = "4" ]; check $? "code retour 4"
grep -q "^C0000201MAG09.* E06 Magasin inconnu" "$tmp/r"; check $? "ligne rejetee E06"
[ ! -s "$tmp/p" ]; check $? "aucune ligne de preparation"

echo "Test 9 : ligne recue deux fois -> servie une fois, la seconde en E07"
printf '%-40s\n' C0000301MAG012026120610010100020 C0000301MAG012026120610010100020 \
  C0000301MAG012026120620011000005 > "$tmp/cmd_double.dat"
ARTICLES=data/ARTICLES.DAT COMMANDES=$tmp/cmd_double.dat lancer CSDPREP > /dev/null; rc=$?
[ "$rc" = "4" ]; check $? "code retour 4"
[ "$(grep -c 100101 "$tmp/p")" = "1" ]; check $? "une seule ligne de preparation 100101"
[ "$(grep -c " E07 " "$tmp/r")" = "1" ]; check $? "un rejet E07"
grep -q "^100101.\{33\}000100" "$tmp/a"; check $? "stock 100101 reserve une fois (120 - 20 = 100)"

echo "Test 10 : fichier de commandes vide -> alerte et code retour 4"
: > "$tmp/cmd_vide.dat"
ARTICLES=data/ARTICLES.DAT COMMANDES=$tmp/cmd_vide.dat lancer CSDPREP > /dev/null; rc=$?
[ "$rc" = "4" ]; check $? "code retour 4"
grep -q "ALERTE : AUCUNE COMMANDE RECUE" "$tmp/t"; check $? "alerte dans le compte rendu"

echo "Test 11 : referentiel magasins absent -> arret code 16"
ARTICLES=data/ARTICLES.DAT MAGASINS=$tmp/inexistant.dat lancer CSDPREP > /dev/null 2>&1; rc=$?
[ "$rc" = "16" ]; check $? "code retour 16"

rm -rf "$tmp"
echo "Resultat : $ok OK, $ko KO"
[ "$ko" = "0" ]
