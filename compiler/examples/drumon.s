; drumon - a tiny WozMon-style monitor for the tiny16 CPU.
;
; Commands (typed at the '>' prompt):
;   r  - read:  addr1[.addr2] - prints the value at addr1, or every
;               value from addr1 through addr2 if a '.' and a second
;               address follow
;   w  - write: addr: val val val ... - deposits each value at
;               consecutive addresses starting at addr, until Enter
;   e  - execute: addr - jumps to addr. If the executed code returns
;               (RET), control comes back to the prompt; if it
;               doesn't, it doesn't.
;   h  - help: not yet implemented
;
; Hex digits must be uppercase (0-9, A-F), matching WozMon convention.
; Numbers can be 1-4 digits - like WozMon, typing more just shifts
; earlier digits out the top. Addresses/values are read by readnum
; (below), which accumulates digits until it sees a non-hex
; terminator (space, '.', or Enter) - that terminator is always echoed
; too, so pressing Enter naturally starts a new line.
; Every OUT is preceded by a STAT busy-wait (see Milestone 2) - without
; it, back-to-back prints can send characters faster than the UART can
; physically transmit them.
;
; s1-s4 hold the command characters for the whole lifetime of the
; program - every subroutine below must preserve them (hence PSHR/POPR
; everywhere), and must not use them as scratch itself.

main:          LLI  s1, 'r'
							 LLI  s2, 'w'
							 LLI  s3, 'e'
							 LLI  s4, 'h'
prompt:				 LLI  A1, '>'
							 JSR  :safeout
init:          IN   s0
							 BEQ  s0, zero, :init
							 BEQ  s0, s1, :read
							 BEQ  s0, s2, :write
							 BEQ  s0, s3, :execute
							 BEQ  s0, s4, :help
							 LD   A1, s0
							 JSR  :safeout
							 JMP  :prompt

