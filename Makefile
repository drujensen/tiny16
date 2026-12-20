##
## Make and program TinyFPGA BX
##

PROJ = tiny16

SOURCES = \
	alu.v \
	async_tx_rx.v \
	bus.v \
	clock_divider.v \
	controller.v \
	gpio.v \
	memory.v \
	registers.v \
	step.v \
	uart_rx.v \
	uart_tx.v

SRC = $(PROJ).v $(SOURCES)

PIN_DEF = pins.pcf

all: $(PROJ).bin $(PROJ).tb

%.json: $(SRC)
	yosys -p 'synth_ice40 -top $(PROJ) -json $@' $<

%.asc: $(PIN_DEF) %.json
	# --freq is the target for every clock domain nextpnr finds, including
	# the internally-divided clk_1mhz (2 MHz, see clock_divider.v) - not
	# just the raw 16 MHz board clock, so it has to be the lower number.
	nextpnr-ice40 --lp8k --package cm81 --freq 2 --json $*.json --pcf $(PIN_DEF) --asc $@

%.bin: %.asc
	icepack $< $@

%.tb: %_tb.v %.v
	iverilog -o $@ $^

upload: $(PROJ).bin
	tinyprog -p $<

clean:
	rm -f $(PROJ).json $(PROJ).asc $(PROJ).bin $(PROJ).tb $(PROJ).vcd

.SECONDARY:
.PHONY: all upload clean
