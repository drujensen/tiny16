; print fibanocci numbers using 32 bit number
start: LDI A0 0x0 ; high 16 bits
       LDI A1 0x0 ; low 16 bits
       LDI A2 0x0 ; high 16 bits
       LDI A3 0x1 ; low 16 bits
			 LDI A4 0x0 ; high 16 bits
			 LDI A5 0x0 ; low 16 bits
calc:  LD A4 A0   ; load first number
			 LD A5 A1   ; load first number
			 ADD A4 A2  ; add second number to first
			 ADC A5 A3  ; add second number to first
			 OUT A4     ; print low 16 bits
			 LD A0 A2		; move second number to first
			 LD A1 A3   ; move second number to first
			 LD A2 A4   ; move third number to second
			 LD A3 A5   ; move third number to second
			 LDI BA :calc ; repeat
       JALR X0 BA  ; repeat
