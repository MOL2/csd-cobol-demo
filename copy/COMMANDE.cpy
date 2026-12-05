      *----------------------------------------------------------------*
      * COMMANDE.cpy - Ligne de commande magasin                       *
      * Longueur : 40 caracteres, format fixe                          *
      *----------------------------------------------------------------*
           05  CMD-NUMERO          PIC X(08).
           05  CMD-MAGASIN         PIC X(05).
           05  CMD-DATE            PIC X(08).
      *        date de livraison demandee AAAAMMJJ
           05  CMD-ARTICLE         PIC X(06).
           05  CMD-QTE             PIC X(05).
      *        quantite en colis (controlee numerique a la lecture)
           05  FILLER              PIC X(08).
