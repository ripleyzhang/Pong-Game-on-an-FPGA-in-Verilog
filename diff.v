module dffe_ref(q, d, clk, en, clr);

   input clk, en, clr;
	input [31:0] d;

   output reg [31:0] q;
   initial
   begin
       q = 32'h00000000;
   end

   always @(posedge clk or posedge clr) 
	begin

      if (clr) 
			q <= 32'h00000000;

		else if (en) 
			q <= d;

		else
			q <= q;
   end
endmodule
