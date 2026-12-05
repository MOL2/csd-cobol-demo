      *----------------------------------------------------------------*
      * PREPA.cpy - Ligne de preparation envoyee a l'entrepot          *
      * (interface vers le WMS / trieur). Longueur : 50 caracteres     *
      *----------------------------------------------------------------*
           05  PRP-MAGASIN         PIC X(05).
           05  PRP-NUMERO          PIC X(08).
           05  PRP-ARTICLE         PIC X(06).
           05  PRP-RAYON           PIC X(03).
           05  PRP-QTE-DEMANDEE    PIC 9(05).
           05  PRP-QTE-SERVIE      PIC 9(05).
           05  PRP-STATUT          PIC X(01).
      *        C = complet   P = partiel   R = rupture (rien servi)
           05  PRP-MONTANT         PIC 9(07)V99.
           05  FILLER              PIC X(08).
