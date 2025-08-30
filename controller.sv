module controller(input logic			 clk,
						input logic			 reset,
						input logic [6:0]  op,
						input logic [2:0]  funct3,
						input logic	[6:0] funct7, //exam code
						input logic			 zero,
						
						output logic [1:0] immsrc,
						output logic [1:0]  lusrca, alusrcb,
						output logic [1:0] resultsrc,
						output logic		 adrsrc,
						output logic [2:0] alucontrol,
						output logic		 irwrite, pcwrite,
						output logic MysterySrc //exam code
						output logic		 regwrite, memwrite);
						
		logic 		pcupdate, branch;
		logic [1:0] aluop;
		logic funct7b5; // exam code
		assign funct7b5 = funct7[5];
		//call mainFSM module
		mainFSM mainfsm(clk, reset, funct7, op, pcupdate, branch, regwrite, memwrite, irwrite, resultsrc, alusrca, alusrcb, adrsrc, aluop);
		//call aludec module
		aludec  aludec(aluop, op[5], funct7b5, funct3, alucontrol);
		//call instrdec module
		instrdec instrdec(op, immsrc);
		
		assign pcwrite = ((zero & branch) | pcupdate);
		assign MysterySrc = (aluop[1] & aluop[0];) //exam code
endmodule

module mainFSM(input  logic    	 clk,
					input  logic	    reset,
					input logic [6:0] funct7, //exam code
					input  logic [6:0] op,
					
					output logic		 pcupdate,
					output logic		 branch,
					output logic		 regwrite, memwrite,
					output logic		 irwrite,
					output logic [1:0] resultsrc,
					output logic [1:0] alusrca, alusrcb,
					output logic		 adrsrc,
					output logic [1:0] aluop);

	typedef enum logic [3:0] {S0, S1, S2, S3, S4, S5, S6, S7, S8, S9, S10, S11} statetype;
	statetype state, nextstate;

	// state register
	always_ff @(posedge clk, posedge reset)
		if (reset) state <= S0; // reset to fetch
		else state <= nextstate;
	
	// next state logic
	always_comb
		casez (state)
			S0:		nextstate  = S1; //Decode <- Fetch	
			S1:	casez(op)
						7'b0000011:													   nextstate = S2;  //MemAdr <- Decode    lw
						7'b0100011:													   nextstate = S2;  //MemAdr <- Decode    sw
						7'b0010011:									 					nextstate = S8;  //Executel <- Decode  I-type ALU
						7'b1101111:										 				nextstate = S9;  //JAL <- Decode       jal
						7'b1100011:											 			nextstate = S10; //BEQ <- Decode       beq
						7'b0110011: casez(funct7)
										7'b0010100:										nextstate = S11; //exam code
										default:										nextstate = S6; //exam code		
									endcase				
						default:															nextstate = state;
					endcase
			S2:	casez(op)
						7'b0000011:														nextstate = S3;  //MemWrite <- MemAdr  lw
						7'b0100011:		          		 							nextstate = S5;  //MemRead <- MemAdr   sw
						default:															nextstate = state;
					endcase
			S3:		nextstate   = S4; //MemWB <- MemRead
			S4:		nextstate   = S0; //Fetch <- MemWB
			S5:		nextstate   = S0; //Fetch <- Memwrite
			S6:		nextstate   = S7; //ALUWB <- ExecuteR
			S7:		nextstate   = S0; //Fetch <- ALUWB
			S8:		nextstate   = S7; //ALUWB <- Executel
			S9:		nextstate   = S7; //ALUWB <- JAL
			S10:		nextstate   = S0; //Fetch <- BEQ
			S11: 	nextstate	= S7; //Exam code ALUWB <- ExecuteB
			default: nextstate   = state;
		endcase
		
		//state logic
	always_comb
		case (state)
			S0:		begin //Fetch
						alusrca   = 2'b00;
						alusrcb   = 2'b10;
						resultsrc = 2'b10;
						adrsrc    = 1'b0;
						irwrite   = 1'b1;
						regwrite	 = 1'b0;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b1;				
						branch	 = 1'b0;
						aluop     = 2'b00;
						end
			S1:		begin //Decode
						alusrca   = 2'b01;
						alusrcb   = 2'b01;
						resultsrc = 2'b00;
						adrsrc    = 1'b0;
						irwrite   = 1'b0;
						regwrite	 = 1'b0;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b0;				
						branch	 = 1'b0;
						aluop     = 2'b00;
						end
			S2:		begin //MemAdr
						alusrca   = 2'b10;
						alusrcb   = 2'b01;
						resultsrc = 2'b00;
						adrsrc    = 1'b0;
						irwrite   = 1'b0;
						regwrite	 = 1'b0;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b0;				
						branch	 = 1'b0;
						aluop     = 2'b00;
						end
			S3:		begin //MemRead
						alusrca   = 2'b00;
						alusrcb   = 2'b00;
						resultsrc = 2'b00;
						adrsrc    = 1'b1;
						irwrite   = 1'b0;
						regwrite	 = 1'b0;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b0;				
						branch	 = 1'b0;
						aluop     = 2'b00;
						end
			S4:		begin //MemWB
						alusrca   = 2'b00;
						alusrcb   = 2'b00;
						resultsrc = 2'b01;
						adrsrc    = 1'b0;
						irwrite   = 1'b0;
						regwrite	 = 1'b1;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b0;				
						branch	 = 1'b0;
						aluop     = 2'b00;
						end
			S5:		begin //MemWrite
						alusrca   = 2'b00;
						alusrcb   = 2'b00;
						resultsrc = 2'b00;
						adrsrc    = 1'b1;
						irwrite   = 1'b0;
						regwrite	 = 1'b0;
						memwrite  = 1'b1;
						
						pcupdate  = 1'b0;				
						branch	 = 1'b0;
						aluop     = 2'b00;
						end
			S6:		begin //ExecuteR
						alusrca   = 2'b10;
						alusrcb   = 2'b00;
						resultsrc = 2'b00;
						adrsrc    = 1'b0;
						irwrite   = 1'b0;
						regwrite	 = 1'b0;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b0;				
						branch	 = 1'b0;
						aluop     = 2'b10;
						end
			S7:		begin //ALUWB
						alusrca   = 2'b00;
						alusrcb   = 2'b00;
						resultsrc = 2'b00;
						adrsrc    = 1'b0;
						irwrite   = 1'b0;
						regwrite	 = 1'b1;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b0;				
						branch	 = 1'b0;
						aluop     = 2'b00;
						end
			S8:		begin //Executel
						alusrca   = 2'b10;
						alusrcb   = 2'b01;
						resultsrc = 2'b00;
						adrsrc    = 1'b0;
						irwrite   = 1'b0;
						regwrite	 = 1'b0;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b0;				
						branch	 = 1'b0;
						aluop     = 2'b10;
						end
			S9:		begin //JAL
						alusrca   = 2'b01;
						alusrcb   = 2'b10;
						resultsrc = 2'b00;
						adrsrc    = 1'b0;
						irwrite   = 1'b0;
						regwrite	 = 1'b0;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b1;				
						branch	 = 1'b0;
						aluop     = 2'b00;
						end
			S10:		begin //BEQ
						alusrca   = 2'b10;
						alusrcb   = 2'b00;
						resultsrc = 2'b00;
						adrsrc    = 1'b0;
						irwrite   = 1'b0;
						regwrite	 = 1'b0;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b0;				
						branch	 = 1'b1;
						aluop     = 2'b01;
						end
			S11:		begin //Exam bset instruction
						alusrca   = 2'b10;
						alusrcb   = 2'b00;
						resultsrc = 2'b00;
						adrsrc    = 1'b0;
						irwrite   = 1'b0;
						regwrite	 = 1'b0;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b0;				
						branch	 = 1'b0;
						aluop     = 2'b11;
						end
			default: begin
						alusrca   = 2'b00;
						alusrcb   = 2'b00;
						resultsrc = 2'b00;
						adrsrc    = 1'b0;
						irwrite   = 1'b0;
						regwrite	 = 1'b0;
						memwrite  = 1'b0;
						
						pcupdate  = 1'b0;				
						branch	 = 1'b0;
						aluop     = 2'b00;
						end
		endcase
