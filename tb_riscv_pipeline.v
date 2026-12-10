`timescale 1ns/1ps
module tb_riscv_pipeline;
 reg clk=0, reset=1;
 always #5 clk=~clk;
 riscv_pipeline_top dut(.clk(clk),.reset(reset));
 initial begin
  // addi x1,x0,5; addi x2,x1,7; add x3,x1,x2; sw x3,0(x0); lw x4,0(x0); addi x5,x4,1
  dut.imem[0]=32'h00500093;
  dut.imem[1]=32'h00708113;
  dut.imem[2]=32'h002081b3;
  dut.imem[3]=32'h00302023;
  dut.imem[4]=32'h00002203;
  dut.imem[5]=32'h00120293;
  repeat(2) @(posedge clk); #1 reset=0;
  repeat(18) @(posedge clk); #1;
  if(dut.rf.regs[1]!==5 || dut.rf.regs[2]!==12 || dut.rf.regs[3]!==17 || dut.rf.regs[4]!==17 || dut.rf.regs[5]!==18) begin
    $display("FAIL x1=%0d x2=%0d x3=%0d x4=%0d x5=%0d",dut.rf.regs[1],dut.rf.regs[2],dut.rf.regs[3],dut.rf.regs[4],dut.rf.regs[5]); $finish;
  end
  $display("PASS: basic pipeline program completed"); $finish;
 end
endmodule