; read: examine one address, or a range of them. If the first number
; is terminated by '.', a second number is read as the range's end and
; every word from the first through the second is printed; any other
; terminator means "just this one address".
read:          PSHR
							 LDI  a0, :txt
							 LDI  a1, 0x0006
							 JSR  :print            ; "addr: "
							 JSR  :readnum           ; A0 = first address, A1 = terminator
							 LD   s0, A0              ; s0 = start address
							 LD   s2, A1               ; s2 = terminator (save before it's clobbered)
							 LD   s3, s0                ; s3 = end address, defaults to start
							 LLI  A1, '.'
							 BNE  s2, A1, :rdump          ; not '.' -> single address, skip the 2nd read
							 JSR  :readnum                 ; A0 = end address
							 LD   s3, A0
rdump:         LLI  A1, ':'
							 JSR  :safeout
							 LLI  A1, ' '
							 JSR  :safeout
rdnext:        LDP  s1, s0              ; s1 = value at [s0]
							 LD   A0, s1
							 JSR  :printhex4          ; print it
							 LLI  A1, ' '
							 JSR  :safeout
							 BEQ  s0, s3, :rddone
							 ADDI s0, 0x1
							 JMP  :rdnext
rddone:        LLI  A1, 0x0D
							 JSR  :safeout
							 POPR
							 JMP  :prompt

; write: deposit one or more typed values starting at a typed address.
; Each value after the first is separated by a space; typing Enter
; instead of a space after a value ends the deposit.
write:         PSHR
							 LDI  a0, :txt
							 LDI  a1, 0x0006
							 JSR  :print             ; "addr: "
							 JSR  :readnum            ; A0 = address (terminator doesn't matter here)
							 LD   s0, A0               ; s0 = current address
							 LLI  A1, ':'
							 JSR  :safeout
							 LLI  A1, ' '
							 JSR  :safeout
wrnext:        JSR  :readnum              ; A0 = value, A1 = terminator
							 LD   s1, A0
							 STP  s1, s0                ; MEM[address] = value
							 LD   s2, A1                 ; s2 = terminator just typed
							 LLI  A1, 0x0D
							 BEQ  s2, A1, :wrdone           ; Enter -> done
							 ADDI s0, 0x1
							 JMP  :wrnext
wrdone:        POPR
							 JMP  :prompt

; execute: jump to a typed address and run whatever's there. RA is set
; up as the return link (via JALR below), so if the executed code RETs,
; it lands right back here and falls through to the prompt; if it
; doesn't RET, it doesn't come back.
execute:       PSHR
							 LDI  a0, :txt
							 LDI  a1, 0x0006
							 JSR  :print            ; "addr: "
							 JSR  :readnum           ; A0 = address to jump to
							 POPR
							 JALR RA, A0             ; call into it
							 JMP  :prompt

help:          NOP
							 JMP  :prompt

; readnum: read typed hex digits (echoed as typed), accumulating until
; a non-hex terminator shows up - space, '.', or Enter (0x0D), matching
; classic WozMon's number entry (no fixed digit count; typing more
; than 4 digits just shifts earlier ones out the top, same as
; WozMon's overflow behavior). Returns the accumulated value in A0 and
; the terminator character in A1 - the terminator is echoed too (not a
; separate subroutine - see note above on s1-s4).
readnum:       PSHR
							 LLI  s0, 0x0           ; accumulator
							 LLI  s2, 0x4            ; shift amount for SLL
rnnext:				 IN   A0
							 BEQ  A0, zero, :rnnext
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
rnalpha:			 SUBI A0, 0x37                  ; 'A'-'F' -> 10-15
rnnibdone:		 SLL  s0, s2                     ; accumulator <<= 4
							 ADD  s0, A0                     ; accumulator += digit
							 JMP  :rnnext
rnterm:        LD   A1, A0                        ; echo the terminator too
							 JSR  :safeout
							 LD   A0, s0
							 POPR
							 RET

; printhex4: print the 16-bit value in A0 as 4 uppercase hex digits.
printhex4:     PSHR
							 LD   s0, A0
							 LLI  s2, 0xC             ; shift amount, starts at the top nibble
ph4next:			 LD   A0, s0
							 SRL  A0, s2
							 ANDI A0, 0xF
							 LLI  A1, 0x9              ; A1 is free here (only used as scratch)
							 BLT  A1, A0, :ph4alpha
							 ADDI A0, 0x30
							 JMP  :ph4chardone
ph4alpha:			 ADDI A0, 0x37
ph4chardone:	 LD   A1, A0
							 JSR  :safeout
							 SUBI s2, 0x4
							 BGE  s2, zero, :ph4next
							 POPR
							 RET

; safeout: output the character in A1, busy-waiting on STAT first so a
; fast print loop can't outrun the UART transmitter. A CR (0x0D) is
; automatically followed by an LF (0x0A) - most terminals treat a lone
; CR as "return to column 0" without advancing a line, which looks
; like a broken newline; this way every CR this monitor ever emits
; (including readnum's echo of the user's own Enter key) actually
; produces a visible new line, with no caller needing to know about it.
; A1 is restored to its original value (the CR) before returning -
; readnum returns its terminator character in A1, and write:/read:
; depend on that still being 0x0D to recognize Enter.
safeout:       PSHR
sowait:        STAT s0
							 BNE  s0, zero, :sowait
							 OUT  A1
							 LLI  s2, 0x0D
							 BNE  A1, s2, :sodone      ; not a CR -> done
solfwait:      STAT s0
							 BNE  s0, zero, :solfwait
							 LD   s3, A1               ; save A1 (0x0D) before clobbering it
							 LLI  A1, 0x0A
							 OUT  A1
							 LD   A1, s3                ; restore it
sodone:        POPR
							 RET

print:         PSHR
							 LD   s0, a0
							 LD   s1, a1
printnext:		 LDP  A1, s0
							 JSR  :safeout
							 ADDI s0, 0x1
							 SUBI s1, 0x1
							 BNE  s1, zero, :printnext
							 POPR
							 RET

txt:           "addr: "

; Pad the output to memory.v's full 8192-word block-RAM budget - this is
; the computer's entire memory image, flashed as-is, so every word needs
; a defined value (the hardware's behavior for an unfilled word on real
; hardware isn't something this project has verified either way).
.fill 8192