endmodule

module aludec(input  logic [1:0]		aluop,
				  input  logic 			op5, funct7b5, 
				  input 	logic [2:0]    funct3,
				  output logic [2:0] 	alucontrol);
				  
	assign a = aluop[1];
	assign b = aluop[0];
	assign f = op5;
	assign g = funct7b5;
	assign c = funct3[2];
	assign d = funct3[1];
	assign e = funct3[0];
	
	logic n0, n1, n2, n3, n4, n5, n6, n7, n8;

	logic n9, n10, n11; //exam code
	
	not x0(n0, a);
	not x1(n1, b);
	not x2(n2, c);
	not x3(n3, d);
	not x4(n4, e);
	not x5(n5, f);
	
	and a5(n10, a, b, n2, n3, n4, n5,g); //exam code only true if bset 

	and a0(n11, a, n1, n2, d, n4); //exam replace n11 with outx to revert
	or o1(outx, n11, n10); //exam code

	and a1(outy, a, n1, c, d);
	or o1()
	
	and a2(n6, n0, b);
	and a3(n7, a, n1, n2, n3, n4, f, g);
	and a4(n8, a, n1, d, n4);
	
	or o0(n9, n6, n7, n8); //exam replace n9 with outz to revert
	or o2(outz, n9, n10); //exam code

	assign alucontrol[2] = outx;
	assign alucontrol[1] = outy;
	assign alucontrol[0] = outz;
	
endmodule

module instrdec(input  logic [6:0] op,
					 output logic [1:0] immsrc);
	always_comb
		case(op)
			7'b0110011:		immsrc = 2'b00;
			7'b0010011:		immsrc = 2'b00;
			7'b0000011:		immsrc = 2'b00;
			7'b0100011:		immsrc = 2'b01;
			7'b1100011:		immsrc = 2'b10;
			7'b1101111:		immsrc = 2'b11;
			default:       immsrc = 2'b00;
		endcase
endmodule