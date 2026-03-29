/***********************************************************************************************/
/*********************************  MIPS 5-stage pipeline implementation ***********************/
/***********************************************************************************************/

module cpu(input clock, input reset);
 reg [31:0] PC; 
 reg [31:0] IFID_PCplus4;
 reg [31:0] IFID_instr;
 reg [31:0] IDEX_rdA, IDEX_rdB, IDEX_signExtend, IDEX_PCplus4;

 reg [4:0]  IDEX_instr_rt, IDEX_instr_rs, IDEX_instr_rd;                            
 reg        IDEX_RegDst, IDEX_ALUSrc;
 reg [1:0]  IDEX_ALUcntrl;
 reg        IDEX_BEQ, IDEX_BNE, IDEX_MemRead, IDEX_MemWrite; 
 reg        IDEX_MemToReg, IDEX_RegWrite;                
 reg [4:0]  EXMEM_RegWriteAddr, EXMEM_instr_rd; 
 reg [31:0] EXMEM_ALUOut, EXMEM_BranchTarget;
 reg        EXMEM_Zero, EXMEM_BEQ, EXMEM_BNE;
 reg [31:0] EXMEM_MemWriteData;
 reg        EXMEM_MemRead, EXMEM_MemWrite, EXMEM_RegWrite, EXMEM_MemToReg;
 reg [31:0] MEMWB_DMemOut;
 reg [4:0]  MEMWB_RegWriteAddr, MEMWB_instr_rd; 
 reg [31:0] MEMWB_ALUOut;
 reg        MEMWB_MemToReg, MEMWB_RegWrite;               
 reg [31:0]  ALUInA, EX_rdB;
 wire [25:0] jimm;
 wire [31:0] instr, ALUOut, rdA, rdB, ALUInB, signExtend, DMemOut, wRegData, PCIncr, EX_BranchTarget;
 wire Zero, RegDst, ShamtSig, MemRead, MemWrite, MemToReg, ALUSrc, RegWrite, BEQ, BNE, jump, StallSig, bubble_idex, PCSrc;
 wire [5:0] opcode, func;
 wire [4:0] instr_rs, instr_rt, instr_rd, shamt, RegWriteAddr;
 wire [3:0] ALUOp;
 wire [1:0] ALUcntrl, ForwardA, ForwardB;
 wire [15:0] imm;

 

