// Run: iverilog -g2012 -I. -s tb -o tb.vvp *.v && vvp -n tb.vvp
//  or: verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style -I. --top-module tb *.v && obj_dir/Vtb
`timescale 1ns/1ns

// One 32-bit register, written the way RgGen writes it.
module one_register #(parameter AW = 8, parameter [AW-1:0] OFFSET = 0, parameter [31:0] INIT = 0) (
  input clk, input rst_n, input valid, input [1:0] access, input [AW-1:0] address, input [31:0] write_data, input [31:0] strobe,
  output active, output ready, output [1:0] status, output [31:0] read_data
);
  wire        field_write, field_read;
  wire [31:0] field_mask, field_write_data, field_read_data, field_value;
  rggen_default_register #(.ADDRESS_WIDTH(AW), .OFFSET_ADDRESS(OFFSET), .BUS_WIDTH(32), .DATA_WIDTH(32)) u_register (
    .i_clk(clk), .i_rst_n(rst_n), .i_register_valid(valid), .i_register_access(access), .i_register_address(address),
    .i_register_write_data(write_data), .i_register_strobe(strobe), .o_register_active(active), .o_register_ready(ready),
    .o_register_status(status), .o_register_read_data(read_data), .o_register_value(), .o_bit_field_write_valid(field_write),
    .o_bit_field_read_valid(field_read), .o_bit_field_mask(field_mask), .o_bit_field_write_data(field_write_data),
    .i_bit_field_read_data(field_read_data), .i_bit_field_value(field_value));
  rggen_bit_field #(.WIDTH(32), .INITIAL_VALUE(INIT)) u_bit_field (
    .i_clk(clk), .i_rst_n(rst_n), .i_sw_write_valid(field_write), .i_sw_write_enable(1'b1), .i_sw_read_valid(field_read),
    .i_sw_mask(field_mask), .i_sw_write_data(field_write_data), .o_sw_read_data(field_read_data), .o_sw_value(field_value),
    .o_write_trigger(), .o_read_trigger(), .i_hw_write_enable(1'b0), .i_hw_write_data(32'd0), .i_hw_set(32'd0), .i_hw_clear(32'd0),
    .i_value(32'd0), .i_mask(32'hffffffff), .o_value(), .o_value_masked());
endmodule

// Inner block with APB: registers at 0x00 and 0x04, no register at 0x08 to 0x7f.
module inner_block (
  input clk, input rst_n, input psel, input penable, input [6:0] paddr, input [2:0] pprot, input pwrite, input [3:0] pstrb, input [31:0] pwdata,
  output pready, output [31:0] prdata, output pslverr
);
  wire        valid;
  wire [1:0]  access, active, ready;
  wire [6:0]  address;
  wire [31:0] write_data, strobe;
  wire [3:0]  status;
  wire [63:0] read_data;
  rggen_apb_adapter #(.ADDRESS_WIDTH(7), .LOCAL_ADDRESS_WIDTH(7), .BUS_WIDTH(32), .REGISTERS(2), .BYTE_SIZE(128), .ERROR_STATUS(1)) u_adapter (
    .i_clk(clk), .i_rst_n(rst_n), .i_psel(psel), .i_penable(penable), .i_paddr(paddr), .i_pprot(pprot), .i_pwrite(pwrite), .i_pstrb(pstrb),
    .i_pwdata(pwdata), .o_pready(pready), .o_prdata(prdata), .o_pslverr(pslverr), .o_register_valid(valid), .o_register_access(access),
    .o_register_address(address), .o_register_write_data(write_data), .o_register_strobe(strobe), .i_register_active(active),
    .i_register_ready(ready), .i_register_status(status), .i_register_read_data(read_data));
  one_register #(.AW(7), .OFFSET(7'h00), .INIT(32'h22222222)) u_register_0 (clk, rst_n, valid, access, address, write_data, strobe,
    active[0], ready[0], status[1:0], read_data[31:0]);
  one_register #(.AW(7), .OFFSET(7'h04), .INIT(32'h33333333)) u_register_1 (clk, rst_n, valid, access, address, write_data, strobe,
    active[1], ready[1], status[3:2], read_data[63:32]);
endmodule

module tb;
  reg clk = 0, rst_n = 0, done = 0;
  always #5 clk = !clk;

  // APB, to the first outer block
  reg         psel = 0, penable = 0, pwrite = 0;
  reg  [7:0]  paddr = 0;
  reg  [31:0] pwdata = 0;
  reg  [3:0]  pstrb = 0;
  wire        pready, pslverr;
  wire [31:0] prdata;
  // AXI4-Lite, to the second outer block
  reg         awvalid = 0, wvalid = 0, bready = 0, arvalid = 0, rready = 0;
  reg  [7:0]  axaddr = 0;
  reg  [31:0] wdata = 0;
  wire        awready, wready, bvalid, arready, rvalid;
  wire [1:0]  bresp, rresp;
  wire [31:0] rdata;

  // Two outer blocks that differ only in the adapter: a register at 0x00, an external register at 0x80 to 0xff, nothing in between.
  // The external register leads through rggen_apb_bridge to an inner block, as in env/apb_top.sv of rggen-sample-testbench.
  genvar g;
  generate for (g = 0; g < 2; g = g + 1) begin : outer
    wire        valid, ext_valid, ext_ready, isel, ienable, iwrite, iready, islverr;
    wire [1:0]  access, active, ready, ext_access, ext_status;
    wire [7:0]  address, ext_address, iaddr;
    wire [31:0] write_data, strobe, ext_write_data, ext_read_data, iwdata, irdata;
    wire [3:0]  status, ext_strobe, istrb;
    wire [2:0]  iprot;
    wire [63:0] read_data;
    if (g == 0) begin : apb
      rggen_apb_adapter #(.ADDRESS_WIDTH(8), .LOCAL_ADDRESS_WIDTH(8), .BUS_WIDTH(32), .REGISTERS(2), .BYTE_SIZE(256), .ERROR_STATUS(1)) u_adapter (
        .i_clk(clk), .i_rst_n(rst_n), .i_psel(psel), .i_penable(penable), .i_paddr(paddr), .i_pprot(3'b000), .i_pwrite(pwrite), .i_pstrb(pstrb),
        .i_pwdata(pwdata), .o_pready(pready), .o_prdata(prdata), .o_pslverr(pslverr), .o_register_valid(valid), .o_register_access(access),
        .o_register_address(address), .o_register_write_data(write_data), .o_register_strobe(strobe), .i_register_active(active),
        .i_register_ready(ready), .i_register_status(status), .i_register_read_data(read_data));
    end
    else begin : axi4lite
      rggen_axi4lite_adapter #(.ADDRESS_WIDTH(8), .LOCAL_ADDRESS_WIDTH(8), .BUS_WIDTH(32), .REGISTERS(2), .BYTE_SIZE(256), .ERROR_STATUS(1)) u_adapter (
        .i_clk(clk), .i_rst_n(rst_n), .i_awvalid(awvalid), .o_awready(awready), .i_awid(1'b0), .i_awaddr(axaddr), .i_awprot(3'b000),
        .i_wvalid(wvalid), .o_wready(wready), .i_wdata(wdata), .i_wstrb(4'b1111), .o_bvalid(bvalid), .i_bready(bready), .o_bid(), .o_bresp(bresp),
        .i_arvalid(arvalid), .o_arready(arready), .i_arid(1'b0), .i_araddr(axaddr), .i_arprot(3'b000), .o_rvalid(rvalid), .i_rready(rready),
        .o_rid(), .o_rresp(rresp), .o_rdata(rdata), .o_register_valid(valid), .o_register_access(access), .o_register_address(address),
        .o_register_write_data(write_data), .o_register_strobe(strobe), .i_register_active(active), .i_register_ready(ready),
        .i_register_status(status), .i_register_read_data(read_data));
    end
    one_register #(.AW(8), .OFFSET(8'h00), .INIT(32'h11111111)) u_register_0 (clk, rst_n, valid, access, address, write_data, strobe,
      active[0], ready[0], status[1:0], read_data[31:0]);
    rggen_external_register #(.ADDRESS_WIDTH(8), .BUS_WIDTH(32), .START_ADDRESS(8'h80), .BYTE_SIZE(128)) u_register_1 (
      .i_clk(clk), .i_rst_n(rst_n), .i_register_valid(valid), .i_register_access(access), .i_register_address(address),
      .i_register_write_data(write_data), .i_register_strobe(strobe), .o_register_active(active[1]), .o_register_ready(ready[1]),
      .o_register_status(status[3:2]), .o_register_read_data(read_data[63:32]), .o_register_value(), .o_external_valid(ext_valid),
      .o_external_access(ext_access), .o_external_address(ext_address), .o_external_data(ext_write_data), .o_external_strobe(ext_strobe),
      .i_external_ready(ext_ready), .i_external_status(ext_status), .i_external_data(ext_read_data));
    rggen_apb_bridge #(.ADDRESS_WIDTH(8), .BUS_WIDTH(32)) u_bridge (
      .i_clk(clk), .i_rst_n(rst_n), .i_bus_valid(ext_valid), .i_bus_access(ext_access), .i_bus_address(ext_address), .i_bus_write_data(ext_write_data),
      .i_bus_strobe(ext_strobe), .o_bus_ready(ext_ready), .o_bus_status(ext_status), .o_bus_read_data(ext_read_data), .o_psel(isel),
      .o_penable(ienable), .o_paddr(iaddr), .o_pprot(iprot), .o_pwrite(iwrite), .o_pstrb(istrb), .o_pwdata(iwdata), .i_pready(iready),
      .i_prdata(irdata), .i_pslverr(islverr));
    inner_block u_inner (clk, rst_n, isel, ienable, iaddr[6:0], iprot, iwrite, istrb, iwdata, iready, irdata, islverr);
  end endgenerate

  // What the inner block answers in this access: {answered, PSLVERR}
  reg [1:0] inner = 0;
  always @(posedge clk) begin
    if (outer[0].isel && outer[0].ienable && outer[0].iready) inner = {1'b1, outer[0].islverr};
    if (outer[1].isel && outer[1].ienable && outer[1].iready) inner = {1'b1, outer[1].islverr};
  end

  integer    i, n, made = 0, seen = 0, good = 0, wrong = 0, unknown = 0;
  reg        got, aw, w, ar;
  reg [1:0]  resp;
  reg [31:0] value;

  // One access. data: what a write sends or a read must return, error: the expected answer.
  task run(input lite, input write, input [7:0] addr, input [31:0] data, input error);
    begin
      @(negedge clk) got = 0; n = 0; inner = 0;
      if (!lite) begin
        psel = 1; pwrite = write; paddr = addr; pwdata = data; pstrb = {4{write}};
        @(negedge clk) penable = 1;
        while (!got && n < 50) @(posedge clk) begin got = pready; resp = {pslverr, 1'b0}; value = prdata; n = n + 1; end
        @(negedge clk) psel = 0; penable = 0;
      end
      else begin
        axaddr = addr; wdata = data; awvalid = write; wvalid = write; bready = write; arvalid = !write; rready = !write;
        while (!got && n < 50) begin
          @(posedge clk) aw = awready; w = wready; ar = arready; got = write ? bvalid : rvalid; resp = write ? bresp : rresp; value = rdata; n = n + 1;
          @(negedge clk) if (aw) awvalid = 0; if (w) wvalid = 0; if (ar) arvalid = 0;
        end
        bready = 0; rready = 0;
      end
      $write("%s %s 0x%h   inner block: %s   outer block: ", lite ? "AXI4-Lite" : "APB      ", write ? "write" : "read ", addr,
        inner[1] !== 1'b1 ? "-          " : inner[0] === 1'b1 ? "SLAVE_ERROR" : inner[0] === 1'b0 ? "OKAY       " : "unknown    ");
      if (lite) $write("%s=%b, expected %b", write ? "BRESP" : "RRESP", resp, {error, 1'b0});
      else      $write("PSLVERR=%b, expected %b", resp[1], error);
      if (!got) $display("   <-- no answer"); else if (resp[1] !== error) $display("   <-- wrong"); else $display("");
      if (inner === 2'b11) begin                                                     // an error of the inner block
        made = made + 1;
        if (resp[1] === 1'b1) seen = seen + 1;
      end
      else if (error) begin if (resp[1] !== 1'b1) wrong = wrong + 1; end             // an error of the outer block itself
      else begin
        good = good + 1;
        if (!got || resp[1] === 1'b1 || (!write && value !== data)) wrong = wrong + 1;
        if (resp[1] === 1'bx) unknown = unknown + 1;
      end
    end
  endtask

  initial begin
    repeat (4) @(negedge clk);
    rst_n = 1;
    for (i = 0; i < 2; i = i + 1) begin          // APB, then AXI4-Lite
      run(i[0], 1, 8'h84, 32'hcafe0001, 0);      // good write and read of a register in the inner block
      run(i[0], 0, 8'h84, 32'hcafe0001, 0);
      run(i[0], 0, 8'hc0, 0, 1);                 // the inner block has no register there
      run(i[0], 1, 8'hc0, 0, 1);
      run(i[0], 0, 8'h80, 32'h22222222, 0);      // good again
      run(i[0], 0, 8'h00, 32'h11111111, 0);      // a register of the outer block itself
      run(i[0], 0, 8'h40, 0, 1);                 // the outer block has no register there
    end
    $display("Errors of the inner block: %0d, seen on the outer bus: %0d", made, seen);
    $display("Good accesses: %0d, false errors or wrong data: %0d, unknown (x) answers: %0d", good, wrong, unknown);
    done = 1;
    #20 $finish;
  end
endmodule
