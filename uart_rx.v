// Replaces keyboard.v: same bus-facing interface (out_en/out), but the
// "new character" source is now a real UART receiver instead of 8 raw
// parallel pins with a strobe bit. Keeps keyboard.v's exact buffering
// behavior (7-bit character, single-fire, cleared after being read) so
// controller.v's IN handling needs no changes at all.
module uart_rx (
    input clk,
    input rst,
    input rxd,
    input out_en,
    output reg [15:0] out
);

  parameter ClkFrequency = 2000000;  // must match clock_divider.v's actual output
  parameter Baud = 115200;

  wire rx_data_ready;
  wire [7:0] rx_data;

  async_receiver #(ClkFrequency, Baud, 8) rx (
      .clk(clk),
      .rst(rst),
      .RxD(rxd),
      .RxD_data_ready(rx_data_ready),
      .RxD_data(rx_data)
  );

  reg [15:0] buffer;

  // Clearing buffer used to happen one cycle *after* out_en (via a
  // "delay" flop) rather than on the same cycle. The controller's IN
  // polling loop re-issues IN (pulsing out_en) continuously while
  // waiting for a keypress, so that delayed clear was itself pulsing
  // on a regular, recurring cadence - not just once after a real read.
  // If a byte happened to arrive (rx_data_ready) during that cycle or
  // the one right after, the delayed clear would overwrite it with 0
  // before the CPU ever got to read it via a later IN - a real,
  // intermittent dropped-character bug on real hardware (the two
  // independent clocks - FTDI's and the FPGA's - have no fixed phase
  // relationship, so this alignment happens by chance over a long
  // typed sequence). Clearing on the same cycle as out_en instead
  // halves the window, and ordering rx_data_ready's write last below
  // means a byte arriving on that exact cycle still wins over the
  // clear.
  always @(posedge clk or posedge rst) begin
    if (rst) begin
      out <= 0;
      buffer <= 0;
    end else begin
      if (out_en) begin
        out <= buffer;
        buffer <= 0;
      end
      if (rx_data_ready) begin
        buffer <= {9'b0, rx_data[6:0]};
      end
    end
  end
endmodule
