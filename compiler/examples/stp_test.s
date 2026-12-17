; smoke test for STP (indirect write) and ADDP (indirect ALU read)
start: LLI s0, 0x20      ; s0 = address 0x20 (well past this program's own code)
       LLI s1, 0x63      ; value to store
       STP  s1, s0       ; MEM[5] = 0x63
       LLI  a0, 0x02     ; a0 = 2
       ADDP a0, s0       ; a0 = a0 + MEM[5] = 2 + 0x63 = 0x65
       OUT  a0
       HLT
