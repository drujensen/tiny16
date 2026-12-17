; STAT smoke test: prints a string as fast as possible, busy-polling the
; UART transmit-busy flag before every OUT instead of using a fixed
; delay loop. Proves STAT actually prevents dropped characters when
; printing faster than the UART can transmit.

init: LDI  A0, :txt
loop: LDP  S0, A0
      BEQ  S0, zero, :done
wait: STAT S1
      BNE  S1, zero, :wait
      OUT  S0
      ADDI A0, 0x1
      JMP  :loop
done: HLT

txt: "Hello, Tiny16!"
     00
