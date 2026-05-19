 module mmio_pong(
    input  wire        clk,
    input  wire        resetn,
    input  wire [31:0] cpu_address,
    input  wire [31:0] cpu_writedata,
    output reg  [31:0] cpu_readdata,
    input  wire        cpu_write,
    input  wire        cpu_read,
    input  wire [7:0]  ps2_out,
    input  wire        ps2_key_pressed,
    output reg [9:0]   ball_x,
    output reg [9:0]   ball_y,
    output reg [9:0]   paddle_left_y,
    output reg [9:0]   paddle_right_y,
    output reg [3:0]   score_left,
    output reg [3:0]   score_right,
    output reg         game_active
);

parameter PADDLE_STEP   = 10'd20;
parameter BALL_SIZE     = 10'd8;
parameter PADDLE_H      = 10'd60;
parameter SCREEN_WIDTH  = 10'd640;
parameter SCREEN_HEIGHT = 10'd480;
parameter PADDLE_LEFT_X = 10'd20;
parameter PADDLE_W = 10'd10;
parameter PADDLE_RIGHT_X = 10'd620;


// 速度（保持你原来的 4-bit signed）
reg signed [3:0] ball_dx, ball_dy;

// 键盘辅助
reg [7:0] last_ps2_out;

// 给 CPU 用的“球出界事件”
reg game_reset_pending;
reg ball_out_of_bounds;

// 帧计数：约 60 FPS
reg [19:0] frame_counter;
parameter FRAME_RATE = 20'd833333;
wire frame_tick = (frame_counter == FRAME_RATE);

//// 这里是“下一帧位置”的寄存器（只在球逻辑 always 中用）
//reg signed [9:0] next_x;
//reg signed [9:0] next_y;

// ---------------------------------------------------------
// CPU 读：组合逻辑多路复用
// ---------------------------------------------------------
always @(*) begin
    case (cpu_address)
        32'hFFFF0000: cpu_readdata = {22'd0, ball_x};
        32'hFFFF0004: cpu_readdata = {22'd0, ball_y};
        32'hFFFF0008: cpu_readdata = {22'd0, paddle_left_y};
        32'hFFFF000C: cpu_readdata = {22'd0, paddle_right_y};
        32'hFFFF0010: cpu_readdata = {28'd0, score_left};
        32'hFFFF0014: cpu_readdata = {28'd0, score_right};
        32'hFFFF0018: cpu_readdata = {31'd0, game_active};
        32'hFFFF001C: cpu_readdata = {31'd0, game_reset_pending};
        default:      cpu_readdata = 32'd0;
    endcase
end

// ---------------------------------------------------------
// 帧计数器
// ---------------------------------------------------------
always @(posedge clk or negedge resetn) begin
    if (!resetn)
        frame_counter <= 20'd0;
    else if (frame_counter >= FRAME_RATE)
        frame_counter <= 20'd0;
    else
        frame_counter <= frame_counter + 20'd1;
end

