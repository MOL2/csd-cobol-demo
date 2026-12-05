# CSD COBOL : batch de préparation des livraisons magasins

Petit projet COBOL de démonstration, écrit par Maulde Regnier pour montrer comment j'aborde un outil de gestion commerciale et logistique en COBOL, comme celui d'une plateforme de produits frais qui livre des magasins chaque jour.

Le code est du **COBOL 85 standard, compatible isCOBOL** (Veryant, le compilateur COBOL qui produit du Java et tourne sur la JVM) et **GnuCOBOL 3** (gratuit, utilisé ici pour compiler et tester). Il tourne sur des données d'exemple et contient des tests de non-régression.

## Le besoin métier simulé

Chaque soir, les magasins envoient leurs commandes pour une livraison le lendemain. Le batch de nuit doit :

1. **Contrôler** chaque ligne de commande et rejeter les lignes fausses avec un motif clair.
2. **Réserver le stock** article par article : service complet, partiel, ou rupture.
3. **Transmettre la préparation aux opérateurs** : le fichier de lignes de préparation pour le WMS ou le trieur, et des **bons de préparation imprimables**, un par magasin, rangés par zone de l'entrepôt.
4. **Éditer un compte rendu** pour l'exploitation : détail et total par magasin, taux de service, valeur à livrer.
5. **Alerter sur le réapprovisionnement** : articles passés sous leur seuil, avec une quantité à commander.
6. **Mettre à jour le stock** et l'**exporter en CSV** pour d'autres outils.

```
COMMANDES.DAT ─┐
               ├─> CSDPREP ──> PREPA.DAT ──> CSDBONS ──> BONS.TXT (opérateurs)
ARTICLES.DAT ──┘      │
                      ├──> RAPPORT.TXT, REJETS.DAT
                      └──> ARTICLES-MAJ.DAT ──> CSDEXPRT ──> STOCK.csv
```

## Structure

```
copy/ARTICLE.cpy     fiche article (60 car.)  : code, libellé, rayon, stock, seuil, prix
copy/COMMANDE.cpy    ligne de commande (40 car.) : n°, magasin, date, article, quantité
copy/PREPA.cpy       ligne de préparation (50 car.) vers l'entrepôt
src/CSDPREP.cbl      étape 1 : contrôle, réservation, préparation, compte rendu
src/CSDBONS.cbl      étape 2 : bons de préparation pour les opérateurs
src/CSDEXPRT.cbl     étape 3 : export CSV du stock mis à jour
data/                données d'exemple (9 articles savoyards, 19 lignes de commande)
run.sh               la chaîne batch (l'équivalent d'un JCL à trois étapes), GnuCOBOL ou isCOBOL
iscobol.properties   configuration isCOBOL (noms de fichiers, date de traitement)
tests/test.sh        tests de non-régression + sorties de référence (tests/attendu)
docs/                page de présentation et maquette web (statiques, à déposer sur un hébergeur)
```

## Lancer la démo

```bash
sudo apt install gnucobol     # ou : brew install gnucobol
make build                    # compile les trois programmes dans bin/
./run.sh                      # lance la chaîne sur les données d'exemple
make test                     # rejoue la chaîne et compare aux sorties de référence
```

Les résultats sont dans `out/` : `RAPPORT.TXT`, `BONS.TXT`, `PREPA.DAT`, `REJETS.DAT`, `ARTICLES-MAJ.DAT`, `STOCK.csv`.

`./run.sh 20261207` traite une autre date de livraison (toutes les lignes datées du 06/12 sont alors rejetées en E04).

## Compiler et lancer avec isCOBOL

isCOBOL compile chaque programme en classe Java (`iscc`) et l'exécute sur la JVM (`iscrun`).

```bash
make build-iscobol            # iscc : classes Java dans bin/iscobol
COBOL=iscobol ./run.sh        # iscrun -c iscobol.properties CSDPREP, puis CSDBONS, CSDEXPRT
```

- **Noms de fichiers** : chaque `ASSIGN TO "ARTICLES"` est résolu par isCOBOL grâce à `iscobol.file.env_naming=true` : il cherche la propriété `iscobol.articles` (nom en minuscules) dans `iscobol.properties`, ou la variable d'environnement `ARTICLES` exportée par `run.sh`. GnuCOBOL lit les mêmes variables : un seul script pour les deux compilateurs.
- **Date de traitement** : `ACCEPT ... FROM ENVIRONMENT "CSD_DATE_TRAITEMENT"`, lue dans la propriété `iscobol.csd_date_traitement` ou dans l'environnement.
- **Code retour** : `RETURN-CODE` devient le code de sortie de `iscrun`, que le script teste comme un ordonnanceur.
- **Pas d'extension propre à un compilateur** : `SORT`, `SEARCH ALL`, `OCCURS DEPENDING ON`, `LINE SEQUENTIAL`, `DECIMAL-POINT IS COMMA` sont standard.

