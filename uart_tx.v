// Replaces display.v: same bus-facing interface (in_en/in), but output
// now goes out over a real UART transmitter instead of 8 raw parallel
// pins + a trigger line for external display hardware.
//
// tx_busy is exposed (unused for now) for Milestone 2's STAT
// instruction, so software can poll before each OUT instead of risking
// dropped characters when printing faster than the UART can transmit.
module uart_tx (
    input clk,
    input rst,
    input in_en,
    input [15:0] in,
    output txd,
    output tx_busy
);

  parameter ClkFrequency = 2000000;  // must match clock_divider.v's actual output
  parameter Baud = 115200;

  reg tx_start;
  reg [7:0] tx_byte;

  async_transmitter #(ClkFrequency, Baud) tx (
      .clk(clk),
      .rst(rst),
      .TxD_start(tx_start),
      .TxD_data(tx_byte),
      .TxD(txd),
      .TxD_busy(tx_busy)
  );

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      tx_start <= 0;
      tx_byte  <= 0;
    end else begin
      tx_start <= 0;
      if (in_en && !tx_busy) begin
        tx_byte  <= in[7:0];
        tx_start <= 1;
      end
    end
  end
endmodule
