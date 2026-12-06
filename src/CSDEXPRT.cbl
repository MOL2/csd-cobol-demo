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
      *              cobc -x -std=cobol85 -I copy src/CSDEXPRT.cbl     *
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
           SELECT F-CODERET  ASSIGN TO "CODERET"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-CODERET.

       DATA DIVISION.
       FILE SECTION.
       FD  F-ARTICLES.
       01  E-ARTICLE.
           COPY ARTICLE.
       FD  F-CSV.
       01  S-CSV                   PIC X(120).

      *    code retour de l'etape, lu par le script de chaine
       FD  F-CODERET.
       01  S-CODERET               PIC 9(02).

       WORKING-STORAGE SECTION.
       01  FS-ARTICLES             PIC XX.
       01  FS-CSV                  PIC XX.
       01  FS-CODERET              PIC XX.
       01  WS-CODE-RETOUR          PIC 9(02) VALUE ZERO.
      *    zone de cadrage : la valeur sans ses blancs de tete et de fin
       01  WS-ZONE                 PIC X(40).
       01  WS-DEBUT                PIC 9(02).
       01  WS-FIN-ZONE             PIC 9(02).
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
              MOVE 16 TO WS-CODE-RETOUR
              PERFORM 9990-ECRIRE-CODE-RETOUR
              STOP RUN
           END-IF
           OPEN OUTPUT F-CSV
           IF FS-CSV NOT = "00"
              DISPLAY "CSDEXPRT - ERREUR ouverture STOCKCSV " FS-CSV
              MOVE 16 TO WS-CODE-RETOUR
              PERFORM 9990-ECRIRE-CODE-RETOUR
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
           MOVE ZERO TO WS-CODE-RETOUR
           PERFORM 9990-ECRIRE-CODE-RETOUR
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
           STRING ART-CODE ";" DELIMITED SIZE
                  INTO S-CSV WITH POINTER WS-PTR
           END-STRING
           MOVE ART-LIBELLE TO WS-ZONE
           PERFORM 1100-AJOUTER-ZONE
           STRING ART-RAYON ";" DELIMITED SIZE
                  INTO S-CSV WITH POINTER WS-PTR
           END-STRING
           MOVE WS-STOCK-ED TO WS-ZONE
           PERFORM 1100-AJOUTER-ZONE
           MOVE WS-SEUIL-ED TO WS-ZONE
           PERFORM 1100-AJOUTER-ZONE
           MOVE WS-PRIX-ED  TO WS-ZONE
           PERFORM 1100-AJOUTER-ZONE
           STRING WS-ALERTE DELIMITED SIZE
                  INTO S-CSV WITH POINTER WS-PTR
           END-STRING
           WRITE S-CSV
           .

      *----------------------------------------------------------------*
      * Ajoute WS-ZONE sans ses blancs de tete et de fin, puis ";".    *
      * (COBOL 85 n'a pas de fonction TRIM : on cherche les bornes.)   *
      *----------------------------------------------------------------*
       1100-AJOUTER-ZONE.
           MOVE 1 TO WS-DEBUT
           PERFORM UNTIL WS-DEBUT > 40
                      OR WS-ZONE(WS-DEBUT:1) NOT = SPACE
              ADD 1 TO WS-DEBUT
           END-PERFORM
           MOVE 40 TO WS-FIN-ZONE
           PERFORM UNTIL WS-FIN-ZONE < WS-DEBUT
                      OR WS-ZONE(WS-FIN-ZONE:1) NOT = SPACE
              SUBTRACT 1 FROM WS-FIN-ZONE
           END-PERFORM
           IF WS-DEBUT NOT > WS-FIN-ZONE
              STRING WS-ZONE(WS-DEBUT:WS-FIN-ZONE - WS-DEBUT + 1)
                     DELIMITED SIZE
                     INTO S-CSV WITH POINTER WS-PTR
              END-STRING
           END-IF
           STRING ";" DELIMITED SIZE INTO S-CSV WITH POINTER WS-PTR
           END-STRING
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
