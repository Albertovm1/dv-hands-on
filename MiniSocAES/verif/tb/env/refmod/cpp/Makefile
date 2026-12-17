# Linux

CRYPTOPP := $(HOME)/cryptopp_local

main:
	g++ -Wall -std=c++11 \
	-I$(CRYPTOPP)/include \
	-L$(CRYPTOPP)/lib \
	-Wl,-rpath,$(CRYPTOPP)/lib \
	-o prog main.cpp -lcryptopp
	./prog

clean:
	rm -f prog