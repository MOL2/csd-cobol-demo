      *================================================================*
      * PROGRAMME  : CSDSTOCK                                          *
      * OBJET      : Ecran en mode texte de consultation du stock.     *
      *              L'operateur saisit un code article, l'ecran       *
      *              affiche la fiche : libelle, rayon, stock, seuil,  *
      *              prix, valeur du stock et etat (suffisant, sous    *
      *              le seuil, rupture) avec la quantite a commander.  *
      *              Il lit le fichier INDEXE ARTIDX par cle, sans     *
      *              charger les articles en memoire.                  *
      * AUTEUR     : Maulde Regnier                                    *
      * COMPILATION: iscc -sp=copy src/CSDSTOCK.cbl (isCOBOL)          *
      *              cobc -x -std=acu -I copy src/CSDSTOCK.cbl         *
      *              (la SCREEN SECTION n'est pas dans COBOL 85 : on   *
      *              compile dans le dialecte ACUCOBOL, celui dont     *
      *              isCOBOL est compatible)                           *
      * FICHIER    : ARTIDX (entree, indexe, cle ART-CODE), produit    *
      *              par CSDCHARG                                      *
      *----------------------------------------------------------------*
      * UTILISATION (zone "Code article") :                            *
      *   un code + Entree  : affiche l'article                        *
      *   +         + Entree  : article suivant (ordre des codes)      *
      *   FIN       + Entree  : quitte l'ecran                         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSDSTOCK.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
      *    montants au format francais : 43,20
           DECIMAL-POINT IS COMMA.

       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
      *    ACCESS DYNAMIC : lecture par cle (READ ... KEY IS) et
      *    lecture de l'article suivant (START puis READ NEXT).
           SELECT F-ARTIDX   ASSIGN TO "ARTIDX"
                  ORGANIZATION IS INDEXED
                  ACCESS MODE IS DYNAMIC
                  RECORD KEY IS ART-CODE
                  FILE STATUS IS FS-ARTIDX.

       DATA DIVISION.
       FILE SECTION.
      *    le meme copybook que le batch : un seul descriptif d'article
       FD  F-ARTIDX.
       01  E-ARTICLE.
           COPY ARTICLE.

       WORKING-STORAGE SECTION.
       01  FS-ARTIDX               PIC XX.

      *--- Saisie de l'operateur et etat du dialogue ------------------*
       01  WS-SAISIE               PIC X(06).
       01  WS-FIN-DIALOGUE         PIC X VALUE "N".
           88  FIN-DIALOGUE              VALUE "O".
      *    dernier article affiche, point de depart du "+"
       01  WS-CODE-COURANT         PIC X(06) VALUE SPACES.

      *--- Entete : date du jour ---------------------------------------*
       01  WS-DATE-JOUR.
           05  WS-AAAA             PIC 9(04).
           05  WS-MM               PIC 9(02).
           05  WS-JJ               PIC 9(02).
       01  WS-DATE-EDITEE.
           05  WS-ED-JJ            PIC 9(02).
           05  FILLER              PIC X VALUE "/".
           05  WS-ED-MM            PIC 9(02).
           05  FILLER              PIC X VALUE "/".
           05  WS-ED-AAAA          PIC 9(04).
       01  WS-TRAIT                PIC X(78) VALUE ALL "-".

      *--- Fiche affichee : zones preparees avant le DISPLAY ----------*
      *    On n'affiche pas directement l'enregistrement : les zones
      *    sont videes quand aucun article n'est trouve, et les nombres
      *    passent par des zones d'edition (blancs de tete, virgule).
       01  WS-FICHE.
           05  WS-F-CODE           PIC X(06).
           05  WS-F-LIBELLE        PIC X(30).
           05  WS-F-RAYON          PIC X(03).
           05  WS-F-RAYON-LIB      PIC X(20).
           05  WS-F-STOCK          PIC Z(5)9.
           05  WS-F-SEUIL          PIC Z(5)9.
           05  WS-F-PRIX           PIC Z(3)9,99.
           05  WS-F-VALEUR         PIC Z(8)9,99.
           05  WS-F-ETAT           PIC X(36).
           05  WS-F-A-COMMANDER    PIC Z(5)9.
       01  WS-VALEUR               PIC 9(09)V99.
       01  WS-A-COMMANDER          PIC 9(06).
       01  WS-MESSAGE              PIC X(60) VALUE SPACES.

      *================================================================*
      * L'ECRAN. Chaque element a une position (LINE / COLUMN).        *
      *   VALUE : texte fixe                                           *
      *   FROM  : zone affichee par DISPLAY, jamais saisie             *
      *   USING : zone affichee par DISPLAY ET saisie par ACCEPT       *
      * Les nombres sont deja edites dans WS-FICHE : l'ecran les       *
      * affiche en PIC X, ce qui permet aussi de les mettre a blanc.   *
      *================================================================*
       SCREEN SECTION.
       01  E-ECRAN.
           05  BLANK SCREEN.
      *    --- entete ---
           05  LINE 1  COLUMN 2  VALUE "CSDSTOCK".
           05  LINE 1  COLUMN 27 VALUE "CONSULTATION DU STOCK"
                                 HIGHLIGHT.
           05  LINE 1  COLUMN 70 PIC X(10) FROM WS-DATE-EDITEE.
           05  LINE 2  COLUMN 2  PIC X(78) FROM WS-TRAIT.
      *    --- zone de saisie : le seul champ que l'operateur remplit ---
           05  LINE 4  COLUMN 2  VALUE "Code article :".
           05  E-SAISIE
               LINE 4  COLUMN 17 PIC X(06) USING WS-SAISIE
                                 UNDERLINE.
           05  LINE 4  COLUMN 26
                       VALUE "(code, + = suivant, FIN = quitter)".
      *    --- fiche article ---
           05  LINE 6  COLUMN 2  VALUE "Article      :".
           05  LINE 6  COLUMN 17 PIC X(06) FROM WS-F-CODE.
           05  LINE 6  COLUMN 24 PIC X(30) FROM WS-F-LIBELLE.
           05  LINE 7  COLUMN 2  VALUE "Rayon        :".
           05  LINE 7  COLUMN 17 PIC X(03) FROM WS-F-RAYON.
           05  LINE 7  COLUMN 24 PIC X(20) FROM WS-F-RAYON-LIB.
           05  LINE 9  COLUMN 2  VALUE "Stock        :".
           05  LINE 9  COLUMN 23 PIC X(06) FROM WS-F-STOCK.
           05  LINE 9  COLUMN 30 VALUE "colis".
           05  LINE 10 COLUMN 2  VALUE "Seuil        :".
           05  LINE 10 COLUMN 23 PIC X(06) FROM WS-F-SEUIL.
           05  LINE 10 COLUMN 30 VALUE "colis".
           05  LINE 11 COLUMN 2  VALUE "Prix HT      :".
           05  LINE 11 COLUMN 22 PIC X(07) FROM WS-F-PRIX.
           05  LINE 11 COLUMN 30 VALUE "EUR le colis".
           05  LINE 12 COLUMN 2  VALUE "Valeur stock :".
           05  LINE 12 COLUMN 17 PIC X(12) FROM WS-F-VALEUR.
           05  LINE 12 COLUMN 30 VALUE "EUR".
           05  LINE 14 COLUMN 2  VALUE "Etat         :".
           05  LINE 14 COLUMN 17 PIC X(36) FROM WS-F-ETAT
                                 HIGHLIGHT.
           05  LINE 15 COLUMN 2  VALUE "A commander  :".
           05  LINE 15 COLUMN 23 PIC X(06) FROM WS-F-A-COMMANDER.
           05  LINE 15 COLUMN 30 VALUE "colis (2 x seuil - stock)".
      *    --- pied d'ecran : message et rappel des commandes ---
           05  LINE 20 COLUMN 2  PIC X(78) FROM WS-TRAIT.
           05  LINE 21 COLUMN 2  PIC X(60) FROM WS-MESSAGE
                                 REVERSE-VIDEO.
           05  LINE 23 COLUMN 2
               VALUE "Entree = valider   + = suivant   FIN = quitter".

       PROCEDURE DIVISION.
       0000-PRINCIPAL.
           PERFORM 1000-INITIALISER
           PERFORM 2000-DIALOGUE UNTIL FIN-DIALOGUE
           CLOSE F-ARTIDX
           STOP RUN
           .

      *----------------------------------------------------------------*
      * Ouverture en lecture seule : un ecran de consultation ne       *
      * verrouille rien. Un ecran de modification ouvrirait en I-O et  *
      * lirait avec verrou avant le REWRITE.                           *
      *----------------------------------------------------------------*
       1000-INITIALISER.
           OPEN INPUT F-ARTIDX
           IF FS-ARTIDX NOT = "00"
              DISPLAY "CSDSTOCK - ERREUR ouverture ARTIDX " FS-ARTIDX
              DISPLAY "Lancer d'abord la chaine batch : ./run.sh"
              STOP RUN
           END-IF
           ACCEPT WS-DATE-JOUR FROM DATE YYYYMMDD
           MOVE WS-JJ   TO WS-ED-JJ
           MOVE WS-MM   TO WS-ED-MM
           MOVE WS-AAAA TO WS-ED-AAAA
           PERFORM 4900-VIDER-FICHE
           MOVE "Saisir un code article (ex. 200110) ou +"
             TO WS-MESSAGE
           .

      *----------------------------------------------------------------*
      * Un tour de dialogue : afficher l'ecran, attendre la saisie,    *
      * traiter la commande. DISPLAY affiche tout l'ecran ; ACCEPT     *
      * E-SAISIE n'attend que le champ de saisie.                      *
      *----------------------------------------------------------------*
       2000-DIALOGUE.
           MOVE SPACES TO WS-SAISIE
           DISPLAY E-ECRAN
           ACCEPT E-SAISIE
      *    on accepte "fin" comme "FIN"
           INSPECT WS-SAISIE CONVERTING "abcdefghijklmnopqrstuvwxyz"
                                     TO "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
           MOVE SPACES TO WS-MESSAGE
           EVALUATE TRUE
              WHEN WS-SAISIE = "FIN"
                 SET FIN-DIALOGUE TO TRUE
              WHEN WS-SAISIE = "+"
                 PERFORM 3200-ARTICLE-SUIVANT
              WHEN WS-SAISIE = SPACES
                 MOVE "Saisir un code article, + ou FIN" TO WS-MESSAGE
              WHEN OTHER
                 PERFORM 3100-LIRE-PAR-CLE
           END-EVALUATE
           .

      *----------------------------------------------------------------*
      * Lecture directe par la cle : on place le code dans la zone     *
      * cle du fichier, puis READ ... KEY IS. INVALID KEY = absent.    *
      *----------------------------------------------------------------*
       3100-LIRE-PAR-CLE.
           MOVE WS-SAISIE TO ART-CODE
           READ F-ARTIDX
              KEY IS ART-CODE
              INVALID KEY
                 PERFORM 4900-VIDER-FICHE
                 STRING "Article " WS-SAISIE " inconnu"
                        DELIMITED SIZE INTO WS-MESSAGE
                 END-STRING
              NOT INVALID KEY
                 PERFORM 4000-PREPARER-FICHE
           END-READ
           .

      *----------------------------------------------------------------*
      * Article suivant : START positionne le fichier sur la premiere  *
      * cle plus grande que l'article affiche, READ NEXT le lit.       *
      * Au debut, WS-CODE-COURANT est a blanc : on part du premier.    *
      *----------------------------------------------------------------*
       3200-ARTICLE-SUIVANT.
           MOVE WS-CODE-COURANT TO ART-CODE
           START F-ARTIDX KEY IS GREATER THAN ART-CODE
              INVALID KEY
                 MOVE "Dernier article atteint" TO WS-MESSAGE
              NOT INVALID KEY
                 READ F-ARTIDX NEXT RECORD
                    AT END
                       MOVE "Dernier article atteint" TO WS-MESSAGE
                    NOT AT END
                       PERFORM 4000-PREPARER-FICHE
                 END-READ
           END-START
           .

      *----------------------------------------------------------------*
      * Prepare les zones affichees a partir de l'enregistrement lu.   *
      * Memes regles que le batch : sous le seuil, on propose de       *
      * commander 2 x seuil - stock.                                   *
      *----------------------------------------------------------------*
       4000-PREPARER-FICHE.
           MOVE ART-CODE    TO WS-F-CODE WS-CODE-COURANT
           MOVE ART-LIBELLE TO WS-F-LIBELLE
           MOVE ART-RAYON   TO WS-F-RAYON
           EVALUATE ART-RAYON
              WHEN "FRU" MOVE "Fruits et legumes" TO WS-F-RAYON-LIB
              WHEN "LAI" MOVE "Cremerie"          TO WS-F-RAYON-LIB
              WHEN "BOU" MOVE "Boucherie"         TO WS-F-RAYON-LIB
              WHEN "CHA" MOVE "Charcuterie"       TO WS-F-RAYON-LIB
              WHEN "TRA" MOVE "Traiteur"          TO WS-F-RAYON-LIB
              WHEN OTHER MOVE "Rayon inconnu"     TO WS-F-RAYON-LIB
           END-EVALUATE
           MOVE ART-STOCK   TO WS-F-STOCK
           MOVE ART-SEUIL   TO WS-F-SEUIL
           MOVE ART-PRIX    TO WS-F-PRIX
           MULTIPLY ART-STOCK BY ART-PRIX GIVING WS-VALEUR
           MOVE WS-VALEUR   TO WS-F-VALEUR
           MOVE ZERO        TO WS-A-COMMANDER
           EVALUATE TRUE
              WHEN ART-STOCK = ZERO
                 MOVE "RUPTURE - a reapprovisionner" TO WS-F-ETAT
                 COMPUTE WS-A-COMMANDER = 2 * ART-SEUIL
              WHEN ART-STOCK < ART-SEUIL
                 MOVE "SOUS LE SEUIL - a reapprovisionner"
                   TO WS-F-ETAT
                 COMPUTE WS-A-COMMANDER = 2 * ART-SEUIL - ART-STOCK
              WHEN OTHER
                 MOVE "Stock suffisant" TO WS-F-ETAT
           END-EVALUATE
           MOVE WS-A-COMMANDER TO WS-F-A-COMMANDER
           .

      *    fiche a blanc (aucun article trouve, ou premier affichage)
       4900-VIDER-FICHE.
           MOVE SPACES TO WS-FICHE
           .
