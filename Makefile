# ---------------------------------------------------------------------------
# isCOBOL (Veryant) : chaque programme est compile en classe Java.
# Options a verifier avec "iscc -help" selon la version installee :
#   -sp=  chemin des copybooks     -od=  dossier des classes generees
# ---------------------------------------------------------------------------
ISCC        ?= iscc
ISCC_FLAGS  ?= -sp=copy -od=bin/iscobol
PROGRAMMES   = src/CSDPREP.cbl src/CSDBONS.cbl src/CSDEXPRT.cbl \
               src/CSDCHARG.cbl src/CSDSTOCK.cbl

.PHONY: build build-gnucobol run test clean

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
