# tiny16

A custom 16-bit CPU (single-bus, microcoded, SAP-1-style) targeting the TinyFPGA BX
(iCE40LP8K), with a Crystal-based assembler and a WozMon-style monitor (`drumon.s`) as
its default "OS". See `README.md` for the full architecture/ISA writeup and
`compiler/README.md` for the assembler's CLI.

## Toolchain

The real synthesis tools live under apio's package directory, not on `PATH` by default:
```sh
export PATH="$HOME/.apio/packages/oss-cad-suite/bin:$PATH"
```
Needed before any `make`/`yosys`/`nextpnr-ice40`/`icepack`/`iverilog` command.

## Build / flash workflow

```sh
cd compiler && shards build                                    # build the assembler
./bin/t16as --size 8192 --out ../program.hex examples/drumon.s  # assemble the monitor
cd .. && make clean && make                                     # synth + pnr + pack
make upload                                                      # flash via tinyprog
```

Flashing requires the TinyFPGA BX to be in bootloader mode and its device node to be
writable - **both require the user**, every single time:
1. Ask the user to physically press the board's reset button (drops it into
   bootloader mode, makes `/dev/ttyACM0` appear).
2. Ask the user to run `sudo chmod 666 /dev/ttyACM0` (sometimes `/dev/ttyUSB0` too, for
   the FTDI serial adapter) - permissions don't reliably persist across resets.

Never attempt to work around this (no sudo in-session, no alternate flashing path) -
just ask and wait. Check `ls -la /dev/ttyACM0` before assuming it's already writable.

## Testing

- `make tiny16.tb && vvp tiny16.tb` runs the top-level testbench; per-module
  testbenches exist too (`controller_tb.v`, `memory_tb.v`, etc.).
- Simulation gotchas learned the hard way:
  - iverilog does **not** interpret `\r` as a CR escape in Verilog string literals -
    it silently drops the backslash, leaving a literal `r`. Send CR as a separate
    `send_byte(8'h0D)` call, never embedded in a string.
  - If bit-banging RXD in a testbench, the bit period must be computed from the
    testbench's *actual* simulated `clk_1mhz` period (how fast the testbench toggles
    `CLK`, divided by `clock_divider.v`'s ratio) - not the real-world baud period in
    ns. `BaudTickGen` counts `clk_1mhz` edges, not wall-clock time.
  - Multi-byte RXD sequences in simulation have been consistently unreliable across
    this project's history even after fixing the above - real hardware (with a Python/
    pyserial script and generous inter-character delays, ~0.15-0.25s) has been the more
    trustworthy way to validate anything involving several typed characters in a row.
- A bug that only reproduces on real hardware, never in simulation, is a real category
  here, not a sign the bug doesn't exist - simulation uses idealized zero-delay signals
  and clean, deliberately-chosen reset timing. Several real bugs (a UART RX race, a
  first-instruction-after-reset glitch) were only ever visible on hardware.

## Assembler (`t16as.cr`) usage

```sh
bin/t16as [--org ADDR] [--size N] [--out FILE] file.s
```
- `--org ADDR`: address labels/branches resolve for (default 0).
- `--size N`: pad output to N words (e.g. `8192`, matching `memory.v`'s current size) -
  needed to flash as a full memory image. Omit for a snippet meant to be hand-deposited
  into a running `drumon.s` via its `w` command - the output then holds just that
  program's own words, and a ready-to-paste `w`/`e` command pair gets printed.
- `--out FILE`: output path (default `program.hex`).
- No error checking - bad syntax tends to silently produce wrong machine code or crash
  the assembler, not report a clear error.

## Code conventions (assembly)

- Registers: `S0-S4` are callee-saved (save/restore via `PSHR`/`POPR` if a subroutine
  uses them as scratch); `A0-A5` are caller-saved/scratch, used for args and return
  values by convention.
- `safeout` (in `drumon.s`) auto-appends LF after any CR it sends, so terminals
  advance a line properly - every subroutine that prints a line ending should go
  through it rather than calling `OUT` directly.
- A subroutine that calls *another* subroutine and needs to return to its own caller
  afterward must `PSH RA` before the nested call and `POP RA` after - the nested call's
  own `JALR RA, ...` overwrites `RA` with its own return point.
- A standalone-assembled snippet's internal branch targets are relative to *its own*
  address-0 start; relocating it (writing it somewhere else via `drumon`'s `w`) without
  using `--org` breaks every internal branch. Prefer `--org` over hand-computing
  addresses or keeping snippets branch-free.

## Key hardware facts

- Memory is 8192 words (16KB) - `memory.v`'s `ADDR_BITS=13`, the iCE40LP8K's full
  block-RAM budget (32 `SB_RAM40_4K` primitives). Registers are 16-bit and can
  nominally address 64K, but anything beyond `0x1FFF` silently aliases back into the
  same 8192 words (the hardware only looks at the low 13 address bits) - no fault, no
  warning.
- `SP` resets to `0x1FFF` (top of memory) and the stack grows **down**. Leave real
  margin (a few hundred words) between any address you pick for a program/test and
  wherever the stack is actively working - nested calls' own pushes dip noticeably
  below the idle `SP` value, and a collision looks exactly like a logic bug, not a
  stack overflow, in whatever it overwrites.
- `drumon.s` occupies roughly `0x0000`-`0x0140`ish (grows slightly as it's edited) -
  check its current label table (`puts "identifying labels: ..."` in the assembler's
  own stdout) before picking an address for a new snippet. `0x0300` and up has been
  the comfortable, conventionally-used starting point so far.
- There is no memory protection, no linker, and no multi-file compilation - one source
  file is one contiguous block of addresses, start to finish.
