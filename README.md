# Tiny16 Computer

The Tiny16 computer is a 16bit system built on the TinyFPGA BX (iCE40LP8K). The system
has similar capabilities as a 6502 8bit system, with a UART-based terminal interface
instead of a parallel keyboard/display.

Memory is 16bit per address location instead of 8bit, so the system stays 16bit aligned
throughout with no special byte-handling. The registers are 16bit and can in principle
address up to 64K words, but the physical memory implemented in `memory.v` is 8192 words
(16KB) - the full block-RAM budget of the iCE40LP8K (32 `SB_RAM40_4K` primitives). An
address beyond that silently aliases back into the same 8192 words rather than reaching
anywhere new, since the hardware only looks at the low 13 address bits.

## Instruction Set Architecture

The system has 16 base opcodes.  This is the first 4 bits of the 16bit fixed width commands.

### System Instructions
 | OPCODE (4) | FUNCT (4) | DEST (4) | SRC (4) | Description |
 |-------|-------|--------|-------|--------------|
 | 0 SYS | 0 NOP | x0:x15 | 0:x15 | No Operation |
 | 0 SYS | 1 IN  | x0:x15 | 0:x15 | input from keyboard |
 | 0 SYS | 2 OUT | x0:x15 | 0:x15 | output to display |
 | 0 SYS | 3 SET | x0:x15 | 0:x15 | set register |
 | 0 SYS | 4 CLR | x0:x15 | 0:x15 | clear register |
 | 0 SYS | 14 INT| x0:x15 | 0:x15 | interrupt handler |
 | 0 SYS | 15 HLT| x0:x15 | 0:x15 | halt cpu |


### Memory Instructions

 | OPCODE (4) | DEST (4) | VAL (8) | Description |
 |-------|---------|-------------|--------------|
 | 1 LLI |  x0:x15 | lower value | Load lower 8 bits |
 | 2 LUI |  x0:x15 | upper value | Load upper 8 bits |

 | OPCODE (4) | FUNCT (4) | DEST (4) | SRC (4) | Description |
 |-------|-------|--------|--------|--------------|
 | 3 MEM | 1 LD  | x0:x15 | x0:x15 | Load from register |
 | 3 MEM | 2 ST  | x0:x15 | x0:x15 | Store to register |
 | 3 MEM | 3 LDP | x0:x15 | x0:x15 | Load from memory |
 | 3 MEM | 4 STP | x0:x15 | x0:x15 | Store to memory |


### Arithmetic/Logic Instructions

| OPCODE (4) | FUNCT (4) | DEST (3) | SRC (4) | Description |
|------------|-----------|----------|---------|-------------|
| 4 MATH | 0 ADD | x0:x15 | x0:x15 | Add |
| 4 MATH | 1 SUB | x0:x15 | x0:x15 | Subtract |
| 4 MATH | 2 ADC | x0:x15 | x0:x15 | Add with Carry |
| 4 MATH | 3 SBC | x0:x15 | x0:x15 | Subtract with Carry |
| 5 LOGIC | 0 AND | x0:x15 | x0:x15 | And |
| 5 LOGIC | 1 OR  | x0:x15 | x0:x15 | Or |
| 5 LOGIC | 2 XOR | x0:x15 | x0:x15 | Xor |
| 5 LOGIC | 3 NOT | x0:x15 | x0:x15 | Xor |
| 6 SHIFT | 0 SLA  | x0:x15 | x0:x15 | Shift Left Arithmetic |
| 6 SHIFT | 1 SRA  | x0:x15 | x0:x15 | Shift Right Arithmetic|
| 6 SHIFT | 2 SLL  | x0:x15 | x0:x15 | Shift Left Logical |
| 6 SHIFT | 3 SRL  | x0:x15 | x0:x15 | Shift Right Logical|
| 7 MULT | 0 MLT | x0:x15 | x0:x15 | Multiply |
| 7 MULT | 1 DIV  | x0:x15 | x0:x15 | Divide |
| 7 MULT | 2 MOD | x0:x15 | x0:x15 | Modulus |


### Branch Instructions

| OPCODE (4) | FUNCT (4) | DEST (4) | SRC (4) | Description |
|--------|--------|--------|--------|--------------|
| 8 JUMP | 0 JALR | x0:x15 | x0:x15 | Jump And Link Register |

