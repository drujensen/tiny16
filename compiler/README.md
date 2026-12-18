# Tiny16 assembly compiler

Simple assembler for the tiny16 computer - turns tiny16 assembly into the `program.hex`
format `memory.v`'s `$readmemh` loads.

## Installation

Install [Crystal](https://crystal-lang.org/) 1.x, then build:
```
shards build
```
This produces `bin/t16as`.

## Usage

Write your assembly file - see `/examples` for the available opcodes and some worked
programs, including `drumon.s`, a small WozMon-style monitor.

```
bin/t16as [--org ADDR] [--out FILE] file.s
```

- **`--org ADDR`** (decimal or `0x`-prefixed hex, default `0`): the address this
  program's labels and branch targets are computed for. Leave it at `0` for a program
  that runs starting at address 0 (the normal case when flashing a whole new memory
  image); set it to wherever you intend to deposit the program otherwise (e.g. via
  `drumon.s`'s `w` command) - every `LLI`/`LUI`/branch target gets resolved for that
  actual address, so the program works correctly wherever it ends up, not just at
  address 0. Also added as a base offset to every `.text`/`.data` section address,
  if the file uses any (see "Sections" below).
- **No `.fill` directive in the file**: the output holds just this program's own
  words (no padding), and a ready-to-paste command for `drumon.s`'s `w`/`e` commands
  is printed per contiguous run of addresses - this is the mode for a small program
  you're hand-depositing into a running monitor rather than flashing.
- **`--out FILE`** (default `program.hex`): where to write the output. Handy for
  writing straight to the project root (`--out ../program.hex`) instead of the usual
  assemble-then-`cp` dance, or for keeping more than one assembled program's hex around
  at once without overwriting each other.

Examples:
```shell
# a full program to flash as the whole memory image, written straight to
# the project root - drumon.s ends with ".fill 8192", which is what makes
# this produce a padded 8192-word image instead of a bare snippet
./bin/t16as --out ../program.hex examples/drumon.s

# a relocatable snippet to paste into a running monitor at 0x0300
./bin/t16as --org 0x0300 examples/hello_drumon.s
```

See the root `README.md`'s "Running the drumon monitor" and "Loading other programs"
sections for the full flash-and-connect workflow.

## Sections: `.text`/`.data`/`.fill`/`.end`

A single source file can place different parts of itself at different absolute
addresses, instead of being laid out as one contiguous block starting at `--org`
(the default, still fully supported - a file with no section directives behaves
exactly as before). See `examples/sections_demo.s` for a complete worked example.

- **`.text ADDR`** / **`.data ADDR`** (decimal or `0x`-prefixed hex): everything
  after this line is placed starting at `ADDR`, until the next section directive
  or `.end`. The distinction between the two is purely by convention (nothing stops
  you writing instructions in a `.data` section or vice versa) - use `.text` for
  code and `.data` for strings/tables so the file reads clearly. `--org` is added
  to every section's address as a base offset, so a whole sectioned program can
  still be relocated as a unit (e.g. for depositing via `drumon.s`'s `w` command).
  The first `.text` section's address becomes the program's entry point - printed
  in the `e...` command when assembling without `.fill`.
- **`.word VALUE`** (usable inside or outside a section): emits one raw 16-bit word
  without needing an instruction around it - a hex/binary/decimal/char literal
  (`0x1234`, `0b0101`, `42`, `'A'`), or a `:label` reference resolved to that
  label's full 16-bit address (handy for jump tables) rather than split into
  upper/lower bytes the way `LUI`/`LLI` split label references.
- **`.fill N [VALUE]`** (decimal or `0x`-prefixed hex, `VALUE` defaults to `0x0000`):
  pads the output to `N` words total, matching `memory.v`'s actual word count
  (currently 8192) - needed when you're going to flash the result as the computer's
  full memory image, since `$readmemh` needs every word accounted for. This is the
  *only* way to get a padded/flashable image - there's no `--size` flag, so a file
  with no `.fill` line always assembles as a bare, unpadded snippet (see
  `drumon.s`'s trailing `.fill 8192`). `N` is an absolute word count, not shifted
  by `--org`. If more than one `.fill` appears, the last one wins (with a warning).
- **`.end`**: stops assembly. Anything after it in the file is ignored, so you can
  leave trailing notes without commenting out every line - but note a `.fill` meant
  to take effect must come *before* `.end`, not after.
- Gaps between sections are zero-filled (or `.fill`'s `VALUE`-filled) automatically
  when the file has a `.fill` line. Without one, each contiguous run of addresses
  prints its own `w`/`e` paste command, since the monitor's `w` command can only
  deposit one contiguous run at a time.
- Two sections writing to the same address triggers a `warning: address ... written
  more than once` on stderr - this assembler otherwise does no error checking (see
  "Development" below), so this is one of the few cases it actually flags.

## Development

This is a minimalistic solution. There is no error checking (invalid syntax tends to
either crash the assembler or silently produce wrong machine code rather than a clear
error message), and - aside from the `--org` flag and `.text`/`.data`/`.word`/`.fill`
sections above - the assembly code is laid out to match memory one-to-one, with no
linker, no relocatable object format, and no support for splitting a program across
multiple source files.

## Contributing

1. Fork it (<https://github.com/drujensen/tiny16-compiler/fork>)
2. Create your feature branch (`git checkout -b my-new-feature`)
3. Commit your changes (`git commit -am 'Add some feature'`)
4. Push to the branch (`git push origin my-new-feature`)
5. Create a new Pull Request

## Contributors

- [Dru Jensen](https://github.com/drujensen) - creator and maintainer
