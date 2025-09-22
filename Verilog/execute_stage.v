module execute_stage (
    input  wire        clk_i,
    input  wire        rst_i,

    input  wire        reg_we_e,
    input  wire        alu_src_e,
    input  wire        mem_we_e,
    input  wire [1:0]  result_mux_e,
    input  wire        do_beq_e,
    input  wire        do_bne_e,
    input  wire        do_blt_e,
    input  wire        do_bge_e,
    input  wire        do_jal_e,
    input  wire        do_jalr_e,
    input  wire [4:0]  alu_ctrl_e,
    input  wire [31:0] rs1_val_e,
    input  wire [31:0] rs2_val_e,
    input  wire [31:0] imm_ext_e,
    input  wire [4:0]  rd_e,
    input  wire [31:0] pc_e,
    input  wire [31:0] pc4_e,

    input  wire [31:0] result_w,

    output wire        pc_src_e,
    output wire [31:0] pc_target_e,

    output reg         reg_we_m,
    output reg         mem_we_m,
    output reg [1:0]   result_mux_m,
    output reg [4:0]   rd_m,
    output reg [31:0]  pc4_m,
    output reg [31:0]  write_data_m,
    output reg [31:0]  alu_res_m
);

    wire [31:0] src_a      = rs1_val_e;
    wire [31:0] src_b_data = rs2_val_e;
    wire [31:0] src_b      = alu_src_e ? imm_ext_e : src_b_data;

    wire [31:0] alu_res;
    wire        is_zero, is_neg;
    wire        dummy_ovf, dummy_carry;

    ALU alu_unit (
        .src_a      (src_a),
        .src_b      (src_b),
        .alu_ctrl   (alu_ctrl_e),
        .res_out    (alu_res),
        .ovf        (dummy_ovf),
        .carry_flag (dummy_carry),
        .zero_flag  (is_zero),
        .neg_flag   (is_neg)
    );

    wire [31:0] branch_addr = pc_e + imm_ext_e;
    wire [31:0] jalr_sum    = src_a + imm_ext_e;
    wire [31:0] jalr_addr   = {jalr_sum[31:1], 1'b0};

    wire is_eq   = (src_a == src_b_data);

    wire take_beq  = do_beq_e  &  is_eq;
    wire take_bne  = do_bne_e  & ~is_eq;
    wire take_blt  = do_blt_e  &  is_neg;
    wire take_bge  = do_bge_e  & ~is_neg;
    wire take_j    = do_jal_e  |  do_jalr_e;

    assign pc_src_e    = take_beq | take_bne | take_blt | take_bge | take_j;
    assign pc_target_e = do_jalr_e ? jalr_addr : branch_addr;

    initial begin
        reg_we_m      = 1'b0;
        mem_we_m      = 1'b0;
        result_mux_m  = 2'b00;
        rd_m          = 5'd0;
        pc4_m         = 32'd0;
        write_data_m  = 32'd0;
        alu_res_m     = 32'd0;
    end

    always @(posedge clk_i) begin
        reg_we_m      <= reg_we_e;
        mem_we_m      <= mem_we_e;
        result_mux_m  <= result_mux_e;
        rd_m          <= rd_e;
        pc4_m         <= pc4_e;
        write_data_m  <= src_b_data;
        alu_res_m     <= alu_res;
    end

endmodule
