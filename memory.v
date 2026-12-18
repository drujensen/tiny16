module memory (
    input clk,
    input addr_en,
    input [15:0] addr,
    input in_en,
    input [15:0] in,
    input out_en,
    output reg [15:0] out
);

  localparam ADDR_BITS = 13;  // 8192 words - the iCE40LP8K's full block-RAM
                              // budget (32 SB_RAM40_4K blocks x 256 words
                              // each) - matches t16as.cr's program.hex padding

  reg [15:0] mar;
  reg [15:0] mem[0:(1<<ADDR_BITS)-1];

  // Registered (synchronous) read, so yosys can infer real iCE40 block
  // RAM instead of discrete flip-flops + a huge combinational mux (the
  // old `assign out = mem[mar]` couldn't hit 16MHz timing at all - see
  // clock_divider.v). This adds one cycle of latency between an address
  // being latched and its data being valid - controller.v's cycle
  // counts for every memory read account for that extra cycle.
  always @(posedge clk) begin
    if (addr_en) mar <= addr;
    out <= mem[mar[ADDR_BITS-1:0]];
    if (in_en) mem[mar[ADDR_BITS-1:0]] <= in;
  end

  initial begin
    $readmemh("program.hex", mem);
  end
endmodule
