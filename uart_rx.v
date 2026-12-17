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
  reg delay;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      out <= 0;
      delay <= 0;
      buffer <= 0;
    end else begin
      if (rx_data_ready) begin
        buffer <= {9'b0, rx_data[6:0]};
      end
      if (out_en) begin
        out <= buffer;
        delay <= 1;
      end
      if (delay) begin
        delay <= 0;
        buffer <= 0;
      end
    end
  end
endmodule
