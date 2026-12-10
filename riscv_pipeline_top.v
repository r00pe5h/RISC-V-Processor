module riscv_pipeline_top(input clk, input reset);
  reg [31:0] imem [0:255];
  reg [31:0] dmem [0:255];
  reg [31:0] pc;
  integer k;
  initial begin for(k=0;k<256;k=k+1) begin imem[k]=32'h00000013; dmem[k]=0; end end

  // IF/ID
  reg [31:0] ifid_pc, ifid_instr;
  wire [31:0] fetched_instr = imem[pc[9:2]];

  // Decode and control
  wire [6:0] opcode=ifid_instr[6:0];
  wire [4:0] rs1=ifid_instr[19:15], rs2=ifid_instr[24:20], rd=ifid_instr[11:7];
  wire [2:0] funct3=ifid_instr[14:12];
  wire [6:0] funct7=ifid_instr[31:25];
  wire c_reg_write,c_mem_read,c_mem_write,c_mem_to_reg,c_alu_src,c_branch,c_jump,c_lui;
  wire [3:0] c_alu_control;
  control_unit cu(opcode,funct3,funct7,c_reg_write,c_mem_read,c_mem_write,c_mem_to_reg,c_alu_src,c_branch,c_jump,c_lui,c_alu_control);
  wire wb_reg_write;
  wire [4:0] wb_rd;
  wire [31:0] wb_value;
  wire [31:0] reg_a,reg_b;
  register_file rf(clk,wb_reg_write,rs1,rs2,wb_rd,wb_value,reg_a,reg_b);

  // Immediate formats: I, S, B, U, J
  reg [31:0] imm;
  always @* begin
    case(opcode)
      7'b0100011: imm={{20{ifid_instr[31]}},ifid_instr[31:25],ifid_instr[11:7]};
      7'b1100011: imm={{19{ifid_instr[31]}},ifid_instr[31],ifid_instr[7],ifid_instr[30:25],ifid_instr[11:8],1'b0};
      7'b0110111: imm={ifid_instr[31:12],12'b0};
      7'b1101111: imm={{11{ifid_instr[31]}},ifid_instr[31],ifid_instr[19:12],ifid_instr[20],ifid_instr[30:21],1'b0};
      default: imm={{20{ifid_instr[31]}},ifid_instr[31:20]};
    endcase
  end

  // ID/EX
  reg [31:0] idex_pc,idex_a,idex_b,idex_imm;
  reg [4:0] idex_rs1,idex_rs2,idex_rd;
  reg [3:0] idex_alu_control;
  reg idex_reg_write,idex_mem_read,idex_mem_write,idex_mem_to_reg,idex_alu_src,idex_branch,idex_jump,idex_lui;
  reg [2:0] idex_funct3;

  // EX/MEM
  reg [31:0] exmem_alu_result,exmem_store_data,exmem_pc_plus4,exmem_imm;
  reg [4:0] exmem_rd;
  reg exmem_reg_write,exmem_mem_read,exmem_mem_write,exmem_mem_to_reg;
  reg exmem_lui,exmem_jump;
  // MEM/WB
  reg [31:0] memwb_alu_result,memwb_mem_data,memwb_pc_plus4,memwb_imm;
  reg [4:0] memwb_rd;
  reg memwb_reg_write,memwb_mem_to_reg,memwb_jump,memwb_lui;

  assign wb_reg_write=memwb_reg_write;
  assign wb_rd=memwb_rd;
  assign wb_value=memwb_jump ? memwb_pc_plus4 : memwb_lui ? memwb_imm : memwb_mem_to_reg ? memwb_mem_data : memwb_alu_result;

  wire [1:0] fwd_a,fwd_b;
  forwarding_unit fu(idex_rs1,idex_rs2,exmem_rd,memwb_rd,exmem_reg_write,memwb_reg_write,fwd_a,fwd_b);
  wire [31:0] exmem_forward_value=exmem_alu_result;
  wire [31:0] ex_a=(fwd_a==2'b10)?exmem_forward_value:(fwd_a==2'b01)?wb_value:idex_a;
  wire [31:0] ex_b_reg=(fwd_b==2'b10)?exmem_forward_value:(fwd_b==2'b01)?wb_value:idex_b;
  wire [31:0] ex_operand_b=idex_alu_src?idex_imm:ex_b_reg;
  wire [31:0] alu_result;
  wire alu_zero;
  alu alu0(ex_a,ex_operand_b,idex_alu_control,alu_result,alu_zero);
  wire branch_taken=idex_branch && ((idex_funct3==3'b000 && ex_a==ex_b_reg)||(idex_funct3==3'b001 && ex_a!=ex_b_reg));
  wire ex_redirect=idex_jump||branch_taken;
  wire [31:0] redirect_pc=idex_jump ? idex_pc+idex_imm : idex_pc+idex_imm;
  wire stall,flush;
  hazard_unit hu(idex_mem_read,idex_rd,rs1,rs2,ex_redirect,stall,flush);

  // Data-memory read is combinational; writes occur on the clock edge.
  wire [31:0] load_data=dmem[exmem_alu_result[9:2]];
  always @(posedge clk) if(exmem_mem_write) dmem[exmem_alu_result[9:2]]<=exmem_store_data;

  always @(posedge clk) begin
    if(reset) begin
      pc<=0; ifid_pc<=0; ifid_instr<=32'h00000013;
      idex_pc<=0; idex_a<=0; idex_b<=0; idex_imm<=0; idex_rs1<=0; idex_rs2<=0; idex_rd<=0;
      idex_alu_control<=0; idex_reg_write<=0; idex_mem_read<=0; idex_mem_write<=0; idex_mem_to_reg<=0; idex_alu_src<=0; idex_branch<=0; idex_jump<=0; idex_lui<=0; idex_funct3<=0;
      exmem_alu_result<=0; exmem_imm<=0; exmem_jump<=0; exmem_store_data<=0; exmem_pc_plus4<=0; exmem_rd<=0; exmem_reg_write<=0; exmem_mem_read<=0; exmem_mem_write<=0; exmem_mem_to_reg<=0; exmem_lui<=0;
      memwb_alu_result<=0; memwb_mem_data<=0; memwb_pc_plus4<=0; memwb_imm<=0; memwb_rd<=0; memwb_reg_write<=0; memwb_mem_to_reg<=0; memwb_jump<=0; memwb_lui<=0;
    end else begin
      // Fetch: hold PC/IFID for load-use; discard younger instruction after redirect.
      if(!stall) begin
        if(ex_redirect) begin pc<=redirect_pc; ifid_instr<=32'h00000013; ifid_pc<=0; end
        else begin pc<=pc+4; ifid_instr<=fetched_instr; ifid_pc<=pc; end
      end else if(flush) begin ifid_instr<=32'h00000013; end

      // Decode to execute; insert bubble on stall or redirect.
      if(stall||flush) begin
        idex_reg_write<=0; idex_mem_read<=0; idex_mem_write<=0; idex_mem_to_reg<=0; idex_branch<=0; idex_jump<=0; idex_lui<=0;
      end else begin
        idex_pc<=ifid_pc; idex_a<=reg_a; idex_b<=reg_b; idex_imm<=imm; idex_rs1<=rs1; idex_rs2<=rs2; idex_rd<=rd;
        idex_alu_control<=c_alu_control; idex_reg_write<=c_reg_write; idex_mem_read<=c_mem_read; idex_mem_write<=c_mem_write; idex_mem_to_reg<=c_mem_to_reg; idex_alu_src<=c_alu_src; idex_branch<=c_branch; idex_jump<=c_jump; idex_lui<=c_lui; idex_funct3<=funct3;
      end

      exmem_alu_result<=idex_lui ? idex_imm : alu_result; exmem_imm<=idex_imm; exmem_jump<=idex_jump; exmem_store_data<=ex_b_reg; exmem_pc_plus4<=idex_pc+4; exmem_rd<=idex_rd;
      exmem_reg_write<=idex_reg_write; exmem_mem_read<=idex_mem_read; exmem_mem_write<=idex_mem_write; exmem_mem_to_reg<=idex_mem_to_reg; exmem_lui<=idex_lui;
      memwb_alu_result<=exmem_alu_result; memwb_mem_data<=load_data; memwb_pc_plus4<=exmem_pc_plus4; memwb_imm<=exmem_imm; memwb_rd<=exmem_rd;
      memwb_reg_write<=exmem_reg_write; memwb_mem_to_reg<=exmem_mem_to_reg; memwb_jump<=exmem_jump; memwb_lui<=exmem_lui;
    end
  end
endmodule

