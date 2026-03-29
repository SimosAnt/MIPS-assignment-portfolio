// Define top-level testbench
// ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
// Top level has no inputs or outputs
// It only needs to instantiate CPU, Drive the inputs to CPU (clock, reset)
// and monitor the outputs. This is what all testbenches do

`include "constants.h"    // Header file with opcodes
`timescale 1ns/1ps

module cpu_tb;
parameter clock_period = 2;
integer i;
reg clk, reset;

// Instantiate CPU here with name cpu0
CPU cpu0 (.clk(clk), .reset(reset));

// Initialization and signal generation

// Generate clock and reset signal here
always #(`clock_period / 2) clk = ~clk; 

initial begin
  clk = 1'b0; reset = 1'b1;
  #(`clock_period) reset = 1'b0;
  #(`clock_period) reset = 1'b1;
  // Initialize Register File with initial values. 
  
  cpu0.DataMem.data[1] = 20;

  // Initialize Instruction Memory. You have to develop "program.hex" as a text file 
  // which contains the instruction opcodes as 32-bit hexadecimal values.
  $readmemh("C:/Users/simos/Desktop/Lab4_SingleCycle/program.hex", cpu0.InstMem.data);

  // Termatismos ekteleshs:
  #(50 * `clock_period)
  $finish;

end

// Needed in Gtkwave
initial begin
  $dumpfile("tb_dumpfile.vcd");
  $dumpvars(0, cpu_tb);

  for(i = 0; i < 32; i = i + 1) 
    $dumpvars(1, cpu_tb.cpu0.Regs.data[i]);
  for(i = 0; i < 255; i = i + 1) 
    $dumpvars(1, cpu_tb.cpu0.InstMem.data[i]);
  for(i = 0; i < 255; i = i + 1) 
    $dumpvars(1, cpu_tb.cpu0.DataMem.data[i]);
end

endmodule
