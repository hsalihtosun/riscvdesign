module decode_stage(
    input         clk,
    input         rst,

    input  [31:0] instr_d,
    input  [31:0] pc_d,
    input  [31:0] pc4_d,

    input         reg_we_w,
    input  [4:0]  rd_w,
    input  [31:0] result_w,

    output        reg_we_e,
    output        alu_src_e,
    output        mem_we_e,
    output [1:0]  result_mux_e,
    output        do_beq_e,
    output        do_bne_e,
    output        do_blt_e,
    output        do_bge_e,
    output        do_jal_e,
    output        do_jalr_e,
    output [4:0]  alu_ctrl_e,
    output [31:0] rs1_val_e,
    output [31:0] rs2_val_e,
    output [31:0] imm_ext_e,
    output [4:0]  rd_e,
    output [31:0] pc_e,
    output [31:0] pc4_e,
    output [4:0]  rs1_e,
    output [4:0]  rs2_e
);

    wire [1:0] imm_sel_d;
    wire [1:0] result_mux_d;
    wire       alu_src_d, mem_we_d, reg_we_d;
    wire       do_beq_d, do_bne_d, do_blt_d, do_bge_d;
    wire       do_jal_d, do_jalr_d;
    wire [4:0] alu_ctrl_d;

    control_unit_core CU (
        .opcode_in   (instr_d[6:0]),
        .f7_in       (instr_d[31:25]),
        .f3_in       (instr_d[14:12]),
        .reg_we      (reg_we_d),
        .alu_src_sel (alu_src_d),
        .mem_we      (mem_we_d),
        .result_mux  (result_mux_d),
        .do_beq      (do_beq_d),
        .do_bne      (do_bne_d),
        .do_blt      (do_blt_d),
        .do_bge      (do_bge_d),
        .do_jal      (do_jal_d),
        .do_jalr     (do_jalr_d),
        .imm_sel     (imm_sel_d),
        .alu_ctrl_out(alu_ctrl_d)
    );

    wire [31:0] rs1_val_d, rs2_val_d;

    reg_file_core rf (
        .clk_i  (clk),
        .rst_n  (rst),
        .we_i   (reg_we_w),
        .wd_i   (result_w),
        .ra1_i  (instr_d[19:15]),
        .ra2_i  (instr_d[24:20]),
        .wa_i   (rd_w),
        .rd1_o  (rs1_val_d),
        .rd2_o  (rs2_val_d)
    );

    wire [31:0] imm_ext_d;
    imm_ext_core iext (
        .instr_i (instr_d),
        .sel_i   (imm_sel_d),
        .imm_o   (imm_ext_d)
    );

    reg        reg_we_d_r, alu_src_d_r, mem_we_d_r;
    reg        do_beq_d_r, do_bne_d_r, do_blt_d_r, do_bge_d_r;
    reg        do_jal_d_r, do_jalr_d_r;
    reg [1:0]  result_mux_d_r;
    reg [4:0]  alu_ctrl_d_r;
    reg [31:0] rs1_val_d_r, rs2_val_d_r, imm_ext_d_r;
    reg [4:0]  rd_d_r, rs1_d_r, rs2_d_r;
    reg [31:0] pc_d_r, pc4_d_r;

    initial begin
        reg_we_d_r     = 1'b0;
        alu_src_d_r    = 1'b0;
        mem_we_d_r     = 1'b0;
        result_mux_d_r = 2'b00;
        {do_beq_d_r,do_bne_d_r,do_blt_d_r,do_bge_d_r,do_jal_d_r,do_jalr_d_r} = 6'b0;
        alu_ctrl_d_r   = 5'd0;
        rs1_val_d_r    = 32'd0;
        rs2_val_d_r    = 32'd0;
        imm_ext_d_r    = 32'd0;
        rd_d_r         = 5'd0;
        rs1_d_r        = 5'd0;
        rs2_d_r        = 5'd0;
        pc_d_r         = 32'd0;
        pc4_d_r        = 32'd0;
    end


    always @(posedge clk) begin
        reg_we_d_r     <= reg_we_d;
        alu_src_d_r    <= alu_src_d;
        mem_we_d_r     <= mem_we_d;
        result_mux_d_r <= result_mux_d;
        do_beq_d_r     <= do_beq_d;
        do_bne_d_r     <= do_bne_d;
        do_blt_d_r     <= do_blt_d;
        do_bge_d_r     <= do_bge_d;
        do_jal_d_r     <= do_jal_d;
        do_jalr_d_r    <= do_jalr_d;
        alu_ctrl_d_r   <= alu_ctrl_d;
        rs1_val_d_r    <= rs1_val_d;
        rs2_val_d_r    <= rs2_val_d;
        imm_ext_d_r    <= imm_ext_d;
        rd_d_r         <= instr_d[11:7];
        rs1_d_r        <= instr_d[19:15];
        rs2_d_r        <= instr_d[24:20];
        pc_d_r         <= pc_d;
        pc4_d_r        <= pc4_d;
    end

    assign reg_we_e     = reg_we_d_r;
    assign alu_src_e    = alu_src_d_r;
    assign mem_we_e     = mem_we_d_r;
    assign result_mux_e = result_mux_d_r;
    assign do_beq_e     = do_beq_d_r;
    assign do_bne_e     = do_bne_d_r;
    assign do_blt_e     = do_blt_d_r;
    assign do_bge_e     = do_bge_d_r;
    assign do_jal_e     = do_jal_d_r;
    assign do_jalr_e    = do_jalr_d_r;
    assign alu_ctrl_e   = alu_ctrl_d_r;
    assign rs1_val_e    = rs1_val_d_r;
    assign rs2_val_e    = rs2_val_d_r;
    assign imm_ext_e    = imm_ext_d_r;
    assign rd_e         = rd_d_r;
    assign rs1_e        = rs1_d_r;
    assign rs2_e        = rs2_d_r;
    assign pc_e         = pc_d_r;
    assign pc4_e        = pc4_d_r;
endmodule
