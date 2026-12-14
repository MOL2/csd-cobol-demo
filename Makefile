# ---------------------------------------------------------------------------
# isCOBOL (Veryant) : chaque programme est compile en classe Java.
# Options a verifier avec "iscc -help" selon la version installee :
#   -sp=  chemin des copybooks     -od=  dossier des classes generees
# ---------------------------------------------------------------------------
ISCC        ?= iscc
ISCC_FLAGS  ?= -sp=copy -od=bin/iscobol
PROGRAMMES   = src/CSDPREP.cbl src/CSDBONS.cbl src/CSDEXPRT.cbl \
               src/CSDCHARG.cbl src/CSDSTOCK.cbl

.PHONY: build build-gnucobol build-static run test clean

build:
	@mkdir -p bin/iscobol
	$(ISCC) $(ISCC_FLAGS) $(PROGRAMMES)

run:
	./run.sh

test:
	./tests/test.sh

# ---------------------------------------------------------------------------
# GnuCOBOL (gratuit), pour le meme code source, sans licence isCOBOL.
# -std=cobol85 : refuse tout ce qui n'est pas du COBOL 85 standard.
#   make build-gnucobol && ./run.sh
# ---------------------------------------------------------------------------
COBC   ?= cobc
FLAGS  ?= -x -std=cobol85 -Wall -I copy

build-gnucobol: bin/gnucobol/csdprep bin/gnucobol/csdbons bin/gnucobol/csdexprt \
                bin/gnucobol/csdcharg bin/gnucobol/csdstock

# L'ecran CSDSTOCK utilise la SCREEN SECTION, qui n'est pas dans COBOL 85.
# Il est compile dans le dialecte ACUCOBOL (-std=acu), dont isCOBOL est
# compatible. Les autres programmes restent en COBOL 85 strict.
bin/gnucobol/csdstock: src/CSDSTOCK.cbl copy/ARTICLE.cpy
	@mkdir -p bin/gnucobol
	$(COBC) -x -std=acu -Wall -I copy -o $@ src/CSDSTOCK.cbl

bin/gnucobol/%: src/*.cbl copy/*.cpy
	@mkdir -p bin/gnucobol
	$(COBC) $(FLAGS) -o $@ src/$(shell echo $* | tr a-z A-Z).cbl

clean:
	rm -rf bin out

# ---------------------------------------------------------------------------
# Executables statiques (GnuCOBOL) pour un serveur ou GnuCOBOL n'est pas
# installe, comme un hebergement web mutualise : tout est inclus dans chaque
# programme (libcob, gmp, Berkeley DB), il suffit de copier bin/static/.
#   Paquets Debian/Ubuntu : gnucobol libdb-dev libgmp-dev libjson-c-dev
#                           libncurses-dev
#   libxml2 (XML GENERATE, non utilise) est remplace par scripts/sans-libxml2.c
#   pour eviter d'embarquer ICU (plus de 30 Mo par programme).
# ---------------------------------------------------------------------------
STATIC_LIBS = scripts/sans-libxml2.c -ljson-c -ldb -lgmp -lncursesw -ltinfo -lm -ldl -lpthread

build-static: bin/static/csdprep bin/static/csdbons bin/static/csdexprt

bin/static/csdprep: src/CSDPREP.cbl
bin/static/csdbons: src/CSDBONS.cbl
bin/static/csdexprt: src/CSDEXPRT.cbl
bin/static/%: scripts/sans-libxml2.c copy/*.cpy
	@mkdir -p bin/static
	$(COBC) -x -std=cobol85 -I copy -Q -static -Q -s -o $@ $(filter %.cbl,$^) $(STATIC_LIBS)
