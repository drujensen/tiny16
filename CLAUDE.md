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
cd compiler && shards build                             # build the assembler
./bin/t16as --out ../program.hex examples/drumon.s       # assemble the monitor
cd .. && make clean && make                              # synth + pnr + pack
make upload                                               # flash via tinyprog
```
`drumon.s` ends with `.fill 8192` (see "Assembler usage" below), which is what makes
this produce a full 8192-word memory image instead of a bare snippet - there's no
`--size` flag anymore, so any other file meant to be flashed whole needs its own
`.fill N` line too.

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
bin/t16as [--org ADDR] [--out FILE] file.s
```
- `--org ADDR`: address labels/branches resolve for (default 0). Added as a base
  offset to every `.text`/`.data` section address too, if the file uses any.
- `--out FILE`: output path (default `program.hex`).
- `.text ADDR` / `.data ADDR`: place everything that follows at absolute address
  `ADDR` (origin-shifted), until the next section directive or `.end`. No file-level
  directive at all = the old single-block behavior, still fully supported.
- `.word VALUE`: emit one raw 16-bit word - a hex/binary/decimal/char literal, or a
  `:label` reference resolved to that label's *full* address (not split hi/lo the way
  `LUI`/`LLI` split one).
- `.fill N [VALUE]`: pad the output to `N` words total (`VALUE` defaults to `0x0000`)
  - this is what makes a file assemble as a full memory image instead of a bare
    snippet; there's no `--size` flag, so this directive is the only way to get a
    flashable fixed-size image (see `drumon.s`'s trailing `.fill 8192`). Omit
    `.fill` entirely for a snippet meant to be hand-deposited into a running
    `drumon.s` via its `w` command - the output then holds just that program's own
    words, and a ready-to-paste `w`/`e` command pair gets printed per contiguous run.
- `.end`: stops assembly; anything after it in the file is ignored.
- `.include "path"`: splice another file's lines in at this point, resolved relative
  to the *including* file's own directory (like C's `#include "..."`). Processed
  before any other pass, recursively, with an include-guard (by resolved absolute
  path) so a diamond dependency doesn't duplicate a file's labels. This is real
  static linking in the usual sense - the included code gets a separate copy in
  every program that includes it, not a single shared resident instance - not a
  true linker (no object format, no symbol export/import, no dead-code elimination:
  the whole included file is always pulled in, needed or not).
- No error checking - bad syntax tends to silently produce wrong machine code or crash
  the assembler, not report a clear error. Two sections/fills writing the same address
  is one of the few things that *does* print a warning (stderr).

## Code conventions (assembly)

- Registers: `S0-S4` are callee-saved (save/restore via `PSHR`/`POPR` if a subroutine
  uses them as scratch); `A0-A5` are caller-saved/scratch, used for args and return
  values by convention.
- I/O routines (`getchar`/`putchar`/`safeout`/`print`/`readnum`) live in
  `compiler/stdlib/stdlib.s`, pulled into `drumon.s` (and any program that wants them)
  via `.include "../stdlib/stdlib.s"` - don't redefine them locally. `safeout`
  auto-appends LF after any CR it sends, so terminals advance a line properly - every
  routine that prints a line ending should go through it rather than calling
  `putchar`/`OUT` directly.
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
  warning - **except** `0x8000`/`0x8001`, which `tiny16.v` intercepts ahead of
  `memory.v`'s truncation for memory-mapped GPIO (see "GPIO" below); every other
  address above `0x1FFF` still aliases as described.
- 16-pin memory-mapped GPIO (`gpio.v`): `0x8000` = direction (1 = output, 0 = input,
  resets to all-input), `0x8001` = data (write always sets the output latch
  regardless of direction; read returns the latch for output-configured bits or the
  live synchronized pin level for input-configured ones). Bit 0 = `PIN_6` through
  bit 15 = `PIN_21` on the TinyFPGA BX's silkscreen - read/write via ordinary
  `LDP`/`STP` through a register holding `0x8000`/`0x8001`, no new opcodes. Chosen
  over the alternative of parking GPIO at the top of the existing 8192-word range
  specifically so it costs zero RAM words and needs no change to `SP`'s reset value.
- `SP` resets to `0x1FFF` (top of memory) and the stack grows **down**. Leave real
  margin (a few hundred words) between any address you pick for a program/test and
  wherever the stack is actively working - nested calls' own pushes dip noticeably
  below the idle `SP` value, and a collision looks exactly like a logic bug, not a
  stack overflow, in whatever it overwrites.
- `drumon.s` (stdlib.s included) occupies roughly `0x0000`-`0x0170`ish (grows
  slightly as either file is edited) - check its current label table (`puts
  "identifying labels: ..."` in the assembler's own stdout) before picking an address
  for a new snippet, or before hardcoding a call into one of its resident routines
  (see `hello_drumon.s`, which hardcodes `print:`'s address - it has to be updated
  whenever stdlib.s or drumon.s shifts that address). `0x0300` and up has been the
  comfortable, conventionally-used starting point so far.
- There is no memory protection and no real linker - `.include` is a textual splice
  (static linking in the ordinary sense: duplicated into every program that uses it),
  not a shared object format with symbol resolution. Beyond that, one source file is
  one contiguous block of addresses, start to finish.
