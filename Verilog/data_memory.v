`include "spi_master.v"
`include "spi_slave.v"
`include "pwm.v"

module data_mem_unit (
    input  wire        clk,
    input  wire        rst,
    input  wire        wr_en,
    input  wire [31:0] addr,
    input  wire [31:0] wr_data,
    output wire [31:0] rd_data
);

    reg [31:0] ram [0:1023];

    // ------------------- adres sabitleri --------------------
    localparam SLAVE_ROM_BASE  = 32'd200;  // 200 .. 210  -> ROM[0] .. ROM[10]
    localparam SLAVE_ROM_END   = SLAVE_ROM_BASE + 11;

    localparam SPI_CTRL_ADDR   = 32'd1020;
    localparam SPI_TX_ADDR     = 32'd1021;
    localparam SPI_RX_ADDR     = 32'd1022;
    localparam SPI_RX_BUF_BASE = 32'd100;  // 100 .. 110

    localparam PWM_CTRL_ADDR   = 32'd1010;
    localparam PWM_PERIOD_ADDR = 32'd1011;
    localparam PWM_DUTY_ADDR   = 32'd1012;
    localparam PWM_STAT_ADDR   = 32'd1013;

    // ----------------- SPI master kontrol ------------------
    reg  [7:0] spi_divider = 8'd4;
    reg        spi_cpol    = 1'b0;
    reg        spi_cpha    = 1'b0;
    reg  [7:0] spi_tx_reg  = 8'd0;
    reg        spi_start_pulse;

    wire spi_busy, spi_done;
    wire [7:0] spi_rx_data;
    wire spi_sclk, spi_mosi, spi_cs;
    wire spi_miso_from_slave;

    // --------------- slave ROM yazma sinyalleri ------------
    wire        srom_wr_en   = wr_en &&
                               (addr >= SLAVE_ROM_BASE) &&
                               (addr <  SLAVE_ROM_END);

    wire [31:0] addr_diff    = addr - SLAVE_ROM_BASE; // ara sinyal
    wire [3:0]  srom_wr_addr = addr_diff[3:0];        // 0 .. 10
    wire [7:0]  srom_wr_data = wr_data[7:0];

    // -------------------- SPI master -----------------------
    simple_spi_master spi0 (
        .clk     (clk),
        .rst_n   (rst),
        .start   (spi_start_pulse),
        .tx_data (spi_tx_reg),
        .divider ({8'd0, spi_divider}),
        .cpol    (spi_cpol),
        .cpha    (spi_cpha),
        .busy    (spi_busy),
        .done    (spi_done),
        .rx_data (spi_rx_data),
        .sclk    (spi_sclk),
        .mosi    (spi_mosi),
        .miso    (spi_miso_from_slave),
        .cs      (spi_cs)
    );

    // -------------------- SPI slave ------------------------
    simple_spi_slave #(.ROM_SIZE(11)) spi_slave0 (
        .clk          (clk),
        .rst_n        (rst),
        .sclk         (spi_sclk),
        .cs           (spi_cs),
        .mosi         (spi_mosi),
        .miso         (spi_miso_from_slave),
        .cpol         (spi_cpol),
        .cpha         (spi_cpha),
        .rom_wr_en    (srom_wr_en),
        .rom_wr_addr  (srom_wr_addr),
        .rom_wr_data  (srom_wr_data)
    );

    // ----------------------- PWM ---------------------------
    reg        pwm_enable     = 1'b0;
    reg [31:0] pwm_period_reg = 32'd10;
    reg [31:0] pwm_duty_reg   = 32'd2;
    wire       pwm_out_wire;

    simple_pwm #(.WIDTH(32)) pwm0 (
        .clk     (clk),
        .rst_n   (rst),
        .enable  (pwm_enable),
        .period  (pwm_period_reg),
        .duty    (pwm_duty_reg),
        .pwm_out (pwm_out_wire)
    );

    // ------------- RX tarafinda blok saklama ----------------
    reg [3:0] spi_rx_ptr;  // 0 .. 10

    always @(posedge clk) begin
        spi_start_pulse <= 1'b0;   // 1 clock temizle

        if (!rst) begin
            spi_rx_ptr <= 4'd0;
        end else begin
            // ------------ CPU yazmalari ---------------
            if (wr_en) begin
                ram[addr] <= wr_data;

                // PWM kayitlari
                if (addr == PWM_CTRL_ADDR)        pwm_enable     <= wr_data[0];
                else if (addr == PWM_PERIOD_ADDR) pwm_period_reg <= wr_data;
                else if (addr == PWM_DUTY_ADDR)   pwm_duty_reg   <= wr_data;

                // SPI kontrol
                if (addr == SPI_CTRL_ADDR) begin
                    if (wr_data[15:8] != 8'd0) spi_divider <= wr_data[15:8];
                    spi_cpol  <= wr_data[1] ? wr_data[1] : spi_cpol;
                    spi_cpha  <= wr_data[2] ? wr_data[2] : spi_cpha;
                    if (wr_data[0]) spi_start_pulse <= 1'b1; // start = 1
                end else if (addr == SPI_TX_ADDR) begin
                    spi_tx_reg <= wr_data[7:0];
                end
            end

            // ----------- SPI master RX bitti -----------
            if (spi_done) begin
                ram[SPI_RX_ADDR]                  <= {24'd0, spi_rx_data};
                ram[SPI_RX_BUF_BASE + spi_rx_ptr] <= {24'd0, spi_rx_data};

                if (spi_rx_ptr < 4'd10)
                    spi_rx_ptr <= spi_rx_ptr + 1'b1;
            end
        end
    end

    // --------------------- OKUMA mux'u ---------------------
    wire [31:0] spi_ctrl_rd = { spi_divider,
                                5'd0, 13'd0,
                                spi_cpha, spi_cpol,
                                spi_busy, spi_done, 2'd0 };

    wire [31:0] pwm_ctrl_rd = {31'd0, pwm_enable};
    wire [31:0] pwm_stat_rd = {31'd0, pwm_out_wire};

    assign rd_data = (!rst) ? 32'd0 :
                     (addr == PWM_CTRL_ADDR)   ? pwm_ctrl_rd   :
                     (addr == PWM_PERIOD_ADDR) ? pwm_period_reg :
                     (addr == PWM_DUTY_ADDR)   ? pwm_duty_reg   :
                     (addr == PWM_STAT_ADDR)   ? pwm_stat_rd    :
                     (addr == SPI_CTRL_ADDR)   ? spi_ctrl_rd    :
                     (addr == SPI_RX_ADDR)     ? ram[SPI_RX_ADDR] :
                                                 ram[addr];
endmodule
