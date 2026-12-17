module clock_divider (
    input clk,
    input rst, // Assuming active-high reset
    output reg clk_1mhz
);

// This is a toggle divider: it flips clk_1mhz every DIVIDE_BY input
// cycles, so the output frequency is CLK / (2 * DIVIDE_BY), not
// CLK / DIVIDE_BY. With a 16 MHz input clock:
//   DIVIDE_BY = 1 -> 8 MHz (NOT 16 MHz - there's no way to fully bypass
//                    this divider and pass CLK straight through)
//   DIVIDE_BY = 4 -> 2 MHz  (current: needed for timing closure - see
//                    memory.v's asynchronous read, which keeps the
//                    system well under 16 MHz until that's reworked)
//   DIVIDE_BY = 8 -> 1 MHz
localparam DIVIDE_BY = 4; // 2 MHz

reg [15:0] counter; // 4-bit counter to count up to 8

always @(posedge clk or posedge rst) begin
  if (rst) begin
    counter <= 0;
    clk_1mhz <= 0;
  end else begin
    if (counter == (DIVIDE_BY - 1)) begin
      // Toggle the output clock and reset the counter
      clk_1mhz <= ~clk_1mhz;
      counter <= 0;
    end else begin
      // Increment the counter
      counter <= counter + 1;
    end
  end
end

endmodule
