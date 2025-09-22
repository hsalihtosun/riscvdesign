module main_decoder_core(
    input  [6:0] opcode_in,
    input  [2:0] f3_in,
    input  [6:0] f7_in,
    output       reg_we,
    output       alu_src_sel,
    output       mem_we,
    output [1:0] result_mux, // ALU,LW,JAL
    output       do_beq,
    output       do_bne,
    output       do_blt,
    output       do_bge,
    output       do_jal,
    output       do_jalr,
    output [1:0] imm_sel,
    output [1:0] alu_op_out
);

    wire isCLZ   = (opcode_in == 7'b0100010) && (f7_in == 7'b0100010) && (f3_in == 3'b000);
    wire isCPOP  = (opcode_in == 7'b0100011) && (f7_in == 7'b0100011) && (f3_in == 3'b000);
    wire isCTZ   = (opcode_in == 7'b0100100) && (f7_in == 7'b0100100) && (f3_in == 3'b000);
    wire isMAX   = (opcode_in == 7'b0100101) && (f7_in == 7'b0100101) && (f3_in == 3'b001);
    wire isMIN   = (opcode_in == 7'b0100110) && (f7_in == 7'b0100110) && (f3_in == 3'b001);
    wire isROLL  = (opcode_in == 7'b0101001) && (f7_in == 7'b0101001) && (f3_in == 3'b100);
    wire isROR   = (opcode_in == 7'b0101000) && (f7_in == 7'b0101000) && (f3_in == 3'b101);
    wire isANDN  = (opcode_in == 7'b0100001) && (f7_in == 7'b0100001) && (f3_in == 3'b111);

    wire isBCLR  = (opcode_in == 7'b0100111) && (f7_in == 7'b0100111) && (f3_in == 3'b001);
    wire isBSET  = (opcode_in == 7'b0101010) && (f7_in == 7'b0101010) && (f3_in == 3'b001);

    wire isRORI  = (opcode_in == 7'b0011011) && (f7_in == 7'b0100000) && (f3_in == 3'b101);

    assign do_jal  = (opcode_in == 7'b1101111);
    assign do_jalr = (opcode_in == 7'b1100111);

    assign reg_we =
          (opcode_in == 7'b0110011)  ||   // R‑type
          (opcode_in == 7'b0010011)  ||   // I‑type
          (opcode_in == 7'b0011011)  ||   // RORI
          (opcode_in == 7'b0000011)  ||   // LW
          isCLZ   || isCPOP || isCTZ ||
          isMAX   || isMIN  ||
          isROLL  || isROR  ||
          isANDN  || isBCLR || isBSET ||
          do_jal  || do_jalr;

    assign mem_we = (opcode_in == 7'b0100011) && (f3_in == 3'b010);  // SW

    assign alu_src_sel =
          (opcode_in == 7'b0010011) ||        // immediates
          (opcode_in == 7'b0011011) ||        // RORI
          (opcode_in == 7'b0000011) ||        // LW
          ((opcode_in == 7'b0100011) && (f3_in == 3'b010)) || // SW
          do_jalr;

    wire isBranchOp = (opcode_in == 7'b1100011);

    assign do_beq = isBranchOp & (f3_in == 3'b000);
    assign do_bne = isBranchOp & (f3_in == 3'b001);
    assign do_blt = isBranchOp & (f3_in == 3'b100);
    assign do_bge = isBranchOp & (f3_in == 3'b101);

    assign imm_sel = (opcode_in == 7'b0100011) ? 2'b01 :   // S‑type
                     (opcode_in == 7'b1100011) ? 2'b10 :   // B‑type
                     (opcode_in == 7'b1101111) ? 2'b11 :   // J‑type
                                                  2'b00;   // I‑type

    assign result_mux = (opcode_in == 7'b0000011) ? 2'b01 :   // LW
                        (do_jal | do_jalr)        ? 2'b10 :   // JAL / JALR
                                                      2'b00;  // ALU & özel fns.

    assign alu_op_out =
        ((opcode_in == 7'b0110011)  ||   
         isCLZ || isCPOP || isCTZ ||
         isMAX || isMIN  ||
         isROLL|| isROR  ||
         isANDN || isBCLR || isBSET) ? 2'b10 : // R‑type
        (opcode_in == 7'b1100011)   ? 2'b01 : // Branch
                                       2'b00;   // I‑type, LW, SW, RORI
endmodule
