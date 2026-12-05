COBC   ?= cobc
FLAGS  ?= -x -Wall -I copy

.PHONY: build run test clean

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

run: build
	./run.sh

test: build
	./tests/test.sh

clean:
	rm -rf bin out
