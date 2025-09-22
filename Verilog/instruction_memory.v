module instruction_memory(
    input  wire        reset_n,
    input  wire [31:0] addr_i,
    output wire [31:0] instr_o    // okunan talimat
);

    localparam rom_depth = 1024;       // sözcük sayısı
    localparam data_w    = 32;         // bit / sözcük

    reg [data_w-1:0] rom_mem [0:rom_depth-1];

    assign instr_o =  rom_mem[addr_i[31:2]];

    initial begin
        $readmemh("imem.hex", rom_mem);
    end

endmodule
