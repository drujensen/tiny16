// Memory-mapped 16-pin GPIO, decoded at two addresses the CPU can never
// reach as real RAM: 0x8000 (direction) and 0x8001 (data). Both sit far
// above memory.v's actual 8192-word budget (ADDR_BITS=13) - this board's
// iCE40LP8K is already at its full block-RAM capacity, so there's no
// near-term expansion that would collide with 0x8000 the way it would
// with an address just past the current 0x1FFF ceiling (a 2x bump to
// 16K words alone would reach that). Costs zero words of real RAM and no
// change to SP's reset value, unlike parking these at the top of the
// existing address range would have.
//
// direction: 1 = that bit's pin is driven by this module (output),
// 0 = that bit's pin is read-only (input). Resets to all-input (0x0000)
// - the safe default, so nothing drives against external circuitry
// until software explicitly configures it.
//
// data: write sets the output latch for every bit (even ones currently
// configured as input - lets you preset a value before switching a pin
// to output). Read returns, per bit, the output latch's value for
// output-configured bits or the live (synchronized) pin level for
// input-configured ones.
//
// Both memory.v and this module are fed the same addr_en/in_en/addr/in
// signals from every memory-touching instruction (LDP/STP, PUSH/POP,
// the indirect ALU ops) - this module decides independently, from its
// own latched address, whether it's the one being addressed. tiny16.v
// is responsible for gating memory.v's in_en with ~selected (so a GPIO
// write doesn't also corrupt the aliased low address memory.v would
// otherwise see) and for steering bus.v's mux to this module's out
// instead of memory's during a GPIO read.
module gpio (
    input clk,
    input rst,
    input addr_en,
    input [15:0] addr,
    input in_en,
    input [15:0] in,
    output reg [15:0] out,
    output selected,
    inout [15:0] pins
);

  localparam DIR_ADDR  = 16'h8000;
  localparam DATA_ADDR = 16'h8001;

  reg [15:0] mar;
  reg [15:0] direction;
  reg [15:0] odata;

  wire is_dir  = (mar == DIR_ADDR);
  wire is_data = (mar == DATA_ADDR);
  assign selected = is_dir | is_data;

  // 2-flop synchronizer on the external pin levels - these are async
  // w.r.t. clk, reading them directly risks metastability.
  reg [15:0] pin_sync0, pin_sync1;
  always @(posedge clk) begin
    pin_sync0 <= pins;
    pin_sync1 <= pin_sync0;
  end

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      mar <= 16'h0000;
      direction <= 16'h0000;
      odata <= 16'h0000;
    end else begin
      if (addr_en) mar <= addr;
      if (in_en && is_dir) direction <= in;
      if (in_en && is_data) odata <= in;
    end
  end

  always @(*) begin
    if (is_dir)
      out = direction;
    else if (is_data)
      out = (direction & odata) | (~direction & pin_sync1);
    else
      out = 16'h0000;
  end

  // Per-bit tri-state drive - a plain `direction ? odata : 16'bz`
  // ternary tests the whole vector as one boolean, not bit-by-bit, so
  // this needs a generate loop to actually tri-state each pin on its
  // own direction bit.
  genvar i;
  generate
    for (i = 0; i < 16; i = i + 1) begin : gpio_bit
      assign pins[i] = direction[i] ? odata[i] : 1'bz;
    end
  endgenerate

endmodule
