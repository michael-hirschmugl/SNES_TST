// Frame rate and line count monitor.

module pt_monitor #(
	parameter GATE_CYCLES = 21477273,
	parameter FRAMES_MIN  = 49,
	parameter FRAMES_MAX  = 51,
	parameter LINES_MIN   = 310,
	parameter LINES_MAX   = 314
)(
	input      clk,
	input      rst_n,
	input      vblank,
	input      hblank,
	output reg heartbeat,
	output     video_ok
);

	reg [2:0] vb_sync;
	reg [2:0] hb_sync;
	wire vb_rise = vb_sync[1] & ~vb_sync[2];
	wire hb_rise = hb_sync[1] & ~hb_sync[2];

	reg [31:0] gate_cnt;
	reg [7:0]  frame_cnt;
	reg [7:0]  frames_last;
	reg [9:0]  line_cnt;
	reg [9:0]  lines_last;
	reg        frames_valid;
	reg        lines_valid;
	reg        seen_vb;

	always @(posedge clk or negedge rst_n) begin
		if (!rst_n) begin
			vb_sync      <= 3'b000;
			hb_sync      <= 3'b000;
			gate_cnt     <= 32'd0;
			frame_cnt    <= 8'd0;
			frames_last  <= 8'd0;
			line_cnt     <= 10'd0;
			lines_last   <= 10'd0;
			frames_valid <= 1'b0;
			lines_valid  <= 1'b0;
			seen_vb      <= 1'b0;
			heartbeat    <= 1'b0;
		end else begin
			vb_sync <= {vb_sync[1:0], vblank};
			hb_sync <= {hb_sync[1:0], hblank};

			// lines per frame
			if (vb_rise) begin
				lines_last  <= line_cnt + (hb_rise ? 10'd1 : 10'd0);
				line_cnt    <= 10'd0;
				lines_valid <= seen_vb;
				seen_vb     <= 1'b1;
			end else if (hb_rise && line_cnt != 10'h3ff) begin
				line_cnt <= line_cnt + 10'd1;
			end

			// frames per gate
			if (gate_cnt == GATE_CYCLES - 1) begin
				gate_cnt     <= 32'd0;
				frames_last  <= frame_cnt + (vb_rise ? 8'd1 : 8'd0);
				frame_cnt    <= 8'd0;
				frames_valid <= 1'b1;
				heartbeat    <= ~heartbeat;
			end else begin
				gate_cnt <= gate_cnt + 32'd1;
				if (vb_rise && frame_cnt != 8'hff)
					frame_cnt <= frame_cnt + 8'd1;
			end
		end
	end

	assign video_ok = frames_valid && lines_valid
	               && (frames_last >= FRAMES_MIN) && (frames_last <= FRAMES_MAX)
	               && (lines_last  >= LINES_MIN)  && (lines_last  <= LINES_MAX);

endmodule
