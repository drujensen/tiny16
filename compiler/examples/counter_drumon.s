; counter_drumon - 16-bit up/down binary counter, displayed both on the
; 16 GPIO LEDs (see gpio.v / the "GPIO" section in README.md, wired to
; PIN_6..PIN_21) and as a 4-hex-digit line printed to the terminal via
; drumon's resident printhex4/safeout. Counts 0x0000 up to 0xFFFF, back
; down to 0x0000, repeats - forever.
;
; Unlike hello_drumon.s/fib_drumon.s this does NOT return to the
; monitor prompt - a free-running counter has no natural "done" state.
; Press the board's reset button (wired to PIN_24, the same physical
; ball as RST - see pins.pcf) to get back to drumon.
;
; Meant to be manually deposited into a running drumon.s via the "w"
; command, then run with "e" - see hello_drumon.s for the general
; pattern, and why this hardcodes drumon's printhex4/safeout addresses
; instead of .including stdlib.s.
;
; DELAY_COUNT (in delay: below) sets the pace: at the default 0x0800,
; each step is roughly 16ms on real hardware (iterations x ~2
; instructions x ~4us/instruction at this board's ~2MHz effective
; clock - see clock_divider.v) - low bits blink clearly, while a full
; 0x0000->0xFFFF->0x0000 cycle (131072 steps) takes on the order of
; 20 minutes, same as any 16-bit ripple counter watched one step at a
; time. Raise DELAY_COUNT to slow down, lower it to speed up.
;
; At each direction reversal the peak/trough value (0xFFFF or 0x0000)
; gets displayed for two steps in a row rather than one, since the
; direction check happens after display+delay but before the
; increment/decrement - a harmless extra-long dwell at the ends, not a
; glitch.
;
; S1 = count (persists across the whole run - nothing else here uses
; S0-S4, and this never returns to a caller, so there's no need to
; preserve them the way a callable subroutine would)
.text 0x0300
LDI  A0, 0x8000       ; configure all 16 GPIO pins as output, once
LDI  A1, 0xFFFF
STP  A1, A0
LDI  S1, 0x0000        ; count = 0

count_up:      JSR  :display
               JSR  :delay
               LDI  A2, 0xFFFF
               BEQ  S1, A2, :count_down  ; reached max - switch direction
               ADDI S1, 0x1
               JMP  :count_up

count_down:    JSR  :display
               JSR  :delay
               BEQ  S1, zero, :count_up  ; reached min - switch direction
               SUBI S1, 0x1
               JMP  :count_down

; display: write the count to the LEDs and print it as 4 hex digits
; followed by a CR (safeout auto-appends LF).
display:       PSH  RA               ; save our own return address - the
                                      ; calls below clobber it
               LDI  A0, 0x8001
               LD   A1, S1
               STP  A1, A0           ; light the LEDs
               LD   A0, S1
               JSR  :call_printhex4
               LLI  A1, 0x0D
               JSR  :call_safeout
               POP  RA
               RET

; delay: busy-wait for roughly DELAY_COUNT loop iterations.
delay:         LDI  A2, 0x0800        ; DELAY_COUNT - tune this for pace
dloop:         SUBI A2, 0x1
               BNE  A2, zero, :dloop
               RET

; Trampolines into drumon's resident routines - a plain jump (JALR X0,
; not RA), so RA still holds whatever the caller's own JSR set it to -
; see fib_drumon.s for the full explanation.
call_printhex4: LUI BA, 0x01   ; upper(0x013F) - drumon's printhex4: address
                LLI BA, 0x3F   ; lower(0x013F)
                JALR X0, BA
call_safeout:   LUI BA, 0x00   ; upper(0x0026) - drumon's safeout: address
                LLI BA, 0x26   ; lower(0x0026)
                JALR X0, BA
