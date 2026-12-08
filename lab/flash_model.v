// 台架模型，busy 和断电行为由 Flash 端发出，与被测控制器无关。
module flash_model #(
    parameter SIZE=16384, WORK_TICKS=480, CONTROL_TICKS=11
)(
    input wire clk, chip_select_n, sclk, mosi,
    output reg miso, busy, suspended
);
    reg [7:0] data [0:SIZE-1];
    reg [7:0] staging [0:63];
    reg old_sclk, old_cs, armed;
    reg [7:0] command, incoming, outgoing, octet;
    reg [23:0] address;
    integer bits_seen, stage_count, timer, control_timer, control_kind;
    integer i, byte_count, write_count;
    reg [4095:0] storage_image;
    reg [23:0] write_address;
    reg [7:0] write_page [0:63];
    initial begin
        for (i=0; i<SIZE; i=i+1)
            data[i] = 8'hff;
        if ($value$plusargs("boot_image=%s", storage_image))
            $readmemh(storage_image, data);
        old_sclk=0;
        old_cs=1;
        armed=0;
        busy=0;
        suspended=0;
        miso=1;
        timer=0;
        control_timer=0;
    end
    always @(posedge clk) begin
        old_sclk<=sclk;
        old_cs<=chip_select_n;
        if (control_timer > 0) begin
            control_timer <= control_timer-1;
            if (control_timer==1)
                suspended <= control_kind==1;
        end
        if (busy && !suspended && timer > 0) begin
            timer <= timer-1;
            if (timer==1) begin
                busy<=0;
                for (i=0; i<write_count; i=i+1)
                    data[(write_address+i)%SIZE]<=data[(write_address+i)%SIZE]&write_page[i];
            end
        end
        if (old_cs && !chip_select_n) begin
            bits_seen=0;
            byte_count=0;
            stage_count=0;
            address=0;
            command=0;
            incoming=0;
            miso<=1;
        end
        if (!chip_select_n && !old_sclk && sclk) begin
            incoming={incoming[6:0],mosi};
            bits_seen=bits_seen+1;
            if (bits_seen%8==0) begin
                octet=incoming;
                if (byte_count==0)
                    command=octet;
                else if ((command==8'h02 || command==8'h03) && byte_count<=3)
                    address={address[15:0],octet};
                else if (command==8'h02 && stage_count<64) begin
                    staging[stage_count]=octet;
                    stage_count=stage_count+1;
                end
                byte_count=byte_count+1;
            end
        end
        if (!chip_select_n && old_sclk && !sclk) begin
            if (bits_seen%8==0) begin
                if (command==8'h05 && byte_count>=1)
                    outgoing={6'b0,suspended,busy};
                else if (command==8'h03 && byte_count>=4 && (!busy || (suspended && address[23:6] != write_address[23:6]))) begin
                    outgoing=data[address%SIZE];
                    address=address+1'b1;
                end
                else
                    outgoing=8'hff;
            end
            else
                outgoing={outgoing[6:0],1'b1};
            miso <= outgoing[7];
        end
        if (!old_cs && chip_select_n) begin
            if (command==8'h06 && !busy)
                armed<=1;
            if (command==8'h02 && armed && !busy && stage_count>0) begin
                armed<=0;
                busy<=1;
                suspended<=0;
                timer<=WORK_TICKS;
                write_address<=address;
                write_count<=stage_count;
                for (i=0;i<stage_count;i=i+1)
                    write_page[i]<=staging[i];
            end
            if (command==8'h75 && busy && !suspended && control_timer==0) begin
                control_kind<=1;
                control_timer<=CONTROL_TICKS;
            end
            if (command==8'h7a && busy && suspended && control_timer==0) begin
                control_kind<=0;
                control_timer<=CONTROL_TICKS;
            end
        end
    end
endmodule

