; standalone 3-instruction snippet, assembled alone just to get its
; machine code - not run directly. Used to manually poke bytes into
; drumon's memory via the "w" command, then "e" to jump to them, as an
; end-to-end test of the execute: command.
; branch-free (any internal branch target would be wrong once this is
; manually relocated into monitor memory - this file is assembled
; standalone starting at address 0, so branch targets are hardcoded
; relative to that, not to wherever it actually ends up living).
LLI A1, 'X'
NOP
NOP
NOP
NOP
NOP
OUT A1
HLT
