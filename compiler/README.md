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
bin/t16as [--org ADDR] [--size N] [--out FILE] file.s
```

- **`--org ADDR`** (decimal or `0x`-prefixed hex, default `0`): the address this
  program's labels and branch targets are computed for. Leave it at `0` for a program
  that runs starting at address 0 (the normal case when flashing a whole new memory
  image); set it to wherever you intend to deposit the program otherwise (e.g. via
  `drumon.s`'s `w` command) - every `LLI`/`LUI`/branch target gets resolved for that
  actual address, so the program works correctly wherever it ends up, not just at
  address 0.
- **`--size N`**: pad `program.hex` with zero words up to `N` total, matching
  `memory.v`'s actual word count (currently 8192). Needed when you're going to flash
  the result as the computer's full memory image - `memory.v`'s `$readmemh` needs every
  word accounted for, or simulation sees unfilled words as `x` (unknown), and real
  hardware's behavior for an unfilled word isn't something this project has verified
  either way.
- **Neither `--org` nor `--size` given**: the output holds just this program's own words
  (no padding), and a ready-to-paste command for `drumon.s`'s `w`/`e` commands is
  printed - this is the mode for a small program you're hand-depositing into a running
  monitor rather than flashing.
- **`--out FILE`** (default `program.hex`): where to write the output. Handy for
  writing straight to the project root (`--out ../program.hex`) instead of the usual
  assemble-then-`cp` dance, or for keeping more than one assembled program's hex around
  at once without overwriting each other.

Examples:
```shell
# a full program to flash as the whole memory image, written straight to
# the project root
./bin/t16as --size 8192 --out ../program.hex examples/drumon.s

# a relocatable snippet to paste into a running monitor at 0x0300
./bin/t16as --org 0x0300 examples/hello_drumon.s
```

See the root `README.md`'s "Running the drumon monitor" and "Loading other programs"
sections for the full flash-and-connect workflow.

## Development

This is a minimalistic solution. There is no error checking (invalid syntax tends to
either crash the assembler or silently produce wrong machine code rather than a clear
error message), and - aside from the `--org`/`--size` flags above - the assembly code
is laid out to match memory one-to-one, with no linker, no relocatable object format,
and no support for splitting a program across multiple source files.

## Contributing

1. Fork it (<https://github.com/drujensen/tiny16-compiler/fork>)
2. Create your feature branch (`git checkout -b my-new-feature`)
3. Commit your changes (`git commit -am 'Add some feature'`)
4. Push to the branch (`git push origin my-new-feature`)
5. Create a new Pull Request

## Contributors

- [Dru Jensen](https://github.com/drujensen) - creator and maintainer
