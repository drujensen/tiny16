; fib_drumon - prints a run of 32-bit Fibonacci numbers by calling
; straight into drumon's resident printhex4 (twice per term - high
; half then low half, 8 hex digits total) and safeout (for the CR
; between terms - safeout auto-appends LF). Meant to be manually
; deposited into a running drumon.s via the "w" command, then run
; with "e" - see hello_drumon.s for the general pattern, and why this
; hardcodes drumon's addresses instead of .including stdlib.s (the
; whole point of a hand-deposited snippet like this is calling into
; the resident monitor's own code, not bringing along a private copy).
;
; printhex4/safeout addresses below are current for this build of
; drumon.s - check its "identifying labels" output and update the two
; call_* trampolines below if drumon.s/stdlib.s changes shifts them.
;
; Numbers are tracked as (hi,lo) 16-bit pairs - 40 terms is enough to
; run well past the point (around F(25)) where the high half stops
; being zero, without wrapping past 32 bits (F(39) is still well
; under it). 32-bit addition needs the carry to flow from the LOW
; half's ADD into the HIGH half's ADC immediately after (the ALU's
; carry flag reflects whichever ALU op last ran) - add lo first, then
; hi, with nothing else in between.
;
; S0 = terms remaining
; S1,S2 = current term (hi,lo)
; S3,S4 = next term (hi,lo)
.text 0x0300
PSHR                   ; this routine uses s0-s4 as scratch, and drumon's
                        ; main loop depends on s1-s4 surviving whatever runs
                        ; between prompts (they hold its 'r'/'w'/'e'/'h'
                        ; command characters)
LDI  S0, 0x0028         ; 40 terms - LDI, not LLI: this is checked against zero
                        ; across its full 16 bits (BNE below), so a stale upper
                        ; byte left over in S0 from whatever ran before this
                        ; was deposited would make the loop run far longer
                        ; than 40 times instead of exiting cleanly
LDI  S1, 0x0000         ; current = 0 (hi)
LDI  S2, 0x0000         ; current = 0 (lo)
LDI  S3, 0x0000         ; next = 1 (hi)
LDI  S4, 0x0001         ; next = 1 (lo)
loop:          LD   A0, S1      ; print current.hi
               JSR  :call_printhex4
               LD   A0, S2      ; print current.lo
               JSR  :call_printhex4
               LLI  A1, 0x0D    ; CR - safeout auto-appends LF
               JSR  :call_safeout
               LD   A4, S2      ; A4 = current.lo
               LD   A5, S1      ; A5 = current.hi
               ADD  A4, S4      ; A4 = current.lo + next.lo (sets carry)
               ADC  A5, S3      ; A5 = current.hi + next.hi + carry
               LD   S1, S3      ; current = next
               LD   S2, S4
               LD   S3, A5      ; next = sum
               LD   S4, A4
               SUBI S0, 0x1
               BNE  S0, zero, :loop
POPR
RET

; Trampolines into drumon's resident routines - a plain jump (JALR X0,
; not RA), so RA still holds whatever the caller's own JSR set it to;
; that routine's RET lands back there, not in the trampoline. Same
; idea as the JMP alias, just to a raw address instead of a local
; label, since these routines aren't defined in this file.
call_printhex4: LUI BA, 0x01   ; upper(0x013F) - drumon's printhex4: address
                LLI BA, 0x3F   ; lower(0x013F)
                JALR X0, BA
call_safeout:   LUI BA, 0x00   ; upper(0x0026) - drumon's safeout: address
                LLI BA, 0x26   ; lower(0x0026)
                JALR X0, BA
