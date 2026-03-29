`include "constants.h"

/************** Main control in ID pipe stage  *************/
module control_main(output reg RegDst,
                output reg ShamtSig,
                output reg BEQ,
                output reg BNE,
                output reg jump,
                output reg MemRead,
                output reg MemWrite,  
                output reg MemToReg,  
                output reg ALUSrc,  
                output reg RegWrite,  
                output reg [1:0] ALUcntrl,
                input [5:0] opcode,
                input [5:0] func);

  always @(*) 
   begin
     case (opcode)
      `R_FORMAT: 
      /* TO FILL IN: The control signal values in each and every case */
          begin 
            ShamtSig = (func == `SLL) ? 1'b1 : 1'b0;
            RegDst = 1'b1;
            MemRead = 1'b0;
            MemWrite = 1'b0;
            MemToReg = 1'b0;
            ALUSrc = 1'b0;
            RegWrite = 1'b1;
            BEQ = 1'b0;
            BNE = 1'b0;
            jump = 1'b0;  
            ALUcntrl  = 2'b10;
          end
       `LW :   
           begin 
            ShamtSig = 1'b0;
            RegDst = 1'b0;
            MemRead = 1'b1;
            MemWrite = 1'b0;
            MemToReg = 1'b1;
            ALUSrc = 1'b1;
            RegWrite = 1'b1;
            BEQ = 1'b0;
            BNE = 1'b0;
            jump = 1'b0;
            ALUcntrl  = 2'b00;
           end
        `SW :   
           begin 
            ShamtSig = 1'b0;
            RegDst = 1'b0;
            MemRead = 1'b0;
            MemWrite = 1'b1;
            MemToReg = 1'b1;
            ALUSrc = 1'b1;
            RegWrite = 1'b0;
            BEQ = 1'b0;
            BNE = 1'b0;
            jump = 1'b0;
            ALUcntrl  = 2'b00;
           end
       `BEQ:  
           begin 
            ShamtSig = 1'b0;
            RegDst = 1'b0;
            MemRead = 1'b1;
            MemWrite = 1'b0;
            MemToReg = 1'b0;
            ALUSrc = 1'b0;
            RegWrite = 1'b0;
            BEQ = 1'b1;
            BNE = 1'b0;
            jump = 1'b0;
            ALUcntrl  = 2'b01;
           end
       `BNE:  
           begin 
            ShamtSig = 1'b0;
            RegDst = 1'b0;
            MemRead = 1'b1;
            MemWrite = 1'b0;
            MemToReg = 1'b0;
            ALUSrc = 1'b0;
            RegWrite = 1'b0;
            BEQ = 1'b0;
            BNE = 1'b1;
            jump = 1'b0;
            ALUcntrl  = 2'b01;
           end
        `ADDI: begin 
            ShamtSig = 1'b0;
            RegDst = 1'b0;
            MemRead = 1'b0;
            MemWrite = 1'b0;
            MemToReg = 1'b0;
            ALUSrc = 1'b1;
            RegWrite = 1'b1;
            BEQ = 1'b0;
            BNE = 1'b0;
            jump = 1'b0;
            ALUcntrl  = 2'b00;
        end
        `JUMP: begin
          ShamtSig = 1'b0;
          RegDst = 1'b0;
          MemRead = 1'b0;
          MemWrite = 1'b0;
          MemToReg = 1'b0;
          ALUSrc = 1'b0;
          RegWrite = 1'b0;
          BEQ = 1'b0;
          BNE = 1'b0;
          jump = 1'b1;
          ALUcntrl  = 2'b00;
        end
       default:
           begin
            ShamtSig = 1'b0;
            RegDst = 1'b0;
            MemRead = 1'b0;
            MemWrite = 1'b0;
            MemToReg = 1'b0;
            ALUSrc = 1'b0;
            RegWrite = 1'b0;
            BEQ = 1'b0;
            BNE = 1'b0;
            jump = 1'b0;
            ALUcntrl  = 2'b00; 
           end
      endcase
    end // always
endmodule


/**************** Module for Bypass Detection in EX pipe stage goes here  *********/
// TO FILL IN: Module details 
module ForwardUnit (MEM_RegDest, WB_RegDest, raA, raB, EXMEM_RegWrite, MEMWB_RegWrite, ForwardA, ForwardB);
input EXMEM_RegWrite, MEMWB_RegWrite;
input [4:0] raA, raB, MEM_RegDest, WB_RegDest;
output reg [1:0] ForwardA, ForwardB;

  always @(*) begin    
    ForwardA =
    ((raA == MEM_RegDest) && (MEM_RegDest != 0) && (EXMEM_RegWrite)) ? 2'b01 :
    ((raA == WB_RegDest) && (WB_RegDest != 0) && (MEMWB_RegWrite)) ? 2'b10 :
    2'b00;
    ForwardB =
    ((raB == MEM_RegDest) && (MEM_RegDest != 0) && (EXMEM_RegWrite)) ? 2'b01 :
    ((raB == WB_RegDest) && (WB_RegDest != 0) && (MEMWB_RegWrite)) ? 2'b10 :
    2'b00;
  end
endmodule                       

/**************** Module for Stall Detection in ID pipe stage goes here  *********/
// TO FILL IN: Module details
module HazardUnit (EX_MemRead, EX_RegDest, ID_rs, ID_rt, StallSig);
input EX_MemRead;
input [4:0] EX_RegDest, ID_rs, ID_rt;
output reg StallSig;

  always @(*) begin
    if((EX_MemRead) && ((EX_RegDest == ID_rs) || (EX_RegDest == ID_rt))) begin
      StallSig = 1'b0; // one cold
    end
    else begin
      StallSig = 1'b1;
    end
  end

endmodule

                       
/************** control for ALU control in EX pipe stage  *************/
module control_alu(output reg [3:0] ALUOp,                  
               input [1:0] ALUcntrl,
               input [5:0] func);

  always @(ALUcntrl or func)  
    begin
      case (ALUcntrl)
        2'b10: 
           begin
             case (func)
              6'b100000: ALUOp = 4'b0010; // add
              6'b100010: ALUOp = 4'b0110; // sub
              6'b100100: ALUOp = 4'b0000; // and
              6'b100101: ALUOp = 4'b0001; // or
              6'b100111: ALUOp = 4'b1100; // nor
              6'b101010: ALUOp = 4'b0111; // slt
              6'b000000: ALUOp = 4'b1101; // sll
              6'b000100: ALUOp = 4'b1101; // sllv
              6'b100110: ALUOp = 4'b1110; // xor
              default: ALUOp = 4'b0010;       
             endcase 
          end   
        2'b00: 
              ALUOp  = 4'b0010; // add
        2'b01: 
              ALUOp = 4'b0110; // sub
        default:
              ALUOp = 4'b0010;
     endcase
    end
endmodule
