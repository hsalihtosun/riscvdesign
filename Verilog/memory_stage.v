module memory_stage (
    input  wire        clk_i,
    input  wire        rst_i,

    input  wire        reg_we_m_i,
    input  wire        mem_we_m_i,
    input  wire [1:0]  result_sel_m_i,
    input  wire [4:0]  rd_m_i,
    input  wire [31:0] pc4_m_i,
    input  wire [31:0] wr_data_m_i,
    input  wire [31:0] alu_res_m_i,

    output wire        reg_we_w_o,
    output wire [1:0]  result_sel_w_o,
    output wire [4:0]  rd_w_o,
    output wire [31:0] pc4_w_o,
    output wire [31:0] alu_res_w_o,
    output wire [31:0] rd_data_w_o
);

    wire [31:0] mem_rd_d;   // ara okuma verisi

    data_mem_unit dmem (
        .clk     (clk_i),
        .rst     (rst_i),
        .wr_en   (mem_we_m_i),
        .addr    (alu_res_m_i),
        .wr_data (wr_data_m_i),
        .rd_data (mem_rd_d)
    );

    reg             reg_we_m_r;
    reg      [1:0]  result_sel_m_r;
    reg      [4:0]  rd_m_r;
    reg      [31:0] pc4_m_r, alu_res_m_r, rd_data_m_r;

    always @(posedge clk_i) begin
            reg_we_m_r       <= reg_we_m_i;
            result_sel_m_r   <= result_sel_m_i;
            rd_m_r           <= rd_m_i;
            pc4_m_r          <= pc4_m_i;
            alu_res_m_r      <= alu_res_m_i;
            rd_data_m_r      <= mem_rd_d;
        
    end

    assign reg_we_w_o      = reg_we_m_r;
    assign result_sel_w_o  = result_sel_m_r;
    assign rd_w_o          = rd_m_r;
    assign pc4_w_o         = pc4_m_r;
    assign alu_res_w_o     = alu_res_m_r;
    assign rd_data_w_o     = rd_data_m_r;

endmodule
