module simple_spi_master #(
    parameter SYS_WIDTH = 16
)(
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  start,
    input  wire [7:0]            tx_data,
    input  wire [SYS_WIDTH-1:0]  divider,
    input  wire                  cpol,
    input  wire                  cpha,
    output reg                   busy,
    output reg                   done,
    output reg  [7:0]            rx_data,
    output reg                   sclk,
    output reg                   mosi,
    input  wire                  miso,
    output reg                   cs
);

    reg [SYS_WIDTH-1:0] div_cnt;
    reg [3:0]           bit_cnt;
    reg [7:0]           shifter_tx;
    reg [7:0]           shifter_rx;

    wire div_hit = (div_cnt == divider);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            busy        <= 1'b0;
            done        <= 1'b0;
            sclk        <= 1'b0;
            cs          <= 1'b1;
            div_cnt     <= {SYS_WIDTH{1'b0}};
            bit_cnt     <= 4'd0;
            mosi        <= 1'b0;
            shifter_tx  <= 8'd0;
            shifter_rx  <= 8'd0;
            rx_data     <= 8'd0;
        end else begin
            done <= 1'b0;   // darbe temizle

            if (start && !busy) begin
                busy        <= 1'b1;
                cs          <= 1'b0;
                div_cnt     <= {SYS_WIDTH{1'b0}};
                bit_cnt     <= 4'd8;
                shifter_tx  <= tx_data;
                shifter_rx  <= 8'd0;
                sclk        <= cpol;
                mosi        <= tx_data[7];
            end

            if (busy) begin
                div_cnt <= div_hit ? {SYS_WIDTH{1'b0}} : div_cnt + 1'b1;

                if (div_hit) begin
                    sclk <= ~sclk;

                    if (bit_cnt != 0) begin
                        shifter_rx <= {shifter_rx[6:0], miso}; // 8 bit toplanana kadar
                        shifter_tx <= {shifter_tx[6:0], 1'b0};
                        mosi       <= shifter_tx[6];
                        bit_cnt    <= bit_cnt - 1'b1;
                    end
                    else begin
                        busy    <= 1'b0;
                        done    <= 1'b1;
                        cs      <= 1'b1;
                        sclk    <= cpol;
                        rx_data <= shifter_rx;
                    end
                end
            end
        end
    end
endmodule
