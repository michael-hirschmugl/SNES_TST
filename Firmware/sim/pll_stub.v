// Simulation model of ip/pll.v

`timescale 1ns/10ps

module pll #(
	parameter LOCK_EDGES = 100
)(
	input      inclk0,
	output reg c0,
	output reg c1,
	output reg locked
);
	integer edges = 0;

	initial begin
		c0 = 1'b0;
		c1 = 1'b0;
		locked = 1'b0;
	end

	always @(posedge inclk0) begin
		if (edges < LOCK_EDGES)
			edges = edges + 1;
		else
			locked = 1'b1;
	end

	always begin
		#23.2806 c0 = ~c0;
	end

	always begin
		#46.5612 c1 = ~c1;
	end
endmodule
