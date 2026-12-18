; Demonstrates .text/.data section directives: code lives at 0x0000,
; its message strings and a small jump table live separately at
; 0x0200, instead of being interleaved into the instruction stream by
; hand (compare hello_drumon.s, which has to hardcode its string's
; address as "9 words after the code" because it has no way to place
; data elsewhere).
;
; prnt: print the null-terminated string pointed to by A1
.text 0x0000
init: LDI  A1, :greeting
      JSR  :prnt
      LDI  A2, :jump_table   ; A2 = address of the table's first entry
      LDP  A3, A2            ; A3 = jump_table[0], which is :init's own address
      HLT

prnt: PSHR
loop: LDP  S0, A1
      BEQ  S0, zero, :pret
      OUT  S0
      ADDI A1, 0x1
      JMP  :loop
pret: POPR
      RET

.data 0x0200
greeting:   "Hello from a .data section!"
            0x00
jump_table: .word :init
            .word :prnt
.end
