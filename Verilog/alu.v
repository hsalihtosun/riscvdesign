module ALU (
    input  [31:0] src_a,
    input  [31:0] src_b,
    input  [4:0]  alu_ctrl,
    output        ovf,
    output        carry_flag,
    output        zero_flag,
    output        neg_flag,
    output [31:0] res_out
);

    
    wire s4 = alu_ctrl[4];   // BCLR/BSET/XOR seçici
    wire s3 = alu_ctrl[3];
    wire s2 = alu_ctrl[2];
    wire s1 = alu_ctrl[1];
    wire s0 = alu_ctrl[0];

    
    wire [31:0] b_xor = src_b ^ {32{s0}};
    wire [32:0] add64   = {1'b0, src_a} + {1'b0, b_xor} + s0;
    wire [31:0] add_sum = add64[31:0];
    wire        add_cout = add64[32];

    
    reg  [31:0] shift_left, shift_right_log, shift_right_arith;
    reg  [31:0] rotate_left_val, rotate_right_val;
    reg  [4:0]  shamt;

    always @(*) begin
        shamt = src_b[4:0];

        
        shift_left        = src_a << shamt;
        shift_right_log   = src_a >> shamt;
        shift_right_arith = $signed(src_a) >>> shamt;

        
        if (shamt == 5'd0) begin
            rotate_left_val  = src_a;
            rotate_right_val = src_a;
        end
        else begin
            rotate_left_val  = (src_a << shamt) | (src_a >> (32 - shamt));
            rotate_right_val = (src_a >> shamt) | (src_a << (32 - shamt));
        end
    end

    wire [31:0] logic_and   = src_a &  src_b;
    wire [31:0] logic_or    = src_a |  src_b;
    wire [31:0] logic_andn  = src_a & ~src_b;
    wire [31:0] logic_xor   = src_a ^  src_b;

    
    wire [31:0] bit_mask     = (32'h1 << src_b[4:0]);
    wire [31:0] bclr_result  = src_a & ~bit_mask;
    wire [31:0] bset_result  = src_a |  bit_mask;

    
    wire signed [31:0] as_signed = src_a;
    wire signed [31:0] bs_signed = src_b;

    wire [31:0] max_result  = (as_signed >= bs_signed) ? src_a : src_b;
    wire [31:0] min_result  = (as_signed <= bs_signed) ? src_a : src_b;

    wire        slt_signed  = (as_signed <  bs_signed);
    wire [31:0] slt_result  = {31'd0, slt_signed};

    // CLZ
    reg  [31:0] clz_result; reg clz_found; integer i;
    always @(*) begin
        clz_result = 32'd32; clz_found = 1'b0;
        for (i = 31; i >= 0; i = i - 1)
            if (!clz_found && src_a[i]) begin
                clz_result = 31 - i; clz_found = 1'b1;
            end
    end

    // CPOP
    reg [31:0] cpop_result; integer j;
    always @(*) begin
        cpop_result = 0;
        for (j = 0; j < 32; j = j + 1)
            if (src_a[j]) cpop_result = cpop_result + 1;
    end

    // CTZ
    reg [31:0] ctz_result; integer k;
    always @(*) begin
        ctz_result = 32'd32;
        for (k = 0; k < 32; k = k + 1)
            if (src_a[k] && ctz_result == 32'd32) ctz_result = k;
    end

    reg [31:0] res;
    always @(*) begin
        if (s4) begin
            if (~s3 & ~s2 & ~s1)
                res = s0 ? bset_result : bclr_result;
            else if (~s3 & ~s2 &  s1 & ~s0)
                res = logic_xor;
            else
                res = 32'h0;
        end
        else begin

            res = 32'h0;
            if      (~s3 & ~s2 & ~s1 & ~s0) res = add_sum;            // ADD
            else if (~s3 & ~s2 & ~s1 &  s0) res = add_sum;            // SUB
            else if (~s3 & ~s2 &  s1 &  s0) res = logic_or;           // OR
            else if (~s3 & ~s2 &  s1 & ~s0) res = logic_and;          // AND
            else if (~s3 &  s2 & ~s1 & ~s0) res = shift_left;         // SLL
            else if (~s3 &  s2 & ~s1 &  s0) res = slt_result;         // SLT
            else if (~s3 &  s2 &  s1 & ~s0) res = shift_right_arith;  // SRA
            else if (~s3 &  s2 &  s1 &  s0) res = shift_right_log;    // SRL
            else if ( s3 & ~s2 & ~s1 & ~s0) res = logic_andn;         // ANDN
            else if ( s3 & ~s2 & ~s1 &  s0) res = clz_result;         // CLZ
            else if ( s3 & ~s2 &  s1 & ~s0) res = cpop_result;        // CPOP
            else if ( s3 & ~s2 &  s1 &  s0) res = ctz_result;         // CTZ
            else if ( s3 &  s2 & ~s1 & ~s0) res = max_result;         // MAX
            else if ( s3 &  s2 & ~s1 &  s0) res = min_result;         // MIN
            else if ( s3 &  s2 &  s1 & ~s0) res = rotate_left_val;    // ROL
            else if ( s3 &  s2 &  s1 &  s0) res = rotate_right_val;   // ROR
        end
    end
    assign res_out = res;

    assign carry_flag = 
         (alu_ctrl == 5'b0_0101) ? 1'b0 : //SLT
         (~s4) & (~s1) & add_cout & (~s3); //ADD ve SUB'da carry bitini ata

    assign ovf =
         (alu_ctrl == 5'b0_0101) ? 1'b0 : //SLT
         (~s4) & (~s3) & (~s1) & // ADDveSUB'da
         (src_a[31] ^ b_xor[31]) & //işaretler eşitse
         (src_a[31] ^ add_sum[31]);

    assign zero_flag = (res_out == 32'd0);
    assign neg_flag  = res_out[31];

endmodule
