`timescale 1ns/1ps
module replay;
    reg clk = 0, reset = 1;
    reg [15:0] fixture_pins = 0;
    wire [15:0] observed;
    reg [15:0] words [0:65535];
    reg [4095:0] source, wave;
    integer points, cycle;

    fixture_sampler sampler(clk, reset, fixture_pins, observed);
    always #5 clk = ~clk;

    initial begin
        if (!$value$plusargs("source=%s", source) ||
            !$value$plusargs("wave=%s", wave) ||
            !$value$plusargs("points=%d", points) || points <= 0 || points > 65536) begin
            $display("缺少有效的台架输入参数");
            $finish_and_return(2);
        end
        $readmemh(source, words, 0, points-1);
        $dumpfile(wave);
        $dumpvars(0, replay);
        @(negedge clk);
        if (observed !== 16'h0000)
            $finish_and_return(1);
        reset = 0;
        for (cycle = 0; cycle < points; cycle = cycle + 1) begin
            fixture_pins = words[cycle];
            @(negedge clk);
            if ((^fixture_pins === 1'bx) || observed !== fixture_pins)
                $finish_and_return(1);
            $display("%d %04h", cycle, observed);
        end
        $finish;
    end
endmodule
