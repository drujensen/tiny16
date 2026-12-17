; hello_name (ported to tiny16 assembly from an old mixed-syntax draft).
; Prompts for a name, reads it in (terminated by newline, echoed as
; typed), then greets the user with it. Repeats forever.
;
; A1 = string pointer / current character
; A2 = answer-buffer write pointer
; S0 = scratch for comparison constants
;
; Answer buffer is a fixed runtime scratch area starting at 0x80 (not a
; compile-time string, since it's written at runtime). The original
; draft relied on "Hello, " and the typed name sitting back-to-back in
; memory with no terminator between them, printed as one walk - that's
; fragile (depends on exact memory layout never shifting), so this port
; prints them as two separate, explicitly-terminated strings instead.

init: LDI  A1, :ques        ; A1 = address of prompt string
      JSR  :prnt            ; print it
      LDI  A1, 0x80         ; A1 = start of answer buffer
      LD   A2, A1           ; A2 = answer buffer write pointer
wait: IN   A1                ; get char from input
      BEQ  A1, zero, :wait   ; wait until input has a value
      OUT  A1                ; echo input
      STP  A1, A2            ; store char into answer buffer
      LDI  S0, 0xA           ; newline
      BEQ  A1, S0, :done     ; done if enter was pressed
      ADDI A2, 0x1           ; advance buffer pointer
      JMP  :wait             ; get next character
done: LDI  A1, 0x0           ; terminator
      STP  A1, A2            ; terminate the typed name with 00
      LDI  A1, :resp         ; A1 = address of greeting string
      JSR  :prnt             ; print "Hello, "
      LDI  A1, 0x80          ; A1 = start of answer buffer
      JSR  :prnt             ; print the typed name
      JMP  :init              ; go again

; prnt: print the null-terminated string pointed to by A1
prnt: PSHR
loop: LDP  S0, A1            ; load char at [A1]
      BEQ  S0, zero, :pret   ; stop at terminator
      OUT  S0                ; print it
      ADDI A1, 0x1           ; advance pointer
      JMP  :loop
pret: POPR
      RET

ques: "What is your name? "
      00
resp: "Hello, "
      00
