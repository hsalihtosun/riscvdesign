module reg_file_core (
    input  wire        clk_i,
    input  wire        rst_n,
    input  wire        we_i, // write enable
    input  wire [4:0]  ra1_i,
    input  wire [4:0]  ra2_i,
    input  wire [4:0]  wa_i, // write register no
    input  wire [31:0] wd_i,
    output wire [31:0] rd1_o,
    output wire [31:0] rd2_o
);

    reg [31:0] register [0:31];
    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1) begin
            register[i] = 32'b0;
        end
    end

    wire write_enable;
    assign write_enable = we_i & |wa_i;


    always @(posedge clk_i) begin
        if (write_enable) begin
            register[wa_i] <= wd_i;
        end
    end

    assign rd1_o = register[ra1_i];
    assign rd2_o = register[ra2_i];

endmodule
