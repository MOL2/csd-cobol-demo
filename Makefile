COBC   ?= cobc
FLAGS  ?= -x -Wall -I copy

.PHONY: build build-iscobol run test clean

build: bin/csdprep bin/csdbons bin/csdexprt

bin/csdprep: src/CSDPREP.cbl copy/*.cpy
	@mkdir -p bin
	$(COBC) $(FLAGS) -o $@ src/CSDPREP.cbl

bin/csdbons: src/CSDBONS.cbl copy/ARTICLE.cpy copy/PREPA.cpy
	@mkdir -p bin
	$(COBC) $(FLAGS) -o $@ src/CSDBONS.cbl

bin/csdexprt: src/CSDEXPRT.cbl copy/ARTICLE.cpy
	@mkdir -p bin
	$(COBC) $(FLAGS) -o $@ src/CSDEXPRT.cbl

# isCOBOL (Veryant) : compile chaque programme en classe Java dans bin/iscobol.
# Options a verifier avec "iscc -help" selon la version installee :
#   -sp=  chemin des copybooks     -od=  dossier des classes generees
ISCC        ?= iscc
ISCC_FLAGS  ?= -sp=copy -od=bin/iscobol

build-iscobol:
	@mkdir -p bin/iscobol
	$(ISCC) $(ISCC_FLAGS) src/CSDPREP.cbl src/CSDBONS.cbl src/CSDEXPRT.cbl

run: build
	./run.sh

test: build
	./tests/test.sh

clean:
	rm -rf bin out
