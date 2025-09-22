module imm_ext_core (
    input  wire [31:0] instr_i,
    input  wire [1:0]  sel_i,
    output reg  [31:0] imm_o
);

    wire [6:0] op_field  = instr_i[6:0];
    wire [2:0] f3_field  = instr_i[14:12];
    wire [6:0] f7_field  = instr_i[31:25];

    wire bseti_case =
          (op_field == 7'b0010011) &&
          (f3_field == 3'b001)     &&
          (f7_field == 7'b0101010);

    always @(*) begin
        if (bseti_case) begin
            // yalnızca shamt[4:0] kullanılır → zero‑extend
            imm_o = {27'd0, instr_i[24:20]};
        end
        else begin
            case (sel_i)
                2'b00: imm_o = {{20{instr_i[31]}}, instr_i[31:20]};                 // I‑type
                2'b01: imm_o = {{20{instr_i[31]}}, instr_i[31:25], instr_i[11:7]}; // S‑type
                2'b10: imm_o = {{19{instr_i[31]}}, instr_i[31], instr_i[7],
                                 instr_i[30:25], instr_i[11:8], 1'b0};             // B‑type
                2'b11: imm_o = {{11{instr_i[31]}}, instr_i[31], instr_i[19:12],
                                 instr_i[20], instr_i[30:21], 1'b0};               // J‑type
                default: imm_o = 32'd0;
            endcase
        end
    end
endmodule
