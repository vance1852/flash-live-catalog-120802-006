// 台架对外部信号做同拍采样，用于比较仿真记录。
module fixture_sampler(
    input wire clk,
    input wire reset,
    input wire [15:0] fixture_pins,
    output reg [15:0] observed
);
    always @(posedge clk) begin
        if (reset)
            observed <= 16'h0000;
        else
            observed <= fixture_pins;
    end
endmodule