/***************** Instruction Fetch Unit (IF)  ****************/
 always @(posedge clock or negedge reset)
  begin 
    if (reset == 1'b0)     
      PC <= -1;     
    else if (PC == -1)
      PC <= 0;
    else if (StallSig)
      //PC <= (PCSrc) ? (EXMEM_BranchTarget) : ((jump == 1'b0) ? (PC + 4) : ((jsignExtend << 2) + PC + 4));
      PC <= (PCSrc) ? (EXMEM_BranchTarget) : ((jump == 1'b0) ? (PC + 4) : ({PC[31:28] , jimm}  << 2));
      else
      PC <= PC;
  end
  
  // IFID pipeline register
 always @(posedge clock or negedge reset)
  begin 
    if (reset == 1'b0)     
      begin
       IFID_PCplus4 <= 32'b0;    
       IFID_instr <= 32'b0;
    end 
    else if (StallSig)
      begin
       IFID_PCplus4 <= (bubble_idex || jump) ? 32'd0 : (PC + 32'd4);
       IFID_instr <= (bubble_idex || jump) ? 32'd0 : instr;
    end
    else
      begin
        IFID_PCplus4 <= (bubble_idex) ? 32'd0 : IFID_PCplus4;
        IFID_instr <= (bubble_idex) ? 32'd0 : IFID_instr;
      end
  end
  
// TO FILL IN: Instantiate the Instruction Memory here 
Memory cpu_IMem (.clock(clock), .reset(reset), .ren(1'b1), .wen(1'b0), .addr((PC >> 2)), .din(32'hx), .dout(instr));

/***************** Instruction Decode Unit (ID)  ****************/
assign opcode = (bubble_idex) ? 5'd0 : IFID_instr[31:26];
assign func = (bubble_idex) ? 5'b00000 : IFID_instr[5:0];
assign instr_rs = (bubble_idex) ? 5'b00000 : IFID_instr[25:21];
assign instr_rt = (bubble_idex) ? 5'b00000 : IFID_instr[20:16];
assign instr_rd = (bubble_idex) ? 5'b00000 : IFID_instr[15:11];
assign shamt = (bubble_idex) ? 5'b00000 : IFID_instr[10:6];
assign imm = (bubble_idex) ? 16'd0 : IFID_instr[15:0];
assign signExtend ={{16{imm[15]}}, imm};
assign jimm = (bubble_idex) ? 26'd0 : IFID_instr[25:0];

// Register file
RegFile cpu_regs(clock, reset, instr_rs, instr_rt, MEMWB_RegWriteAddr, MEMWB_RegWrite, wRegData, rdA, rdB);

  // IDEX pipeline register
 always @(posedge clock or negedge reset)
  begin 
    if (reset == 1'b0)
      begin
       IDEX_rdA <= 32'b0;    
       IDEX_rdB <= 32'b0;
       IDEX_signExtend <= 32'b0;
       IDEX_instr_rd <= 5'b0;
       IDEX_instr_rs <= 5'b0;
       IDEX_instr_rt <= 5'b0;
       IDEX_RegDst <= 1'b0;
       IDEX_ALUcntrl <= 2'b0;
       IDEX_ALUSrc <= 1'b0;
       IDEX_BEQ <= 1'b0;
       IDEX_BNE <= 1'b0;
       IDEX_MemRead <= 1'b0;
       IDEX_MemWrite <= 1'b0;
       IDEX_MemToReg <= 1'b0;                  
       IDEX_RegWrite <= 1'b0;
    end 
    else 
      begin
       IDEX_rdA <= (bubble_idex) ? 32'd0 : ((ShamtSig == 1'b1) ? {{28{shamt[4]}}, shamt} : (rdA));
       IDEX_rdB <= (bubble_idex) ? 32'd0 : rdB;
       IDEX_signExtend <= (bubble_idex) ? 32'd0 : signExtend;
       IDEX_instr_rd <= (bubble_idex) ? (5'b00000) : (instr_rd);
       IDEX_instr_rs <= (bubble_idex) ? (5'b00000) : (instr_rs);
       IDEX_instr_rt <= (bubble_idex) ? (5'b00000) : (instr_rt);
       IDEX_PCplus4 <= (bubble_idex) ? 32'd0 : IFID_PCplus4;
       IDEX_RegDst <= (StallSig && ~bubble_idex) ? RegDst : 1'b0;
       IDEX_ALUcntrl <= (StallSig && ~bubble_idex) ? ALUcntrl : 1'b0;
       IDEX_ALUSrc <= (StallSig && ~bubble_idex) ? ALUSrc : 1'b0;
       IDEX_BEQ <= (StallSig && ~bubble_idex) ? BEQ : 1'b0;
       IDEX_BNE <= (StallSig && ~bubble_idex) ? BNE : 1'b0;
       IDEX_MemRead <= (StallSig && ~bubble_idex) ? MemRead : 1'b0;
       IDEX_MemWrite <= (StallSig && ~bubble_idex) ? MemWrite : 1'b0;
       IDEX_MemToReg <= (StallSig && ~bubble_idex) ? MemToReg : 1'b0;                  
       IDEX_RegWrite <= (StallSig && ~bubble_idex) ? RegWrite : 1'b0;
    end
  end

// Main Control Unit 
control_main control_main (RegDst,
                  ShamtSig, // sig means cigarette
                  BEQ,
                  BNE,
                  jump,
                  MemRead,
                  MemWrite,
                  MemToReg,
                  ALUSrc,
                  RegWrite,
                  ALUcntrl,
                  opcode,
                  func);
                  
// TO FILL IN: Instantiation of Control Unit that generates stalls
HazardUnit HazardUnit(.EX_MemRead(IDEX_MemRead), .EX_RegDest(IDEX_instr_rt), .ID_rs(instr_rs), .ID_rt(instr_rt), .StallSig(StallSig));

                           
/***************** Execution Unit (EX)  ****************/
                 
always @(*) begin
  case (ForwardA)
    2'b00: ALUInA = (bubble_idex) ? 32'd0 : IDEX_rdA;
    2'b01: ALUInA = (bubble_idex) ? 32'd0 : (EXMEM_MemToReg) ? (DMemOut) : (EXMEM_ALUOut);
    2'b10: ALUInA = (bubble_idex) ? 32'd0 : wRegData;
    default: ALUInA = (bubble_idex) ? 32'd0 : IDEX_rdA;
  endcase
end
 
always @(*) begin
  case (ForwardB)
    2'b00: EX_rdB = (bubble_idex) ? 32'd0 : IDEX_rdB;
    2'b01: EX_rdB = (bubble_idex) ? 32'd0 : (EXMEM_MemToReg) ? (DMemOut) :  EXMEM_ALUOut; // used to be a mux in wb stage
    2'b10: EX_rdB = (bubble_idex) ? 32'd0 :  wRegData;
    default: EX_rdB = (bubble_idex) ? 32'd0 : IDEX_rdB;
  endcase
end

assign ALUInB = (IDEX_ALUSrc) ? ((bubble_idex) ? 32'd0 : IDEX_signExtend) : EX_rdB;
assign EX_BranchTarget = (bubble_idex) ? 32'd0 : ((IDEX_signExtend << 2) + IDEX_PCplus4);

//  ALU
ALU  #(32) cpu_alu(ALUOut, Zero, ALUInA, ALUInB, ALUOp);

assign RegWriteAddr = (IDEX_RegDst == 1'b0) ? IDEX_instr_rt : IDEX_instr_rd;

 // EXMEM pipeline register
 always @(posedge clock or negedge reset)
  begin 
    if (reset == 1'b0)     
      begin
       EXMEM_ALUOut <= 32'b0;    
       EXMEM_RegWriteAddr <= 5'b0;
       EXMEM_MemWriteData <= 32'b0;
       EXMEM_Zero <= 1'b0;
       EXMEM_MemRead <= 1'b0;
       EXMEM_MemWrite <= 1'b0;
       EXMEM_MemToReg <= 1'b0;                  
       EXMEM_RegWrite <= 1'b0;
      end 
    else 
      begin
       EXMEM_ALUOut <= (bubble_idex) ? 32'd0 : ALUOut;    
       EXMEM_RegWriteAddr <= (bubble_idex) ? 5'd0 : RegWriteAddr;
       EXMEM_MemWriteData <= (bubble_idex) ? 32'd0 : EX_rdB;
       EXMEM_Zero <= (bubble_idex) ? 1'd0 : Zero;
       EXMEM_BranchTarget <= (bubble_idex) ? 32'd0 : EX_BranchTarget;
       EXMEM_BEQ <= (bubble_idex) ? 1'd0 : IDEX_BEQ;
       EXMEM_BNE <= (bubble_idex) ? 1'd0 : IDEX_BNE;
       EXMEM_MemRead <= (bubble_idex) ? 1'd0 : IDEX_MemRead;
       EXMEM_MemWrite <= (bubble_idex) ? 1'd0 : IDEX_MemWrite;
       EXMEM_MemToReg <= (bubble_idex) ? 1'd0 : IDEX_MemToReg;                  
       EXMEM_RegWrite <= (bubble_idex) ? 1'd0 : IDEX_RegWrite;
      end
  end
  
  // ALU control
  control_alu control_alu(ALUOp, IDEX_ALUcntrl, IDEX_signExtend[5:0]);
  
   // TO FILL IN: Instantiation of control logic for Forwarding goes here
  ForwardUnit ForwardUnit(.MEM_RegDest(EXMEM_RegWriteAddr), .WB_RegDest(MEMWB_RegWriteAddr), .raA(IDEX_instr_rs), .raB(IDEX_instr_rt), .EXMEM_RegWrite(EXMEM_RegWrite), .MEMWB_RegWrite(MEMWB_RegWrite), .ForwardA(ForwardA), .ForwardB(ForwardB));
  
  
/***************** Memory Unit (MEM)  ****************/  

// Data memory 1KB
// Instantiate the Data Memory here 
Memory cpu_DMem (.clock(clock), .reset(reset), .ren(EXMEM_MemRead), .wen(EXMEM_MemWrite), .addr(EXMEM_ALUOut), .din(EXMEM_MemWriteData), .dout(DMemOut));

assign PCSrc = ((EXMEM_BEQ && EXMEM_Zero) || (EXMEM_BNE && ~EXMEM_Zero)) ? 1'b1 : 1'b0;
assign bubble_idex = (EXMEM_BEQ || EXMEM_BNE) && (PCSrc == 1'b1); 

// MEMWB pipeline register
 always @(posedge clock or negedge reset)
  begin 
    if (reset == 1'b0)     
      begin
       MEMWB_DMemOut <= 32'b0;    
       MEMWB_ALUOut <= 32'b0;
       MEMWB_RegWriteAddr <= 5'b0;
       MEMWB_MemToReg <= 1'b0;                  
       MEMWB_RegWrite <= 1'b0;
      end 
    else 
      begin
       MEMWB_DMemOut <= DMemOut;
       MEMWB_ALUOut <= EXMEM_ALUOut;
       MEMWB_RegWriteAddr <= EXMEM_RegWriteAddr;
       MEMWB_MemToReg <= EXMEM_MemToReg;                  
       MEMWB_RegWrite <= EXMEM_RegWrite;
      end
  end


/***************** WriteBack Unit (WB)  ****************/  
// TO FILL IN: Write Back logic 

assign wRegData = (MEMWB_MemToReg) ? (MEMWB_DMemOut) : (MEMWB_ALUOut);

endmodule
