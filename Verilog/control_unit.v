module control_unit_core(
    input  [6:0] opcode_in,
    input  [6:0] f7_in,
    input  [2:0] f3_in,
    output        reg_we,
    output        alu_src_sel,
    output        mem_we,
    output [1:0]  result_mux,
    output        do_beq,
    output        do_bne,
    output        do_jal,
    output        do_jalr,
    output        do_blt,
    output        do_bge,
    output [1:0]  imm_sel,
    output [4:0]  alu_ctrl_out
);

    wire [1:0] alu_op_bus;

    main_decoder_core md (
        .opcode_in   (opcode_in),
        .f3_in       (f3_in),
        .f7_in       (f7_in),
        .reg_we      (reg_we),
        .alu_src_sel (alu_src_sel),
        .mem_we      (mem_we),
        .result_mux  (result_mux),
        .do_beq      (do_beq),
        .do_bne      (do_bne),
        .do_blt      (do_blt),
        .do_bge      (do_bge),
        .do_jal      (do_jal),
        .do_jalr     (do_jalr),
        .imm_sel     (imm_sel),
        .alu_op_out  (alu_op_bus)
    );

    alu_decoder_core ad (
        .alu_op (alu_op_bus),
        .f3     (f3_in),
        .f7     (f7_in),
        .opcode (opcode_in),
        .alu_sel(alu_ctrl_out)
    );
endmodule
