`include "alu_decoder.v"
`include "main_decoder.v"
`include "fetch_stage.v"
`include "decode_stage.v"
`include "execute_stage.v"
`include "memory_stage.v"
`include "writeback.v"
`include "instruction_memory.v"
`include "control_unit.v"
`include "reg_file.v"
`include "imm_ext.v"
`include "alu.v"
`include "data_memory.v"

module cpu (
    input  clk,
    input  rst
);

    wire        reg_we_w;
    wire [1:0]  result_mux_w;
    wire [4:0]  rd_w;
    wire [31:0] pc4_w, alu_res_w, read_data_w;
    wire [31:0] result_w;

    wire        reg_we_e, alu_src_e, mem_we_e;
    wire [1:0]  result_mux_e;
    wire        do_beq_e, do_bne_e, do_blt_e, do_bge_e, do_jal_e, do_jalr_e;
    wire [4:0]  alu_ctrl_e;
    wire [4:0]  rd_e;
    wire [31:0] rs1_val_e, rs2_val_e, imm_ext_e, pc_e, pc4_e;

    wire        reg_we_m, mem_we_m;
    wire [1:0]  result_mux_m;
    wire [4:0]  rd_m;
    wire [31:0] pc4_m, write_data_m, alu_res_m;

    wire        pc_src_e;
    wire [31:0] pc_target_e;

    wire [31:0] instr_d, pc_d, pc4_d;

    fetch_stage if_stage (
        .clk_i       (clk),
        .rst_i       (rst),
        .redirect_i  (pc_src_e),
        .pc_target_i (pc_target_e),

        .instr_d_o   (instr_d),
        .pc_d_o      (pc_d),
        .pc4_d_o     (pc4_d)
    );

    decode_stage id_stage (
        .clk         (clk),
        .rst         (rst),

        .instr_d     (instr_d),
        .pc_d        (pc_d),
        .pc4_d       (pc4_d),

        .reg_we_w    (reg_we_w),
        .rd_w        (rd_w),
        .result_w    (result_w),

        .reg_we_e      (reg_we_e),
        .alu_src_e     (alu_src_e),
        .mem_we_e      (mem_we_e),
        .result_mux_e  (result_mux_e),
        .do_beq_e      (do_beq_e),
        .do_bne_e      (do_bne_e),
        .do_blt_e      (do_blt_e),
        .do_bge_e      (do_bge_e),
        .do_jal_e      (do_jal_e),
        .do_jalr_e     (do_jalr_e),
        .alu_ctrl_e    (alu_ctrl_e),
        .rs1_val_e     (rs1_val_e),
        .rs2_val_e     (rs2_val_e),
        .imm_ext_e     (imm_ext_e),
        .rd_e          (rd_e),
        .pc_e          (pc_e),
        .pc4_e         (pc4_e)
    );

    execute_stage exu (
        .clk_i        (clk),
        .rst_i        (rst),

        .reg_we_e     (reg_we_e),
        .alu_src_e    (alu_src_e),
        .mem_we_e     (mem_we_e),
        .result_mux_e (result_mux_e),
        .do_beq_e     (do_beq_e),
        .do_bne_e     (do_bne_e),
        .do_blt_e     (do_blt_e),
        .do_bge_e     (do_bge_e),
        .do_jal_e     (do_jal_e),
        .do_jalr_e    (do_jalr_e),
        .alu_ctrl_e   (alu_ctrl_e),
        .rs1_val_e    (rs1_val_e),
        .rs2_val_e    (rs2_val_e),
        .imm_ext_e    (imm_ext_e),
        .rd_e         (rd_e),
        .pc_e         (pc_e),
        .pc4_e        (pc4_e),

        .result_w     (result_w),

        .pc_src_e     (pc_src_e),
        .pc_target_e  (pc_target_e),

        .reg_we_m     (reg_we_m),
        .mem_we_m     (mem_we_m),
        .result_mux_m (result_mux_m),
        .rd_m         (rd_m),
        .pc4_m        (pc4_m),
        .write_data_m (write_data_m),
        .alu_res_m    (alu_res_m)
    );

    memory_stage mem_stage (
        .clk_i          (clk),
        .rst_i          (rst),
        .reg_we_m_i     (reg_we_m),
        .mem_we_m_i     (mem_we_m),
        .result_sel_m_i (result_mux_m),
        .rd_m_i         (rd_m),
        .pc4_m_i        (pc4_m),
        .wr_data_m_i    (write_data_m),
        .alu_res_m_i    (alu_res_m),

        .reg_we_w_o     (reg_we_w),
        .result_sel_w_o (result_mux_w),
        .rd_w_o         (rd_w),
        .pc4_w_o        (pc4_w),
        .alu_res_w_o    (alu_res_w),
        .rd_data_w_o    (read_data_w)
    );

    wb_mux_core wb_stage (
        .clk_i       (clk),
        .rst_i       (rst),
        .src_sel_i   (result_mux_w),
        .pc4_i       (pc4_w),
        .alu_res_i   (alu_res_w),
        .mem_rd_i    (read_data_w),
        .result_o    (result_w)
    );

endmodule
