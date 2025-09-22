module simple_spi_slave #(
    parameter ROM_SIZE = 11
)(
    input  wire clk,             
    input  wire rst_n,          

    // SPI sinyalleri
    input  wire sclk,
    input  wire cs,         
    input  wire mosi,
    output reg  miso,
    input  wire cpol,
    input  wire cpha,

    // ROM yazma portu
    input  wire       rom_wr_en,
    input  wire [3:0] rom_wr_addr,
    input  wire [7:0] rom_wr_data
);

    //  ROM 
    reg [7:0] rom [0:ROM_SIZE-1];
    integer i;
    initial begin
        for (i = 0; i < ROM_SIZE; i = i + 1)
            rom[i] = 8'd0;    
    end

    always @(posedge clk)
        if (rom_wr_en && (rom_wr_addr < ROM_SIZE))
            rom[rom_wr_addr] <= rom_wr_data;

    //  dahili kayitlar 
    reg [7:0] shifter;
    reg [3:0] bit_cnt;           // 7..0
    reg [3:0] rom_ptr;           // ROM imlec

    reg sclk_q, cs_q;
    wire sclk_toggle = sclk_q ^ sclk;   // her kenar
    wire cs_neg      =  cs_q & ~cs;     // high -> low
    wire cs_pos      = ~cs_q &  cs;     // low  -> high

    //  mantık 
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sclk_q   <= cpol;
            cs_q     <= 1'b1;
            miso     <= 1'b0;
            shifter  <= 8'd0;
            bit_cnt  <= 4'd0;
            rom_ptr  <= 4'd0;
        end else begin
            sclk_q <= sclk;
            cs_q   <= cs;

            //  transfer baslangici 
            if (cs_neg) begin
                shifter <= rom[rom_ptr];
                bit_cnt <= 4'd8;
                miso    <= rom[rom_ptr][7]; // ilk bit
            end
            //  veri kaydirma (her kenar) 
            else if (!cs && sclk_toggle) begin
                if (bit_cnt != 0) begin
                    shifter <= {shifter[6:0], 1'b0};
                    miso    <= shifter[6];
                    bit_cnt <= bit_cnt - 1'b1;
                end
            end
            //  transfer sonu 
            if (cs_pos) begin
                rom_ptr <= (rom_ptr == ROM_SIZE-1) ? 4'd0
                                                   : rom_ptr + 1'b1;
            end
        end
    end
endmodule
