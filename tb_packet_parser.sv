
`timescale 1ns/1ps

// 1. INTERFACE
interface packet_interface(input logic clk);

    logic reset;
    logic data_valid;
    logic [7:0] data_in;

    logic [7:0] address;
    logic [7:0] payload;
    logic packet_valid;
    logic crc_error;

    logic [7:0] req_addr;
    logic [7:0] req_data;
    logic req_corrupt;

    event send_req;
    event packet_done;
    event scoreboard_done;

    integer pass_count = 0;
    integer fail_count = 0;

endinterface


// 2. DRIVER
module packet_driver(packet_interface vif);

    function automatic logic [7:0] crc8_reference(
        input logic [7:0] crc_in,
        input logic [7:0] data
    );
        logic [7:0] temp;
        integer i;
        begin
            temp = crc_in ^ data;

            for (i = 0; i < 8; i = i + 1) begin
                if (temp[7])
                    temp = (temp << 1) ^ 8'h07;
                else
                    temp = temp << 1;
            end

            crc8_reference = temp;
        end
    endfunction

    task automatic send_byte(input logic [7:0] value);
        @(negedge vif.clk);
        vif.data_valid = 1'b1;
        vif.data_in = value;

        @(negedge vif.clk);
        vif.data_valid = 1'b0;
        vif.data_in = 8'h00;
    endtask

    task automatic send_packet(
        input logic [7:0] addr,
        input logic [7:0] data,
        input logic corrupt_crc
    );
        logic [7:0] crc_value;
        begin
            crc_value = crc8_reference(8'h00, addr);
            crc_value = crc8_reference(crc_value, data);

            $display("[DRIVER] ADDR=%02h DATA=%02h CRC=%02h",
                addr, data,
                corrupt_crc ? (crc_value ^ 8'h01) : crc_value);

            send_byte(8'hAA);
            send_byte(addr);
            send_byte(data);

            if (corrupt_crc)
                send_byte(crc_value ^ 8'h01);
            else
                send_byte(crc_value);
        end
    endtask

    initial begin
        forever begin
            @vif.send_req;
            send_packet(vif.req_addr, vif.req_data,
                        vif.req_corrupt);
            -> vif.packet_done;
        end
    end

endmodule


// 3. MONITOR
module packet_monitor(packet_interface vif);

    always @(negedge vif.clk) begin
        if (!vif.reset) begin

            if (vif.packet_valid === 1'b1)
                $display(
                    "[MONITOR] PACKET ACCEPTED: ADDR=%02h DATA=%02h TIME=%0t",
                    vif.address, vif.payload, $time);

            if (vif.crc_error === 1'b1)
                $display(
                    "[MONITOR] CRC ERROR DETECTED TIME=%0t",
                    $time);
        end
    end

endmodule


// 4. SCOREBOARD
module packet_scoreboard(packet_interface vif);

    function automatic logic [7:0] expected_crc(
        input logic [7:0] addr,
        input logic [7:0] data
    );
        logic [7:0] temp;
        integer i, j;
        begin
            temp = 8'h00;

            for (j = 0; j < 2; j = j + 1) begin
                if (j == 0)
                    temp = temp ^ addr;
                else
                    temp = temp ^ data;

                for (i = 0; i < 8; i = i + 1) begin
                    if (temp[7])
                        temp = (temp << 1) ^ 8'h07;
                    else
                        temp = temp << 1;
                end
            end

            expected_crc = temp;
        end
    endfunction

    logic [7:0] exp_crc;

    initial begin
        forever begin
            @vif.packet_done;
            #1;

            exp_crc = expected_crc(vif.req_addr, vif.req_data);

            if (vif.req_corrupt) begin

                if (vif.packet_valid === 1'b0 &&
                    vif.crc_error === 1'b1) begin

                    $display(
                        "[SCOREBOARD] PASS: Corrupted CRC rejected");
                    vif.pass_count = vif.pass_count + 1;
                end
                else begin
                    $error(
                        "[SCOREBOARD] FAIL: CRC error not detected");
                    vif.fail_count = vif.fail_count + 1;
                end
            end
            else begin

                if (vif.packet_valid === 1'b1 &&
                    vif.crc_error === 1'b0 &&
                    vif.address === vif.req_addr &&
                    vif.payload === vif.req_data &&
                    exp_crc === expected_crc(vif.req_addr,
                                             vif.req_data)) begin

                    $display(
                        "[SCOREBOARD] PASS: Valid packet accepted");
                    vif.pass_count = vif.pass_count + 1;
                end
                else begin
                    $error(
                        "[SCOREBOARD] FAIL: Valid packet check");
                    vif.fail_count = vif.fail_count + 1;
                end
            end

            -> vif.scoreboard_done;
        end
    end

endmodule


// 5. TEST SEQUENCE
module packet_test(packet_interface vif);

    initial begin
        vif.reset = 1'b1;
        vif.data_valid = 1'b0;
        vif.data_in = 8'h00;
        vif.req_addr = 8'h00;
        vif.req_data = 8'h00;
        vif.req_corrupt = 1'b0;

        repeat (2) @(negedge vif.clk);
        vif.reset = 1'b0;
        repeat (1) @(negedge vif.clk);

        $display("\n========== TEST 1: VALID PACKET ==========");

        vif.req_addr = 8'h12;
        vif.req_data = 8'h5A;
        vif.req_corrupt = 1'b0;

        -> vif.send_req;
        @vif.packet_done;
        @vif.scoreboard_done;

        repeat (2) @(negedge vif.clk);

        $display("\n========== TEST 2: BAD CRC ==========");

        vif.req_addr = 8'h23;
        vif.req_data = 8'hA5;
        vif.req_corrupt = 1'b1;

        -> vif.send_req;
        @vif.packet_done;
        @vif.scoreboard_done;

        repeat (2) @(negedge vif.clk);

        $display("\n========== TEST 3: VALID PACKET ==========");

        vif.req_addr = 8'h45;
        vif.req_data = 8'h67;
        vif.req_corrupt = 1'b0;

        -> vif.send_req;
        @vif.packet_done;
        @vif.scoreboard_done;

        repeat (2) @(negedge vif.clk);

        $display("\n========== TESTS COMPLETED ==========");
        $display("PASS COUNT = %0d", vif.pass_count);
        $display("FAIL COUNT = %0d", vif.fail_count);

        if (vif.fail_count == 0)
            $display("FINAL RESULT: ALL TESTS PASSED");
        else
            $display("FINAL RESULT: SOME TESTS FAILED");

        $finish;
    end

endmodule


// 6. ENVIRONMENT AND TOP MODULE
module packet_environment(packet_interface vif);

    packet_driver driver(vif);
    packet_monitor monitor(vif);
    packet_scoreboard scoreboard(vif);
    packet_test test(vif);

endmodule


module tb_packet_parser;

    logic clk = 1'b0;

    always #5 clk = ~clk;

    packet_interface intf(clk);

    packet_parser dut (
        .clk(clk),
        .reset(intf.reset),
        .data_valid(intf.data_valid),
        .data_in(intf.data_in),
        .address(intf.address),
        .payload(intf.payload),
        .packet_valid(intf.packet_valid),
        .crc_error(intf.crc_error)
    );

    packet_environment env(intf);

endmodule
