`include "memory.v"
`include "registers.v"
`include "alu.v"
`include "controller.v"
`include "bus.v"
`include "async_tx_rx.v"
`include "uart_rx.v"
`include "uart_tx.v"
`include "clock_divider.v"

module tiny16 (
    input  CLK,            // 16MHz clock
    input  RST,            // reset pin - active-LOW, internally pulled up
                            // (see pins.pcf) so that leaving it
                            // unconnected reads a defined "not in reset"
                            // level instead of floating. A floating
                            // active-high reset input was picking up
                            // noise and re-triggering reset mid-program,
                            // which looked like a periodic restart glitch.
    input  RXD,            // UART serial input (from FTDI adapter TXD)
    output TXD,            // UART serial output (to FTDI adapter RXD)
    output USBPU           // USB pull-up resistor
);
    // drive USB pull-up resistor to '0' to disable USB
    assign USBPU = 0;

    wire rst = ~RST;

    // All wires declared up front (not interleaved with instantiations)
    // so simulators that require declare-before-use, like iverilog, can
    // elaborate this - yosys tolerates forward references but iverilog
    // does not.
    wire clk_1mhz;
    wire [15:0] bus_out;

    wire mem_addr_en;
    wire mem_in_en;
    wire mem_out_en;
    wire [15:0] mem_out;

    wire reg_in_en;
    wire reg_up_en;
    wire reg_lo_en;
    wire reg_pc_inc;
    wire reg_sp_inc;
    wire reg_sp_dec;
    wire reg_out_en;
    wire [3:0] reg_src_sel;
    wire [3:0] reg_dst_sel;
    wire [15:0] src;
    wire [15:0] dst;
    wire [15:0] reg_out;

    wire [3:0] alu_opcode;
    wire alu_out_en;
    wire [3:0] alu_flags;
    wire [15:0] alu_out;

    wire ctl_out_en;
    wire [15:0] ctl_out;

    wire kbd_out_en;
    wire [15:0] kbd_out;

    wire dsp_in_en;
    wire tx_busy;

    // instantiate the clock divider module
    clock_divider div (
        .clk(CLK),
        .rst(rst),
        .clk_1mhz(clk_1mhz)
    );

    // Power-on-reset + reset stretcher. rst is asserted asynchronously
    // (immediately, regardless of the clock) but held for a number of
    // clk_1mhz cycles after it (or power-on) before releasing, rather
    // than releasing on the very next edge. Real hardware testing
    // showed the very first instruction fetched after reset/
    // configuration is unreliable without several cycles of warm-up
    // first (confirmed directly: a plain reset synchronizer - asserted
    // async, released after just one clk_1mhz cycle - did not fix it;
    // stretching the release out by RST_STRETCH_CYCLES did). The
    // explicit initial values below (`= 0` / `= 1`) also cover power-on
    // itself, when RST (pulled up, see pins.pcf) never actually pulses
    // because no button is wired to it - yosys maps these to the FPGA
    // flip-flops' configuration-time init state, so the stretch runs
    // even then, not just on an explicit external reset press.
    localparam RST_STRETCH_CYCLES = 32;
    reg [5:0] rst_counter = 0;
    reg rst_sync = 1;
    always @(posedge clk_1mhz or posedge rst) begin
      if (rst) begin
        rst_counter <= 0;
        rst_sync <= 1;
      end else if (rst_counter < RST_STRETCH_CYCLES) begin
        rst_counter <= rst_counter + 1;
        rst_sync <= 1;
      end else begin
        rst_sync <= 0;
      end
    end

    // instantiate the memory module
    memory mem (
        .clk(clk_1mhz),
        .addr_en(mem_addr_en),
        .addr(bus_out),
        .in_en(mem_in_en),
        .in(bus_out),
        .out_en(mem_out_en),
        .out(mem_out)
    );

    // instantiate the registers module
    registers regs (
        .clk(clk_1mhz),
        .rst(rst_sync),
        .src_sel(reg_src_sel),
        .dst_sel(reg_dst_sel),
        .in_en(reg_in_en),
        .up_en(reg_up_en),
        .lo_en(reg_lo_en),
        .pc_inc(reg_pc_inc),
        .sp_inc(reg_sp_inc),
        .sp_dec(reg_sp_dec),
        .in(bus_out),
        .src(src),
        .dst(dst),
        .out_en(reg_out_en),
        .out(reg_out)
    );

    // instantiate the alu module
    alu alu (
        .clk(clk_1mhz),
        .rst(rst_sync),
        .opcode(alu_opcode),
        .src1(dst),
        .src2(src),
        .out_en(alu_out_en),
        .out(alu_out),
        .flags(alu_flags)
    );

    // instantiate the controller module
    controller ctrl (
        .clk(clk_1mhz),
        .rst(rst_sync),
        .in(bus_out),
        .flags(alu_flags),
        .tx_busy(tx_busy),
        .alu_opcode(alu_opcode),
        .alu_out_en(alu_out_en),
        .mem_addr_en(mem_addr_en),
        .mem_in_en(mem_in_en),
        .mem_out_en(mem_out_en),
        .reg_src_sel(reg_src_sel),
        .reg_dst_sel(reg_dst_sel),
        .reg_in_en(reg_in_en),
        .reg_up_en(reg_up_en),
        .reg_lo_en(reg_lo_en),
        .reg_pc_inc(reg_pc_inc),
        .reg_sp_inc(reg_sp_inc),
        .reg_sp_dec(reg_sp_dec),
        .reg_out_en(reg_out_en),
        .ctl_out_en(ctl_out_en),
        .kbd_out_en(kbd_out_en),
        .dsp_in_en(dsp_in_en),
        .out(ctl_out)
    );

    uart_rx kbd (
        .clk(clk_1mhz),
        .rst(rst_sync),
        .rxd(RXD),
        .out_en(kbd_out_en),
        .out(kbd_out)
    );

    bus bs (
        .clk(clk_1mhz),
        .rst(rst_sync),
        .alu_out_en(alu_out_en),
        .alu_out(alu_out),
        .mem_out_en(mem_out_en),
        .mem_out(mem_out),
        .reg_out_en(reg_out_en),
        .reg_out(reg_out),
        .ctl_out_en(ctl_out_en),
        .ctl_out(ctl_out),
        .kbd_out_en(kbd_out_en),
        .kbd_out(kbd_out),
        .out(bus_out)
    );

    uart_tx dsp (
        .clk(clk_1mhz),
        .rst(rst_sync),
        .in_en(dsp_in_en),
        .in(bus_out),
        .txd(TXD),
        .tx_busy(tx_busy)
    );
endmodule
