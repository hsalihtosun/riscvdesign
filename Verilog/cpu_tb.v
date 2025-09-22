`timescale 1ns/1ps
module tb_cpu;

    reg clk = 1'b0;
    reg rst;

    cpu uut ( .clk(clk), .rst(rst) );

    integer i;

    always #10 clk = ~clk;

    initial begin
        rst <= 1'b0;              // global reset
        #200;
        rst <= 1'b1;              //
        #25000;
        $finish;
    end

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0);             // tüm hiyerarşi kökü

        for (i = 0; i < 1024; i = i + 1)
            $dumpvars(1,
                tb_cpu.uut.mem_stage.dmem.ram[i]);

        for (i = 0; i < 32; i = i + 1)
            $dumpvars(1,
                tb_cpu.uut.id_stage.rf.register[i]);
    end

endmodule
