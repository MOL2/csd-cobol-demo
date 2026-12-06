      *================================================================*
      * PROGRAMME  : CSDBONS                                           *
      * OBJET      : Edition des bons de preparation remis aux         *
      *              operateurs de l'entrepot.                         *
      *              - un bon par magasin, numerote                    *
      *              - lignes regroupees par zone de l'entrepot        *
      *                (rayon), pour un parcours de prelevement        *
      *                sans aller-retour (ici dans l'ordre du code     *
      *                zone, a remplacer par l'ordre du parcours reel) *
      *              - case a cocher et quantite prelevee a noter      *
      *              - ruptures signalees "ne pas prelever"            *
      *              - total de colis par zone et par bon              *
      * ENTREES    : PREPA  (lignes de preparation de CSDPREP)         *
      *              ARTMAJ (articles, pour le libelle)                *
      * SORTIE     : BONS   (bons de preparation a imprimer)           *
      * AUTEUR     : Maulde Regnier                                    *
      * COMPILATION: iscc -sp=copy src/CSDBONS.cbl (isCOBOL)           *
      *              cobc -x -std=cobol85 -I copy src/CSDBONS.cbl      *
      * CODE RETOUR: 0 = OK, 16 = erreur fichier                       *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSDBONS.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
           DECIMAL-POINT IS COMMA.

       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT F-ARTICLES ASSIGN TO "ARTMAJ"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-ARTICLES.
           SELECT F-PREPA    ASSIGN TO "PREPA"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-PREPA.
           SELECT F-BONS     ASSIGN TO "BONS"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-BONS.
           SELECT OPTIONAL F-PARAM ASSIGN TO "PARAM"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-PARAM.
           SELECT F-CODERET  ASSIGN TO "CODERET"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-CODERET.
           SELECT F-TRI      ASSIGN TO "SORTWK".

       DATA DIVISION.
       FILE SECTION.
       FD  F-ARTICLES.
       01  E-ARTICLE.
           COPY ARTICLE.

       FD  F-PREPA.
       01  E-PREPA                 PIC X(50).

       FD  F-BONS.
       01  S-LIGNE                 PIC X(80).

      *    carte parametre : date de traitement AAAAMMJJ (facultative)
       FD  F-PARAM.
       01  E-PARAM                 PIC X(08).
      *    code retour de l'etape, lu par le script de chaine
       FD  F-CODERET.
       01  S-CODERET               PIC 9(02).
       SD  F-TRI.
       01  T-PREPA.
           COPY PREPA.

       WORKING-STORAGE SECTION.
       01  FS-ARTICLES             PIC XX.
       01  FS-PREPA                PIC XX.
       01  FS-BONS                 PIC XX.
       01  FS-PARAM                PIC XX.
       01  FS-CODERET              PIC XX.
       01  WS-CODE-RETOUR          PIC 9(02) VALUE ZERO.

       01  WS-FIN-ARTICLES         PIC X VALUE "N".
           88  FIN-ARTICLES              VALUE "O".
       01  WS-FIN-TRI              PIC X VALUE "N".
           88  FIN-TRI                   VALUE "O".

       01  WS-DATE-ENV             PIC X(08).
       01  WS-DATE-NUM             PIC 9(08).
       01  WS-DATE-COURTE          PIC 9(06).
       01  WS-DATE-EDITEE          PIC X(10).

      *--- Table des articles (libelles) ------------------------------*
       01  WS-NB-ARTICLES          PIC 9(04) VALUE ZERO.
       01  WS-TABLE-ARTICLES.
           05  WS-ARTICLE OCCURS 1 TO 2000 TIMES
                          DEPENDING ON WS-NB-ARTICLES
                          ASCENDING KEY IS TA-CODE
                          INDEXED BY IX-ART.
               10  TA-CODE         PIC X(06).
               10  TA-LIBELLE      PIC X(30).

      *--- Zones de l'entrepot (une par rayon) ------------------------*
       01  WS-ZONES-VALEURS.
           05  FILLER  PIC X(33) VALUE
                       "BOUBoucherie           0 a 2 C   ".
           05  FILLER  PIC X(33) VALUE
                       "CHACharcuterie         0 a 4 C   ".
           05  FILLER  PIC X(33) VALUE
                       "FRUFruits et legumes   4 a 6 C   ".
           05  FILLER  PIC X(33) VALUE
                       "LAICremerie            2 a 4 C   ".
           05  FILLER  PIC X(33) VALUE
                       "TRATraiteur            0 a 3 C   ".
       01  WS-ZONES REDEFINES WS-ZONES-VALEURS.
           05  WS-ZONE OCCURS 5 TIMES
                       ASCENDING KEY IS TZ-CODE
                       INDEXED BY IX-ZONE.
               10  TZ-CODE         PIC X(03).
               10  TZ-LIBELLE      PIC X(20).
               10  TZ-TEMPERATURE  PIC X(10).

      *--- Ruptures de controle ---------------------------------------*
       01  WS-MAGASIN-COURANT      PIC X(05).
       01  WS-ZONE-COURANTE        PIC X(03).

      *--- Compteurs --------------------------------------------------*
       01  CPT-BONS                PIC 9(04) VALUE ZERO.
       01  CPT-LIGNES-TOTAL        PIC 9(06) VALUE ZERO.
       01  BON-LIGNES              PIC 9(04) VALUE ZERO.
       01  BON-COLIS               PIC 9(07) VALUE ZERO.
       01  BON-RUPTURES            PIC 9(04) VALUE ZERO.
       01  ZONE-LIGNES             PIC 9(04) VALUE ZERO.
       01  ZONE-COLIS              PIC 9(07) VALUE ZERO.

      *--- Lignes d'edition -------------------------------------------*
       01  L-EGAL                  PIC X(80) VALUE ALL "=".
       01  L-TIRETS                PIC X(80) VALUE ALL "-".
       01  L-TITRE.
           05  FILLER              PIC X(22) VALUE
               "BON DE PREPARATION N. ".
           05  L-T-NUMERO          PIC 9(04).
           05  FILLER              PIC X(31) VALUE SPACES.
           05  FILLER              PIC X(13) VALUE "Livraison du ".
           05  L-T-DATE            PIC X(10).
       01  L-MAGASIN.
           05  FILLER              PIC X(10) VALUE "Magasin : ".
           05  L-M-MAGASIN         PIC X(05).
       01  L-ENTETE-COL.
           05  FILLER              PIC X(40) VALUE
               "  FAIT  ARTICLE LIBELLE                 ".
           05  FILLER              PIC X(40) VALUE
               "        A PRELEVER   PRELEVE  COMMANDE".
       01  L-ZONE.
           05  FILLER              PIC X(07) VALUE "ZONE : ".
           05  L-Z-CODE            PIC X(03).
           05  FILLER              PIC X(03) VALUE " - ".
           05  L-Z-LIBELLE         PIC X(20).
           05  FILLER              PIC X(14) VALUE " temperature ".
           05  L-Z-TEMPERATURE     PIC X(10).
       01  L-DETAIL.
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-D-CASE            PIC X(05).
           05  FILLER              PIC X(01) VALUE SPACE.
           05  L-D-ARTICLE         PIC X(06).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-D-LIBELLE         PIC X(30).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-D-A-PRELEVER      PIC ZZ.ZZ9.
           05  FILLER              PIC X(07) VALUE " colis ".
           05  L-D-PRELEVE         PIC X(07).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-D-COMMANDE        PIC X(08).
       01  L-RUPTURE.
           05  FILLER              PIC X(02) VALUE SPACES.
           05  FILLER              PIC X(05) VALUE "  -  ".
           05  FILLER              PIC X(01) VALUE SPACE.
           05  L-R-ARTICLE         PIC X(06).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  L-R-LIBELLE         PIC X(30).
           05  FILLER              PIC X(02) VALUE SPACES.
           05  FILLER              PIC X(22) VALUE
               "RUPTURE, NE PAS PREL. ".
           05  L-R-COMMANDE        PIC X(08).
       01  L-PARTIEL.
           05  FILLER              PIC X(16) VALUE SPACES.
           05  FILLER              PIC X(27) VALUE
               "> service partiel : demande".
           05  L-P-DEMANDE         PIC ZZ.ZZ9.
           05  FILLER              PIC X(06) VALUE " colis".
       01  L-TOTAL-ZONE.
           05  FILLER              PIC X(16) VALUE SPACES.
           05  FILLER              PIC X(13) VALUE "Total zone : ".
           05  L-TZ-LIGNES         PIC ZZ9.
           05  FILLER              PIC X(10) VALUE " ligne(s) ".
           05  L-TZ-COLIS          PIC ZZ.ZZ9.
           05  FILLER              PIC X(06) VALUE " colis".
       01  L-TOTAL-BON.
           05  FILLER              PIC X(22) VALUE
               "TOTAL DU BON       :  ".
           05  L-TB-LIGNES         PIC ZZ9.
           05  FILLER              PIC X(19) VALUE
               " ligne(s) a prelev.".
           05  FILLER              PIC X(01) VALUE SPACE.
           05  L-TB-COLIS          PIC ZZ.ZZ9.
           05  FILLER              PIC X(06) VALUE " colis".
       01  L-TOTAL-RUPTURES.
           05  FILLER              PIC X(22) VALUE
               "Lignes en rupture   : ".
           05  L-TR-RUPTURES       PIC ZZ9.
           05  FILLER              PIC X(36) VALUE
               "  (a signaler au chef de quai)".
       01  L-SIGNATURE.
           05  FILLER              PIC X(40) VALUE
               "Preparateur : ______________  Debut : __".
           05  FILLER              PIC X(40) VALUE
               "h__  Fin : __h__  Quai : ____".

       PROCEDURE DIVISION.
      *================================================================*
       0000-PRINCIPAL.
           PERFORM 1000-INITIALISATION
           PERFORM 2000-CHARGER-ARTICLES
           SORT F-TRI
                ON ASCENDING KEY PRP-MAGASIN
                   ASCENDING KEY PRP-RAYON
                   ASCENDING KEY PRP-ARTICLE
                   ASCENDING KEY PRP-NUMERO
                USING F-PREPA
                OUTPUT PROCEDURE IS 3000-EDITER-BONS
           CLOSE F-BONS
           DISPLAY "CSDBONS - bons edites      : " CPT-BONS
           DISPLAY "CSDBONS - lignes traitees  : " CPT-LIGNES-TOTAL
           MOVE ZERO TO WS-CODE-RETOUR
           PERFORM 9990-ECRIRE-CODE-RETOUR
           STOP RUN
           .

       1000-INITIALISATION.
           PERFORM 1050-LIRE-PARAM
           IF WS-DATE-ENV IS NUMERIC
              MOVE WS-DATE-ENV TO WS-DATE-NUM
           ELSE
              ACCEPT WS-DATE-COURTE FROM DATE
      *       DATE donne AAMMJJ en COBOL 85 : on ajoute le siecle
              COMPUTE WS-DATE-NUM = 20000000 + WS-DATE-COURTE
              COMPUTE WS-DATE-NUM = FUNCTION DATE-OF-INTEGER
                      (FUNCTION INTEGER-OF-DATE (WS-DATE-NUM) + 1)
           END-IF
           MOVE WS-DATE-NUM TO WS-DATE-ENV
           STRING WS-DATE-ENV(7:2) "/" WS-DATE-ENV(5:2) "/"
                  WS-DATE-ENV(1:4)
                  DELIMITED BY SIZE INTO WS-DATE-EDITEE
           MOVE WS-DATE-EDITEE TO L-T-DATE
           OPEN OUTPUT F-BONS
           IF FS-BONS NOT = "00"
              DISPLAY "CSDBONS - ERREUR ouverture BONS " FS-BONS
              MOVE 16 TO WS-CODE-RETOUR
              PERFORM 9990-ECRIRE-CODE-RETOUR
              STOP RUN
           END-IF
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

       2000-CHARGER-ARTICLES.
           OPEN INPUT F-ARTICLES
           IF FS-ARTICLES NOT = "00"
              DISPLAY "CSDBONS - ERREUR ouverture ARTMAJ " FS-ARTICLES
              CLOSE F-BONS
              MOVE 16 TO WS-CODE-RETOUR
              PERFORM 9990-ECRIRE-CODE-RETOUR
              STOP RUN
           END-IF
           PERFORM UNTIL FIN-ARTICLES
              READ F-ARTICLES
                 AT END
                    SET FIN-ARTICLES TO TRUE
                 NOT AT END
                    IF WS-NB-ARTICLES < 2000
                       ADD 1 TO WS-NB-ARTICLES
                       MOVE ART-CODE    TO TA-CODE    (WS-NB-ARTICLES)
                       MOVE ART-LIBELLE TO TA-LIBELLE (WS-NB-ARTICLES)
                    END-IF
              END-READ
           END-PERFORM
           CLOSE F-ARTICLES
           .

      *================================================================*
      * Double rupture : magasin (un bon) puis zone (un bloc).         *
      *================================================================*
       3000-EDITER-BONS.
           PERFORM 3900-LIRE-TRI
           PERFORM UNTIL FIN-TRI
              MOVE PRP-MAGASIN TO WS-MAGASIN-COURANT
              PERFORM 3100-DEBUT-BON
              PERFORM UNTIL FIN-TRI
                         OR PRP-MAGASIN NOT = WS-MAGASIN-COURANT
                 MOVE PRP-RAYON TO WS-ZONE-COURANTE
                 PERFORM 3200-DEBUT-ZONE
                 PERFORM UNTIL FIN-TRI
                            OR PRP-MAGASIN NOT = WS-MAGASIN-COURANT
                            OR PRP-RAYON   NOT = WS-ZONE-COURANTE
                    PERFORM 3300-EDITER-LIGNE
                    PERFORM 3900-LIRE-TRI
                 END-PERFORM
                 PERFORM 3700-FIN-ZONE
              END-PERFORM
              PERFORM 3800-FIN-BON
           END-PERFORM
           .

       3100-DEBUT-BON.
           ADD 1 TO CPT-BONS
           MOVE ZERO TO BON-LIGNES BON-COLIS BON-RUPTURES
           MOVE CPT-BONS           TO L-T-NUMERO
           MOVE WS-MAGASIN-COURANT TO L-M-MAGASIN
           WRITE S-LIGNE FROM L-EGAL
           WRITE S-LIGNE FROM L-TITRE
           WRITE S-LIGNE FROM L-MAGASIN
           WRITE S-LIGNE FROM L-EGAL
           WRITE S-LIGNE FROM L-ENTETE-COL
           .

       3200-DEBUT-ZONE.
           MOVE ZERO TO ZONE-LIGNES ZONE-COLIS
           MOVE WS-ZONE-COURANTE TO L-Z-CODE
           SEARCH ALL WS-ZONE
              AT END
                 MOVE "Zone non referencee" TO L-Z-LIBELLE
                 MOVE "?"                   TO L-Z-TEMPERATURE
              WHEN TZ-CODE (IX-ZONE) = WS-ZONE-COURANTE
                 MOVE TZ-LIBELLE     (IX-ZONE) TO L-Z-LIBELLE
                 MOVE TZ-TEMPERATURE (IX-ZONE) TO L-Z-TEMPERATURE
           END-SEARCH
           WRITE S-LIGNE FROM L-TIRETS
           WRITE S-LIGNE FROM L-ZONE
           .

       3300-EDITER-LIGNE.
           ADD 1 TO CPT-LIGNES-TOTAL
           SEARCH ALL WS-ARTICLE
              AT END
                 MOVE "(libelle inconnu)" TO L-D-LIBELLE L-R-LIBELLE
              WHEN TA-CODE (IX-ART) = PRP-ARTICLE
                 MOVE TA-LIBELLE (IX-ART) TO L-D-LIBELLE L-R-LIBELLE
           END-SEARCH
           IF PRP-QTE-SERVIE = ZERO
              MOVE PRP-ARTICLE TO L-R-ARTICLE
              MOVE PRP-NUMERO  TO L-R-COMMANDE
              WRITE S-LIGNE FROM L-RUPTURE
              ADD 1 TO BON-RUPTURES
           ELSE
              MOVE "[   ]"        TO L-D-CASE
              MOVE PRP-ARTICLE    TO L-D-ARTICLE
              MOVE PRP-QTE-SERVIE TO L-D-A-PRELEVER
              MOVE "_______"      TO L-D-PRELEVE
              MOVE PRP-NUMERO     TO L-D-COMMANDE
              WRITE S-LIGNE FROM L-DETAIL
              IF PRP-STATUT = "P"
                 MOVE PRP-QTE-DEMANDEE TO L-P-DEMANDE
                 WRITE S-LIGNE FROM L-PARTIEL
              END-IF
              ADD 1              TO ZONE-LIGNES BON-LIGNES
              ADD PRP-QTE-SERVIE TO ZONE-COLIS  BON-COLIS
           END-IF
           .

       3700-FIN-ZONE.
           MOVE ZONE-LIGNES TO L-TZ-LIGNES
           MOVE ZONE-COLIS  TO L-TZ-COLIS
           WRITE S-LIGNE FROM L-TOTAL-ZONE
           .

       3800-FIN-BON.
           WRITE S-LIGNE FROM L-EGAL
           MOVE BON-LIGNES TO L-TB-LIGNES
           MOVE BON-COLIS  TO L-TB-COLIS
           WRITE S-LIGNE FROM L-TOTAL-BON
           IF BON-RUPTURES > ZERO
              MOVE BON-RUPTURES TO L-TR-RUPTURES
              WRITE S-LIGNE FROM L-TOTAL-RUPTURES
           END-IF
           MOVE SPACES TO S-LIGNE
           WRITE S-LIGNE
           WRITE S-LIGNE FROM L-SIGNATURE
           WRITE S-LIGNE FROM L-EGAL
      *    deux lignes blanches entre deux bons (un bon par page
      *    a l'impression, via le parametrage de l'imprimante)
           MOVE SPACES TO S-LIGNE
           WRITE S-LIGNE
           WRITE S-LIGNE
           .

       3900-LIRE-TRI.
           RETURN F-TRI
              AT END SET FIN-TRI TO TRUE
           END-RETURN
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
