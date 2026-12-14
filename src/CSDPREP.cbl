      *================================================================*
      * PROGRAMME  : CSDPREP                                           *
      * OBJET      : Traitement batch de nuit des commandes magasins   *
      *              d'une plateforme logistique de produits frais.    *
      *              - charge le fichier articles en memoire           *
      *              - trie les commandes par magasin / commande       *
      *              - controle chaque ligne (rejets motives E01 a E07)*
      *              - reserve le stock (service complet / partiel /   *
      *                rupture) et produit les lignes de preparation   *
      *                pour l'entrepot                                 *
      *              - edite un compte rendu avec rupture par magasin  *
      *                et la liste des articles a reapprovisionner     *
      *              - reecrit le fichier articles mis a jour          *
      * AUTEUR     : Maulde Regnier                                    *
      * DATE       : decembre 2026                                     *
      * COMPILATION: iscc -sp=copy src/CSDPREP.cbl (isCOBOL)           *
      *              cobc -x -std=cobol85 -I copy src/CSDPREP.cbl      *
      * CODE RETOUR: 0 = OK, 4 = OK avec rejets ou aucune commande     *
      *              recue (alerte), 16 = erreur fichier               *
      * CIBLE      : isCOBOL (Veryant). COBOL 85 standard, sans        *
      *              extension propre a un compilateur.                *
      *----------------------------------------------------------------*
      * FICHIERS (noms logiques, surchargeables par variable           *
      * d'environnement du meme nom, comme une carte DD en JCL) :      *
      *   ARTICLES  entree   fichier articles trie par code            *
      *   MAGASINS  entree   referentiel des magasins trie par code    *
      *   COMMANDES entree   lignes de commandes magasins              *
      *   ARTMAJ    sortie   fichier articles avec stock mis a jour    *
      *   PREPA     sortie   lignes de preparation (vers le WMS)       *
      *   REJETS    sortie   lignes rejetees + motif                   *
      *   RAPPORT   sortie   compte rendu d'exploitation               *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSDPREP.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
           DECIMAL-POINT IS COMMA.

       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT F-ARTICLES  ASSIGN TO "ARTICLES"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-ARTICLES.
           SELECT F-MAGASINS  ASSIGN TO "MAGASINS"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-MAGASINS.
           SELECT F-COMMANDES ASSIGN TO "COMMANDES"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-COMMANDES.
           SELECT F-ARTMAJ    ASSIGN TO "ARTMAJ"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-ARTMAJ.
           SELECT F-PREPA     ASSIGN TO "PREPA"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-PREPA.
           SELECT F-REJETS    ASSIGN TO "REJETS"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-REJETS.
           SELECT F-RAPPORT   ASSIGN TO "RAPPORT"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-RAPPORT.
           SELECT OPTIONAL F-PARAM ASSIGN TO "PARAM"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-PARAM.
           SELECT F-CODERET  ASSIGN TO "CODERET"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-CODERET.
           SELECT F-TRI       ASSIGN TO "SORTWK".

       DATA DIVISION.
       FILE SECTION.
       FD  F-ARTICLES.
       01  E-ARTICLE.
           COPY ARTICLE.

       FD  F-MAGASINS.
       01  E-MAGASIN.
           COPY MAGASIN.

       FD  F-COMMANDES.
       01  E-COMMANDE              PIC X(40).

       FD  F-ARTMAJ.
       01  S-ARTICLE               PIC X(60).

       FD  F-PREPA.
       01  S-PREPA.
           COPY PREPA.

      *    une ligne rejetee = la ligne de commande d'origine (40 car.)
      *    + code + libelle : on corrige les 40 premiers caracteres et
      *    on les renvoie tels quels dans le fichier COMMANDES suivant
       FD  F-REJETS.
       01  S-REJET.
           05  REJ-COMMANDE        PIC X(40).
           05  REJ-CODE            PIC X(03).
           05  FILLER              PIC X(01).
           05  REJ-LIBELLE         PIC X(36).

       FD  F-RAPPORT.
       01  S-LIGNE                 PIC X(80).

      *    carte parametre : date de traitement AAAAMMJJ (facultative)
       FD  F-PARAM.
       01  E-PARAM                 PIC X(08).
      *    code retour de l'etape, lu par le script de chaine
       FD  F-CODERET.
       01  S-CODERET               PIC 9(02).
       SD  F-TRI.
       01  T-COMMANDE.
           COPY COMMANDE.

       WORKING-STORAGE SECTION.
      *--- Codes retour des fichiers ----------------------------------*
       01  FS-ARTICLES             PIC XX.
       01  FS-MAGASINS             PIC XX.
       01  FS-COMMANDES            PIC XX.
       01  FS-ARTMAJ               PIC XX.
       01  FS-PREPA                PIC XX.
       01  FS-REJETS               PIC XX.
       01  FS-RAPPORT              PIC XX.
       01  FS-PARAM                PIC XX.
       01  FS-CODERET              PIC XX.
       01  WS-FS-CONTROLE          PIC XX.
       01  WS-NOM-FICHIER          PIC X(10).

      *--- Indicateurs ------------------------------------------------*
       01  WS-FIN-ARTICLES         PIC X VALUE "N".
           88  FIN-ARTICLES              VALUE "O".
       01  WS-FIN-MAGASINS         PIC X VALUE "N".
           88  FIN-MAGASINS              VALUE "O".
       01  WS-MAGASIN-CONNU        PIC X VALUE "N".
           88  MAGASIN-CONNU             VALUE "O".
           88  MAGASIN-INCONNU           VALUE "N".
       01  WS-FIN-TRI              PIC X VALUE "N".
           88  FIN-TRI                   VALUE "O".
       01  WS-LIGNE-VALIDE         PIC X VALUE "O".
           88  LIGNE-VALIDE              VALUE "O".
           88  LIGNE-REJETEE             VALUE "N".

      *--- Date de traitement (variable CSD_DATE_TRAITEMENT ou date du
      *    jour + 1 : on prepare les livraisons du lendemain) ---------*
       01  WS-DATE-ENV             PIC X(08).
       01  WS-DATE-TRAITEMENT      PIC X(08).
       01  WS-DATE-NUM             PIC 9(08).
       01  WS-DATE-COURTE          PIC 9(06).
       01  WS-DATE-EDITEE          PIC X(10).

      *--- Table des articles en memoire (recherche dichotomique) -----*
       01  WS-NB-ARTICLES          PIC 9(04) VALUE ZERO.
       01  WS-CODE-PRECEDENT       PIC X(06) VALUE LOW-VALUES.
       01  WS-TABLE-ARTICLES.
           05  WS-ARTICLE OCCURS 1 TO 2000 TIMES
                          DEPENDING ON WS-NB-ARTICLES
                          ASCENDING KEY IS TA-CODE
                          INDEXED BY IX-ART.
               10  TA-CODE         PIC X(06).
               10  TA-LIBELLE      PIC X(30).
               10  TA-RAYON        PIC X(03).
               10  TA-STOCK        PIC 9(06).
               10  TA-SEUIL        PIC 9(06).
               10  TA-PRIX         PIC 9(04)V99.
               10  TA-STOCK-INIT   PIC 9(06).
               10  TA-QTE-DEMANDEE PIC 9(07).

      *--- Table des magasins connus (referentiel MAGASINS) -----------*
       01  WS-NB-MAGASINS          PIC 9(04) VALUE ZERO.
       01  WS-MAG-PRECEDENT        PIC X(05) VALUE LOW-VALUES.
       01  WS-TABLE-MAGASINS.
           05  WS-MAGASIN OCCURS 1 TO 500 TIMES
                          DEPENDING ON WS-NB-MAGASINS
                          ASCENDING KEY IS TM-CODE
                          INDEXED BY IX-MAG.
               10  TM-CODE         PIC X(05).
               10  TM-NOM          PIC X(25).

      *--- Motifs de rejet : code et libelle ecrits dans REJETS, au   *
      *    meme endroit pour tous les controles. Le controle donne le *
      *    numero du motif (1 a 7), qui sert aussi a compter.         *
       01  WS-MOTIFS-VALEURS.
           05  FILLER  PIC X(39) VALUE
               "E01Magasin non renseigne".
           05  FILLER  PIC X(39) VALUE
               "E02Quantite non numerique".
           05  FILLER  PIC X(39) VALUE
               "E03Quantite nulle".
           05  FILLER  PIC X(39) VALUE
               "E04Date de livraison hors traitement".
           05  FILLER  PIC X(39) VALUE
               "E05Article inconnu".
           05  FILLER  PIC X(39) VALUE
               "E06Magasin inconnu".
           05  FILLER  PIC X(39) VALUE
               "E07Ligne en double (deja servie)".
       01  WS-MOTIFS REDEFINES WS-MOTIFS-VALEURS.
           05  WS-MOTIF OCCURS 7 TIMES.
               10  MO-CODE         PIC X(03).
               10  MO-LIBELLE      PIC X(36).
       01  WS-NB-MOTIFS            PIC 9(02) VALUE 7.
       01  WS-NUM-MOTIF            PIC 9(02).
      *    nombre de lignes rejetees par motif (mis a zero au debut)
       01  WS-COMPTEURS-MOTIFS.
           05  CPT-MOTIF           PIC 9(06) OCCURS 7 TIMES.

      *--- Derniere ligne servie, pour reperer les doublons. Les      *
      *    commandes sont triees par magasin, commande, article : une *
      *    ligne en double arrive juste apres celle deja servie.      *
       01  WS-DERNIERE-SERVIE.
           05  DS-MAGASIN          PIC X(05) VALUE LOW-VALUES.
           05  DS-NUMERO           PIC X(08) VALUE LOW-VALUES.
           05  DS-ARTICLE          PIC X(06) VALUE LOW-VALUES.

      *--- Zones de travail -------------------------------------------*
       01  WS-QTE                  PIC 9(05).
       01  WS-QTE-SERVIE           PIC 9(05).
       01  WS-MONTANT              PIC 9(07)V99.
       01  WS-MAGASIN-COURANT      PIC X(05) VALUE SPACES.
       01  WS-CODE-RETOUR          PIC 9(02) VALUE ZERO.

      *--- Compteurs et cumuls ----------------------------------------*
       01  CPT-LUES                PIC 9(06) VALUE ZERO.
       01  CPT-REJETS              PIC 9(06) VALUE ZERO.
       01  CPT-COMPLETES           PIC 9(06) VALUE ZERO.
       01  CPT-PARTIELLES          PIC 9(06) VALUE ZERO.
       01  CPT-RUPTURES            PIC 9(06) VALUE ZERO.
       01  CPT-ALERTES             PIC 9(06) VALUE ZERO.
       01  MAG-LIGNES              PIC 9(06) VALUE ZERO.
       01  MAG-COLIS               PIC 9(07) VALUE ZERO.
       01  MAG-MONTANT             PIC 9(09)V99 VALUE ZERO.
       01  TOT-COLIS-DEMANDES      PIC 9(07) VALUE ZERO.
       01  TOT-COLIS               PIC 9(07) VALUE ZERO.
       01  TOT-MONTANT             PIC 9(09)V99 VALUE ZERO.
       01  WS-TAUX-SERVICE         PIC 9(03)V9.

      *--- Lignes d'edition du compte rendu ---------------------------*
       01  L-TITRE.
           05  FILLER              PIC X(36) VALUE
               "CSD - PREPARATION DES LIVRAISONS DU ".
           05  L-TITRE-DATE        PIC X(10).
           05  FILLER              PIC X(34) VALUE
               "                 PROGRAMME CSDPREP".
       01  L-TIRETS                PIC X(80) VALUE ALL "-".
       01  L-EGAL                  PIC X(80) VALUE ALL "=".
       01  L-ENTETE-MAG.
           05  FILLER              PIC X(10) VALUE "MAGASIN : ".
           05  L-EM-MAGASIN        PIC X(05).
           05  FILLER              PIC X(01) VALUE SPACE.
           05  L-EM-NOM            PIC X(25).
       01  L-ENTETE-COL.
           05  FILLER              PIC X(40) VALUE
               "  COMMANDE ARTICLE LIBELLE              ".
           05  FILLER              PIC X(40) VALUE
               "     DEMANDE SERVIE ST   MONTANT HT".
       01  L-DETAIL.
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-D-NUMERO          PIC X(08).
           05  FILLER              PIC X(01) VALUE SPACE.
           05  L-D-ARTICLE         PIC X(06).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-D-LIBELLE         PIC X(26).
           05  FILLER              PIC X(01) VALUE SPACE.
           05  L-D-DEMANDE         PIC ZZ.ZZ9.
           05  FILLER              PIC X(01) VALUE SPACE.
           05  L-D-SERVI           PIC ZZ.ZZ9.
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-D-STATUT          PIC X(01).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-D-MONTANT         PIC Z.ZZZ.ZZ9,99.
       01  L-TOTAL-MAG.
           05  FILLER              PIC X(12) VALUE "  TOTAL MAG ".
           05  L-TM-MAGASIN        PIC X(05).
           05  FILLER              PIC X(03) VALUE " : ".
           05  L-TM-LIGNES         PIC ZZ9.
           05  FILLER              PIC X(08) VALUE " lignes ".
           05  L-TM-COLIS          PIC ZZZ.ZZ9.
           05  FILLER              PIC X(07) VALUE " colis ".
           05  FILLER              PIC X(11) VALUE SPACES.
           05  L-TM-MONTANT        PIC ZZZ.ZZZ.ZZ9,99.
           05  FILLER              PIC X(04) VALUE " EUR".
       01  L-STAT.
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-ST-LIBELLE        PIC X(40).
           05  L-ST-VALEUR         PIC ZZZ.ZZZ.ZZ9,99.
       01  L-STAT-ENTIER.
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-SE-LIBELLE        PIC X(40).
           05  L-SE-VALEUR         PIC ZZZ.ZZZ.ZZ9.
       01  L-ALERTE.
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-AL-CODE           PIC X(06).
           05  FILLER              PIC X(01) VALUE SPACE.
           05  L-AL-LIBELLE        PIC X(30).
           05  FILLER              PIC X(01) VALUE SPACE.
           05  L-AL-RAYON          PIC X(03).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-AL-STOCK          PIC ZZZ.ZZ9.
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-AL-SEUIL          PIC ZZZ.ZZ9.
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-AL-A-COMMANDER    PIC ZZZ.ZZ9.
       01  L-MOTIF.
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-MO-CODE           PIC X(03).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-MO-LIBELLE        PIC X(36).
           05  L-MO-NOMBRE         PIC ZZZ.ZZ9.

       PROCEDURE DIVISION.
      *================================================================*
       0000-PRINCIPAL.
           PERFORM 1000-INITIALISATION
           PERFORM 2000-CHARGER-ARTICLES
           PERFORM 2500-CHARGER-MAGASINS
      *    DUPLICATES IN ORDER : deux lignes de meme cle restent dans
      *    l'ordre de reception, c'est la premiere recue qui est servie
           SORT F-TRI
                ON ASCENDING KEY CMD-MAGASIN
                   ASCENDING KEY CMD-NUMERO
                   ASCENDING KEY CMD-ARTICLE
                WITH DUPLICATES IN ORDER
                USING F-COMMANDES
                OUTPUT PROCEDURE IS 3000-TRAITER-COMMANDES
           PERFORM 8000-EDITER-SYNTHESE
           PERFORM 8500-REECRIRE-ARTICLES
           PERFORM 9000-FIN
           .

      *================================================================*
       1000-INITIALISATION.
           PERFORM 1050-LIRE-PARAM
           IF WS-DATE-ENV IS NUMERIC
              MOVE WS-DATE-ENV TO WS-DATE-TRAITEMENT
           ELSE
      *       livraisons du lendemain : date du jour + 1
              ACCEPT WS-DATE-COURTE FROM DATE
      *       DATE donne AAMMJJ en COBOL 85 : on ajoute le siecle
              COMPUTE WS-DATE-NUM = 20000000 + WS-DATE-COURTE
              COMPUTE WS-DATE-NUM = FUNCTION DATE-OF-INTEGER
                      (FUNCTION INTEGER-OF-DATE (WS-DATE-NUM) + 1)
              MOVE WS-DATE-NUM TO WS-DATE-TRAITEMENT
           END-IF
           STRING WS-DATE-TRAITEMENT(7:2) "/"
                  WS-DATE-TRAITEMENT(5:2) "/"
                  WS-DATE-TRAITEMENT(1:4)
                  DELIMITED BY SIZE INTO WS-DATE-EDITEE
           MOVE WS-DATE-EDITEE TO L-TITRE-DATE
           INITIALIZE WS-COMPTEURS-MOTIFS

           OPEN OUTPUT F-PREPA
           MOVE FS-PREPA   TO WS-FS-CONTROLE
           MOVE "PREPA"    TO WS-NOM-FICHIER
           PERFORM 9900-CONTROLER-OUVERTURE
           OPEN OUTPUT F-REJETS
           MOVE FS-REJETS  TO WS-FS-CONTROLE
           MOVE "REJETS"   TO WS-NOM-FICHIER
           PERFORM 9900-CONTROLER-OUVERTURE
           OPEN OUTPUT F-RAPPORT
           MOVE FS-RAPPORT TO WS-FS-CONTROLE
           MOVE "RAPPORT"  TO WS-NOM-FICHIER
           PERFORM 9900-CONTROLER-OUVERTURE

           WRITE S-LIGNE FROM L-EGAL
           WRITE S-LIGNE FROM L-TITRE
           WRITE S-LIGNE FROM L-EGAL
           .

      *================================================================*
      * Chargement du fichier articles dans une table triee.           *
      * Le fichier doit etre trie par code : on le verifie, car la     *
      * recherche dichotomique (SEARCH ALL) en depend.                 *
      *================================================================*
       2000-CHARGER-ARTICLES.
           OPEN INPUT F-ARTICLES
           MOVE FS-ARTICLES TO WS-FS-CONTROLE
           MOVE "ARTICLES"  TO WS-NOM-FICHIER
           PERFORM 9900-CONTROLER-OUVERTURE
           PERFORM UNTIL FIN-ARTICLES
              READ F-ARTICLES
                 AT END
                    SET FIN-ARTICLES TO TRUE
                 NOT AT END
                    PERFORM 2100-STOCKER-ARTICLE
              END-READ
           END-PERFORM
           CLOSE F-ARTICLES
           DISPLAY "CSDPREP - articles charges : " WS-NB-ARTICLES
           .

       2100-STOCKER-ARTICLE.
           IF ART-CODE NOT > WS-CODE-PRECEDENT
              DISPLAY "CSDPREP - ERREUR fichier articles non trie "
                      "ou en double, code " ART-CODE
              CLOSE F-ARTICLES
              MOVE 16 TO WS-CODE-RETOUR
              PERFORM 9000-FIN
           END-IF
           IF WS-NB-ARTICLES = 2000
              DISPLAY "CSDPREP - ERREUR table articles pleine"
              CLOSE F-ARTICLES
              MOVE 16 TO WS-CODE-RETOUR
              PERFORM 9000-FIN
           END-IF
           MOVE ART-CODE TO WS-CODE-PRECEDENT
           ADD 1 TO WS-NB-ARTICLES
           MOVE ART-CODE    TO TA-CODE      (WS-NB-ARTICLES)
           MOVE ART-LIBELLE TO TA-LIBELLE   (WS-NB-ARTICLES)
           MOVE ART-RAYON   TO TA-RAYON     (WS-NB-ARTICLES)
           MOVE ART-STOCK   TO TA-STOCK     (WS-NB-ARTICLES)
                               TA-STOCK-INIT (WS-NB-ARTICLES)
           MOVE ART-SEUIL   TO TA-SEUIL     (WS-NB-ARTICLES)
           MOVE ART-PRIX    TO TA-PRIX      (WS-NB-ARTICLES)
           MOVE ZERO        TO TA-QTE-DEMANDEE (WS-NB-ARTICLES)
           .

      *================================================================*
      * Chargement du referentiel magasins, sur le meme modele que les *
      * articles : fichier trie par code, verifie a la lecture.        *
      *================================================================*
       2500-CHARGER-MAGASINS.
           OPEN INPUT F-MAGASINS
           MOVE FS-MAGASINS TO WS-FS-CONTROLE
           MOVE "MAGASINS"  TO WS-NOM-FICHIER
           PERFORM 9900-CONTROLER-OUVERTURE
           PERFORM UNTIL FIN-MAGASINS
              READ F-MAGASINS
                 AT END
                    SET FIN-MAGASINS TO TRUE
                 NOT AT END
                    PERFORM 2600-STOCKER-MAGASIN
              END-READ
           END-PERFORM
           CLOSE F-MAGASINS
           DISPLAY "CSDPREP - magasins charges : " WS-NB-MAGASINS
           .

       2600-STOCKER-MAGASIN.
           IF MAG-CODE NOT > WS-MAG-PRECEDENT
              DISPLAY "CSDPREP - ERREUR fichier magasins non trie "
                      "ou en double, code " MAG-CODE
              CLOSE F-MAGASINS
              MOVE 16 TO WS-CODE-RETOUR
              PERFORM 9000-FIN
           END-IF
           IF WS-NB-MAGASINS = 500
              DISPLAY "CSDPREP - ERREUR table magasins pleine"
              CLOSE F-MAGASINS
              MOVE 16 TO WS-CODE-RETOUR
              PERFORM 9000-FIN
           END-IF
           MOVE MAG-CODE TO WS-MAG-PRECEDENT
           ADD 1 TO WS-NB-MAGASINS
           MOVE MAG-CODE TO TM-CODE (WS-NB-MAGASINS)
           MOVE MAG-NOM  TO TM-NOM  (WS-NB-MAGASINS)
           .

      *================================================================*
      * Procedure de sortie du tri : lecture des commandes triees,     *
      * avec rupture de controle sur le magasin.                       *
      *================================================================*
       3000-TRAITER-COMMANDES.
           PERFORM 3900-LIRE-TRI
           PERFORM UNTIL FIN-TRI
              MOVE CMD-MAGASIN TO WS-MAGASIN-COURANT
              PERFORM 3100-DEBUT-MAGASIN
              PERFORM UNTIL FIN-TRI
                         OR CMD-MAGASIN NOT = WS-MAGASIN-COURANT
                 PERFORM 3200-TRAITER-LIGNE
                 PERFORM 3900-LIRE-TRI
              END-PERFORM
              PERFORM 3800-FIN-MAGASIN
           END-PERFORM
           .

      *    le magasin est cherche une seule fois, au changement de
      *    magasin : toutes ses lignes partagent le resultat
       3100-DEBUT-MAGASIN.
           MOVE ZERO TO MAG-LIGNES MAG-COLIS MAG-MONTANT
           MOVE WS-MAGASIN-COURANT TO L-EM-MAGASIN
           SEARCH ALL WS-MAGASIN
              AT END
                 SET MAGASIN-INCONNU TO TRUE
                 MOVE "*** MAGASIN INCONNU ***" TO L-EM-NOM
              WHEN TM-CODE (IX-MAG) = WS-MAGASIN-COURANT
                 SET MAGASIN-CONNU TO TRUE
                 MOVE TM-NOM (IX-MAG) TO L-EM-NOM
           END-SEARCH
           MOVE SPACES TO S-LIGNE
           WRITE S-LIGNE
           WRITE S-LIGNE FROM L-ENTETE-MAG
           WRITE S-LIGNE FROM L-ENTETE-COL
           WRITE S-LIGNE FROM L-TIRETS
           .

       3200-TRAITER-LIGNE.
           ADD 1 TO CPT-LUES
           SET LIGNE-VALIDE TO TRUE
           PERFORM 3300-CONTROLER-LIGNE
           IF LIGNE-VALIDE
              PERFORM 3400-RESERVER-STOCK
           END-IF
           .

      *----------------------------------------------------------------*
      * Controles : le premier controle en erreur donne le motif.      *
      * Chaque controle ne fait que choisir le numero du motif ; le    *
      * code, le libelle et le comptage sont faits une seule fois.     *
      *----------------------------------------------------------------*
       3300-CONTROLER-LIGNE.
           MOVE ZERO TO WS-NUM-MOTIF
           EVALUATE TRUE
              WHEN CMD-MAGASIN = SPACES
                 MOVE 1 TO WS-NUM-MOTIF
              WHEN MAGASIN-INCONNU
                 MOVE 6 TO WS-NUM-MOTIF
              WHEN CMD-QTE IS NOT NUMERIC
                 MOVE 2 TO WS-NUM-MOTIF
              WHEN CMD-QTE = ZERO
                 MOVE 3 TO WS-NUM-MOTIF
              WHEN CMD-DATE NOT = WS-DATE-TRAITEMENT
                 MOVE 4 TO WS-NUM-MOTIF
      *       meme magasin, commande et article que la ligne servie
      *       juste avant : la ligne a ete envoyee deux fois
              WHEN CMD-MAGASIN = DS-MAGASIN
               AND CMD-NUMERO  = DS-NUMERO
               AND CMD-ARTICLE = DS-ARTICLE
                 MOVE 7 TO WS-NUM-MOTIF
              WHEN OTHER
                 SEARCH ALL WS-ARTICLE
                    AT END
                       MOVE 5 TO WS-NUM-MOTIF
                    WHEN TA-CODE (IX-ART) = CMD-ARTICLE
                       CONTINUE
                 END-SEARCH
           END-EVALUATE
           IF WS-NUM-MOTIF > ZERO
              SET LIGNE-REJETEE TO TRUE
              MOVE SPACES                     TO S-REJET
              MOVE T-COMMANDE                 TO REJ-COMMANDE
              MOVE MO-CODE    (WS-NUM-MOTIF)  TO REJ-CODE
              MOVE MO-LIBELLE (WS-NUM-MOTIF)  TO REJ-LIBELLE
              WRITE S-REJET
              ADD 1 TO CPT-REJETS
              ADD 1 TO CPT-MOTIF (WS-NUM-MOTIF)
           END-IF
           .

      *----------------------------------------------------------------*
      * Reservation du stock : on sert ce qui est disponible.          *
      *----------------------------------------------------------------*
       3400-RESERVER-STOCK.
           MOVE SPACES  TO S-PREPA
           MOVE CMD-QTE TO WS-QTE
           ADD WS-QTE TO TA-QTE-DEMANDEE (IX-ART)
                         TOT-COLIS-DEMANDES
           EVALUATE TRUE
              WHEN TA-STOCK (IX-ART) >= WS-QTE
                 MOVE WS-QTE TO WS-QTE-SERVIE
                 MOVE "C"    TO PRP-STATUT
                 ADD 1 TO CPT-COMPLETES
              WHEN TA-STOCK (IX-ART) > ZERO
                 MOVE TA-STOCK (IX-ART) TO WS-QTE-SERVIE
                 MOVE "P"    TO PRP-STATUT
                 ADD 1 TO CPT-PARTIELLES
              WHEN OTHER
                 MOVE ZERO   TO WS-QTE-SERVIE
                 MOVE "R"    TO PRP-STATUT
                 ADD 1 TO CPT-RUPTURES
           END-EVALUATE
           SUBTRACT WS-QTE-SERVIE FROM TA-STOCK (IX-ART)
           COMPUTE WS-MONTANT ROUNDED =
                   WS-QTE-SERVIE * TA-PRIX (IX-ART)

           MOVE CMD-MAGASIN       TO PRP-MAGASIN
           MOVE CMD-NUMERO        TO PRP-NUMERO
           MOVE CMD-ARTICLE       TO PRP-ARTICLE
           MOVE TA-RAYON (IX-ART) TO PRP-RAYON
           MOVE WS-QTE            TO PRP-QTE-DEMANDEE
           MOVE WS-QTE-SERVIE     TO PRP-QTE-SERVIE
           MOVE WS-MONTANT        TO PRP-MONTANT
           WRITE S-PREPA
      *    on retient la ligne servie pour reperer un doublon (E07)
           MOVE CMD-MAGASIN TO DS-MAGASIN
           MOVE CMD-NUMERO  TO DS-NUMERO
           MOVE CMD-ARTICLE TO DS-ARTICLE

           MOVE CMD-NUMERO           TO L-D-NUMERO
           MOVE CMD-ARTICLE          TO L-D-ARTICLE
           MOVE TA-LIBELLE (IX-ART)  TO L-D-LIBELLE
           MOVE WS-QTE               TO L-D-DEMANDE
           MOVE WS-QTE-SERVIE        TO L-D-SERVI
           MOVE PRP-STATUT           TO L-D-STATUT
           MOVE WS-MONTANT           TO L-D-MONTANT
           WRITE S-LIGNE FROM L-DETAIL

           ADD 1             TO MAG-LIGNES
           ADD WS-QTE-SERVIE TO MAG-COLIS  TOT-COLIS
           ADD WS-MONTANT    TO MAG-MONTANT TOT-MONTANT
           .

       3800-FIN-MAGASIN.
           MOVE WS-MAGASIN-COURANT TO L-TM-MAGASIN
           MOVE MAG-LIGNES         TO L-TM-LIGNES
           MOVE MAG-COLIS          TO L-TM-COLIS
           MOVE MAG-MONTANT        TO L-TM-MONTANT
           WRITE S-LIGNE FROM L-TIRETS
           WRITE S-LIGNE FROM L-TOTAL-MAG
           .

       3900-LIRE-TRI.
           RETURN F-TRI
              AT END SET FIN-TRI TO TRUE
           END-RETURN
           .

      *================================================================*
      * Synthese de fin de traitement et alertes de reappro.           *
      *================================================================*
       8000-EDITER-SYNTHESE.
           MOVE SPACES TO S-LIGNE
           WRITE S-LIGNE
           WRITE S-LIGNE FROM L-EGAL
           MOVE "SYNTHESE" TO S-LIGNE
           WRITE S-LIGNE
           WRITE S-LIGNE FROM L-EGAL
      *    fichier de commandes vide : la nuit s'est deroulee sans rien
      *    a preparer, ce qui n'est pas normal (envoi magasins perdu ?)
           IF CPT-LUES = ZERO
              MOVE "  ALERTE : AUCUNE COMMANDE RECUE" TO S-LIGNE
              WRITE S-LIGNE
              MOVE "  verifier la reception des fichiers magasins"
                   TO S-LIGNE
              WRITE S-LIGNE
           END-IF
           MOVE "Lignes de commande lues"   TO L-SE-LIBELLE
           MOVE CPT-LUES                     TO L-SE-VALEUR
           WRITE S-LIGNE FROM L-STAT-ENTIER
           MOVE "  dont servies completes"  TO L-SE-LIBELLE
           MOVE CPT-COMPLETES                TO L-SE-VALEUR
           WRITE S-LIGNE FROM L-STAT-ENTIER
           MOVE "  dont servies partielles" TO L-SE-LIBELLE
           MOVE CPT-PARTIELLES               TO L-SE-VALEUR
           WRITE S-LIGNE FROM L-STAT-ENTIER
           MOVE "  dont en rupture"         TO L-SE-LIBELLE
           MOVE CPT-RUPTURES                 TO L-SE-VALEUR
           WRITE S-LIGNE FROM L-STAT-ENTIER
           MOVE "  dont rejetees"           TO L-SE-LIBELLE
           MOVE CPT-REJETS                   TO L-SE-VALEUR
           WRITE S-LIGNE FROM L-STAT-ENTIER
           MOVE "Colis demandes (lignes valides)" TO L-SE-LIBELLE
           MOVE TOT-COLIS-DEMANDES           TO L-SE-VALEUR
           WRITE S-LIGNE FROM L-STAT-ENTIER
           MOVE "Colis a preparer"          TO L-SE-LIBELLE
           MOVE TOT-COLIS                    TO L-SE-VALEUR
           WRITE S-LIGNE FROM L-STAT-ENTIER
           IF TOT-COLIS-DEMANDES > ZERO
              COMPUTE WS-TAUX-SERVICE ROUNDED =
                      TOT-COLIS * 100 / TOT-COLIS-DEMANDES
           ELSE
              MOVE ZERO TO WS-TAUX-SERVICE
           END-IF
           MOVE "Taux de service colis (%)" TO L-ST-LIBELLE
           MOVE WS-TAUX-SERVICE              TO L-ST-VALEUR
           WRITE S-LIGNE FROM L-STAT
           MOVE "Valeur HT a livrer (EUR)"  TO L-ST-LIBELLE
           MOVE TOT-MONTANT                  TO L-ST-VALEUR
           WRITE S-LIGNE FROM L-STAT

      *    detail des rejets par motif, pour savoir quoi corriger
      *    avec les magasins avant de renvoyer les lignes
           MOVE SPACES TO S-LIGNE
           WRITE S-LIGNE
           MOVE "REJETS PAR MOTIF (fichier REJETS, lignes a corriger)"
                TO S-LIGNE
           WRITE S-LIGNE
           MOVE "  CODE MOTIF                                LIGNES"
                TO S-LIGNE
           WRITE S-LIGNE
           WRITE S-LIGNE FROM L-TIRETS
           PERFORM VARYING WS-NUM-MOTIF FROM 1 BY 1
                   UNTIL WS-NUM-MOTIF > WS-NB-MOTIFS
              MOVE MO-CODE    (WS-NUM-MOTIF) TO L-MO-CODE
              MOVE MO-LIBELLE (WS-NUM-MOTIF) TO L-MO-LIBELLE
              MOVE CPT-MOTIF  (WS-NUM-MOTIF) TO L-MO-NOMBRE
              WRITE S-LIGNE FROM L-MOTIF
           END-PERFORM

           MOVE SPACES TO S-LIGNE
           WRITE S-LIGNE
           MOVE "ARTICLES A REAPPROVISIONNER (stock < seuil)"
                TO S-LIGNE
           WRITE S-LIGNE
           STRING "  CODE   LIBELLE                        RAY"
                  "    STOCK    SEUIL  A CDER"
                  DELIMITED BY SIZE INTO S-LIGNE
           WRITE S-LIGNE
           WRITE S-LIGNE FROM L-TIRETS
           PERFORM VARYING IX-ART FROM 1 BY 1
                   UNTIL IX-ART > WS-NB-ARTICLES
              IF TA-STOCK (IX-ART) < TA-SEUIL (IX-ART)
                 ADD 1 TO CPT-ALERTES
                 MOVE TA-CODE    (IX-ART) TO L-AL-CODE
                 MOVE TA-LIBELLE (IX-ART) TO L-AL-LIBELLE
                 MOVE TA-RAYON   (IX-ART) TO L-AL-RAYON
                 MOVE TA-STOCK   (IX-ART) TO L-AL-STOCK
                 MOVE TA-SEUIL   (IX-ART) TO L-AL-SEUIL
      *          quantite proposee : 2 x seuil - stock restant
                 COMPUTE L-AL-A-COMMANDER =
                         2 * TA-SEUIL (IX-ART) - TA-STOCK (IX-ART)
                 WRITE S-LIGNE FROM L-ALERTE
              END-IF
           END-PERFORM
           IF CPT-ALERTES = ZERO
              MOVE "  Aucun article sous le seuil" TO S-LIGNE
              WRITE S-LIGNE
           END-IF
           WRITE S-LIGNE FROM L-EGAL
           .

       8500-REECRIRE-ARTICLES.
           OPEN OUTPUT F-ARTMAJ
           MOVE FS-ARTMAJ TO WS-FS-CONTROLE
           MOVE "ARTMAJ"  TO WS-NOM-FICHIER
           PERFORM 9900-CONTROLER-OUVERTURE
           PERFORM VARYING IX-ART FROM 1 BY 1
                   UNTIL IX-ART > WS-NB-ARTICLES
              MOVE SPACES                TO E-ARTICLE
              MOVE TA-CODE    (IX-ART)   TO ART-CODE
              MOVE TA-LIBELLE (IX-ART)   TO ART-LIBELLE
              MOVE TA-RAYON   (IX-ART)   TO ART-RAYON
              MOVE TA-STOCK   (IX-ART)   TO ART-STOCK
              MOVE TA-SEUIL   (IX-ART)   TO ART-SEUIL
              MOVE TA-PRIX    (IX-ART)   TO ART-PRIX
              WRITE S-ARTICLE FROM E-ARTICLE
           END-PERFORM
           CLOSE F-ARTMAJ
           .

      *----------------------------------------------------------------*
      * Lecture de la carte parametre (date de traitement). Fichier    *
      * OPTIONAL : s'il est absent ou vide, la date reste a blanc.     *
      *----------------------------------------------------------------*
       1050-LIRE-PARAM.
           MOVE SPACES TO WS-DATE-ENV
           OPEN INPUT F-PARAM
           IF FS-PARAM = "00"
              READ F-PARAM
                 AT END MOVE SPACES TO E-PARAM
              END-READ
              MOVE E-PARAM TO WS-DATE-ENV
              CLOSE F-PARAM
           END-IF
           .

      *================================================================*
       9000-FIN.
           CLOSE F-PREPA F-REJETS F-RAPPORT
      *    4 = avertissement : des rejets a traiter, ou aucune
      *    commande recue (la chaine continue, l'exploitant est alerte)
           IF WS-CODE-RETOUR = ZERO
              IF CPT-REJETS > ZERO OR CPT-LUES = ZERO
                 MOVE 4 TO WS-CODE-RETOUR
              END-IF
           END-IF
           IF WS-CODE-RETOUR = 4 AND CPT-LUES = ZERO
              DISPLAY "CSDPREP - ALERTE aucune commande recue"
           END-IF
           DISPLAY "CSDPREP - lignes lues      : " CPT-LUES
           DISPLAY "CSDPREP - lignes rejetees  : " CPT-REJETS
           DISPLAY "CSDPREP - alertes reappro  : " CPT-ALERTES
           DISPLAY "CSDPREP - code retour      : " WS-CODE-RETOUR
           PERFORM 9990-ECRIRE-CODE-RETOUR
           STOP RUN
           .

       9900-CONTROLER-OUVERTURE.
           IF WS-FS-CONTROLE NOT = "00"
              DISPLAY "CSDPREP - ERREUR ouverture " WS-NOM-FICHIER
                      " file status " WS-FS-CONTROLE
              MOVE 16 TO WS-CODE-RETOUR
              PERFORM 9000-FIN
           END-IF
           .

      *----------------------------------------------------------------*
      * Code retour de l'etape (0, 4 ou 16) ecrit dans CODERET : le    *
      * script de chaine le lit, sans registre propre a un compilateur.*
      *----------------------------------------------------------------*
       9990-ECRIRE-CODE-RETOUR.
           OPEN OUTPUT F-CODERET
           IF FS-CODERET = "00"
              MOVE WS-CODE-RETOUR TO S-CODERET
              WRITE S-CODERET
              CLOSE F-CODERET
           END-IF
           .