### Branch Instructions

| OPCODE (4) | FUNCT (4) | DEST (4) | SRC (4) | Description |
|--------|--------|--------|--------|--------------|
| 9 BRANCH | 0 BEQ | x0:x15 | x0:x15 | Branch if Zero Set |
| 9 BRANCH | 1 BNE | x0:x15 | x0:x15 | Branch if Zero Clear |
| 9 BRANCH | 2 BLT | x0:x15 | x0:x15 | Branch if Negative Set |
| 9 BRANCH | 3 BGE | x0:x15 | x0:x15 | Branch if Negative Clear |
| 9 BRANCH | 4 BCS | x0:x15 | x0:x15 | Branch if Carry Set |
| 9 BRANCH | 5 BCC | x0:x15 | x0:x15 | Branch if Carry Clear |
| 9 BRANCH | 6 BOS | x0:x15 | x0:x15 | Branch if Overflow Set |
| 9 BRANCH | 7 BOC | x0:x15 | x0:x15 | Branch if Overflow Clear |


### Stack Instructions

| OPCODE (4) | FUNCT (4) | DEST (4) | SRC (4) | Description |
|--------|--------|--------|--------|--------------|
| 10 STACK | 0 PUSH | x0:x15 | x0:x15 | Push Register to Stack |
| 10 STACK | 1 POP  | x0:x15 | x0:x15 | Pop Register from Stack |

## Registers:

| Register | Label | Alias | Description |
|----------|-------|-------|-------------|
| 0 | X0 | ZERO | Always Zero |
| 1 | X1 | PC | Program Counter |
| 2 | X2 | SP | Stack Pointer |
| 3 | X3 | BA | Branch Address |
| 4 | X4 | RA | Return Address (Saved) |
| 5 | X5 | S0 | Saved 0 |
| 6 | X6 | S1 | Saved 1 |
| 7 | X7 | S2 | Saved 2 |
| 8 | X8 | S3 | Saved 3 |
| 9 | X9 | S4 | Saved 4 |
| 10 | X10 | A0 | Argument 0 / Return 0 |
| 11 | X11 | A1 | Argument 1 |
| 12 | X12 | A2 | Argument 2 |
| 13 | X13 | A3 | Argument 3 |
| 14 | X14 | A4 | Argument 4 |
| 15 | X15 | A5 | Reserved |

## Alias Instructions

| Alias         | Instructions |
|---------------|--------------|
| LDI Rd 0xhhll | LUI Rd 0xhh  |
|               | LLI Rd 0xll  |
| LDI Rd :label | LUI Rd :label[15:8] |
|               | LLI Rd :label[7:0]  |
| JMP :delay    | LUI BA :label[15:8] |
|               | LLI BA :label[7:0]  |
|               | JALR X0 BA   |
| JSR :delay    | LUI BA :label[15:8] |
|               | LLI BA :label[7:0]  |
|               | JALR RA BA   |
| RET           | JALR X0 RA   |
| PSHR          | PSH S4       |
|               | PSH S3       |
|               | PSH S2       |
|               | PSH S1       |
|               | PSH S0       |
|               | PSH RA       |
| POPR          | POP RA       |
|               | POP S0       |
|               | POP S1       |
|               | POP S2       |
|               | POP S3       |
|               | POP S4       |

## GPIO

16 pins of memory-mapped GPIO (`gpio.v`), read and written with ordinary `LDP`/`STP`
through a register holding the address - no new opcodes:

| Address | Register | Meaning |
|---------|----------|---------|
| `0x8000` | direction | One bit per pin: `1` = output, `0` = input. Resets to `0x0000` (all input). |
| `0x8001` | data | Write always sets the output latch, regardless of direction (lets you preset a value before switching a pin to output). Read returns, per bit, the output latch for output-configured pins or the live (synchronized) pin level for input-configured ones. |

Bit 0 is `PIN_6` through bit 15 is `PIN_21` on the TinyFPGA BX's silkscreen - the
16 pins along the bottom edge of the board, chosen so they're easy to wire to
something like an LED matrix in one contiguous run. (`PIN_1`-`PIN_4` are still free
too, just not part of this mapping.)

