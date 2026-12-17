; drumon - a tiny WozMon-style monitor for the tiny16 CPU.
;
; Commands (typed at the '>' prompt):
;   r  - read:  prompts for a 4-hex-digit address, prints its value
;   w  - write: prompts for a 4-hex-digit address, then a 4-hex-digit
;               value, and deposits it
;   e  - execute: not yet implemented (Milestone 5)
;   h  - help: not yet implemented
;
; Hex digits must be uppercase (0-9, A-F), matching WozMon convention.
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

; read: examine the word at a typed address
read:          PSHR
							 LDI  a0, :txt
							 LDI  a1, 0x0006
							 JSR  :print           ; "addr: "
							 JSR  :readhex4         ; A0 = parsed address
							 LD   s0, A0
							 LDP  s1, s0            ; s1 = value at [address]
							 LLI  A1, ':'
							 JSR  :safeout
							 LLI  A1, ' '
							 JSR  :safeout
							 LD   A0, s1
							 JSR  :printhex4         ; print the value
							 LLI  A1, 0x0D
							 JSR  :safeout
							 POPR
							 JMP  :prompt

; write: deposit a typed value at a typed address
write:         PSHR
							 LDI  a0, :txt
							 LDI  a1, 0x0006
							 JSR  :print            ; "addr: "
							 JSR  :readhex4          ; A0 = address
							 LD   s0, A0
							 LLI  A1, ':'
							 JSR  :safeout
							 LLI  A1, ' '
							 JSR  :safeout
							 JSR  :readhex4           ; A0 = value to deposit
							 LD   s1, A0
							 STP  s1, s0              ; MEM[address] = value
							 LLI  A1, 0x0D
							 JSR  :safeout
							 POPR
							 JMP  :prompt

execute:       NOP
help:          NOP
							 JMP  :prompt

; readhex4: read 4 typed hex digits (echoed as typed), return the
; accumulated 16-bit value in A0. Converts each ASCII digit inline
; (not a separate subroutine - see note above on s1-s4).
readhex4:      PSHR
							 LLI  s0, 0x0           ; accumulator
							 LLI  s2, 0x4            ; shift amount for SLL
							 LLI  s3, 0x4            ; digits remaining
rh4next:			 IN   A0
							 BEQ  A0, zero, :rh4next
							 LD   A1, A0
							 JSR  :safeout            ; echo the typed digit
							 LLI  A1, 0x39             ; '9' (A1 is free again post-echo)
							 BLT  A1, A0, :rh4alpha     ; '9' < char  =>  char is a letter
							 SUBI A0, 0x30               ; '0'-'9' -> 0-9
							 JMP  :rh4nibdone
rh4alpha:			 SUBI A0, 0x37                ; 'A'-'F' -> 10-15
rh4nibdone:		 SLL  s0, s2                   ; accumulator <<= 4
							 ADD  s0, A0                   ; accumulator += digit
							 SUBI s3, 0x1
							 BNE  s3, zero, :rh4next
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
; fast print loop can't outrun the UART transmitter.
safeout:       PSHR
sowait:        STAT s0
							 BNE  s0, zero, :sowait
							 OUT  A1
							 POPR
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
