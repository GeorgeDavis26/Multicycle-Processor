///////////////////////////
//high level architecture//
///////////////////////////

module top(input  logic        clk, reset,
			  output logic [31:0] WriteData, Adr,
			  output logic 		 MemWrite);
			  
	//internal top level logic
	logic [31:0] ReadData;
	memory    	memory(clk, reset, MemWrite, Adr, WriteData, 
					  ReadData);
   processor 	processor(clk, reset, ReadData, 
					  MemWrite, Adr, WriteData);
endmodule

module processor(input  logic 		 clk, reset,
					  input  logic [31:0] ReadData,
					  output logic 		 MemWrite,
					  output logic [31:0] Adr, WriteData);
	//internal processor logic 
	logic [31:0] Instr;
	logic [2:0]  ALUControl;
	logic [1:0]  ResultSrc, ALUSrcB, ALUSrcA, ImmSrc;
	logic 		 zero;
  logic MysterySrc; //exam code
	datapath 	datapath(clk, reset, MysterySrc, PCWrite, AdrSrc, IRWrite, RegWrite, ResultSrc, ALUSrcB, ALUSrcA, ImmSrc, ALUControl, ReadData, 
					  zero, Instr, Adr, WriteData);

	logic       funct7; //exam code
	logic [2:0] funct3;
	logic [6:0] op;
	assign funct7 = Instr[31:25]; //exam code previously funct7b5
	assign funct3   = Instr[14:12];
	assign op       = Instr[6:0];

//Controller in controller.sv//
	controller	controller(clk, reset, op, funct3, funct7, zero,
             ImmSrc, ALUSrcA, ALUSrcB, ResultSrc, AdrSrc, ALUControl, IRWrite, PCWrite, MysterySrc, RegWrite, MemWrite);
endmodule

module memory(input logic 			 clk, reset,
				  input logic  		 WE,
				  input logic  [31:0] A, WD,
				  output logic [31:0] RD);
	//internal memory logic
	logic [31:0] RAM[63:0];
   //
	
	initial $readmemh("memfile.dat",RAM);

	assign RD = RAM[A[31:2]]; // word aligned
  
	always_ff @(posedge clk)
		if (WE) RAM[A[31:2]] <= WD;
endmodule