These two addresses are the *only* exception to "anything above `0x1FFF` aliases
back into the same 8192 words" above - `tiny16.v` intercepts them ahead of
`memory.v`'s address truncation. They were deliberately placed far past the current
8192-word memory (rather than, say, carved out of the top of it) so GPIO costs zero
words of real RAM and needs no change to `SP`'s reset value - and `0x8000` specifically
so there's room for memory to grow considerably before the two ranges could ever
collide (this board's iCE40LP8K is already at its full block-RAM budget, so that's a
distant concern in practice, not an immediate one).

Example - configure the low 4 pins as outputs and drive a pattern on them:
```
LDI A0, 0x8000   ; A0 = direction register's address
LDI A1, 0x000F   ; low 4 bits output, rest stay input
STP A1, A0        ; write direction
LDI A0, 0x8001   ; A0 = data register's address
LDI A1, 0x000A   ; 1010 on the 4 output pins
STP A1, A0        ; write data - PIN_6=0, PIN_7=1, PIN_8=0, PIN_9=1
```

## Setup

Install the toolchain once, via [apio](https://github.com/FPGAwars/apio) (which manages
the actual yosys/nextpnr-ice40/icepack binaries under the hood) and
[tinyprog](https://github.com/tinyfpga/TinyFPGA-Bootloader) (for flashing over USB):

```sh
pip install --user apio tinyprog
apio packages install
```

This installs the real toolchain under `~/.apio/packages/oss-cad-suite/` - put it on
your `PATH` before building:

```sh
export PATH="$HOME/.apio/packages/oss-cad-suite/bin:$PATH"
```

## Build

Build the bitstream (reads whatever `program.hex` is currently sitting in the project
root - see "Assembling a program" below for how that file gets generated):

```shell
make clean
make
```

This produces `tiny16.bin`, ready to flash.

## Test

Run the Verilog testbench:
```shell
make tiny16.tb
vvp tiny16.tb
open tiny16.vcd   # view the waveform, e.g. with GTKWave
```

## Install

Press the TinyFPGA BX's reset button to drop it into bootloader mode, then flash:

```shell
sudo chmod 666 /dev/ttyACM0   # if needed, so tinyprog can open the port
make upload
```

## Assembling a program

Programs are written in tiny16 assembly (see `compiler/examples/`) and turned into
`program.hex` by the Crystal-based assembler in `compiler/`:

```shell
cd compiler
shards build
```

This produces `compiler/bin/t16as`. See `compiler/README.md` for the full `--org`/
`--out` flag reference, and its "Sections" section for placing code and data at
different addresses within one file via `.text`/`.data`/`.word`/`.fill`/`.end` - the
short version:

- **Flashing a full program as the computer's entire memory image** (like the monitor
  below): the source file needs a `.fill 8192` line (matching `memory.v`'s current
  word count - `drumon.s` already has one at the end), then just assemble it, writing
  straight to the project root with `--out`:
  ```shell
  ./bin/t16as --out ../program.hex examples/drumon.s
  ```
  Without a `.fill` line, the output isn't padded to fill memory - fine for a snippet
  you're depositing by hand (see below), but *not* what you want to flash as the whole
  system image, since unfilled words are undefined in simulation (and not guaranteed
  to be any particular value on real hardware either).
- **Writing a small program to load into a running monitor by hand**, instead of
  reflashing: assemble with `--org ADDR` (the address you intend to deposit it at),
  and don't give the file a `.fill` line. The assembler resolves every label/branch
  for that address and prints a ready-to-paste `w`/`e` command pair for the monitor -
  see "Loading other programs" below.

## Running the drumon monitor

`drumon.s` (in `compiler/examples/`) is a small WozMon-style monitor - the default
"operating system" this project boots into. Build and flash it like any other program:

```shell
cd compiler
shards build
./bin/t16as --out ../program.hex examples/drumon.s
cd ..
make clean && make
# press the board's reset button, then:
make upload
```

