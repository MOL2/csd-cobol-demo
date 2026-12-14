      *================================================================*
      * PROGRAMME  : CSDCHARG                                          *
      * OBJET      : Charge le fichier articles mis a jour par le      *
      *              batch (format fixe, sequentiel) dans un fichier   *
      *              INDEXE, cle = code article. C'est ce fichier que  *
      *              l'ecran CSDSTOCK lit en journee, par cle, sans    *
      *              charger toute la table en memoire.                *
      *              En production, le batch ecrirait directement dans *
      *              le fichier indexe (c-tree sous isCOBOL) et cette  *
      *              etape n'existerait pas.                           *
      * AUTEUR     : Maulde Regnier                                    *
      * COMPILATION: iscc -sp=copy src/CSDCHARG.cbl (isCOBOL)          *
      *              cobc -x -std=cobol85 -I copy src/CSDCHARG.cbl     *
      * FICHIERS   : ARTMAJ (entree, sequentiel)                       *
      *              ARTIDX (sortie, indexe, cle ART-CODE)             *
      * CODE RETOUR: 0 = OK, 4 = doublons ignores, 16 = erreur fichier *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSDCHARG.

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT F-ENTREE   ASSIGN TO "ARTMAJ"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-ENTREE.
      *    Fichier indexe : ACCESS DYNAMIC permet a la fois la lecture
      *    par cle (READ ... KEY IS) et la lecture suivante (READ NEXT).
           SELECT F-ARTIDX   ASSIGN TO "ARTIDX"
                  ORGANIZATION IS INDEXED
                  ACCESS MODE IS DYNAMIC
                  RECORD KEY IS ART-CODE
                  FILE STATUS IS FS-ARTIDX.
           SELECT F-CODERET  ASSIGN TO "CODERET"
                  ORGANIZATION IS LINE SEQUENTIAL
                  FILE STATUS IS FS-CODERET.

       DATA DIVISION.
       FILE SECTION.
       FD  F-ENTREE.
       01  E-LIGNE                 PIC X(60).

      *    meme descriptif que partout ailleurs : le copybook ARTICLE
       FD  F-ARTIDX.
       01  S-ARTICLE.
           COPY ARTICLE.

       FD  F-CODERET.
       01  S-CODERET               PIC 9(02).

       WORKING-STORAGE SECTION.
       01  FS-ENTREE               PIC XX.
       01  FS-ARTIDX               PIC XX.
       01  FS-CODERET              PIC XX.
       01  WS-CODE-RETOUR          PIC 9(02) VALUE ZERO.
       01  WS-FIN                  PIC X VALUE "N".
           88  FIN-FICHIER               VALUE "O".
       01  WS-NB-LUS               PIC 9(06) VALUE ZERO.
       01  WS-NB-ECRITS            PIC 9(06) VALUE ZERO.
       01  WS-NB-DOUBLONS          PIC 9(06) VALUE ZERO.

       PROCEDURE DIVISION.
       0000-PRINCIPAL.
           OPEN INPUT F-ENTREE
           IF FS-ENTREE NOT = "00"
              DISPLAY "CSDCHARG - ERREUR ouverture ARTMAJ " FS-ENTREE
              MOVE 16 TO WS-CODE-RETOUR
              PERFORM 9990-ECRIRE-CODE-RETOUR
              STOP RUN
           END-IF
      *    OPEN OUTPUT recree le fichier indexe vide a chaque passage
           OPEN OUTPUT F-ARTIDX
           IF FS-ARTIDX NOT = "00"
              DISPLAY "CSDCHARG - ERREUR ouverture ARTIDX " FS-ARTIDX
              MOVE 16 TO WS-CODE-RETOUR
              PERFORM 9990-ECRIRE-CODE-RETOUR
              STOP RUN
           END-IF
           PERFORM UNTIL FIN-FICHIER
              READ F-ENTREE
                 AT END SET FIN-FICHIER TO TRUE
                 NOT AT END PERFORM 1000-ECRIRE-ARTICLE
              END-READ
           END-PERFORM
           CLOSE F-ENTREE F-ARTIDX
           DISPLAY "CSDCHARG - articles lus : " WS-NB-LUS
                   ", charges : " WS-NB-ECRITS
                   ", doublons : " WS-NB-DOUBLONS
           IF WS-NB-DOUBLONS > ZERO
              MOVE 4 TO WS-CODE-RETOUR
           END-IF
           PERFORM 9990-ECRIRE-CODE-RETOUR
           STOP RUN
           .

      *----------------------------------------------------------------*
      * Ecriture par cle. INVALID KEY : la cle existe deja (doublon),  *
      * l'article est signale et ignore, le chargement continue.       *
      *----------------------------------------------------------------*
       1000-ECRIRE-ARTICLE.
           ADD 1 TO WS-NB-LUS
           MOVE E-LIGNE TO S-ARTICLE
           WRITE S-ARTICLE
              INVALID KEY
                 ADD 1 TO WS-NB-DOUBLONS
                 DISPLAY "CSDCHARG - doublon ignore : " ART-CODE
              NOT INVALID KEY
                 ADD 1 TO WS-NB-ECRITS
           END-WRITE
           .

      *    code retour de l'etape, lu par le script de chaine
       9990-ECRIRE-CODE-RETOUR.
           OPEN OUTPUT F-CODERET
           IF FS-CODERET = "00"
              MOVE WS-CODE-RETOUR TO S-CODERET
              WRITE S-CODERET
              CLOSE F-CODERET
           END-IF
           .
