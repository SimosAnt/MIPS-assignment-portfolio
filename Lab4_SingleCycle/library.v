// This file contains library modules to be used in your design. 

`include "constants.h"
`timescale 1ns/1ps

// Small ALU. 
//     Inputs: inA, inB, op. 
//     Output: out, zero
// Operations: bitwise and (op = 0)
//             bitwise or  (op = 1)
//             addition (op = 2)
//             subtraction (op = 6)
//             slt  (op = 7)
//             nor (op = 12)
module ALU (out, zero, inA, inB, op);
  parameter N = 32;
  output reg [N-1:0] out;
  output reg zero;
  input [N-1:0] inA, inB;
  input [3:0] op;

  always @(*) begin
    case(op)
    4'b0000: out = inA & inB;
    4'b0001: out = inA | inB;
    4'b0010: out = inA + inB;
    4'b0110: out = inA - inB;
    4'b0111: out = (inA < inB)? 1'b1 : 1'b0;
    4'b1100: out = ~(inA | inB);
    default: out = {32{1'bx}};
    endcase

    if(out)
      zero = 1'b0;
    else
      zero = 1'b1;
  end
 
endmodule


// Memory (active 1024 words, from 10 address ).
// Read : enable ren, address addr, data dout
// Write: enable wen, address addr, data din.
module InstructionMemory (addr, dout);
  input [31:0] addr;
  reg [31:0] data [0:255];
  output wire [31:0] dout;

  always @(addr) begin // It does not correspond to hardware. Just for error detection
    if (addr[31:10] != 0)
      $display("Memory WARNING (time %0d): address msbs are not zero\n", $time);
  end

  assign dout = data[addr[9:0] / 4];  

endmodule

// Register File. Input ports: address raA, data rdA
// address raB, data rdB
// Write port: address wa, data wd, enable wen.
module RegFile (clk, reset, raA, raB, wa, wen, wd, rdA, rdB);
  reg [31:0]data[31:0];
  input wire clk, reset, wen;
  input wire [4:0] raA, raB, wa;
  input wire [31:0] wd;
  output wire [31:0] rdA, rdB;
  integer i;

  assign rdA = data[raA];
  assign rdB = data[raB];

  always @(negedge clk, negedge reset)
  begin
    if(reset) begin
      if(wen && (wa != 0))
        data[wa] <= wd;
    end
    else begin
      for(i = 0; i < 32; i = i + 1)
        data[i] <= i;
    end
  end
endmodule


// Module to control the data path. 
//                          Input: op, func of the inpstruction
//                          Output: all the control signals needed 
module ControlUnit(RegWrite, ALUsource, BEQ, BNE, MemRead, MemWrite, Mem2Reg, ALUop, RegDest, opcode, func);
  output reg RegWrite, ALUsource, BEQ, BNE, MemRead, MemWrite, Mem2Reg, RegDest;
  output reg [3:0] ALUop;
  input [5:0] opcode, func;

  always@(*) begin
    case(opcode)
    `R_FORMAT: begin
      RegWrite = 1'b1; ALUsource = 1'b0; BEQ = 1'b0; BNE = 1'b0; MemRead = 1'b0; MemWrite = 1'b0; Mem2Reg = 1'b0; RegDest = 1'b1;
      case(func)
      6'b100000: ALUop = 4'd2; // addiction
      6'b100010: ALUop = 4'd6; // subtraction
      6'b100100: ALUop = 4'd0; // and
      6'b100101: ALUop = 4'd1; // or
      6'b101010: ALUop = 4'd7; // slt
      default: ALUop = {4{1'bx}};
      endcase
    end
    `LW: begin
      RegWrite = 1'b1; ALUsource = 1'b1; BEQ = 1'b0; BNE = 1'b0; MemRead = 1'b1; MemWrite = 1'b0; Mem2Reg = 1'b1; RegDest = 1'b0;
    end
    `SW: begin
      RegWrite = 1'b0; ALUsource = 1'b1; BEQ = 1'b0; BNE = 1'b0; MemRead = 1'b0; MemWrite = 1'b1; Mem2Reg = 1'bx; RegDest = 1'bx;
    end
    `BEQ: begin
      RegWrite = 1'b0; ALUsource = 1'b0; BEQ = 1'b1; BNE = 1'b0; MemRead = 1'b0; MemWrite = 1'b0; Mem2Reg = 1'bx; RegDest = 1'bx; ALUop = 4'd6;
    end
    `BNE: begin // note the branch
      RegWrite = 1'b0; ALUsource = 1'b0; BEQ = 1'b0; BNE = 1'b1; MemRead = 1'b0; MemWrite = 1'b0; Mem2Reg = 1'bx; RegDest = 1'bx; ALUop = 4'd6;
    end
    `ADDI: begin
      RegWrite = 1'b1; ALUsource = 1'b1; BEQ = 1'b0; BNE = 1'b0; MemRead = 1'b0; MemWrite = 1'b0; Mem2Reg = 1'b0; RegDest = 1'b0; ALUop = 4'd2;
    end
    `NOP: begin
      RegWrite = 1'b0; ALUsource = 1'bx; BEQ = 1'b0; BNE = 1'b0; MemRead = 1'b0; MemWrite = 1'b0; Mem2Reg = 1'b0; RegDest = 1'b0;
    end
    default: begin
      RegWrite = 1'b0; ALUsource = 1'bx; BEQ = 1'b0; BNE = 1'b0; MemRead = 1'b0; MemWrite = 1'b0; Mem2Reg = 1'b0; RegDest = 1'b0;
    end
    endcase
  end
endmodule

module PC(pc, branch, clk, reset, offset);
  output reg [31:0] pc;
  input clk, reset, branch;
  input [31:0] offset;
  wire [31:0] next_pc;

  assign next_pc = (branch) ? (pc + (offset << 2)) : (pc + 4);

  always @(negedge clk or negedge reset) begin
    if(~reset) begin
      pc <= 32'b0;
    end
    else begin
      #(`clock_period) pc <= next_pc;
    end
  end

endmodule

module Memory (ren, wen, address, din, dout, reset, clock);
  input ren, wen, reset, clock;
  input [31:0] address, din;
  output [31:0] dout;
  reg [31:0] data [255:0];
  integer i;

  always @(ren or wen)begin   // It does not correspond to hardware. Just for error detection
    if (ren & wen)
      $display ("\nMemory ERROR (time %0d): ren and wen both active!\n", $time);
  end

  always @(posedge ren or posedge wen) begin // It does not correspond to hardware. Just for error detection
    if (address[31:10] != 0)
      $display("Memory WARNING (time %0d): address msbs are not zero\n",  $time);
  end  

  assign dout = ((wen==1'b0) && (ren==1'b1)) ? data[address[9:0]] : {32{1'bx}};  
  
  always @(negedge reset or negedge clock) begin
    if ((wen == 1'b1) && (ren==1'b0) && reset) begin
      data[address[9:0]] <= din;
    end
    else if(~reset) begin
      for(i = 0; i < 255; i = i + 1)
        data[i] <= i;
    end
  end

endmodule
