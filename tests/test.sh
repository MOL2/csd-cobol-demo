#!/usr/bin/env bash
# Tests de non-regression : on rejoue la chaine sur les donnees d'exemple
# et on compare chaque sortie a la sortie de reference (tests/attendu).
set -u
cd "$(dirname "$0")/.."
ok=0; ko=0
check() { if [ "$1" = "0" ]; then echo "  OK   $2"; ok=$((ok+1)); else echo "  KO   $2"; ko=$((ko+1)); fi; }

echo "Test 1 : chaine complete sur les donnees d'exemple"
./run.sh 20261206 > /dev/null; rc=$?
[ "$rc" = "4" ]; check $? "code retour 4 (rejets presents)"
for f in RAPPORT.TXT BONS.TXT PREPA.DAT REJETS.DAT ARTICLES-MAJ.DAT STOCK.csv; do
  diff -q "out/$f" "tests/attendu/$f" > /dev/null; check $? "$f identique a la reference"
done

tmp=$(mktemp -d)
export CSD_DATE_TRAITEMENT=20261206 DD_COMMANDES=data/COMMANDES.DAT
export DD_ARTMAJ=$tmp/a DD_PREPA=$tmp/p DD_REJETS=$tmp/r DD_RAPPORT=$tmp/t

echo "Test 2 : fichier articles non trie -> arret code 16"
sort -r data/ARTICLES.DAT > "$tmp/articles_desordre.dat"
DD_ARTICLES=$tmp/articles_desordre.dat ./bin/csdprep > /dev/null 2>&1; rc=$?
[ "$rc" = "16" ]; check $? "code retour 16"

echo "Test 3 : fichier articles absent -> arret code 16"
DD_ARTICLES=$tmp/inexistant.dat ./bin/csdprep > /dev/null 2>&1; rc=$?
[ "$rc" = "16" ]; check $? "code retour 16"

echo "Test 4 : autre date de livraison -> toutes les lignes rejetees E04"
DD_ARTICLES=data/ARTICLES.DAT CSD_DATE_TRAITEMENT=20261207 ./bin/csdprep > /dev/null
n=$(grep -c " E04 " "$tmp/r"); t=$(grep -c . data/COMMANDES.DAT)
# les lignes en erreur de quantite sont rejetees avant le controle de date
[ "$n" = "$((t-2))" ]; check $? "$n lignes rejetees E04 sur $t"

rm -rf "$tmp"
echo "Resultat : $ok OK, $ko KO"
[ "$ko" = "0" ]
