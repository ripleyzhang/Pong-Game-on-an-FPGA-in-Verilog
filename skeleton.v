module skeleton(resetn, 
	ps2_clock, ps2_data,
	debug_data_in, debug_addr, leds,
	lcd_data, lcd_rw, lcd_en, lcd_rs, lcd_on, lcd_blon,
	seg1, seg2, seg3, seg4, seg5, seg6, seg7, seg8,
	VGA_CLK, VGA_HS, VGA_VS, VGA_BLANK, VGA_SYNC,
	VGA_R, VGA_G, VGA_B,
	CLOCK_50);
		
	////////////////////////	VGA	////////////////////////////
	output			VGA_CLK;
	output			VGA_HS;
	output			VGA_VS;
	output			VGA_BLANK;
	output			VGA_SYNC;
	output	[7:0]	VGA_R;
	output	[7:0]	VGA_G;
	output	[7:0]	VGA_B;
	input			CLOCK_50;

	////////////////////////	PS2	////////////////////////////
	input 			resetn;
	inout 			ps2_data, ps2_clock;
	
	////////////////////////	LCD and Seven Segment	////////////////////////////
	output 			   lcd_rw, lcd_en, lcd_rs, lcd_on, lcd_blon;
	output 	[7:0] 	leds, lcd_data;
	output 	[6:0] 	seg1, seg2, seg3, seg4, seg5, seg6, seg7, seg8;
	output 	[31:0] 	debug_data_in;
	output   [11:0]   debug_addr;
	
	///////////////////////////////////////////////////////////////
	// WIRE DECLARATIONS
	///////////////////////////////////////////////////////////////
	wire clock;
	wire [7:0] ps2_key_data;
	wire ps2_key_pressed;
	wire [7:0] ps2_out;
	wire DLY_RST;
	wire VGA_CTRL_CLK;
	wire AUD_CTRL_CLK;
	
	// MMIO interface wires
	wire [31:0] mmio_address;
	wire [31:0] mmio_writedata;
	wire [31:0] mmio_readdata;
	wire mmio_write;
	wire mmio_read;
	
	// Game state wires from MMIO
	wire [9:0] ball_x;
	wire [9:0] ball_y;
	wire [9:0] paddle_left_y;
	wire [9:0] paddle_right_y;
	wire [3:0] score_left;
	wire [3:0] score_right;

	
	///////////////////////////////////////////////////////////////
	// CLOCK
	///////////////////////////////////////////////////////////////
	pll div(CLOCK_50, inclock);
	assign clock = CLOCK_50;
	
	///////////////////////////////////////////////////////////////
	// PROCESSOR WITH MMIO SUPPORT
	///////////////////////////////////////////////////////////////
	processor myprocessor(
		.clock(clock),
		.reset(~resetn),
		.dmem_data_in(debug_data_in),
		.dmem_address(debug_addr),
		// MMIO interface
		.mmio_address(mmio_address),
		.mmio_writedata(mmio_writedata),
		.mmio_readdata(mmio_readdata),
		.mmio_write(mmio_write),
		.mmio_read(mmio_read)
	);
	
	///////////////////////////////////////////////////////////////
	// PS2 KEYBOARD CONTROLLER
	///////////////////////////////////////////////////////////////
	PS2_Interface myps2(clock, resetn, ps2_clock, ps2_data, ps2_key_data, ps2_key_pressed, ps2_out);
	
	///////////////////////////////////////////////////////////////
	// LCD CONTROLLER
	///////////////////////////////////////////////////////////////
	lcd mylcd(clock, ~resetn, 1'b1, ps2_out, lcd_data, lcd_rw, lcd_en, lcd_rs, lcd_on, lcd_blon);
	
	///////////////////////////////////////////////////////////////
	// MMIO PONG MODULE
	///////////////////////////////////////////////////////////////
	mmio_pong pong_mmio(
		.clk(clock),
		.resetn(resetn),
		
		// CPU bus interface
		.cpu_address(mmio_address),
		.cpu_writedata(mmio_writedata),
		.cpu_readdata(mmio_readdata),
		.cpu_write(mmio_write),
		.cpu_read(mmio_read),
		
		// Game state outputs (to VGA)
		.ball_x(ball_x),
		.ball_y(ball_y),
		.paddle_left_y(paddle_left_y),
		.paddle_right_y(paddle_right_y),
		.score_left(score_left),       // ✅ 新增
		.score_right(score_right),     // ✅ 新增
		
		// PS2 inputs
		.ps2_key_pressed(ps2_key_pressed),
		.ps2_out(ps2_out)
	);
	
	///////////////////////////////////////////////////////////////
	// SEVEN SEGMENT DISPLAYS (PS2 debugging)
	///////////////////////////////////////////////////////////////
	Hexadecimal_To_Seven_Segment hex1(ps2_out[3:0], seg1);
	Hexadecimal_To_Seven_Segment hex2(ps2_out[7:4], seg2);
	Hexadecimal_To_Seven_Segment hex3(4'b0, seg3);
	Hexadecimal_To_Seven_Segment hex4(4'b0, seg4);
	Hexadecimal_To_Seven_Segment hex5(4'b0, seg5);
	Hexadecimal_To_Seven_Segment hex6(4'b0, seg6);
	Hexadecimal_To_Seven_Segment hex7(4'b0, seg7);
	Hexadecimal_To_Seven_Segment hex8(4'b0, seg8);
	
	///////////////////////////////////////////////////////////////
	// LEDs (debugging)
	///////////////////////////////////////////////////////////////
	assign leds = {4'b0, mmio_write, mmio_read, ps2_key_pressed, ps2_out[0]};
	
	///////////////////////////////////////////////////////////////
	// VGA SYSTEM
	///////////////////////////////////////////////////////////////
	Reset_Delay r0(.iCLK(CLOCK_50), .oRESET(DLY_RST));
	
	VGA_Audio_PLL p1(.areset(~DLY_RST), .inclk0(CLOCK_50), .c0(VGA_CTRL_CLK), .c1(AUD_CTRL_CLK), .c2(VGA_CLK));
	
	vga_controller vga_ins(
		.iRST_n(DLY_RST),
		.iVGA_CLK(VGA_CLK),
		.paddle_left_y(paddle_left_y),
		.paddle_right_y(paddle_right_y),
		.ball_x(ball_x),
		.ball_y(ball_y),
		.score_left(score_left),      // You can add scores to MMIO if needed
		.score_right(score_right),
		.game_over(game_over),
		.oBLANK_n(VGA_BLANK),
		.oHS(VGA_HS),
		.oVS(VGA_VS),
		.b_data(VGA_B),
		.g_data(VGA_G),
		.r_data(VGA_R)
	);
	
endmodule