module datapath(input logic 		   clk, reset,
           input logic MysterySrc, //exam code
					 input logic 		   PCWrite, AdrSrc, IRWrite, RegWrite,
					 input logic  [1:0]  ResultSrc, ALUSrcB, ALUSrcA, ImmSrc,
					 input logic  [2:0]  ALUControl,
					 input logic  [31:0] ReadData,
					 output logic 			zero,
					 output logic [31:0] Instr, Adr, WriteData);
	//internal datapath logic
	logic [31:0] Result, PC, OldPC;
	logic [31:0] Data, A, RD1, RD2, ImmExt, SrcA, SrcB, ALUResult, ALUOut;
	//PC <- Result PC via flopenr
  flopenr flopenrA(clk, reset, PCWrite, Result, PC);
  
  //OldPC <- PC via flopenr
  flopenr flopenrB(clk, reset, IRWrite, PC, OldPC);

  //Adr <- PC ? Result via mux2
  mux2 mux2(PC, Result, AdrSrc, Adr);

  //Instr <- ReadData via flopenr 
  flopenr flopenrC(clk, reset, IRWrite, ReadData, Instr);
  
  //Data <- ReadData via flopr
  flopr   floprA(clk, reset, ReadData, Data);

  //RD1, RD2 <- Regwrite, Instr, Result
  regfile regfile(clk, RegWrite, Instr[19:15],  Instr[24:20], Instr[11:7], Result, RD1, RD2);

  //A <- RD1 via flopr
  flopr floprB(clk, reset, RD1, A);

  //WriteData <- RD2 via flopr
  flopr floprC(clk, reset, RD2, WriteData);

  //ImmExt <- Instr[31:7] via extend
  extend extend(Instr[31:7], ImmSrc, ImmExt);

  //SrcA <- PC ? OldPC ? A via mux3
  mux3 mux3A(PC, OldPC, A, ALUSrcA, SrcA);

  //exam code//
  logic [31:0] MysteryOut, WriteData2;
  //MysteryOut <- WriteData via mystery module
  mystery mystery(WriteData, MysteryOut);

  mux2 mux2B(WriteData, MysteryOut, MysterySrc, WriteData2)
  //end exam code

  //SrcB <- WriteData ? ImmExt ? 4 via mux3
  mux3 mux3B(WriteData2, ImmExt, 32'b00000000000000000000000000000100, ALUSrcB, SrcB);

  //ALUResult <- SrcA + SrcB via ALU
  alu alu(SrcA, SrcB, ALUControl, ALUResult, zero);

  //ALUOut <- ALUResult via flopr
  flopr floprD(clk, reset, ALUResult, ALUOut);

  //Result <- ALUOut ? Data ? ALUResult
  mux3 mux3C(ALUOut, Data, ALUResult, ResultSrc, Result);
endmodule

/*
module controller(input  logic 			clk, reset,
						input  logic         zero,
						input  logic  [31:0] Instr,
					   output logic 		   PCWrite, AdrSrc, IRWrite, RegWrite, MemWrite,
						output logic  [1:0]  ResultSrc, ALUSrcB, ALUSrcA, ImmSrc,
						output logic  [2:0]  ALUControl);
endmodule
*/

////////////////////////////
//lower level architecture//
////////////////////////////

module regfile(input  logic        clk, 
               input  logic        WE3, 
               input  logic [4:0]  A1, A2, A3, 
               input  logic [31:0] WD3, 
               output logic [31:0] RD1, RD2);

  logic [31:0] rf[31:0];

  // three ported register file
  // read two ports combinationally (A1/RD1, A2/RD2)
  // write third port on rising edge of clock (A3/WD3/WE3)
  // register 0 hardwired to 0

  always_ff @(posedge clk)
    if (WE3) rf[A3] <= WD3;	

  assign RD1 = (A1 != 0) ? rf[A1] : 0;
  assign RD2 = (A2 != 0) ? rf[A2] : 0;
endmodule

module extend(input  logic [31:7] Instr,
              input  logic [1:0]  ImmSrc,
              output logic [31:0] ImmExt);
 
  always_comb
    case(ImmSrc) 
               // I-type 
      2'b00:   ImmExt = {{20{Instr[31]}}, Instr[31:20]};  
               // S-type (Stores)
      2'b01:   ImmExt = {{20{Instr[31]}}, Instr[31:25], Instr[11:7]}; 
               // B-type (Branches)
      2'b10:   ImmExt = {{20{Instr[31]}}, Instr[7], Instr[30:25], Instr[11:8], 1'b0}; 
               // J-type (Jumps)
      2'b11:   ImmExt = {{12{Instr[31]}}, Instr[19:12], Instr[20], Instr[30:21], 1'b0}; 
      default: ImmExt = 32'bx; // undefined
    endcase             
endmodule

module alu(input  logic [31:0] a, b,
            input  logic [2:0]  alucontrol,
            output logic [31:0] result,
            output logic        zero); 

  logic [31:0] condinvb, sum;
  logic        sub;
  
  assign sub = (alucontrol[1:0] == 2'b01);
  assign condinvb = sub ? ~b : b; // for subtraction or slt
  assign sum = a + condinvb + sub;

  always_comb
    case (alucontrol)
      3'b000: result = sum;          // addition
      3'b001: result = sum;          // subtraction
      3'b010: result = a & b;        // and
      3'b011: result = a | b;        // or
      3'b101: result = sum[31];      // slt
      default: result = 0;
  endcase

  assign zero = (result == 32'b0);
endmodule

module flopenr(input  logic       clk,
               input  logic       reset,
               input  logic       en,
               input  logic [31:0] d,
               output logic [31:0] q);

// asynchronous reset
always_ff @(posedge clk, posedge reset)
  if (reset) q <= 4'b0;
  else if (en) q <= d;
endmodule

module flopr #(parameter WIDTH = 32)
              (input  logic             clk, reset,
               input  logic [WIDTH-1:0] d, 
               output logic [WIDTH-1:0] q);

  always_ff @(posedge clk, posedge reset)
    if (reset) q <= 0;
    else       q <= d;
endmodule

module mux2 #(parameter WIDTH = 32)
             (input  logic [WIDTH-1:0] d0, d1, 
              input  logic             s, 
              output logic [WIDTH-1:0] y);

  assign y = s ? d1 : d0; 
endmodule

module mux3 #(parameter WIDTH = 32)
             (input  logic [WIDTH-1:0] d0, d1, d2,
              input  logic [1:0]       s, 
              output logic [WIDTH-1:0] y);

  assign y = s[1] ? d2 : (s[0] ? d1 : d0); 
endmodule

//exam code

module mystery(input  logic [31:0] mysteryA
               output logic [31:0] mysteryY);
  assign mysteryY = 1 << mysteryA;
endmodule