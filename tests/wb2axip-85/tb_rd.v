// iverilog -g2012 -o t tb_rd.v rtl/{axim2wbsp,aximrd2wbsp,aximwr2wbsp,axi_addr,wbarbiter,skidbuffer,sfifo}.v && ./t
`timescale 1ns/1ns
module tb;
	reg		clk = 0, rstn = 0, arvalid = 0, rready = 0, ack = 0;
	wire		arready, rvalid, rlast, cyc, stb;
	wire	[31:0]	rdata;
	wire	[1:0]	rresp;
	wire	[25:0]	addr;
	reg	[31:0]	word = 0;
	integer		n = 0, wrong = 0;

	always #5 clk = !clk;

	// All parameters at their defaults: 32 bits, LGFIFO = 5
	axim2wbsp dut (.S_AXI_ACLK(clk), .S_AXI_ARESETN(rstn),
		.S_AXI_AWVALID(1'b0), .S_AXI_AWID(2'b0), .S_AXI_AWADDR(28'b0), .S_AXI_AWLEN(8'b0), .S_AXI_AWSIZE(3'd2),
		.S_AXI_AWBURST(2'b1), .S_AXI_AWLOCK(1'b0), .S_AXI_AWCACHE(4'b0), .S_AXI_AWPROT(3'b0), .S_AXI_AWQOS(4'b0),
		.S_AXI_WVALID(1'b0), .S_AXI_WDATA(32'b0), .S_AXI_WSTRB(4'b0), .S_AXI_WLAST(1'b0), .S_AXI_BREADY(1'b1),
		// One INCR burst of 128 words, starting at word 256
		.S_AXI_ARVALID(arvalid), .S_AXI_ARREADY(arready), .S_AXI_ARID(2'b0), .S_AXI_ARADDR(28'h400), .S_AXI_ARLEN(8'd127),
		.S_AXI_ARSIZE(3'd2), .S_AXI_ARBURST(2'b1), .S_AXI_ARLOCK(1'b0), .S_AXI_ARCACHE(4'b0), .S_AXI_ARPROT(3'b0), .S_AXI_ARQOS(4'b0),
		.S_AXI_RVALID(rvalid), .S_AXI_RREADY(rready), .S_AXI_RDATA(rdata), .S_AXI_RLAST(rlast), .S_AXI_RRESP(rresp),
		.o_wb_cyc(cyc), .o_wb_stb(stb), .o_wb_addr(addr),
		.i_wb_stall(1'b0), .i_wb_ack(ack), .i_wb_data(word), .i_wb_err(1'b0));

	// Wishbone slave: never stalls, acknowledges in the next clock, every word holds its own word address
	always @(posedge clk)
	begin
		ack  <= cyc && stb;
		word <= addr;
	end

	// AXI master: RREADY high in every second clock
	always @(posedge clk)
		rready <= !rready;

	always @(posedge clk)
	if (rvalid && rready)
	begin
		if (rdata !== 256 + n || rresp != 0)
		begin
			wrong = wrong + 1;
			if (wrong <= 5)
				$display("beat %0d: got word %0d, expected word %0d, RRESP %b", n, rdata, 256 + n, rresp);
		end
		n = n + 1;
		if (rlast)
		begin
			$display("%0d of %0d beats wrong", wrong, n);
			$finish;
		end
	end

	initial begin
		repeat (4) @(posedge clk);
		rstn <= 1;
		repeat (2) @(posedge clk);
		arvalid <= 1;
		@(posedge clk);
		while (!arready) @(posedge clk);
		arvalid <= 0;
		repeat (5000) @(posedge clk);
		$display("no RLAST"); $finish;
	end
endmodule
