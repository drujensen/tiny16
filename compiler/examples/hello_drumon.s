; Hello World meant to be manually deposited into a running drumon.s
; monitor via the "w" command, then run with "e" - not assembled and
; flashed on its own. Calls directly into drumon's own print/safeout
; (no internal branches of its own, so it's safe to relocate - see
; the note in exec_target.s about why that matters).
;
; Returns to the monitor prompt via RET instead of halting: execute:
; set RA up as the return address before jumping here, but calling
; print below overwrites RA with ITS OWN return point (right after
; that call) - so RA has to be saved before the call and restored
; after, or RET would jump back into this same routine instead of
; back to the monitor.
;
; Deposit starting at 0x0300 (adjust the two LUI/LLI a0 lines below to
; match if you pick a different address - they must point at this
; file's own "Hello, World!" string, which lands right after the code).
LUI a0, 0x03    ; upper(0x0309) - address of the string below
LLI a0, 0x09    ; lower(0x0309) - code is 9 words, string starts right after
LLI a1, 0xD     ; "Hello, World!" is 13 characters
PSH RA          ; save execute:'s return address - print below clobbers RA
LUI BA, 0x00    ; upper(0x003D) - drumon's print: address in this build
LLI BA, 0x3D    ; lower(0x003D) - stdlib.s's print: moved here since drumon
                ; now .includes it rather than defining it itself
JALR RA, BA     ; call print(a0, a1)
POP RA          ; restore execute:'s return address
RET             ; back to the monitor prompt
"Hello, World!"
