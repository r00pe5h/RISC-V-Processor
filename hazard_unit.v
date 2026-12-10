module hazard_unit(input id_ex_mem_read, input [4:0] id_ex_rd, input [4:0] if_id_rs1, if_id_rs2,
 input ex_redirect, output stall, output flush);
 assign stall = id_ex_mem_read && (id_ex_rd != 0) && ((id_ex_rd==if_id_rs1)||(id_ex_rd==if_id_rs2));
 assign flush = ex_redirect;
endmodule
