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
; (pulled in below via stdlib.s), which accumulates digits until it
; sees a non-hex terminator (space, '.', or Enter) - that terminator is
; always echoed too, so pressing Enter naturally starts a new line.
; Every OUT is preceded by a STAT busy-wait (see Milestone 2) - without
; it, back-to-back prints can send characters faster than the UART can
; physically transmit them.
;
; s1-s4 hold the command characters for the whole lifetime of the
; program - every subroutine below must preserve them (hence PSHR/POPR
; everywhere), and must not use them as scratch itself.

; This CPU has no reset vector pointing at a named entry label - it
; just starts executing whatever's physically first in memory. The
; .include below places stdlib.s's subroutine bodies ahead of main: in
; memory, so without this explicit jump, reset would fall straight
; into getchar's body as if it were top-level code (not a called
; subroutine) and never reach main: at all.
JMP :main

.include "../stdlib/stdlib.s"

main:          LLI  s1, 'r'
							 LLI  s2, 'w'
							 LLI  s3, 'e'
							 LLI  s4, 'h'
prompt:				 LLI  A1, '>'
							 JSR  :safeout
init:          JSR  :getchar
							 LD   s0, A0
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

; printhex4: print the 16-bit value in A0 as 4 uppercase hex digits.
printhex4:     PSHR
							 LD   s0, A0
							 LDI  s2, 0x000C          ; shift amount, starts at the top nibble -
							                          ; LDI (not LLI) to force the upper byte to
							                          ; 0 too: s2 is compared against zero (via
							                          ; BGE below) across its full 16 bits, and a
							                          ; caller whose own s2 holds an arbitrary
							                          ; 16-bit value (not just a small char) right
							                          ; before calling in would otherwise leave a
							                          ; stale nonzero upper byte here, making the
							                          ; digit loop run for far longer than 4 passes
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

txt:           "addr: "

; Pad the output to memory.v's full 8192-word block-RAM budget - this is
; the computer's entire memory image, flashed as-is, so every word needs
; a defined value (the hardware's behavior for an unfilled word on real
; hardware isn't something this project has verified either way).
.fill 8192