Je n'ai pas de licence isCOBOL : la chaîne a été testée avec GnuCOBOL, et le chemin isCOBOL du script avec un `iscrun` simulé. Les options de `iscc` (`-sp` pour les copybooks, `-od` pour le dossier de sortie) sont à vérifier avec `iscc -help` selon la version.

Sources : [fichiers et variables d'environnement](https://support.veryant.com/phpkb/print.php?id=123), [renommer un ASSIGN TO par propriété](https://support.veryant.com/phpkb/print.php?id=273), [propriétés en ligne de commande](https://support.veryant.com/phpkb/print.php?id=31).

## Maquette web

`docs/maquette.html` est une maquette d'interface moderne au-dessus du batch, sans modifier le traitement COBOL :

- **Tableau de bord** : lignes reçues, colis à préparer, taux de service, valeur à livrer, alertes, et préparation par magasin ;
- **Commandes** : toutes les lignes avec leur statut (complet, partiel, rupture), filtrables par magasin et par statut ;
- **Préparation** : le bon de chaque magasin, rangé par zone, à cocher sur tablette par l'opérateur, avec une barre de progression ;
- **Stock** : stock restant face au seuil de réapprovisionnement, et quantité à commander ;
- **Rejets** : les lignes refusées par le contrôle, avec leur motif.

Elle est générée par `python3 scripts/generer_maquette.py` à partir des fichiers produits par le batch (`tests/attendu`) : un seul fichier HTML, sans dépendance. Dans un vrai projet, ces données viendraient d'une API ou d'une base alimentée par isCOBOL (SQL embarqué, appel Java).

## Ce qu'isCOBOL permettrait d'ajouter

Ces exemples illustrent les pistes de modernisation propres à isCOBOL. Ils ne sont pas compilés dans ce projet.

**Lire le stock dans une base SQL** (isCOBOL traduit le SQL embarqué en appels JDBC) :

```cobol
           EXEC SQL
               SELECT STOCK, SEUIL
                 INTO :WS-STOCK, :WS-SEUIL
                 FROM ARTICLE
                WHERE CODE = :WS-CODE
           END-EXEC
           IF SQLCODE NOT = 0
              PERFORM 9800-ERREUR-SQL
           END-IF
```

**Appeler une classe Java** depuis le COBOL, par exemple pour la date du jour :

```cobol
       REPOSITORY.
           CLASS LOCAL-DATE AS "java.time.LocalDate".
       ...
           SET WS-AUJOURDHUI TO LOCAL-DATE:>now()
```

**Écrans graphiques** : isCOBOL affiche les `SCREEN SECTION` avec des contrôles graphiques (champs, listes, boutons) au lieu d'un écran texte, et peut les servir dans un navigateur. C'est une voie pour « refaire les écrans » sans réécrire les règles de gestion.

**Fichiers indexés** : en production, le fichier articles serait un fichier indexé (isCOBOL JISAM ou c-tree), lu par clé (`READ ... KEY IS`), au lieu d'être chargé en mémoire.

**Prochaine étape : lire les fichiers en SQL via ODBC, comme le permet isCOBOL avec c-tree.** c-treeRTG, le gestionnaire de fichiers indexés de FairCom proposé avec isCOBOL, [ajoute un serveur SQL au-dessus des fichiers COBOL](https://www.veryant.com/products/iscobol/cobol-ctreeace.html) : les programmes continuent de lire et d'écrire leurs fichiers indexés, et un tableur, un outil de reporting ou une application web lisent les mêmes données en SQL par ODBC ou JDBC. C'est la manière la plus directe d'« ouvrir la base » sans réécrire le batch, et la maquette web pourrait s'alimenter ainsi.

## Ce que montre le code

| Technique COBOL | Où | Pourquoi |
|---|---|---|
| Copybooks (`COPY`) | `copy/*.cpy` | Un seul descriptif d'enregistrement partagé par tous les programmes |
| `SORT ... USING ... OUTPUT PROCEDURE` | `0000-PRINCIPAL`, `3000-` | Trier les commandes par magasin puis les traiter au fil du tri |
| Rupture de contrôle | `CSDPREP 3000-` à `3800-` | Entête, détail et total par magasin, comme dans tout état batch |
| Double rupture | `CSDBONS 3000-` | Un bon par magasin, un bloc par zone, avec totaux à chaque niveau |
| `REDEFINES` + table en `VALUE` | `CSDBONS WS-ZONES` | Table des zones de l'entrepôt (libellé, température) écrite dans le programme |
| Table en mémoire + `SEARCH ALL` | `2000-`, `3300-` | Recherche dichotomique d'un article. Le programme vérifie que le fichier est trié, sinon il s'arrête |
| `EVALUATE TRUE` | `3300-`, `3400-` | Règles de gestion lisibles : un contrôle, un motif |
| `FILE STATUS` + code retour | `9900-`, `9000-` | 0 = OK, 4 = OK avec rejets, 16 = erreur. La chaîne s'arrête au-delà de 4 |
| Zones d'édition, `DECIMAL-POINT IS COMMA` | `L-DETAIL`, `L-STAT` | Montants au format français dans le compte rendu |
| Noms logiques de fichiers | `SELECT ... ASSIGN` + `DD_xxx` | Les chemins sont donnés à l'exécution, comme des cartes DD en JCL |

## Règles de gestion

| Code | Contrôle |
|---|---|
| E01 | Magasin non renseigné |
| E02 | Quantité non numérique |
| E03 | Quantité nulle |
| E04 | Date de livraison différente de la date traitée |
| E05 | Article inconnu |

Statuts de préparation : **C** complet, **P** partiel (on sert le stock restant), **R** rupture (rien servi).

## Les bons de préparation

`CSDBONS` transforme les lignes de préparation en bons que les opérateurs emportent dans l'entrepôt :

- un bon numéroté par magasin, avec la date de livraison ;
- les lignes regroupées par zone (boucherie, charcuterie, fruits et légumes, crémerie, traiteur) avec la température de la zone, pour prélever une zone après l'autre ;
- pour chaque ligne : une case à cocher, la quantité à prélever, une place pour noter la quantité réellement prélevée et le numéro de commande ;
- les services partiels rappellent la quantité commandée, les ruptures sont marquées « ne pas prélever » et comptées en bas du bon pour le chef de quai ;
- en pied de bon : total de lignes et de colis, nom du préparateur, heures de début et de fin, quai de chargement.

Extrait (`out/BONS.TXT`) :

```
BON DE PREPARATION N. 0004                               Livraison du 06/12/2026
Magasin : MAG04
  FAIT  ARTICLE LIBELLE                         A PRELEVER   PRELEVE  COMMANDE
ZONE : CHA - Charcuterie          temperature  0 a 4 C
    -   300050  Diots de Savoie 6x400g          RUPTURE, NE PAS PREL. C0000105
ZONE : FRU - Fruits et legumes    temperature  4 a 6 C
  [   ] 100205  Salade batavia x12                  10 colis _______  C0000105
                > service partiel : demande    15 colis
```

Quantité de réapprovisionnement proposée : `2 × seuil − stock restant`.

## Limites assumées et pistes d'évolution

C'est une démonstration, pas un logiciel de production. Les limites sont des sujets dont j'aimerais parler :

- **Priorité entre magasins** : le stock est servi dans l'ordre du tri (magasin par magasin). En réalité, on répartirait une rupture au prorata des demandes, ou selon une priorité magasin. C'est une règle à définir avec le métier.
- **Produits frais** : pas de gestion des lots ni des DLC (premier périmé, premier sorti). Ce serait la prochaine évolution.
- **Ordre de prélèvement** : les zones sortent dans l'ordre de leur code. Dans un vrai entrepôt, on suivrait l'ordre du parcours (et l'emplacement de chaque article), et on pourrait éditer des bons par zone plutôt que par magasin, selon l'organisation des équipes.
- **Accès SQL** : Lire les fichiers en SQL via ODBC, comme le permet isCOBOL avec c-tree. Les programmes ne changent pas, seuls les fichiers passent sous c-tree.
- **Fichiers séquentiels** : en production, le stock serait plutôt dans un fichier indexé ou une base de données.
- **Modernisation progressive** : l'export CSV (`CSDEXPRT`) montre une première étape sans risque. Le batch COBOL reste maître et les données deviennent lisibles par un tableur, une base SQL ou une application web. Les étapes suivantes seraient une base relationnelle partagée, puis des écrans web au-dessus, en gardant les tests de non-régression pour vérifier que les résultats ne changent pas.