Connect to it over the FTDI serial adapter (115200 baud, 8N1) with any terminal program,
e.g. [picocom](https://github.com/npat-efault/picocom):

```shell
sudo chmod 666 /dev/ttyUSB0
picocom -b 115200 --tx-delay 50000000 /dev/ttyUSB0
```

`--tx-delay` (nanoseconds - recent picocom versions only) paces out every character
picocom sends, not just what you type by hand. Without it, pasting one of the long
`w...` deposit commands from "Loading other programs" below sends every character at
once, faster than drumon can process and echo them one at a time - the monitor has no
input buffering, so a fast paste reliably overruns it and the deposit silently comes
out wrong (or the whole session just hangs). 50ms/character is a safe, if slightly
sluggish, starting point; if your picocom build doesn't support `--tx-delay`,
`CLAUDE.md`'s "Testing" section notes this project has historically needed similarly
generous (~150-250ms) delays on real hardware.

You should see a `>` prompt. Three commands are available, all using uppercase hex
digits:

| Command | Syntax | What it does |
|---|---|---|
| `r` | `r addr` or `r addr1.addr2` | Prints the value at `addr`, or every value from `addr1` through `addr2` if a `.` and a second address follow |
| `w` | `w addr: val val val ...` | Deposits each value at consecutive addresses starting at `addr`, until you press Enter |
| `e` | `e addr` | Jumps to `addr` and runs whatever's there. If that code `RET`s, control comes back to the prompt |

Example - at the `>` prompt, type `r0004` and press Enter. Note that the monitor
doesn't echo the command letter itself (`r`/`w`/`e`) - only the address/value digits
you type afterward get echoed, by the `readnum` routine that reads them - so what
appears on screen is:
```
>addr: 0004
: 1B3E
>
```

Exit picocom with `Ctrl-A` then `Ctrl-X`.

## Loading other programs from the terminal

Anything from roughly `0x0400` up to (but leaving a few hundred words of margin below)
the stack's top at `0x1FFF` is open for your own programs - there's no memory
protection, so it's on you to avoid overlapping drumon's own code or the stack's actual
working depth. `0x0300`-ish and up is a reasonable, safe starting point.

1. Write your program as ordinary tiny16 assembly - branches, loops, subroutines, all
   fine, since either `--org ADDR` or a `.text ADDR` directive in the file itself
   makes every label resolve correctly for wherever you place it (`hello_drumon.s`
   uses the latter, so it needs no flag at all):
   ```shell
   cd compiler
   ./bin/t16as examples/hello_drumon.s
   ```
2. This prints something like:
   ```
   Paste into drumon to deposit this program at 0x0300:
   w0300 2A03 1A09 1B0D A040 2300 1340 8043 A140 8004 0048 0065 ...
   Then run it with: e0300
   ```
3. Paste the `w...` line into your terminal connected to the running monitor, press
   Enter, then type the `e...` line and press Enter to run it.

See `compiler/examples/hello_drumon.s` for a worked example (a "Hello, World!" that
calls directly into drumon's own `print` routine and returns to the prompt via `RET`
instead of halting), and `compiler/examples/exec_target.s` for a minimal one.

# Contributing

## TODO

- [x] implement uart for terminal support
- [x] create a WozMon-style monitor (`drumon.s`) for firmware/OS support
- [x] add `.text`/`.data`/`.end` sections with address (see `compiler/README.md`'s
      "Sections" section, and `compiler/examples/sections_demo.s`)
- [x] add a standard library of shared I/O routines (`compiler/stdlib/stdlib.s`),
      statically linked in via `.include` - see `compiler/README.md`'s "Sharing code"
      section. `drumon.s` itself includes it rather than defining its own copies.
- [ ] a real linker - `.include` only gets you static linking (duplicated per
      program); there's still no way for a program assembled separately from
      `drumon.s` to call into *drumon's own resident copy* of a stdlib routine
      without hardcoding its current address (see `hello_drumon.s`). Would need
      either a stable jump-table/ABI convention at fixed addresses, or a real
      object format with an exported symbol table.
- [ ] support interrupts - discussed alongside GPIO below; would need an edge
      detector on a chosen pin, new fetch-cycle logic in `controller.v` to
      auto-vector on it between instructions, and an enable/mask mechanism -
      a materially bigger change than GPIO, deferred for now
- [x] support memory mapped devices - see "GPIO" above (`0x8000`/`0x8001`,
      `gpio.v`); the general mechanism (intercepting an address ahead of
      `memory.v`'s truncation) is reusable for future memory-mapped peripherals
- [ ] support flash for program storage
- [ ] explore a BASIC interpreter, informed by (not a literal port of) the original
      Microsoft BASIC for 6502's design
