// Testbench for snes_tst_passthrough.
// iverilog -g2005 -o tb.vvp -s tb_passthrough tb_passthrough.v pll_stub.v \
//   ../rtl/passthrough/snes_tst_passthrough.v ../rtl/passthrough/pt_monitor.v
// vvp -n tb.vvp

`timescale 1ns/10ps

module tb_passthrough;

	localparam integer GATE = 4295455;          // 0.2 s at 21.477 MHz

	// inputs
	reg        VBLANK = 0, HBLANK = 0, PAWR = 1, PARD = 1, FIELD = 0;
	reg  [7:0] PADDRESS = 0, DATA = 0;
	reg        CSYNCI = 1, OVER1 = 0, RESETI = 1;
	reg  [4:0] TST_R = 0, TST_G = 0, TST_B = 0;
	reg        MCLKOSC = 0, MCLKSYS = 0;
	reg        CONTL = 0, CONTC = 0, CONTD = 1;
	reg  [1:0] cic_drv = 2'bzz;
	reg        video_on = 0;

	// outputs
	wire       CSYNCO, OVERPAT, MD7PAT, REGPSEL, REGPAT, RESETO, REGION, TST15;
	wire       PPURESET, RGBSEL, MCLKO, SUBCAR, CONTDOUT, AMPFILT, DACCLK, CSYNCDAC, BLANKDAC;
	wire [1:0] CICDIR;
	wire [3:0] CIC;
	wire [9:1] RDIG, GDIG, BDIG;
	wire [3:1] LED;

	assign CIC[3:2] = cic_drv;

	snes_tst_passthrough #(
		.GATE_CYCLES (GATE),
		.FRAMES_MIN  (9),
		.FRAMES_MAX  (11)
	) dut (
		.VBLANK(VBLANK), .HBLANK(HBLANK), .PAWR(PAWR), .PARD(PARD), .FIELD(FIELD),
		.PADDRESS(PADDRESS), .DATA(DATA), .CSYNCI(CSYNCI), .CSYNCO(CSYNCO),
		.OVER1(OVER1), .OVERPAT(OVERPAT), .MD7PAT(MD7PAT), .REGPSEL(REGPSEL), .REGPAT(REGPAT),
		.RESETI(RESETI), .RESETO(RESETO), .REGION(REGION), .TST15(TST15),
		.TST_R(TST_R), .TST_G(TST_G), .TST_B(TST_B), .PPURESET(PPURESET), .RGBSEL(RGBSEL),
		.MCLKOSC(MCLKOSC), .MCLKSYS(MCLKSYS), .MCLKO(MCLKO),
		.CIC(CIC), .CICDIR(CICDIR), .SUBCAR(SUBCAR),
		.CONTL(CONTL), .CONTC(CONTC), .CONTD(CONTD), .CONTDOUT(CONTDOUT),
		.AMPFILT(AMPFILT), .DACCLK(DACCLK), .CSYNCDAC(CSYNCDAC), .BLANKDAC(BLANKDAC),
		.RDIG(RDIG), .GDIG(GDIG), .BDIG(BDIG), .LED(LED)
	);

	integer errors = 0;
	integer checks = 0;

	task fail(input [8*64-1:0] what);
		begin
			errors = errors + 1;
			if (errors <= 20)
				$display("%t ERROR: %0s", $time, what);
		end
	endtask

	// pass-through
	always @(RESETI or OVER1 or CSYNCI) begin
		#0.1;
		checks = checks + 1;
		if (RESETO !== RESETI)  fail("RESETO != RESETI");
		if (OVERPAT !== OVER1)  fail("OVERPAT != OVER1");
		if (CSYNCO !== CSYNCI)  fail("CSYNCO != CSYNCI");
	end

	// fixed outputs
	task check_static;
		begin
			checks = checks + 1;
			if (REGION   !== 1'b1)   fail("REGION != 1 (PAL)");
			if (MD7PAT   !== 1'b0)   fail("MD7PAT != 0");
			if (REGPSEL  !== 1'b0)   fail("REGPSEL != 0");
			if (REGPAT   !== 1'b0)   fail("REGPAT != 0");
			if (TST15    !== 1'b0)   fail("TST15 != 0");
			if (RGBSEL   !== 1'b0)   fail("RGBSEL != 0");
			if (PPURESET !== 1'b1)   fail("PPURESET != 1");
			if (MCLKO    !== 1'b0)   fail("MCLKO != 0");
			if (CICDIR   !== 2'b00)  fail("CICDIR != 0");
			if (SUBCAR   !== 1'b0)   fail("SUBCAR != 0");
			if (CONTDOUT !== 1'b1)   fail("CONTDOUT != 1");
			if (CIC[1:0] !== 2'b00)  fail("CIC[1:0] != 0");
			if (CIC[3:2] !== cic_drv) fail("CIC[3:2] driven by FPGA");
			if (^{AMPFILT, DACCLK, CSYNCDAC, BLANKDAC, RDIG, GDIG, BDIG} === 1'bx)
				fail("DAC-side output is X/Z");
			// skip start-up
			if ($time > 100 && ^LED === 1'bx) fail("LED output is X/Z");
		end
	endtask

	always @(REGION or MD7PAT or REGPSEL or REGPAT or TST15 or RGBSEL or PPURESET or MCLKO
	         or CICDIR or SUBCAR or CONTDOUT or CIC) #0.1 check_static;

	always #1000 check_static;

	// random input activity
	integer seed = 20261218;
	reg random_on = 1;
	always begin
		#({$random(seed)} % 400 + 5);
		if (random_on) begin
			case ({$random(seed)} % 3)
				0: OVER1  = ~OVER1;
				1: RESETI = ~RESETI;
				2: if (!video_on) CSYNCI = ~CSYNCI;
			endcase
		end
	end

	// video timing
	integer lines_per_frame = 312;
	real    line_ns = 64000.0;            // PAL: 312 x 64 us = 19.968 ms (50.08 Hz)
	integer vblank_start = 240;
	integer line;

	always begin
		wait (video_on);
		for (line = 0; line < lines_per_frame && video_on; line = line + 1) begin
			VBLANK = (line >= vblank_start);
			CSYNCI = (line >= vblank_start + 8 && line < vblank_start + 11) ? 1'b1 : 1'b0;
			#(4700.0);
			CSYNCI = ~CSYNCI;
			#(line_ns * 0.8125 - 4700.0);
			HBLANK = 1;
			#(line_ns * 0.1875);
			HBLANK = 0;
		end
	end

	// oscillator
	reg osc_on = 0;
	always #34.92 if (osc_on) MCLKOSC = ~MCLKOSC;    // 14.31818 MHz

	// log
	integer beats = 0;
	always @(LED[1]) begin
		beats = beats + 1;
		$display("%t gate %0d: frames=%0d lines=%0d  LED[3:1]=%b",
		         $time, beats, dut.monitor.frames_last, dut.monitor.lines_last, LED);
	end

	initial begin
		$dumpfile("tb_passthrough.vcd");
		$dumpvars(1, tb_passthrough);
		$dumpvars(1, dut.monitor);

		// phase A: no oscillator, no PLL lock
		#20000;
		if (LED[2] !== 1'b0) fail("LED[2] (locked) high without oscillator");
		cic_drv = 2'b10;
		#5000;
		cic_drv = 2'b01;
		#5000;
		$display("%t phase A done (no oscillator): %0d checks, %0d errors", $time, checks, errors);

		// phase B: oscillator on, PLL locks
		osc_on = 1;
		#20000;
		if (LED[2] !== 1'b1) fail("LED[2] (locked) low after oscillator start");
		$dumpoff;

		// phase C: PAL video for 3 gate periods
		video_on = 1;
		#(3 * 200_000_000 + 1_000_000);
		if (LED[3] !== 1'b1) fail("LED[3] (video ok) low for PAL timing");
		$display("%t phase C done (PAL): LED[3]=%b", $time, LED[3]);

		// phase D: NTSC timing, must be rejected
		video_on = 0;
		#200_000;
		lines_per_frame = 262;
		line_ns = 63556.0;          // 262 x 63.556 us = 16.65 ms (60.1 Hz)
		vblank_start = 225;
		video_on = 1;
		#(2 * 200_000_000 + 1_000_000);
		if (LED[3] !== 1'b0) fail("LED[3] (video ok) high for NTSC timing");
		$display("%t phase D done (NTSC rejected): LED[3]=%b", $time, LED[3]);

		if (beats < 5) fail("LED[1] heartbeat did not toggle per gate");
		$display("RESULT: %0d checks, %0d errors -> %0s", checks, errors, errors == 0 ? "PASS" : "FAIL");
		$finish;
	end

endmodule
