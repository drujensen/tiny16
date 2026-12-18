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
; .text declares where this is meant to live once deposited, so it
; assembles with a plain "t16as examples/hello_drumon.s" - no --org
; flag needed (and none should be passed: --org adds on top of this
; address rather than replacing it). Change the address here, not via
; a flag, to deposit this somewhere else.
.text 0x0300
LDI  a0, :greeting   ; a0 = address of the string below
LLI  a1, 0xD         ; "Hello, World!" is 13 characters
PSH  RA              ; save execute:'s return address - print below clobbers RA
LUI  BA, 0x00        ; upper(0x003D) - drumon's print: address in this build
LLI  BA, 0x3D        ; lower(0x003D) - stdlib.s's print: moved here since
                     ; drumon .includes it rather than defining it itself.
                     ; This file deliberately does NOT .include stdlib.s -
                     ; the whole point here is calling into drumon's
                     ; resident copy, which only works via a hardcoded
                     ; address (see "Sharing code" in compiler/README.md) -
                     ; so this line needs updating whenever drumon.s/
                     ; stdlib.s changes shift print:'s address.
JALR RA, BA          ; call print(a0, a1)
POP  RA              ; restore execute:'s return address
RET                  ; back to the monitor prompt
greeting: "Hello, World!"