// ---------------------------------------------------------
// 键盘控制挡板（不再在这里动 game_active）
// ---------------------------------------------------------
always @(posedge clk or negedge resetn) begin
    if (!resetn) begin
        paddle_left_y      <= 10'd200;
        paddle_right_y     <= 10'd200;
        last_ps2_out       <= 8'h00;
    end else begin
        // 简单“变化沿”过滤：只要扫描码变化且非 0 就处理一次
        if (ps2_out != last_ps2_out && ps2_out != 8'h00) begin
            // 左挡板：S(0x53) 上 / W(0x57) 下（按你原来的键位）
            if (ps2_out == 8'h57) begin
                // S: 向上移动
                if (paddle_left_y > PADDLE_STEP)
                    paddle_left_y <= paddle_left_y - PADDLE_STEP;
                else
                    paddle_left_y <= 10'd0;
            end else if (ps2_out == 8'h53) begin
                // W: 向下移动
                if (paddle_left_y < SCREEN_HEIGHT - PADDLE_H - PADDLE_STEP)
                    paddle_left_y <= paddle_left_y + PADDLE_STEP;
                else
                    paddle_left_y <= SCREEN_HEIGHT - PADDLE_H;
            end
            // 右挡板：方向键上 0x75，下 0x72
            else if (ps2_out == 8'h75) begin
                if (paddle_right_y > PADDLE_STEP)
                    paddle_right_y <= paddle_right_y - PADDLE_STEP;
                else
                    paddle_right_y <= 10'd0;
            end else if (ps2_out == 8'h72) begin
                if (paddle_right_y < SCREEN_HEIGHT - PADDLE_H - PADDLE_STEP)
                    paddle_right_y <= paddle_right_y + PADDLE_STEP;
                else
                    paddle_right_y <= SCREEN_HEIGHT - PADDLE_H;
            end
        end

        last_ps2_out <= ps2_out;
    end
end

reg prev_p, prev_r;
wire pause_key = (ps2_out == 8'h4D); // P
wire reset_key = (ps2_out == 8'h2D); // R


wire signed [10:0] next_x = $signed({1'b0, ball_x}) + ball_dx;

wire signed [10:0] next_y = $signed({1'b0, ball_y}) + ball_dy;

// ==========================================================
// BALL MOVEMENT + SCORING + GAME OVER
// ==========================================================
reg last_frame_tick;
wire new_frame = frame_tick && !last_frame_tick;
always @(posedge clk) last_frame_tick <= frame_tick;

// 新信号：游戏结束状态
reg game_over;

always @(posedge clk or negedge resetn) begin
    if (!resetn) begin
        ball_x <= 10'd320;
        ball_y <= 10'd240;
        ball_dx <= 4'sd2;
        ball_dy <= 4'sd2;
        score_left  <= 4'd0;
        score_right <= 4'd0;
        ball_out_of_bounds <= 1'b0;
        game_over <= 1'b0;
        prev_r <= 1'b0;
    end else begin
        // --- 按 R 键重启游戏 ---
        if (reset_key && !prev_r) begin
            ball_x <= 10'd320;
            ball_y <= 10'd240;
            ball_dx <= 4'sd2;
            ball_dy <= 4'sd2;
            score_left  <= 4'd0;
            score_right <= 4'd0;
            ball_out_of_bounds <= 1'b0;
            game_over <= 1'b0;
           // game_active <= 1'b0; // 停止等待重新开始
        end
        prev_r <= reset_key;

        // --- 游戏运行逻辑（仅当活动且未结束）---
        if (new_frame && game_active && !game_over) begin
            ball_out_of_bounds <= 1'b0;

            // 碰上下边界
            if (next_y <= 8 || next_y >= SCREEN_HEIGHT - BALL_SIZE)
                ball_dy <= -ball_dy;

            // 碰左挡板
            if (next_x <= PADDLE_LEFT_X + PADDLE_W + 2 &&
                next_x + BALL_SIZE >= PADDLE_LEFT_X - 2 &&
                next_y + BALL_SIZE >= paddle_left_y &&
                next_y <= paddle_left_y + PADDLE_H)
                ball_dx <= -ball_dx;

            // 碰右挡板
            if (next_x + BALL_SIZE >= PADDLE_RIGHT_X - 2 &&
                next_x <= PADDLE_RIGHT_X + PADDLE_W + 2 &&
                next_y + BALL_SIZE >= paddle_right_y &&
                next_y <= paddle_right_y + PADDLE_H)
                ball_dx <= -ball_dx;

            // 出界检测
            if (ball_x <= 10'd0) begin
                score_right <= score_right + 4'd1;
                ball_x <= 10'd320;
                ball_y <= 10'd240;
                ball_dx <= 4'sd2;
                ball_dy <= 4'sd2;
                ball_out_of_bounds <= 1'b1;
            end else if (ball_x >= SCREEN_WIDTH - BALL_SIZE) begin
                score_left <= score_left + 4'd1;
                ball_x <= 10'd320;
                ball_y <= 10'd240;
                ball_dx <= -4'sd2;
                ball_dy <= 4'sd2;
                ball_out_of_bounds <= 1'b1;
            end else begin
                ball_x <= next_x;
                ball_y <= next_y;
            end

            // --- 检查是否胜利（得10分）---
            if (score_left > 4'd9 || score_right > 4'd9) begin
                // 停止游戏并进入Game Over
                game_over <= 1'b1;
                // game_active <= 1'b0;
            end
        end
    end
end



always @(posedge clk or negedge resetn) begin
    if (!resetn) begin
        game_active <= 1'b0;
        prev_p <= 1'b0;
    end else begin
	 
	 // ------------------------------------------------------
        // 最高优先级：Game Over 时强制关闭 game_active
        // ------------------------------------------------------
        if (game_over) begin
            game_active <= 1'b0; 
        end

        // CPU 控制 game_active
        if (cpu_write && cpu_address == 32'hFFFF0018)
            game_active <= cpu_writedata[0];

        // 空格启动游戏
        if (ps2_out == 8'h29)
            game_active <= 1'b1;

        // P 键暂停 / 恢复
        if (pause_key && !prev_p)
            game_active <= ~game_active;
        prev_p <= pause_key;


        // CPU 可清除 pending
        if (cpu_write && cpu_address == 32'hFFFF001C && cpu_writedata[0] == 0)
            game_reset_pending <= 1'b0;
    end
end


endmodule
