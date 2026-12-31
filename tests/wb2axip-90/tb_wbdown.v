// iverilog -g2012 -o t tb_wbdown.v rtl/{wbdown,sfifo,wbxclk,afifo}.v && ./t
//  or: verilator --binary --timing -Wno-fatal -Wno-lint -Wno-style --top-module tb tb_wbdown.v rtl/{wbdown,sfifo,wbxclk,afifo}.v && obj_dir/Vtb
`timescale 1ns/1ns

// One write burst of 20 words and one read burst of 20 words through wbdown, all other parameters at their defaults.
// XCLK = 0: the 32-bit memory answers 40 clocks after the request.  XCLK = 1: it is behind wbxclk and answers in the next (slow) clock.
module bench #(parameter WIDE = 64, XCLK = 0) (input wire clk, slow, reset, start, output reg done);
	localparam	N = 20, R = WIDE/32, LAT = XCLK ? 1 : 40;
	reg			cyc = 0, stb = 0, we = 0;
	reg	[27-$clog2(WIDE/8):0]	addr = 0;
	reg	[WIDE-1:0]	data = 0;
	wire	[WIDE-1:0]	rdata;
	wire			stall, ack, err, scyc, sstb, swe, sstall, sack, mclk, mcyc, mstb, mwe;
	wire	[25:0]		saddr, maddr;
	wire	[31:0]		sdata, sidata, mdata;
	wire	[3:0]		ssel, msel;
	reg	[31:0]		mem [0:511], pipe [1:LAT];
	reg	[LAT:1]		valid = 0;
	integer			b, p, i, n, open, most = 0, acks = 0, errs = 0, lost = 0, wrong = 0, empty = 0;

	wbdown #(.WIDE_DW(WIDE), .SMALL_DW(32)) dut (.i_clk(clk), .i_reset(reset),
		.i_wcyc(cyc), .i_wstb(stb), .i_wwe(we), .i_waddr(addr), .i_wdata(data), .i_wsel({(WIDE/8){1'b1}}),
		.o_wstall(stall), .o_wack(ack), .o_wdata(rdata), .o_werr(err),
		.o_scyc(scyc), .o_sstb(sstb), .o_swe(swe), .o_saddr(saddr), .o_sdata(sdata), .o_ssel(ssel),
		.i_sstall(sstall), .i_sack(sack), .i_sdata(sidata), .i_serr(1'b0));

	generate if (XCLK)
	begin : CROSSING
		assign	mclk = slow;
		wbxclk #(.AW(26)) xclk (.i_wb_clk(clk), .i_reset(reset),
			.i_wb_cyc(scyc), .i_wb_stb(sstb), .i_wb_we(swe), .i_wb_addr(saddr), .i_wb_data(sdata), .i_wb_sel(ssel),
			.o_wb_stall(sstall), .o_wb_ack(sack), .o_wb_data(sidata), .i_xclk_clk(slow),
			.o_xclk_cyc(mcyc), .o_xclk_stb(mstb), .o_xclk_we(mwe), .o_xclk_addr(maddr), .o_xclk_data(mdata), .o_xclk_sel(msel),
			.i_xclk_stall(1'b0), .i_xclk_ack(valid[LAT]), .i_xclk_data(pipe[LAT]), .i_xclk_err(1'b0));
	end else begin : DIRECT
		assign	mclk = clk;
		assign	{ mcyc, mstb, mwe, maddr, mdata, msel } = { scyc, sstb, swe, saddr, sdata, ssel };
		assign	{ sstall, sack, sidata } = { 1'b0, valid[LAT], pipe[LAT] };
	end endgenerate

	// The memory takes a request in every clock and answers LAT clocks later
	always @(posedge mclk)
	begin
		for (b = 0; b < 4; b = b + 1)
			if (mcyc && mstb && mwe && msel[b])
				mem[maddr[8:0]][8*b +: 8] <= mdata[8*b +: 8];
		valid <= mcyc ? { valid, mstb } : 0;
		pipe[1] <= mem[maddr[8:0]];
		for (p = 1; p < LAT; p = p + 1)
			pipe[p+1] <= pipe[p];
	end

	// The right contents: 32'hA5000000 + a at every small address a
	function [WIDE-1:0] word(input integer a);
		integer	k;
		for (k = 0; k < R; k = k + 1)
			word[WIDE-32*(k+1) +: 32] = 32'hA5000000 + a*R + k;
	endfunction

	always @(posedge clk)
	if (scyc && sstb && !sstall && ssel == 0)
		empty = empty + 1;

	// The master keeps STB high until all words are taken, and CYC until all are acknowledged
	task burst(input wr);
	begin
		cyc <= 1; stb <= 1; we <= wr; addr <= 0; data <= word(0);
		n = 0; open = 0;
		while (n < N) @(posedge clk)
		begin
			if (stb && !stall)
			begin
				stb  <= (addr < N-1);
				addr <= addr + 1;
				data <= word(addr + 1);
				open = open + 1;
			end
			if (open > most) most = open;
			if (err) errs = errs + 1;
			if (ack)
			begin
				if (!wr && rdata !== word(n)) wrong = wrong + 1;
				n = n + 1; open = open - 1; acks = acks + 1;
			end
		end
		cyc <= 0;
		repeat (100) @(posedge clk);
	end endtask

	initial begin
		done = 0;
		for (i = 0; i < 512; i = i + 1) mem[i] = 0;
		@(posedge start);
		burst(1);
		for (i = 0; i < N; i = i + 1)
			for (n = 0; n < R; n = n + 1)
				if (mem[i*R+n] !== 32'hA5000000 + i*R + n) begin lost = lost + 1; n = R; end
		for (i = 0; i < 512; i = i + 1) mem[i] = 32'hA5000000 + i;	// The read starts with the right contents
		burst(0);
		$display("%3d to 32 bits%s: %2d of %0d writes lost, %2d of %0d reads wrong, %0d ACKs, %0d ERRs, at most %2d words open, %2d requests with o_ssel = 0",
			WIDE, XCLK ? ", wbxclk" : "        ", lost, N, wrong, N, acks, errs, most, empty);
		done = 1;
	end
endmodule

module tb;
	reg		clk = 0, slow = 0, reset = 1, start = 0;
	wire	[3:0]	done;
	always #5 clk = !clk;
	initial #3 forever #15 slow = !slow;	// A third of the speed
	bench #(.WIDE(512))            b0 (clk, slow, reset, start,   done[0]);
	bench #(.WIDE(512), .XCLK(1))  b1 (clk, slow, reset, done[0], done[1]);
	bench #(.WIDE(128))            b2 (clk, slow, reset, done[1], done[2]);
	bench #(.WIDE( 64))            b3 (clk, slow, reset, done[2], done[3]);
	initial begin
		repeat (20) @(posedge clk);
		reset <= 0;
		repeat (20) @(posedge clk);
		start <= 1;
		wait (done[3]);
		$finish;
	end
	initial #500000 begin $display("no end after 500 us"); $finish; end
endmodule
