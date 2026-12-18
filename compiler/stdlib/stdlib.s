; tiny16 standard library - shared I/O routines, meant to be pulled into
; any program via ".include". There's no linker here, just a textual
; splice done before assembly (see t16as.cr's read_source) - this is
; genuinely static linking in the usual sense (the code gets duplicated
; into every program that includes it, same as any statically-linked
; library), not a resident/shared copy a program calls into at runtime.
;
; Register conventions (see CLAUDE.md): A0-A5 are caller-saved
; scratch/args, S0-S4 are callee-saved. Every routine below preserves
; S0-S4 via PSHR/POPR even where it doesn't use them, so a caller never
; needs to know which of these happen to use scratch registers
; internally.

; getchar: block until a character has been typed, return it in A0 - not
; echoed, callers decide whether/how to echo it.
getchar:       PSHR
gcwait:        IN   A0
               BEQ  A0, zero, :gcwait
               POPR
               RET

; putchar: output the character in A1 as-is, busy-waiting on STAT first
; so a fast print loop can't outrun the UART transmitter. No CR/LF
; translation - see safeout below for that.
putchar:       PSHR
pcwait:        STAT s0
               BNE  s0, zero, :pcwait
               OUT  A1
               POPR
               RET

; safeout: like putchar, but a CR (0x0D) is automatically followed by an
; LF (0x0A) - most terminals treat a lone CR as "return to column 0"
; without advancing a line, which looks like a broken newline; this way
; every CR sent through safeout (including readnum's echo of the user's
; own Enter key) actually produces a visible new line, with no caller
; needing to know about it. A1 is restored to its original value (the
; CR) before returning - callers that branch on "was the typed
; terminator Enter" depend on that.
safeout:       PSHR
               JSR  :putchar
               LLI  s2, 0x0D
               BNE  A1, s2, :sodone      ; not a CR -> done
               LD   s3, A1               ; save A1 (0x0D) before clobbering it
               LLI  A1, 0x0A
               JSR  :putchar
               LD   A1, s3                ; restore it
sodone:        POPR
               RET

; print: print A1 characters starting at [A0], via safeout.
print:         PSHR
               LD   s0, a0
               LD   s1, a1
printnext:     LDP  A1, s0
               JSR  :safeout
               ADDI s0, 0x1
               SUBI s1, 0x1
               BNE  s1, zero, :printnext
               POPR
               RET

; readnum: read typed hex digits (echoed as typed, via safeout),
; accumulating until a non-hex terminator shows up - space, '.', or
; Enter (0x0D), matching classic WozMon's number entry (no fixed digit
; count; typing more than 4 digits just shifts earlier ones out the
; top, same as WozMon's overflow behavior). Returns the accumulated
; value in A0 and the terminator character in A1 - the terminator is
; echoed too.
readnum:       PSHR
               LLI  s0, 0x0           ; accumulator
               LLI  s2, 0x4            ; shift amount for SLL
rnnext:        JSR  :getchar
               LLI  A1, 0x0D            ; Enter
               BEQ  A0, A1, :rnterm
               LLI  A1, '.'
               BEQ  A0, A1, :rnterm
               LLI  A1, ' '
               BEQ  A0, A1, :rnterm
               LD   A1, A0               ; it's a hex digit - echo it
               JSR  :safeout
               LLI  A1, 0x39              ; '9' (A1 is free again post-echo)
               BLT  A1, A0, :rnalpha       ; '9' < char  =>  char is a letter
               SUBI A0, 0x30                 ; '0'-'9' -> 0-9
               JMP  :rnnibdone
rnalpha:       SUBI A0, 0x37                  ; 'A'-'F' -> 10-15
rnnibdone:     SLL  s0, s2                     ; accumulator <<= 4
               ADD  s0, A0                     ; accumulator += digit
               JMP  :rnnext
rnterm:        LD   A1, A0                        ; echo the terminator too
               JSR  :safeout
               LD   A0, s0
               POPR
               RET
