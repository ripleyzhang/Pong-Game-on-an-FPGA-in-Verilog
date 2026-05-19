module PS2_Interface(inclock, resetn, ps2_clock, ps2_data, ps2_key_data, ps2_key_pressed, last_data_received);

	input 			inclock, resetn;
	inout 			ps2_clock, ps2_data;
	output 			ps2_key_pressed;
	output 	[7:0] 	ps2_key_data;
	output 	[7:0] 	last_data_received;

	// Internal Registers
	// reg			[7:0]	last_data_received;	
	reg 			[7:0] last_data;
	reg 			[7:0] ascii_out;
	
	always @(posedge inclock)
	begin
		if (resetn == 1'b0)
			//last_data_received <= 8'h00;
			last_data <= 8'h00;
		else if (ps2_key_pressed == 1'b1)
			//last_data_received <= ps2_key_data;
			last_data <= ps2_key_data;
	end
	
	always @(*) begin
		//case (last_data_received)
		case (last_data)
			8'h15: ascii_out = 8'h51; // Q
			8'h1D: ascii_out = 8'h57; // W
			8'h1C: ascii_out = 8'h41; // A
			8'h1B: ascii_out = 8'h53; // S
			// default: ascii_out = last_data_received;
			default: ascii_out = last_data;
		endcase
	end
			
	
	PS2_Controller PS2 (.CLOCK_50 			(inclock),
						.reset 				(~resetn),
						.PS2_CLK			(ps2_clock),
						.PS2_DAT			(ps2_data),		
						.received_data		(ps2_key_data),
						.received_data_en	(ps2_key_pressed)
						);
	
	assign last_data_received = ascii_out;

endmodule
