include :whdl-options.mk

PROGNAME = UFS


WHDLSLAVE = $(PROGNAME).slave
SOURCE = $(PROGNAME).asm

all : $(WHDLSLAVE)

$(WHDLSLAVE) : $(SOURCE)
	$(NEWDATE2)
	$(VASM) -o $(WHDLSLAVE) $(SOURCE)

