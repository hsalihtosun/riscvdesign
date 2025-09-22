module simple_pwm #(
    parameter WIDTH = 32 
)(
    input  wire                  clk,       
    input  wire                  rst_n,     
    input  wire                  enable,    
    input  wire [WIDTH-1:0]      period,    
    input  wire [WIDTH-1:0]      duty,      
    output reg                   pwm_out     
);

    // Periyot sıfır girilirse 1 olarak kabul et
    wire [WIDTH-1:0] period_eff = (period == {WIDTH{1'b0}}) ? 1 : period;

    // Sayaç
    reg [WIDTH-1:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt     <= {WIDTH{1'b0}};
            pwm_out <= 1'b0;
        end
        else if (!enable) begin
            cnt     <= {WIDTH{1'b0}};
            pwm_out <= 1'b0;
        end
        else begin
            if (cnt == period_eff - 1)
                cnt <= {WIDTH{1'b0}};
            else
                cnt <= cnt + 1'b1;

            // PWM çıkışı: sayaç < duty olduğunda 1
            pwm_out <= (cnt < duty);
        end
    end
endmodule