// C=$(bender path common_cells); verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style --top-module tb -Iinclude -I$C/include $C/src/{cf_math_pkg,lzc,fifo_v3,stream_fifo,credit_counter}.sv src/{obi_pkg,obi_intf,obi_atop_resolver}.sv tb_byte_store.sv && obj_dir/Vtb
`include "obi/typedef.svh"
module tb;
  import obi_pkg::*;

  // 32-bit bus; LrScEnable, RegisterAmo and NumTxns of the resolver keep their defaults. ID 0 is hart 0, ID 1 is hart 1
  localparam obi_cfg_t SbrCfg = obi_default_cfg(32, 32, 1, ObiAtopOptionalConfig);
  localparam obi_cfg_t MgrCfg = obi_default_cfg(32, 32, 1, ObiMinimalOptionalConfig);
  `OBI_TYPEDEF_ATOP_A_OPTIONAL(a_optional_t)
  `OBI_TYPEDEF_ALL_R_OPTIONAL(r_optional_t, 1, 1)
  `OBI_TYPEDEF_A_CHAN_T(a_chan_t, 32, 32, 1, a_optional_t)
  `OBI_TYPEDEF_R_CHAN_T(r_chan_t, 32, 1, r_optional_t)
  `OBI_TYPEDEF_DEFAULT_REQ_T(req_t, a_chan_t)
  `OBI_TYPEDEF_RSP_T(rsp_t, r_chan_t)

  logic clk = 0, rst_n = 0, exokay, mem_valid = 0;
  logic [31:0] word = 0, mem_rdata = 0;
  int lost = 0;
  req_t req = '0, mem_req;
  rsp_t rsp, mem_rsp;
  always #5 clk = !clk;

  obi_atop_resolver #(
    .SbrPortObiCfg(SbrCfg), .MgrPortObiCfg(MgrCfg),
    .sbr_port_obi_req_t(req_t), .sbr_port_obi_rsp_t(rsp_t), .mgr_port_obi_req_t(req_t), .mgr_port_obi_rsp_t(rsp_t),
    .mgr_port_obi_a_optional_t(a_optional_t), .mgr_port_obi_r_optional_t(r_optional_t)
  ) i_dut (
    .clk_i(clk), .rst_ni(rst_n), .testmode_i(1'b0),
    .sbr_port_req_i(req), .sbr_port_rsp_o(rsp), .mgr_port_req_o(mem_req), .mgr_port_rsp_i(mem_rsp));

  // The memory: one word at 0x100, grants at once, answers in the next clock
  always @(posedge clk) begin
    mem_valid <= rst_n && mem_req.req;
    mem_rdata <= word;
    if (rst_n && mem_req.req && mem_req.a.we)
      for (int i = 0; i < 4; i++) if (mem_req.a.be[i]) word[8*i+:8] <= mem_req.a.wdata[8*i+:8];
  end
  always_comb begin
    mem_rsp = '0;
    mem_rsp.gnt = 1'b1;
    mem_rsp.rvalid = mem_valid;
    mem_rsp.r.rdata = mem_rdata;
  end

  // One access, ends with its response
  task access(input logic hart, input obi_atop_e atop, input logic we, input logic [31:0] addr, input logic [3:0] be, input logic [31:0] data);
    req.a.aid = hart; req.a.a_optional.atop = atop; req.a.we = we; req.a.addr = addr; req.a.be = be; req.a.wdata = data; req.req = 1;
    while (!rsp.gnt) @(negedge clk);
    @(negedge clk) req.req = 0;
    while (!rsp.rvalid) @(negedge clk);
    exokay = rsp.r.r_optional.exokay;
    @(negedge clk);
  endtask

  // Hart 0: LR, hart 1: store, hart 0: SC. The SC has to fail, and the bytes of hart 1 have to stay.
  task run(input string name, input logic [31:0] addr, input logic [3:0] be, input logic [31:0] expected);
    access(0, ATOPNONE, 1, 32'h100, 4'hF, 32'h44332211);
    access(0, ATOPLR,   0, 32'h100, 4'hF, 0);
    access(1, ATOPNONE, 1, addr, be, 32'hEEDDCCBB);
    access(0, ATOPSC,   1, 32'h100, 4'hF, 32'h44332212);
    $display("%s be %b: SC %s, memory %h, expected %h", name, be, exokay ? "succeeds" : "fails   ", word, expected);
    if (word != expected) lost++;
  endtask

  initial begin
    repeat (4) @(negedge clk);
    rst_n = 1;
    @(negedge clk);
    run("word at 0x100", 32'h100, 4'b1111, 32'hEEDDCCBB);
    run("byte at 0x100", 32'h100, 4'b0001, 32'h443322BB);
    run("byte at 0x101", 32'h101, 4'b0010, 32'h4433CC11);
    run("byte at 0x102", 32'h102, 4'b0100, 32'h44DD2211);
    run("byte at 0x103", 32'h103, 4'b1000, 32'hEE332211);
    run("half at 0x100", 32'h100, 4'b0011, 32'h4433CCBB);
    run("half at 0x102", 32'h102, 4'b1100, 32'hEEDD2211);
    $display("%0d of 7 stores of hart 1 lost", lost);
    $finish;
  end
  initial #100000 begin $display("no response"); $finish; end
endmodule
