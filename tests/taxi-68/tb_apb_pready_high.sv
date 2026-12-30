// Run: verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style --top-module tb src/apb/rtl/{taxi_apb_if,taxi_apb_interconnect,taxi_apb_interconnect_1s}.sv src/prim/rtl/{taxi_penc,taxi_arbiter}.sv tb_apb_pready_high.sv && obj_dir/Vtb
`timescale 1ns/1ns

// 16 registers. A write is stored in the access phase, read data are registered in the setup cycle.
module regs #(parameter TIED_HIGH = 0) (input logic clk, taxi_apb_if.slv apb);
    logic [31:0] r[16], rdata;
    logic ready = 1'b0;

    assign apb.pready = TIED_HIGH ? 1'b1 : ready;       // else one cycle after PSEL, as in taxi_apb_ram
    assign apb.prdata = rdata;
    assign apb.pslverr = 1'b0;
    assign apb.pruser = '0;
    assign apb.pbuser = '0;

    initial for (int i = 0; i < 16; i++) r[i] = 32'h1000 + i;

    always_ff @(posedge clk) begin
        ready <= apb.psel && !ready;
        if (apb.psel && !apb.penable) rdata <= r[apb.paddr[5:2]];
        if (apb.psel && apb.penable && apb.pready && apb.pwrite) r[apb.paddr[5:2]] <= apb.pwdata;
    end
endmodule

// One manager and two peripherals of 2^24 bytes: 0 holds PREADY high all the time, 1 raises it one cycle after PSEL.
module bench #(parameter ONE = 0) (input logic clk, input logic rst, input logic start, output logic done);
    taxi_apb_if #(.DATA_W(32), .ADDR_W(32)) s_apb[1](), m_apb[2]();

    if (ONE) begin : g_1s
        taxi_apb_interconnect_1s #(.M_CNT(2), .ADDR_W(32)) dut (.clk(clk), .rst(rst), .s_apb(s_apb[0]), .m_apb(m_apb));
    end else begin : g_x
        taxi_apb_interconnect #(.S_CNT(1), .M_CNT(2), .ADDR_W(32)) dut (.clk(clk), .rst(rst), .s_apb(s_apb), .m_apb(m_apb));
    end
    regs #(.TIED_HIGH(1)) p0 (.clk(clk), .apb(m_apb[0]));
    regs #(.TIED_HIGH(0)) p1 (.clk(clk), .apb(m_apb[1]));

    logic psel = 1'b0, penable = 1'b0, pwrite = 1'b0;
    logic [31:0] paddr = '0, pwdata = '0, data;
    assign s_apb[0].psel = psel;
    assign s_apb[0].penable = penable;
    assign s_apb[0].pwrite = pwrite;
    assign s_apb[0].paddr = paddr;
    assign s_apb[0].pwdata = pwdata;
    assign s_apb[0].pstrb = pwrite ? '1 : '0;
    assign s_apb[0].pprot = '0;
    assign s_apb[0].pauser = '0;
    assign s_apb[0].pwuser = '0;

    int writes, reads, errors;

    task automatic access(input logic write, input logic [31:0] addr, input logic [31:0] value);
        @(negedge clk) psel = 1'b1; penable = 1'b0; pwrite = write; paddr = addr; pwdata = value;   // setup, one cycle
        @(negedge clk) penable = 1'b1;                                                              // access, until PREADY
        do @(posedge clk); while (!s_apb[0].pready);
        data = s_apb[0].prdata;
        if (s_apb[0].pslverr) errors++;
        @(negedge clk) psel = 1'b0; penable = 1'b0;
    endtask

    initial begin
        done = 1'b0;
        wait (start);
        for (int p = 0; p < 2; p++) begin
            writes = 0; reads = 0; errors = 0;
            for (int i = 0; i < 8; i++) access(1'b1, (p << 24) + 4*i, 32'hCAFE0000 + i);            // write registers 0 to 7
            for (int i = 8; i < 16; i++) begin                                                      // read registers 8 to 15
                access(1'b0, (p << 24) + 4*i, '0);
                if (data == 32'h1000 + i) reads++;
            end
            for (int i = 0; i < 8; i++) if ((p == 0 ? p0.r[i] : p1.r[i]) == 32'hCAFE0000 + i) writes++;
            $display("%s, %s: %0d of 8 writes arrive, %0d of 8 reads right, %0d errors reported", ONE ? "taxi_apb_interconnect_1s" : "taxi_apb_interconnect   ",
                p == 0 ? "PREADY tied high            " : "PREADY one cycle after PSEL ", writes, reads, errors);
        end
        done = 1'b1;
    end
endmodule

module tb;
    logic clk = 1'b0, rst = 1'b1, done[2];
    always #5 clk = !clk;
    bench #(.ONE(0)) x (.clk(clk), .rst(rst), .start(!rst), .done(done[0]));
    bench #(.ONE(1)) x1s (.clk(clk), .rst(rst), .start(done[0]), .done(done[1]));
    initial begin
        repeat (4) @(negedge clk);
        rst = 1'b0;
        wait (done[1]);
        $finish;
    end
endmodule
