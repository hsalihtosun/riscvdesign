module wb_mux_core (
    input  wire        clk_i,
    input  wire        rst_i,
    input  wire [1:0]  src_sel_i,   // 00=ALU, 01=MEM, 10=PC+4
    input  wire [31:0] pc4_i,
    input  wire [31:0] alu_res_i,
    input  wire [31:0] mem_rd_i,
    output reg  [31:0] result_o
);

    always @(*) begin
        case (src_sel_i)
            2'b00: result_o = alu_res_i;   // ALU sonucu
            2'b01: result_o = mem_rd_i;    // Bellekten okunan
            2'b10: result_o = pc4_i;
            default: result_o = alu_res_i;
        endcase
    end

endmodule
