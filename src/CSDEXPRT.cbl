      *================================================================*
      * PROGRAMME  : CSDEXPRT                                          *
      * OBJET      : Export du fichier articles (format fixe COBOL)    *
      *              en CSV (separateur ;) pour l'ouvrir a d'autres    *
      *              outils : tableur, base SQL, application web.      *
      *              Premiere brique d'une modernisation progressive : *
      *              le batch COBOL reste maitre, les donnees sont     *
      *              exposees sans toucher au programme existant.      *
      * AUTEUR     : Maulde Regnier                                    *
      * COMPILATION: iscc -sp=copy src/CSDEXPRT.cbl (isCOBOL)          *
      *              cobc -x -I copy src/CSDEXPRT.cbl (GnuCOBOL)       *
      * FICHIERS   : ARTMAJ (entree), STOCKCSV (sortie)                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSDEXPRT.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT F-ARTICLES ASSIGN TO "ARTMAJ"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-ARTICLES.
           SELECT F-CSV      ASSIGN TO "STOCKCSV"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-CSV.

       DATA DIVISION.
       FILE SECTION.
       FD  F-ARTICLES.
       01  E-ARTICLE.
           COPY ARTICLE.
       FD  F-CSV.
       01  S-CSV                   PIC X(120).

       WORKING-STORAGE SECTION.
       01  FS-ARTICLES             PIC XX.
       01  FS-CSV                  PIC XX.
       01  WS-FIN                  PIC X VALUE "N".
           88  FIN-FICHIER               VALUE "O".
       01  WS-NB                   PIC 9(06) VALUE ZERO.
       01  WS-PRIX-ED              PIC Z(3)9.99.
       01  WS-STOCK-ED             PIC Z(5)9.
       01  WS-SEUIL-ED             PIC Z(5)9.
       01  WS-ALERTE               PIC X(03).
       01  WS-PTR                  PIC 9(03).

       PROCEDURE DIVISION.
       0000-PRINCIPAL.
           OPEN INPUT F-ARTICLES
           IF FS-ARTICLES NOT = "00"
              DISPLAY "CSDEXPRT - ERREUR ouverture ARTMAJ " FS-ARTICLES
              MOVE 16 TO RETURN-CODE
              STOP RUN
           END-IF
           OPEN OUTPUT F-CSV
           IF FS-CSV NOT = "00"
              DISPLAY "CSDEXPRT - ERREUR ouverture STOCKCSV " FS-CSV
              MOVE 16 TO RETURN-CODE
              STOP RUN
           END-IF
           MOVE "code;libelle;rayon;stock;seuil;prix_ht;alerte"
                TO S-CSV
           WRITE S-CSV
           PERFORM UNTIL FIN-FICHIER
              READ F-ARTICLES
                 AT END SET FIN-FICHIER TO TRUE
                 NOT AT END PERFORM 1000-ECRIRE-LIGNE
              END-READ
           END-PERFORM
           CLOSE F-ARTICLES F-CSV
           DISPLAY "CSDEXPRT - articles exportes : " WS-NB
           MOVE ZERO TO RETURN-CODE
           STOP RUN
           .

       1000-ECRIRE-LIGNE.
           ADD 1 TO WS-NB
           MOVE ART-PRIX  TO WS-PRIX-ED
           MOVE ART-STOCK TO WS-STOCK-ED
           MOVE ART-SEUIL TO WS-SEUIL-ED
           IF ART-STOCK < ART-SEUIL
              MOVE "oui" TO WS-ALERTE
           ELSE
              MOVE "non" TO WS-ALERTE
           END-IF
           MOVE SPACES TO S-CSV
           MOVE 1 TO WS-PTR
           STRING ART-CODE                              DELIMITED SIZE
                  ";"                                   DELIMITED SIZE
                  FUNCTION TRIM(ART-LIBELLE)            DELIMITED SIZE
                  ";"                                   DELIMITED SIZE
                  ART-RAYON                             DELIMITED SIZE
                  ";"                                   DELIMITED SIZE
                  FUNCTION TRIM(WS-STOCK-ED)            DELIMITED SIZE
                  ";"                                   DELIMITED SIZE
                  FUNCTION TRIM(WS-SEUIL-ED)            DELIMITED SIZE
                  ";"                                   DELIMITED SIZE
                  FUNCTION TRIM(WS-PRIX-ED)             DELIMITED SIZE
                  ";"                                   DELIMITED SIZE
                  WS-ALERTE                             DELIMITED SIZE
                  INTO S-CSV WITH POINTER WS-PTR
           END-STRING
           WRITE S-CSV
           .
