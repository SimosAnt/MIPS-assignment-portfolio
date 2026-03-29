// A collection of CPU modules

`include "constants.h"    // Header file with opcodes
`timescale 1ns/1ps

module CPU(clk, reset);
input clk, reset;
wire zero, RegWrite, ALUsource, branch, BEQ, BNE, MemRead, MemWrite, Mem2Reg, RegDest, opcode, func;
wire [31:0] pc, instruction, out, inA, inB, outB, rdB, wd, dout;
wire [4:0] wa;
wire [3:0] ALUop;
wire [31:0] offset;

assign offset = {{16{instruction[15]}}, instruction[15:0]};
PC PC(.pc(pc), .branch(branch), .clk(clk), .reset(reset), .offset(offset));

InstructionMemory InstMem(.addr(pc), .dout(instruction));

ControlUnit Control(.RegWrite(RegWrite), .ALUsource(ALUsource), .BEQ(BEQ), .BNE(BNE), .MemRead(MemRead),
 .MemWrite(MemWrite), .Mem2Reg(Mem2Reg), .ALUop(ALUop), .RegDest(RegDest), .opcode(instruction[31:26]), .func(instruction[5:0]));

assign branch = (BEQ & zero) | (BNE & ~zero);

assign wa = (RegDest) ? (instruction[15:11]) : (instruction[20:16]);

RegFile Regs(.clk(clk), .reset(reset), .raA(instruction[25:21]), .raB(instruction[20:16]), .wa(wa), .wen(RegWrite), .wd(wd), .rdA(inA), .rdB(rdB));

assign inB = (ALUsource) ? ({{16{instruction[15]}}, instruction[15:0]}) : (rdB);

ALU ALU(.out(out), .zero(zero), .inA(inA), .inB(inB), .op(ALUop));

Memory DataMem(.ren(MemRead), .wen(MemWrite), .address(out), .din(rdB), .dout(dout), .reset(reset), .clock(clk));

assign wd = (Mem2Reg) ? (dout) : (out);

endmodule