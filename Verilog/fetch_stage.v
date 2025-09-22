module fetch_stage (
    input  wire        clk_i,
    input  wire        rst_i,

    input  wire        redirect_i,
    input  wire [31:0] pc_target_i,

    output wire [31:0] instr_d_o,
    output wire [31:0] pc_d_o,
    output wire [31:0] pc4_d_o
);

    reg  [31:0] pc_r;
    reg  [31:0] instr_pipe_r;
    reg  [31:0] pc_pipe_r;
    reg  [31:0] pc4_pipe_r;
    wire [31:0] pc4_next = pc_r + 32'd4;
    wire [31:0] pc_next  = redirect_i ? pc_target_i : pc4_next;


    initial begin
        pc_r         = 32'd0;
        instr_pipe_r = 32'd0;
        pc_pipe_r    = 32'd0;
        pc4_pipe_r   = 32'd0;
    end

    always @(posedge clk_i) begin
        pc_r <= pc_next;
    end

    wire [31:0] instr_word;

    instruction_memory imem (
        .reset_n (rst_i),
        .addr_i  (pc_r),
        .instr_o (instr_word)
    );

    

    always @(posedge clk_i) begin
            instr_pipe_r <= instr_word;
            pc_pipe_r    <= pc_r;
            pc4_pipe_r   <= pc4_next;
    end

    assign instr_d_o = instr_pipe_r;
    assign pc_d_o    = pc_pipe_r;
    assign pc4_d_o   = pc4_pipe_r;

endmodule
