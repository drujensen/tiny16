; ascii_to_hex (ported to tiny16 assembly from an old accumulator-style
; draft). Reads up to 3 ASCII decimal digit characters from input,
; terminated by newline, and converts them to a binary value using the
; same repeated-addition algorithm as the original.
;
; A1 = current character / scratch
; A2 = digit count
; A3 = loop-down counter
; A4 = result accumulator
; A5 = buffer pointer
; S0 = scratch for comparison/add constants
;
; The typed-digit buffer is a fixed runtime scratch area starting at
; 0x80 (not a compile-time string, since it's written at runtime).

strt: LDI A2, 0x0         ; digit count = 0
      LDI A4, 0x0         ; result = 0
      LDI A5, 0x80        ; ptr = start of input buffer

inpt: IN   A1              ; get char from input
      BEQ  A1, zero, :inpt ; wait until input has a value
      OUT  A1               ; echo input
      STP  A1, A5           ; store char at [ptr]
      LDI  S0, 0xA          ; newline
      BEQ  A1, S0, :term    ; branch if enter was pressed
      ADDI A5, 0x1          ; increment ptr
      ADDI A2, 0x1          ; increment digit count
      JMP  :inpt            ; get next character

term: LDI  A5, 0x80         ; reset ptr to start of buffer
      LDI  S0, 0x1
      BEQ  A2, S0, :ones    ; one digit?
      LDI  S0, 0x2
      BEQ  A2, S0, :tens    ; two digits?
      LDI  S0, 0x3
      BEQ  A2, S0, :hund    ; three digits?
      LDI  A1, 0x45         ; 'E' for error
      OUT  A1
      JMP  :strt

hund: LDP  A1, A5           ; load value
      LDI  S0, 0x30
      SUB  A1, S0           ; convert to number
      LD   A3, A1           ; store in cnt
      ADDI A5, 0x1          ; move to next character
hlp: BEQ  A3, zero, :tens  ; done with hundreds
      SUBI A3, 0x1          ; decrement
      LDI  S0, 0x64
      ADD  A4, S0           ; add 100
      JMP  :hlp

tens: LDP  A1, A5           ; load value
      LDI  S0, 0x30
      SUB  A1, S0           ; convert to number
      LD   A3, A1           ; store in cnt
      ADDI A5, 0x1          ; move to next character
tlp: BEQ  A3, zero, :ones  ; done with tens
      SUBI A3, 0x1          ; decrement
      LDI  S0, 0xA
      ADD  A4, S0           ; add 10
      JMP  :tlp

ones: LDP  A1, A5           ; load value
      LDI  S0, 0x30
      SUB  A1, S0           ; convert to number
      ADD  A4, A1           ; add to result
      HLT                   ; end program - result in A4
