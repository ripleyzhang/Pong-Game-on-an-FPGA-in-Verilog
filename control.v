module ctrl_unit(opcode, ALUopcode, overflow, Rwe, Rtar, Rwd, ALUinB, ALUopctrl, Ovfctrl,  
	              DMwe, BltOP, BneOP, BexOP, JOP, JrOP, JalOP, SetxOP);
	
	input overflow;                                       
	input [4:0] opcode, ALUopcode;                        
	
	output Rwe, Rtar, Rwd;                               
	output ALUinB;                                         
	output DMwe;                                          
	output BltOP, BneOP, BexOP, JOP, JrOP, JalOP, SetxOP; 
	output [1:0] Ovfctrl;                                      
	output [4:0] ALUopctrl;                               
	

	wire arithOP, arithiOP, swOP, lwOP;                   
	wire addOP, subOP, addiOP;                            
	assign arithOP  = (~opcode[4]) & (~opcode[3]) & (~opcode[2]) & (~opcode[1]) & (~opcode[0]); 
	assign arithiOP = (~opcode[4]) & (~opcode[3]) & ( opcode[2]) & (~opcode[1]) & ( opcode[0]); 
	assign swOP     = (~opcode[4]) & (~opcode[3]) & ( opcode[2]) & ( opcode[1]) & ( opcode[0]); 
	assign lwOP     = (~opcode[4]) & ( opcode[3]) & (~opcode[2]) & (~opcode[1]) & (~opcode[0]); 
	assign JOP      = (~opcode[4]) & (~opcode[3]) & (~opcode[2]) & (~opcode[1]) & ( opcode[0]); 
	assign JrOP     = (~opcode[4]) & (~opcode[3]) & ( opcode[2]) & (~opcode[1]) & (~opcode[0]); 
	assign JalOP    = (~opcode[4]) & (~opcode[3]) & (~opcode[2]) & ( opcode[1]) & ( opcode[0]); 
	assign BneOP    = (~opcode[4]) & (~opcode[3]) & (~opcode[2]) & ( opcode[1]) & (~opcode[0]);
	assign BltOP    = (~opcode[4]) & (~opcode[3]) & ( opcode[2]) & ( opcode[1]) & (~opcode[0]); 
	assign BexOP    = ( opcode[4]) & (~opcode[3]) & ( opcode[2]) & ( opcode[1]) & (~opcode[0]);
	assign SetxOP   = ( opcode[4]) & (~opcode[3]) & ( opcode[2]) & (~opcode[1]) & ( opcode[0]); 
	assign Rwe    = arithOP | arithiOP | lwOP | JalOP | SetxOP;  
	assign Rtar   = swOP | JrOP | BltOP | BneOP;                 
	assign Rwd    = lwOP;                                        
	assign DMwe   = swOP;                                        
	assign ALUinB = arithiOP | lwOP | swOP;                      
	assign addOP  = arithOP  & (~ALUopcode[4]) & (~ALUopcode[3]) & (~ALUopcode[2]) & (~ALUopcode[1]) & (~ALUopcode[0]);
	assign subOP  = arithOP  & (~ALUopcode[4]) & (~ALUopcode[3]) & (~ALUopcode[2]) & (~ALUopcode[1]) & ( ALUopcode[0]); 
	assign addiOP = arithiOP;
	assign ALUopctrl = (addiOP | addOP | swOP | lwOP) ? 5'd0 : (subOP ? 5'd1 : ALUopcode);
	assign Ovfctrl = {overflow & (addiOP | subOP), overflow & (addOP | subOP)};
	
endmodule