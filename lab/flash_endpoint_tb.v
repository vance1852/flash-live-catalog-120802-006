`timescale 1ns/1ps
module flash_endpoint_tb;
    reg clk=0, cs_n=1, sclk=0, mosi=0;
    wire miso,busy,suspended;
    reg [7:0] received;
    integer k,ticks=0, started, first_byte, suspend_cmd;
    flash_model flash(clk,cs_n,sclk,mosi,miso,busy,suspended);
    always #5 clk=~clk;
    always @(posedge clk) ticks<=ticks+1;
    task open_frame;
        begin @(negedge clk); cs_n=0; end
    endtask
    task close_frame;
        begin @(negedge clk); cs_n=1; repeat (2) @(negedge clk); end
    endtask
    task serial_byte;
        input [7:0] data;
        begin
            for (k=7;k>=0;k=k-1) begin
                @(negedge clk); sclk=0; mosi=data[k];
                @(negedge clk); sclk=1; received[k]=miso;
            end
            @(negedge clk); sclk=0;
        end
    endtask
    task address;
        input [23:0] addr;
        begin serial_byte(addr[23:16]); serial_byte(addr[15:8]); serial_byte(addr[7:0]); end
    endtask
    initial begin
        $dumpfile("out/flash-endpoint.vcd");
        $dumpvars(0,flash_endpoint_tb);
        open_frame;
        serial_byte(8'h06);
        close_frame;
        open_frame;
        serial_byte(8'h02);
        address(24'h000180);
        serial_byte(8'h9c);
        close_frame;
        if (!busy) $finish_and_return(1);
        if ($test$plusargs("suspend")) begin
            started=ticks;
            open_frame;
            serial_byte(8'h75);
            close_frame;
            suspend_cmd=ticks;
            wait(suspended);
            @(negedge clk);
            $display("暂停请求完成后至暂停生效间隔 %0d 拍",ticks-suspend_cmd);
            open_frame;
            serial_byte(8'h03);
            address(24'h000013);
            serial_byte(8'hff);
            first_byte=ticks-started;
            if (received!==8'hff || first_byte>168 || !busy) $finish_and_return(2);
            close_frame;
            $display("忙时经过暂停的首字节 %0d 拍",first_byte);
            open_frame;
            serial_byte(8'h7a);
            close_frame;
            wait(!suspended);
        end else begin
            started=ticks;
            wait(!busy);
            @(negedge clk);
            open_frame;
            serial_byte(8'h03);
            address(24'h000013);
            serial_byte(8'hff);
            first_byte=ticks-started;
            close_frame;
            if (received!==8'hff || first_byte<=168) $finish_and_return(3);
            $display("忙后再读的首字节 %0d 拍",first_byte);
        end
        wait(!busy);
        @(negedge clk);
        open_frame;
        serial_byte(8'h03);
        address(24'h000180);
        serial_byte(8'hff);
        if(received!==8'h9c) $finish_and_return(4);
        close_frame;
        $display("端点编程回读 0x%02h",received);
        $finish;
    end
    initial begin
        #15000;
        $finish_and_return(5);
    end
endmodule

