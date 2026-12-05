# Batch COBOL 85 de préparation des livraisons magasins

Projet de démonstration écrit par Maulde Regnier en **COBOL 85 standard**, pour un environnement **isCOBOL** (Veryant), le compilateur COBOL qui produit des classes Java et tourne sur la JVM. Il montre comment j'aborde un outil de gestion commerciale et logistique, comme celui d'une plateforme de produits frais qui livre des magasins chaque jour : une chaîne batch de trois programmes, des données d'exemple, des tests de non-régression et une maquette web.

> **Licence isCOBOL** : isCOBOL est un produit commercial qui demande une licence Veryant, que je n'ai pas. La démo a donc été compilée et testée avec **GnuCOBOL**, gratuit, en mode strict COBOL 85 (`cobc -std=cobol85`). Le projet est prêt pour isCOBOL (`iscc`, `iscrun`, `iscobol.properties`), mais n'a pas encore été compilé avec.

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
run.sh               la chaîne batch (l'équivalent d'un JCL à trois étapes)
iscobol.properties   configuration isCOBOL passée à iscrun (-c)
Makefile             compilation iscc (isCOBOL) ou cobc -std=cobol85 (GnuCOBOL)
scripts/cobol.sh     choix du compilateur, carte paramètre et code retour
tests/test.sh        tests de non-régression + contrôle COBOL 85 + sorties de référence
docs/                page de présentation et maquette web (statiques, à déposer sur un hébergeur)
```

## Lancer la démo

```bash
make build-gnucobol   # GnuCOBOL : cobc -x -std=cobol85, sans licence
./run.sh              # la chaîne : CSDPREP, puis CSDBONS, puis CSDEXPRT
make test             # rejoue la chaîne et compare aux sorties de référence
```

Avec une licence isCOBOL, `make build` compile les classes Java (`iscc`) et `./run.sh` lance alors la chaîne avec `iscrun`. Le script choisit isCOBOL s'il est installé, sinon GnuCOBOL (forcer avec `COBOL=iscobol` ou `COBOL=gnucobol`).

Les résultats sont dans `out/` : `RAPPORT.TXT`, `BONS.TXT`, `PREPA.DAT`, `REJETS.DAT`, `ARTICLES-MAJ.DAT`, `STOCK.csv`. `./run.sh 20261207` traite une autre date de livraison (toutes les lignes datées du 06/12 sont alors rejetées en E04).

### COBOL 85 standard

Les trois programmes compilent avec `cobc -std=cobol85`, qui refuse ce qui n'est pas dans la norme (contrôlé par `make test`). Pour y arriver, aucune extension de compilateur n'est utilisée :

- **Date de traitement** : lue dans une carte paramètre (fichier `PARAM`, déclaré `OPTIONAL`) plutôt que dans une variable d'environnement. Sans date, le programme prend le lendemain (`ACCEPT ... FROM DATE`, au format AAMMJJ de la norme, siècle ajouté).
- **Code retour** : `RETURN-CODE` n'est pas dans la norme. Chaque étape écrit son code (0, 4 ou 16) dans un fichier `CODERET`, que le script lit comme un ordonnanceur : 0 et 4, on continue, 16, on arrête.
- **Pas de `FUNCTION TRIM`** (arrivée en COBOL 2002) : le paragraphe `1100-AJOUTER-ZONE` de `CSDEXPRT` cherche lui-même les bornes du texte.
- Seule entorse : `ORGANIZATION LINE SEQUENTIAL`, pour des fichiers texte lisibles. Elle n'est pas dans la norme de 1985 mais tous les compilateurs la connaissent, isCOBOL et GnuCOBOL compris. Les fonctions de date (`INTEGER-OF-DATE`) viennent de l'amendement de 1989 à COBOL 85.

### GnuCOBOL et isCOBOL

| | GnuCOBOL | isCOBOL (Veryant) |
|---|---|---|
| Licence | Libre et gratuit | Commercial, licence payante (version d'essai sur demande) |
| Compilation | COBOL traduit en C, puis exécutable natif | COBOL compilé en classes Java, exécuté sur la JVM par `iscrun` |
| Code COBOL 85 | Compilé tel quel | Compilé tel quel : les mêmes sources servent aux deux |
| Ce qu'il ajoute | Compatibilité avec les dialectes IBM et Micro Focus | Appel de classes Java, écrans graphiques et web, SQL embarqué, fichiers c-tree lisibles en SQL via ODBC, outils de débogage et de supervision |

### Avec isCOBOL

- **Noms de fichiers** : chaque `ASSIGN TO "ARTICLES"` est résolu par la variable d'environnement `ARTICLES` exportée par `run.sh`, grâce à `iscobol.file.env_naming=true` dans `iscobol.properties`. Un chemin fixe peut aussi être donné par la propriété `iscobol.articles` ([doc Veryant](https://support.veryant.com/phpkb/print.php?id=123)).
- **Configuration** : `iscrun -c iscobol.properties PROGRAMME` charge le fichier de propriétés ([doc Veryant](https://support.veryant.com/phpkb/print.php?id=31)).
- **Obtenir isCOBOL** : Veryant propose une **Trial Edition** avec une licence temporaire, à demander sur la [page des éditions](https://www.veryant.com/editions.html) ou à info@veryant.com. Les options exactes de `iscc` (`-sp` pour les copybooks, `-od` pour le dossier de sortie) sont à vérifier avec `iscc -help` selon la version.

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
| `FILE STATUS` + code retour | `9900-`, `9990-` | 0 = OK, 4 = OK avec rejets, 16 = erreur, écrit dans `CODERET`. La chaîne s'arrête au-delà de 4 |
| Carte paramètre `OPTIONAL` | `1050-LIRE-PARAM` | La date de traitement est donnée par le script, comme une carte SYSIN |
| Zones d'édition, `DECIMAL-POINT IS COMMA` | `L-DETAIL`, `L-STAT` | Montants au format français dans le compte rendu |
| Noms logiques de fichiers | `SELECT ... ASSIGN` + variables de `run.sh` | Les chemins sont donnés à l'exécution, comme des cartes DD en JCL |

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

---

Projet de Maulde Regnier, réalisé avec l'aide d'une IA.
