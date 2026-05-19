module pc_32bit (cur_instr, next_instr, clk, en, clr);

	input clk, en, clr;    
	input [31:0] next_instr;  
	output [31:0] cur_instr; 
	
	dffe_ref pc1 (cur_instr, next_instr, clk, en, clr);

endmodule