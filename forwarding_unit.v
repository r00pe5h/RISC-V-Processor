module forwarding_unit(input [4:0] id_ex_rs1, id_ex_rs2, ex_mem_rd, mem_wb_rd,
 input ex_mem_reg_write, mem_wb_reg_write, output reg [1:0] forward_a, forward_b);
 always @* begin
  forward_a=0; forward_b=0;
  if(ex_mem_reg_write && ex_mem_rd!=0 && ex_mem_rd==id_ex_rs1) forward_a=2'b10;
  else if(mem_wb_reg_write && mem_wb_rd!=0 && mem_wb_rd==id_ex_rs1) forward_a=2'b01;
  if(ex_mem_reg_write && ex_mem_rd!=0 && ex_mem_rd==id_ex_rs2) forward_b=2'b10;
  else if(mem_wb_reg_write && mem_wb_rd!=0 && mem_wb_rd==id_ex_rs2) forward_b=2'b01;
 end
endmodule
