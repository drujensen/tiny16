`timescale 1ns/1ns

module gpio_unit_test;

  // Inputs
  reg clk;
  reg rst;
  reg addr_en;
  reg [15:0] addr;
  reg in_en;
  reg [15:0] in;

  // Outputs
  wire [15:0] out;
  wire selected;

  // External driver onto the bidirectional pins bus, standing in for
  // whatever's physically wired to PIN_6..PIN_21 - asserted only while
  // testing input mode, left tri-stated (ext_en = 0) the rest of the
  // time so the DUT can drive output-configured pins without contention.
  reg [15:0] ext_val;
  reg ext_en;
  wire [15:0] pins;
  assign pins = ext_en ? ext_val : 16'bz;

  // Instantiate the gpio module
  gpio dut (
    .clk(clk),
    .rst(rst),
    .addr_en(addr_en),
    .addr(addr),
    .in_en(in_en),
    .in(in),
    .out(out),
    .selected(selected),
    .pins(pins)
  );

  // Clock generation
  always begin
    #1 clk = ~clk;
  end

  // Test stimulus
  initial begin
    // Initialize inputs
    clk = 0;
    addr_en = 0;
    addr = 0;
    in_en = 0;
    in = 0;
    ext_val = 0;
    ext_en = 0;

    // Reset
    rst = 1;
    #2
    rst = 0;
    #2

    // Unrelated address (e.g. a normal LDP/STP target) must never
    // claim `selected` - this is what lets tiny16.v gate memory.v
    // purely off `selected` without touching any other address.
    addr_en = 1;
    addr = 16'h0042;
    #2;
    addr_en = 0;
    #2;
    if (selected !== 1'b0)
      $error("Test failed: unrelated address claimed selected");

    // Configure bits 0-3 as output, 4-15 as input, via the direction
    // register at 0x8000.
    addr_en = 1;
    addr = 16'h8000;
    #2;
    addr_en = 0;
    in_en = 1;
    in = 16'h000F;
    #2;
    in_en = 0;
    #2;
    if (selected !== 1'b1)
      $error("Test failed: direction address did not claim selected");

    // Read the direction register back via the data path (addr still
    // latched at 0x8000, out should reflect direction directly).
    #2;
    $display("direction readback = %h", out);
    if (out !== 16'h000F)
      $error("Test failed: direction readback mismatch");

    // Write the data register (0x8001) - should drive bits 0-3 onto
    // pins (output-configured) and leave bits 4-15 alone (input).
    addr_en = 1;
    addr = 16'h8001;
    #2;
    addr_en = 0;
    in_en = 1;
    in = 16'h000A;  // bits 0-3 = 1010
    #2;
    in_en = 0;
    #4;  // let the tri-state drive and sync flops settle

    $display("pins (output bits only, input bits floating) = %h", pins);
    if (pins[3:0] !== 4'b1010)
      $error("Test failed: output bits not driven onto pins correctly");

    // Drive the input-configured bits externally and confirm a data
    // read reflects them (synchronized, so allow settle time), while
    // the output bits still reflect the latch rather than whatever
    // the external driver happens to assert there.
    ext_en = 1;
    ext_val = 16'hA5A5;
    #6;  // 2-flop synchronizer needs a couple of clocks to settle

    addr_en = 1;
    addr = 16'h8001;
    #2;
    addr_en = 0;
    #2;
    $display("data readback with external drive = %h", out);
    if (out[15:4] !== ext_val[15:4])
      $error("Test failed: input bits did not reflect external drive");
    if (out[3:0] !== 4'b1010)
      $error("Test failed: output bits did not reflect the latch");

    ext_en = 0;

    $display("Test passed");
    $finish;
  end

endmodule
