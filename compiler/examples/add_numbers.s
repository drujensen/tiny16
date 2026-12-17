waix: IN A1               ; get char from input
      OUT A1               ; echo input
      BEQ A1, zero, :waix  ; wait until input has a value
      SUBI A1, '0'         ; convert to number
      LD A2, A1            ; store in a2
      LDI S0, '+'          ; store + for printing
      OUT S0               ; print +
waiy: IN A1                ; get char from input
      OUT A1               ; echo input
      BEQ A1, zero, :waiy  ; wait until input has a value
      SUBI A1, '0'         ; convert to number
      ADD A1, A2           ; add a2 to a1
      LDI S0, '='
      OUT S0               ; print =
      LDI S1, 0xA          ; S1 = 10, for comparison
      BEQ A1, S1, :tens    ; equal to 10
      BCC A1, S1, :ones    ; less than 10
tens: LDI S0, '1'
      OUT S0               ; output 1 for 10's spot
      SUBI A1, 0xA         ; subtract 10
ones: ADDI A1, '0'         ; convert to ascii
      OUT A1               ; print results
      LDI S0, 0xA          ; print nl
      OUT S0
      LDI S0, 0xD          ; print cr
      OUT S0
      JMP :waix            ; start over
