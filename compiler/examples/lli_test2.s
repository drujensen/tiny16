; same as lli_test.s but with a handful of NOPs before the real
; instructions, to test whether the first-instruction-after-reset
; failure on real hardware is a power-on/configuration settling issue.
start:         NOP
							 NOP
							 NOP
							 NOP
							 NOP
							 NOP
							 NOP
							 NOP
							 LLI  s1, 'r'
							 LD   A0, s1
							 JSR  :printhex4
							 LLI  A1, 0x0D
							 JSR  :safeout
							 HLT

printhex4:     PSHR
							 LD   s0, A0
							 LLI  s2, 0xC
ph4next:			 LD   A0, s0
							 SRL  A0, s2
							 ANDI A0, 0xF
							 LLI  A1, 0x9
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

safeout:       PSHR
sowait:        STAT s0
							 BNE  s0, zero, :sowait
							 OUT  A1
							 POPR
							 RET
