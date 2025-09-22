module alu_decoder_core (
    input  [1:0] alu_op,
    input  [2:0] f3,
    input  [6:0] f7,
    input  [6:0] opcode,
    output [4:0] alu_sel //ALUCTRL
);

    wire e00 = ~alu_op[1] & ~alu_op[0];   // 00 I‑type
    wire e01 = ~alu_op[1] &  alu_op[0];   // 01  Branch  (SUB)
    wire e10 =  alu_op[1] & ~alu_op[0];   // 10 R‑type

    wire f000 = ~f3[2] & ~f3[1] & ~f3[0];
    wire f001 = ~f3[2] & ~f3[1] &  f3[0];
    wire f010 = ~f3[2] &  f3[1] & ~f3[0];
    wire f100 =  f3[2] & ~f3[1] & ~f3[0];
    wire f101 =  f3[2] & ~f3[1] &  f3[0];
    wire f110 =  f3[2] &  f3[1] & ~f3[0];
    wire f111 =  f3[2] &  f3[1] &  f3[0];

    wire i_slti_case  = e00 & f010 & (opcode == 7'b0010011);
    wire i_xori_case  = e00 & f100 & (opcode == 7'b0010011);
    wire i_ori_case   = e00 & f110 & (opcode == 7'b0010011);
    wire i_andi_case  = e00 & f111 & (opcode == 7'b0010011);
    wire i_slli_case  = e00 & f001 & (opcode == 7'b0010011) & (f7 == 7'b0000000);
    wire i_srli_case  = e00 & f101 & (opcode == 7'b0010011) & (f7 == 7'b0000000);
    wire i_srai_case  = e00 & f101 & (opcode == 7'b0010011) & (f7 == 7'b0100000);
    wire i_rori_case  = e00 & f101 & (opcode == 7'b0011011) & (f7 == 7'b0100000);

    wire i_bclri_case = e00 & f001 & (opcode == 7'b0010011) & (f7 == 7'b0100111);
    wire i_bseti_case = e00 & f001 & (opcode == 7'b0010011) & (f7 == 7'b0101010);

    wire sub_case    = f000 & (opcode == 7'b0110011) & (f7 == 7'b0100000);

    wire r_andn_case = f111 & (opcode == 7'b0100001) & (f7 == 7'b0100001);
    wire r_clz_case  = f000 & (opcode == 7'b0100010) & (f7 == 7'b0100010);
    wire r_cpop_case = f000 & (opcode == 7'b0100011) & (f7 == 7'b0100011);
    wire r_ctz_case  = f000 & (opcode == 7'b0100100) & (f7 == 7'b0100100);
    wire r_max_case  = f001 & (opcode == 7'b0100101) & (f7 == 7'b0100101);
    wire r_min_case  = f001 & (opcode == 7'b0100110) & (f7 == 7'b0100110);
    wire r_rol_case  = f100 & (opcode == 7'b0101001) & (f7 == 7'b0101001);
    wire r_ror_case  = f101 & (opcode == 7'b0101000) & (f7 == 7'b0101000);
    wire r_bclr_case = f001 & (opcode == 7'b0100111) & (f7 == 7'b0100111);

    wire r_bset_case = f001 & (opcode == 7'b0101010) & (f7 == 7'b0101010);
    wire r_xor_case  = f100 & (opcode == 7'b0110011) & (f7 == 7'b0000000);

    reg [4:0] temp;
    always @(*) begin
        temp = 5'b0_0000;              // varsayılan  ADD

        //---------- Branch (SUB)
        if (e01)
            temp = 5'b0_0001;

        //---------- R‑type
        if (e10) begin
            if      (sub_case)                 temp = 5'b0_0001;
            else if (r_xor_case)               temp = 5'b1_0010;
            else if (r_clz_case)               temp = 5'b0_1001;
            else if (r_cpop_case)              temp = 5'b0_1010;
            else if (r_ctz_case)               temp = 5'b0_1011;
            else if (r_bclr_case)              temp = 5'b1_0000;
            else if (r_bset_case)              temp = 5'b1_0001;
            else if (f000)                     temp = 5'b0_0000;
            else if (f001 & ~r_max_case
                               & ~r_min_case
                               & ~r_bclr_case
                               & ~r_bset_case) temp = 5'b0_0100;
            else if (r_max_case)               temp = 5'b0_1100;
            else if (r_min_case)               temp = 5'b0_1101;
            else if (r_rol_case)               temp = 5'b0_1110;
            else if (r_ror_case)               temp = 5'b0_1111;
            else if (f010)                     temp = 5'b0_0101;
            else if (f101 & (f7 == 7'b0000000)) temp = 5'b0_0111;
            else if (f101 & (f7 == 7'b0100000)) temp = 5'b0_0110;
            else if (f110)                     temp = 5'b0_0011;
            else if (f111 & ~r_andn_case)      temp = 5'b0_0010;
            else if (r_andn_case)              temp = 5'b0_1000;
        end

        //---------- I‑type
        if (e00) begin
            if (i_slti_case)  temp = 5'b0_0101;
            if (i_xori_case)  temp = 5'b1_0010;
            if (i_ori_case)   temp = 5'b0_0011;
            if (i_andi_case)  temp = 5'b0_0010;
            if (i_slli_case)  temp = 5'b0_0100;
            if (i_srli_case)  temp = 5'b0_0111;
            if (i_srai_case)  temp = 5'b0_0110;
            if (i_rori_case)  temp = 5'b0_1111;
            if (i_bclri_case) temp = 5'b1_0000;
            if (i_bseti_case) temp = 5'b1_0001;
        end

        //---------- ALUOp = 11   ADD
        if (alu_op == 2'b11)
            temp = 5'b0_0000;
    end

    assign alu_sel = temp;

endmodule
