`timescale 1ns/1ps
// 将储存器引脚读数输出给台架操作者。地址来源是公开的字库镜像接线。
module boot_endpoint_tb;
    reg clk=0, cs_n=1, sclk=0, mosi=0;
    wire miso, busy, suspended;
    reg [7:0] received;
    integer k,ticks=0, started;
    flash_model flash(clk,cs_n,sclk,mosi,miso,busy,suspended);
    always #5 clk=~clk;
    always @(posedge clk) ticks<=ticks+1;
    task serial_byte;
        input [7:0] tx;
        begin
            for (k=7;k>=0;k=k-1) begin
                @(negedge clk); sclk=0; mosi=tx[k];
                @(negedge clk); sclk=1; received[k]=miso;
            end
            @(negedge clk); sclk=0;
        end
    endtask
    task observe_byte;
        input [23:0] addr;
        begin
            started=ticks;
            @(negedge clk); cs_n=0;
            serial_byte(8'h03);
            serial_byte(addr[23:16]);
            serial_byte(addr[15:8]);
            serial_byte(addr[7:0]);
            serial_byte(8'hff);
            $display("地址=%06h 字节=%02h 时钟=%0d", addr,received,ticks-started);
            @(negedge clk); cs_n=1;
            repeat (2) @(negedge clk);
        end
    endtask
    initial begin
        $dumpfile("out/boot-endpoint.vcd");
        $dumpvars(0,boot_endpoint_tb);
        observe_byte(24'h000002);
        observe_byte(24'h000102);
        observe_byte(24'h0000ff);
        observe_byte(24'h0001ff);
        observe_byte(24'h001000);
        observe_byte(24'h0017c0);
        observe_byte(24'h002140);
        observe_byte(24'h0020c0);
        $finish;
    end
endmodule
