// DMA of x-heep in address mode: every byte or half-word has to land at its own address of the list, and nothing else may change.
// The same three cases as the C program in the report, here for the DMA block alone. The registers are written in the order of the
// driver: dma_init(), then dma_load_transaction() and dma_launch() for every transfer.
module tb;
  // Registers of the DMA
  localparam SRC_PTR = 'h00, DST_PTR = 'h04, ADDR_PTR = 'h08, SIZE_D1 = 'h0c, STATUS = 'h14, SRC_INC = 'h18, DST_INC = 'h20, SLOT = 'h28,
    SRC_TYPE = 'h2c, DST_TYPE = 'h30, SIGN = 'h34, MODE = 'h38, DIM = 'h40, DIM_INV = 'h44, WINDOW = 'h58, INTR = 'h60;
  localparam SINGLE = 0, ADDRESS = 2;      // MODE
  localparam HALF_WORD = 1, BYTE = 2;      // SRC_TYPE, DST_TYPE
  localparam SRC = 'h00, LIST = 'h20, DST = 'h40, OTHER = 'h60;      // addresses in the memory below

  logic clk = 0, rst_n = 0, ready;
  int   wrong = 0;
  always #5 clk = !clk;

  xheep_reg_pkg::xheep_reg_req_t   reg_req = '0;
  xheep_reg_pkg::xheep_reg_rsp_t   reg_rsp;
  xheep_obi_pkg::xheep_obi_req_t   req [3];      // 0 reads the data, 1 reads the list of addresses, 2 writes
  xheep_obi_pkg::xheep_obi_rsp_t   rsp [3];
  xheep_fifo_pkg::xheep_fifo_req_t unused;

  // One channel, parameters as in the default configuration of x-heep
  dma #(
    .FIFO_DEPTH(4), .RVALID_FIFO_DEPTH(4), .SLOT_NUM(8),
    .reg_req_t(xheep_reg_pkg::xheep_reg_req_t), .reg_rsp_t(xheep_reg_pkg::xheep_reg_rsp_t),
    .obi_req_t(xheep_obi_pkg::xheep_obi_req_t), .obi_resp_t(xheep_obi_pkg::xheep_obi_rsp_t),
    .fifo_req_t(xheep_fifo_pkg::xheep_fifo_req_t), .fifo_resp_t(xheep_fifo_pkg::xheep_fifo_rsp_t)
  ) dut (
    .clk_i(clk), .rst_ni(rst_n), .clk_gate_en_ni(1'b1), .ext_dma_stop_i(1'b0), .hw_fifo_done_i(1'b0),
    .reg_req_i(reg_req), .reg_rsp_o(reg_rsp), .dma_read_req_o(req[0]), .dma_read_resp_i(rsp[0]), .dma_addr_req_o(req[1]), .dma_addr_resp_i(rsp[1]),
    .dma_write_req_o(req[2]), .dma_write_resp_i(rsp[2]), .hw_fifo_resp_i('0), .hw_fifo_req_o(unused), .trigger_slot_i(8'h00), .external_hw2reg_i('0),
    .dma_done_intr_o(), .dma_window_intr_o(), .dma_ready_o(ready), .dma_done_o());

  // Memory of 256 bytes: grants at once, answers in the next clock, like the memory on the chip
  logic [7:0] mem [256];
  always @(posedge clk)
    for (int p = 0; p < 3; p++) begin
      rsp[p].rvalid <= rst_n && req[p].req;
      rsp[p].rdata  <= {mem[{req[p].addr[7:2], 2'd3}], mem[{req[p].addr[7:2], 2'd2}], mem[{req[p].addr[7:2], 2'd1}], mem[{req[p].addr[7:2], 2'd0}]};
      if (rst_n && req[p].req && req[p].we)
        for (int b = 0; b < 4; b++) if (req[p].be[b]) mem[{req[p].addr[7:2], 2'(b)}] <= req[p].wdata[8*b+:8];
    end
  always_comb for (int p = 0; p < 3; p++) rsp[p].gnt = req[p].req;

  task write(input logic [31:0] register, input logic [31:0] value);
    @(negedge clk) reg_req = '{valid: 1'b1, write: 1'b1, wstrb: 4'hf, addr: register, wdata: value};
    @(negedge clk) reg_req = '0;
  endtask

  // dma_load_transaction() and dma_launch(), then wait for the end
  task copy(input int mode, input int data_type, input logic [31:0] to, input int units);
    int bytes, clocks;
    bytes = data_type == BYTE ? 1 : 2;
    clocks = 0;
    write(INTR, 0);
    write(SRC_PTR, SRC);
    if (mode == ADDRESS) write(ADDR_PTR, LIST); else write(DST_PTR, to);
    write(DIM_INV, 0);
    write(SRC_INC, bytes);
    if (mode != ADDRESS) write(DST_INC, bytes);
    write(MODE, mode);
    write(WINDOW, 0);
    write(DIM, 0);
    write(SIGN, 0);
    write(SLOT, 0);
    write(DST_TYPE, data_type);
    write(SRC_TYPE, data_type);
    write(SIZE_D1, units);
    repeat (8) @(negedge clk);
    while (!ready && clocks < 1000) begin @(negedge clk); clocks++; end
    if (!ready) $display("the transfer does not end");
    repeat (8) @(negedge clk);
  endtask

  function logic [31:0] word(input int addr);
    return {mem[addr + 3], mem[addr + 2], mem[addr + 1], mem[addr]};
  endfunction

  // Four units go to the addresses dst + at[i]; afterwards the four words of dst have to be right.
  task test(input string name, input int data_type, input int at [4], input logic [31:0] right [4]);
    int bad;
    bad = 0;
    for (int i = 0; i < 4; i++) begin
      {mem[DST  + 4*i + 3], mem[DST  + 4*i + 2], mem[DST  + 4*i + 1], mem[DST  + 4*i]} = 0;
      {mem[LIST + 4*i + 3], mem[LIST + 4*i + 2], mem[LIST + 4*i + 1], mem[LIST + 4*i]} = DST + at[i];
    end
    copy(ADDRESS, data_type, 0, 4);
    for (int i = 0; i < 4; i++) if (word(DST + 4*i) != right[i]) bad = 1;
    $display("%s: %h %h %h %h%s", name, word(DST), word(DST + 4), word(DST + 8), word(DST + 12), bad != 0 ? " WRONG" : "");
    wrong += bad;
  endtask

  initial begin
    for (int i = 0; i < 256; i++) mem[i] = 0;
    {mem[7], mem[6], mem[5], mem[4], mem[3], mem[2], mem[1], mem[0]} = 64'h2817f6e5_d4c3b2a1;
    repeat (4) @(negedge clk);
    rst_n = 1;
    for (int r = 0; r <= 'h60; r += 4) if (r != STATUS && r != 'h5c) write(r, 0);      // dma_init()
    test("bytes to dst + 0, 5, 10, 15", BYTE, '{0, 5, 10, 15}, '{32'h000000a1, 32'h0000b200, 32'h00c30000, 32'hd4000000});
    test("half-words to dst + 0, 6, 8, 14", HALF_WORD, '{0, 6, 8, 14}, '{32'h0000b2a1, 32'hd4c30000, 32'h0000f6e5, 32'h28170000});
    copy(SINGLE, BYTE, OTHER, 8);
    if ({word(OTHER + 4), word(OTHER)} != 64'h2817f6e5_d4c3b2a1) $display("the normal copy is wrong as well");
    test("after a normal copy, bytes to dst + 0, 4, 8, 12", BYTE, '{0, 4, 8, 12}, '{32'h000000a1, 32'h000000b2, 32'h000000c3, 32'h000000d4});
    $display("%0d of 3 cases wrong", wrong);
    $finish;
  end
endmodule
