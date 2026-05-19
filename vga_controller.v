module vga_controller(iRST_n,
                      iVGA_CLK,
                      paddle_left_y,
                      paddle_right_y,
                      ball_x,
                      ball_y,
                      score_left,
                      score_right,
							 game_over,
                      oBLANK_n,
                      oHS,
                      oVS,
                      b_data,
                      g_data,
                      r_data);

	
input iRST_n;
input iVGA_CLK;
input [9:0] paddle_left_y;
input [9:0] paddle_right_y;
input [9:0] ball_x;
input [9:0] ball_y;
input [3:0] score_left;
input [3:0] score_right;
input wire game_over;
output reg oBLANK_n;
output reg oHS;
output reg oVS;
output [7:0] b_data;
output [7:0] g_data;  
output [7:0] r_data;
                        
reg [18:0] ADDR;
reg [23:0] bgr_data;
wire VGA_CLK_n;
wire [7:0] index;
wire [23:0] bgr_data_raw;
wire cBLANK_n, cHS, cVS, rst;

assign rst = ~iRST_n;

video_sync_generator LTM_ins (.vga_clk(iVGA_CLK),
                              .reset(rst),
                              .blank_n(cBLANK_n),
                              .HS(cHS),
                              .VS(cVS));

// Address generator
always @(posedge iVGA_CLK, negedge iRST_n) begin
	if (!iRST_n)
		ADDR <= 19'd0;
	else if (cHS == 1'b0 && cVS == 1'b0)
		ADDR <= 19'd0;
	else if (cBLANK_n == 1'b1)
		ADDR <= ADDR + 1;
end

// INDEX addr
assign VGA_CLK_n = ~iVGA_CLK;
img_data img_data_inst (
	.address ( ADDR ),
	.clock ( VGA_CLK_n ),
	.q ( index )
);

// Color table output
img_index img_index_inst (
	.address ( index ),
	.clock ( iVGA_CLK ),
	.q ( bgr_data_raw)
);	

// Latch valid data at falling edge
always @(posedge VGA_CLK_n) 
	bgr_data <= bgr_data_raw;

///////////////////////////////////////////////////////////////
// X, Y COORDINATE GENERATION
///////////////////////////////////////////////////////////////
parameter H_ACTIVE = 640;
parameter V_ACTIVE = 480;

reg [9:0] x;
reg [9:0] y;

always @(posedge iVGA_CLK or negedge iRST_n) begin
	if (!iRST_n) begin
		x <= 10'd0;
		y <= 10'd0;
	end 
	else if (cHS == 1'b0 && cVS == 1'b0) begin
		x <= 10'd0;
		y <= 10'd0;
	end 
	else if (cBLANK_n == 1'b1) begin
		if (x == H_ACTIVE - 1) begin
			x <= 10'd0;
			if (y == V_ACTIVE - 1)
				y <= 10'd0;
			else
				y <= y + 10'd1;
		end 
		else begin
			x <= x + 10'd1;
		end
	end
end

///////////////////////////////////////////////////////////////
// GAME OBJECT PARAMETERS
///////////////////////////////////////////////////////////////
parameter PADDLE_W  = 10;
parameter PADDLE_H  = 60;
parameter BALL_SIZE = 8;

///////////////////////////////////////////////////////////////
// DIGIT FONT ROM (8x12 pixels for numbers 0-9)
///////////////////////////////////////////////////////////////
function [95:0] get_digit_pattern;
	input [3:0] digit;
	input [3:0] row;
	reg [7:0] line;
	begin
		case(digit)
			4'd0: case(row)
				4'd0:  line = 8'b01111110;
				4'd1:  line = 8'b11111111;
				4'd2:  line = 8'b11000011;
				4'd3:  line = 8'b11000011;
				4'd4:  line = 8'b11000011;
				4'd5:  line = 8'b11000011;
				4'd6:  line = 8'b11000011;
				4'd7:  line = 8'b11000011;
				4'd8:  line = 8'b11000011;
				4'd9:  line = 8'b11000011;
				4'd10: line = 8'b11111111;
				4'd11: line = 8'b01111110;
				default: line = 8'b00000000;
			endcase
			4'd1: case(row)
				4'd0:  line = 8'b00011000;
				4'd1:  line = 8'b00111000;
				4'd2:  line = 8'b01111000;
				4'd3:  line = 8'b11011000;
				4'd4:  line = 8'b00011000;
				4'd5:  line = 8'b00011000;
				4'd6:  line = 8'b00011000;
				4'd7:  line = 8'b00011000;
				4'd8:  line = 8'b00011000;
				4'd9:  line = 8'b00011000;
				4'd10: line = 8'b11111111;
				4'd11: line = 8'b11111111;
				default: line = 8'b00000000;
			endcase
			4'd2: case(row)
				4'd0:  line = 8'b01111110;
				4'd1:  line = 8'b11111111;
				4'd2:  line = 8'b11000011;
				4'd3:  line = 8'b00000011;
				4'd4:  line = 8'b00000111;
				4'd5:  line = 8'b00001110;
				4'd6:  line = 8'b00111100;
				4'd7:  line = 8'b01110000;
				4'd8:  line = 8'b11100000;
				4'd9:  line = 8'b11000000;
				4'd10: line = 8'b11111111;
				4'd11: line = 8'b11111111;
				default: line = 8'b00000000;
			endcase
			4'd3: case(row)
				4'd0:  line = 8'b01111110;
				4'd1:  line = 8'b11111111;
				4'd2:  line = 8'b11000011;
				4'd3:  line = 8'b00000011;
				4'd4:  line = 8'b00000111;
				4'd5:  line = 8'b00111110;
				4'd6:  line = 8'b00111110;
				4'd7:  line = 8'b00000111;
				4'd8:  line = 8'b00000011;
				4'd9:  line = 8'b11000011;
				4'd10: line = 8'b11111111;
				4'd11: line = 8'b01111110;
				default: line = 8'b00000000;
			endcase
			4'd4: case(row)
				4'd0:  line = 8'b00000110;
				4'd1:  line = 8'b00001110;
				4'd2:  line = 8'b00011110;
				4'd3:  line = 8'b00111110;
				4'd4:  line = 8'b01101110;
				4'd5:  line = 8'b11001110;
				4'd6:  line = 8'b11111111;
				4'd7:  line = 8'b11111111;
				4'd8:  line = 8'b00001110;
				4'd9:  line = 8'b00001110;
				4'd10: line = 8'b00001110;
				4'd11: line = 8'b00001110;
				default: line = 8'b00000000;
			endcase
			4'd5: case(row)
				4'd0:  line = 8'b11111111;
				4'd1:  line = 8'b11111111;
				4'd2:  line = 8'b11000000;
				4'd3:  line = 8'b11000000;
				4'd4:  line = 8'b11111110;
				4'd5:  line = 8'b11111111;
				4'd6:  line = 8'b00000011;
				4'd7:  line = 8'b00000011;
				4'd8:  line = 8'b00000011;
				4'd9:  line = 8'b11000011;
				4'd10: line = 8'b11111111;
				4'd11: line = 8'b01111110;
				default: line = 8'b00000000;
			endcase
			4'd6: case(row)
				4'd0:  line = 8'b01111110;
				4'd1:  line = 8'b11111111;
				4'd2:  line = 8'b11000011;
				4'd3:  line = 8'b11000000;
				4'd4:  line = 8'b11111110;
				4'd5:  line = 8'b11111111;
				4'd6:  line = 8'b11000011;
				4'd7:  line = 8'b11000011;
				4'd8:  line = 8'b11000011;
				4'd9:  line = 8'b11000011;
				4'd10: line = 8'b11111111;
				4'd11: line = 8'b01111110;
				default: line = 8'b00000000;
			endcase
			4'd7: case(row)
				4'd0:  line = 8'b11111111;
				4'd1:  line = 8'b11111111;
				4'd2:  line = 8'b00000011;
				4'd3:  line = 8'b00000110;
				4'd4:  line = 8'b00001100;
				4'd5:  line = 8'b00011000;
				4'd6:  line = 8'b00110000;
				4'd7:  line = 8'b00110000;
				4'd8:  line = 8'b00110000;
				4'd9:  line = 8'b00110000;
				4'd10: line = 8'b00110000;
				4'd11: line = 8'b00110000;
				default: line = 8'b00000000;
			endcase
			4'd8: case(row)
				4'd0:  line = 8'b01111110;
				4'd1:  line = 8'b11111111;
				4'd2:  line = 8'b11000011;
				4'd3:  line = 8'b11000011;
				4'd4:  line = 8'b11000011;
				4'd5:  line = 8'b01111110;
				4'd6:  line = 8'b01111110;
				4'd7:  line = 8'b11000011;
				4'd8:  line = 8'b11000011;
				4'd9:  line = 8'b11000011;
				4'd10: line = 8'b11111111;
				4'd11: line = 8'b01111110;
				default: line = 8'b00000000;
			endcase
			4'd9: case(row)
				4'd0:  line = 8'b01111110;
				4'd1:  line = 8'b11111111;
				4'd2:  line = 8'b11000011;
				4'd3:  line = 8'b11000011;
				4'd4:  line = 8'b11000011;
				4'd5:  line = 8'b11000011;
				4'd6:  line = 8'b11111111;
				4'd7:  line = 8'b01111111;
				4'd8:  line = 8'b00000011;
				4'd9:  line = 8'b11000011;
				4'd10: line = 8'b11111111;
				4'd11: line = 8'b01111110;
				default: line = 8'b00000000;
			endcase
			default: line = 8'b00000000;
		endcase
		get_digit_pattern = {88'b0, line};
	end
endfunction

///////////////////////////////////////////////////////////////
// SCORE DISPLAY LOGIC
///////////////////////////////////////////////////////////////
parameter SCORE_LEFT_X = 10'd240;   // Left score position
parameter SCORE_RIGHT_X = 10'd368;  // Right score position
parameter SCORE_Y = 10'd30;         // Top of screen
parameter DIGIT_WIDTH = 10'd8;
parameter DIGIT_HEIGHT = 10'd12;
parameter DIGIT_SCALE = 3;          // 3x scaling for larger digits

wire [9:0] score_digit_x = x / DIGIT_SCALE;
wire [9:0] score_digit_y = (y - SCORE_Y) / DIGIT_SCALE;

wire in_left_score_region = (x >= SCORE_LEFT_X) && 
                             (x < SCORE_LEFT_X + DIGIT_WIDTH * DIGIT_SCALE) &&
                             (y >= SCORE_Y) && 
                             (y < SCORE_Y + DIGIT_HEIGHT * DIGIT_SCALE);

wire in_right_score_region = (x >= SCORE_RIGHT_X) && 
                              (x < SCORE_RIGHT_X + DIGIT_WIDTH * DIGIT_SCALE) &&
                              (y >= SCORE_Y) && 
                              (y < SCORE_Y + DIGIT_HEIGHT * DIGIT_SCALE);

wire [3:0] left_row = score_digit_y[3:0];
wire [3:0] right_row = score_digit_y[3:0];
wire [2:0] left_col = (x - SCORE_LEFT_X) / DIGIT_SCALE;
wire [2:0] right_col = (x - SCORE_RIGHT_X) / DIGIT_SCALE;

wire [7:0] left_score_line = get_digit_pattern(score_left, left_row);
wire [7:0] right_score_line = get_digit_pattern(score_right, right_row);

wire left_score_pixel = in_left_score_region && left_score_line[7 - left_col];
wire right_score_pixel = in_right_score_region && right_score_line[7 - right_col];

///////////////////////////////////////////////////////////////
// REGION DETECTION
///////////////////////////////////////////////////////////////

// Middle line (dashed)
wire midline_region = (x == 10'd319 || x == 10'd320) && ((y[4:3] == 2'b00) || (y[4:3] == 2'b10));

// Left paddle
wire paddle_left_region =
	(x >= 10'd10 && x < 10'd10 + PADDLE_W) &&
	(y >= paddle_left_y && y < paddle_left_y + PADDLE_H);

// Right paddle
wire paddle_right_region =
	(x >= 10'd620 && x < 10'd620 + PADDLE_W) &&
	(y >= paddle_right_y && y < paddle_right_y + PADDLE_H);

// Ball
wire ball_region =
	(x >= ball_x && x < ball_x + BALL_SIZE) &&
	(y >= ball_y && y < ball_y + BALL_SIZE);

///////////////////////////////////////////////////////////////
// COLOR OUTPUT LOGIC
///////////////////////////////////////////////////////////////
reg [23:0] final_color;

always @(*) begin
    if (game_over) begin
        // ----------------------------
        // GAME OVER 屏幕
        // ----------------------------
        final_color = 24'h000000;  // 默认黑底

        // 红色大矩形背景 (中央区域)
        if (x > 150 && x < 490 && y > 180 && y < 300)
            final_color = 24'hAA0000;

        // 用简单“GAME OVER”像素字母显示 (白色)
        // G (左半)
        if ((x > 180 && x < 220) && (y > 200 && y < 280))
            final_color = 24'hFFFFFF;
        // A
        else if ((x > 230 && x < 270) && (y > 200 && y < 280))
            final_color = 24'hFFFFFF;
        // M
        else if ((x > 280 && x < 320) && (y > 200 && y < 280))
            final_color = 24'hFFFFFF;
        // E
        else if ((x > 330 && x < 370) && (y > 200 && y < 280))
            final_color = 24'hFFFFFF;
        // O
        else if ((x > 400 && x < 440) && (y > 200 && y < 280))
            final_color = 24'hFFFFFF;
        // V
        else if ((x > 450 && x < 490) && (y > 200 && y < 280))
            final_color = 24'hFFFFFF;
        // E (再写一遍)
        else if ((x > 500 && x < 540) && (y > 200 && y < 280))
            final_color = 24'hFFFFFF;
        // R
        else if ((x > 550 && x < 590) && (y > 200 && y < 280))
            final_color = 24'hFFFFFF;
    end else begin
        // ----------------------------
        // 正常游戏画面
        // ----------------------------
        final_color = bgr_data;

        // 中线（灰色）
        if (midline_region)
            final_color = 24'h808080;

        // 分数（白）
        if (left_score_pixel || right_score_pixel)
            final_color = 24'hFFFFFF;

        // 挡板（白）
        if (paddle_left_region || paddle_right_region)
            final_color = 24'hFFFFFF;

        // 球（白）
        if (ball_region)
            final_color = 24'hFFFFFF;
    end
end



assign b_data = final_color[23:16];
assign g_data = final_color[15:8];
assign r_data = final_color[7:0];

///////////////////////////////////////////////////////////////
// DELAY SYNC SIGNALS
///////////////////////////////////////////////////////////////
always @(negedge iVGA_CLK) begin
	oHS <= cHS;
	oVS <= cVS;
	oBLANK_n <= cBLANK_n;
end

endmodule