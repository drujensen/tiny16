; minimal isolated test of BEQ with matching registers: set s0 and s1
; to the same value, then branch on equality. Prints 'Y' if taken,
; 'N' if not - isolates the branch/flags mechanism from everything
; else going on in drumon.s.
start:         LLI  s0, 0x72
							 LLI  s1, 0x72
							 BEQ  s0, s1, :match
							 LLI  A1, 'N'
							 JSR  :safeout
							 HLT
match:         LLI  A1, 'Y'
							 JSR  :safeout
							 HLT

safeout:       PSHR
sowait:        STAT s0
							 BNE  s0, zero, :sowait
							 OUT  A1
							 POPR
							 RET
