// Pass-through build: console runs as without the board.
// LED1 heartbeat, LED2 PLL locked, LED3 video timing ok

module snes_tst_passthrough #(
	parameter REGION_LEVEL     = 1'b1,      // 1: PAL, 0: NTSC
	parameter GATE_CYCLES      = 21477273,  // 1 s
	parameter FRAMES_MIN       = 49,
	parameter FRAMES_MAX       = 51,
	parameter LINES_MIN        = 310,
	parameter LINES_MAX        = 314
)(
	input        VBLANK,
	input        HBLANK,
	input        PAWR,
	input        PARD,
	input        FIELD,
	input  [7:0] PADDRESS,
	input  [7:0] DATA,
	input        CSYNCI,
	output       CSYNCO,
	input        OVER1,
	output       OVERPAT,
	output       MD7PAT,
	output       REGPSEL,
	output       REGPAT,
	input        RESETI,
	output       RESETO,
	output       REGION,
	output       TST15,
	input  [4:0] TST_R,
	input  [4:0] TST_G,
	input  [4:0] TST_B,
	output       PPURESET,
	output       RGBSEL,
	input        MCLKOSC,
	input        MCLKSYS,
	output       MCLKO,
	inout  [3:0] CIC,
	output [1:0] CICDIR,
	output       SUBCAR,
	input        CONTL,
	input        CONTC,
	input        CONTD,          // nCONFIG pin
	output       CONTDOUT,
	output       AMPFILT,
	output       DACCLK,
	output       CSYNCDAC,
	output       BLANKDAC,
	output [9:1] RDIG,
	output [9:1] GDIG,
	output [9:1] BDIG,
	output [3:1] LED
);

	// pass-through
	assign RESETO   = RESETI;
	assign OVERPAT  = OVER1;
	assign CSYNCO   = CSYNCI;
	assign REGION   = REGION_LEVEL;
	assign MD7PAT   = 1'b0;
	assign REGPSEL  = 1'b0;
	assign REGPAT   = ~REGION_LEVEL;
	assign TST15    = 1'b0;
	assign RGBSEL   = 1'b0;
	assign PPURESET = 1'b1;
	assign MCLKO    = 1'b0;

	// unused
	assign CIC[1:0] = 2'b00;
	assign CIC[3:2] = 2'bzz;
	assign CICDIR   = 2'b00;
	assign SUBCAR   = 1'b0;
	assign CONTDOUT = 1'b1;
	assign AMPFILT  = 1'b1;
	assign DACCLK   = 1'b0;
	assign CSYNCDAC = 1'b0;
	assign BLANKDAC = 1'b0;
	assign RDIG     = 9'd0;
	assign GDIG     = 9'd0;
	assign BDIG     = 9'd0;

	// monitor
	wire sys_clk;
	wire dac_clk_unused;
	wire locked;

	pll snes_tst_pll (
		.inclk0 (MCLKOSC),
		.c0     (sys_clk),
		.c1     (dac_clk_unused),
		.locked (locked)
	);

	wire heartbeat;
	wire video_ok;

	pt_monitor #(
		.GATE_CYCLES (GATE_CYCLES),
		.FRAMES_MIN  (FRAMES_MIN),
		.FRAMES_MAX  (FRAMES_MAX),
		.LINES_MIN   (LINES_MIN),
		.LINES_MAX   (LINES_MAX)
	) monitor (
		.clk       (sys_clk),
		.rst_n     (locked),
		.vblank    (VBLANK),
		.hblank    (HBLANK),
		.heartbeat (heartbeat),
		.video_ok  (video_ok)
	);

	assign LED[1] = heartbeat;
	assign LED[2] = locked;
	assign LED[3] = video_ok;

endmodule
