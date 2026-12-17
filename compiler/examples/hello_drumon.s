; Hello World meant to be manually deposited into a running drumon.s
; monitor via the "w" command, then run with "e" - not assembled and
; flashed on its own. Calls directly into drumon's own print/safeout
; (no internal branches of its own, so it's safe to relocate - see
; the note in exec_target.s about why that matters).
;
; Deposit starting at 0x0300 (adjust the two LUI/LLI a0 lines below to
; match if you pick a different address - they must point at this
; file's own "Hello, World!" string, which lands right after the code).
LUI a0, 0x03    ; upper(0x0307) - address of the string below
LLI a0, 0x07    ; lower(0x0307) - code is 7 words, string starts right after
LLI a1, 0xD     ; "Hello, World!" is 13 characters
LUI BA, 0x01    ; upper(0x0128) - drumon's print: address in this build
LLI BA, 0x28    ; lower(0x0128)
JALR RA, BA     ; call print(a0, a1)
HLT
"Hello, World!"
