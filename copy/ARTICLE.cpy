      *----------------------------------------------------------------*
      * ARTICLE.cpy - Fiche article (stock plateforme produits frais)  *
      * Longueur : 60 caracteres, format fixe                          *
      *----------------------------------------------------------------*
           05  ART-CODE            PIC X(06).
           05  ART-LIBELLE         PIC X(30).
           05  ART-RAYON           PIC X(03).
      *        FRU = fruits/legumes  LAI = cremerie  BOU = boucherie
      *        CHA = charcuterie     TRA = traiteur
           05  ART-STOCK           PIC 9(06).
      *        stock disponible en colis
           05  ART-SEUIL           PIC 9(06).
      *        seuil de reapprovisionnement en colis
           05  ART-PRIX            PIC 9(04)V99.
      *        prix de cession HT d'un colis
           05  FILLER              PIC X(03).
