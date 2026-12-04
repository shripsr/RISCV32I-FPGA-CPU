`timescale 1ns/1ps

module tb_data_mem;

    localparam DEPTH = 256;

    logic        clk = 0;
    logic        mem_write = 0;
    logic [3:0]  byte_en = 4'b0000;
    logic [31:0] addr = 0;
    logic [31:0] write_data = 0;
    logic [31:0] read_data;
    int errors = 0;

    // Reference model: one word per entry, same size as the DUT
    logic [31:0] model [DEPTH];

    data_mem #(.DEPTH(DEPTH)) uut (.*);

    always #5 clk = ~clk;

    task automatic expect_read(input string name, input [31:0] a, input [31:0] exp);
        addr = a; #1;
        if (read_data !== exp) begin
            $display("[FAIL] %-30s addr %h exp %h got %h", name, a, exp, read_data);
            errors++;
        end
    endtask

    // Drive inputs away from the clock edge, apply the write at the edge,
    // and update the reference model the same way
    task automatic write(input [31:0] a, input [31:0] d, input [3:0] be, input we = 1'b1);
        @(negedge clk);
        addr = a; write_data = d; byte_en = be; mem_write = we;
        @(posedge clk); #1;
        if (we) begin
            for (int b = 0; b < 4; b++)
                if (be[b]) model[a[$clog2(DEPTH)+1:2]][b*8 +: 8] = d[b*8 +: 8];
        end
        @(negedge clk); mem_write = 0; byte_en = 0;
    endtask

    initial begin
        $display("\n===== TESTING DATA MEM =====");
        for (int i = 0; i < DEPTH; i++) model[i] = 32'b0;

        // Memory starts at zero
        expect_read("initial value, word 0", 32'h0, 32'h0);
        expect_read("initial value, last word", 32'h3FC, 32'h0);

        // Full word write and read back
        write(32'h10, 32'hDEADBEEF, 4'b1111);
        expect_read("SW readback", 32'h10, 32'hDEADBEEF);

        // Byte writes land in the right lane and leave the others alone
        write(32'h20, 32'hFFFFFFFF, 4'b1111);
        write(32'h20, 32'h000000AA, 4'b0001);
        expect_read("SB lane 0", 32'h20, 32'hFFFFFFAA);
        write(32'h20, 32'h0000BB00, 4'b0010);
        expect_read("SB lane 1", 32'h20, 32'hFFFFBBAA);
        write(32'h20, 32'h00CC0000, 4'b0100);
        expect_read("SB lane 2", 32'h20, 32'hFFCCBBAA);
        write(32'h20, 32'hDD000000, 4'b1000);
        expect_read("SB lane 3", 32'h20, 32'hDDCCBBAA);

        // Halfword writes
        write(32'h30, 32'h1111_2222, 4'b1111);
        write(32'h30, 32'h0000_ABCD, 4'b0011);
        expect_read("SH low half", 32'h30, 32'h1111ABCD);
        write(32'h30, 32'h1234_0000, 4'b1100);
        expect_read("SH high half", 32'h30, 32'h1234ABCD);

        // Byte address within the word doesn't change which word is accessed
        write(32'h40, 32'hCAFEF00D, 4'b1111);
        expect_read("read via addr+1", 32'h41, 32'hCAFEF00D);
        expect_read("read via addr+2", 32'h42, 32'hCAFEF00D);
        expect_read("read via addr+3", 32'h43, 32'hCAFEF00D);

        // Neighbouring words are not disturbed
        expect_read("word before 0x40", 32'h3C, 32'h0);
        expect_read("word after 0x40", 32'h44, 32'h0);

        // mem_write = 0 must not write, even with byte enables set
        write(32'h50, 32'h12345678, 4'b1111);
        write(32'h50, 32'hFFFFFFFF, 4'b1111, 1'b0);
        expect_read("no write when mem_write=0", 32'h50, 32'h12345678);

        // Byte enables = 0 with mem_write = 1 must not write either
        write(32'h50, 32'hFFFFFFFF, 4'b0000);
        expect_read("no write when byte_en=0", 32'h50, 32'h12345678);

        // First and last words
        write(32'h0,   32'hAAAAAAAA, 4'b1111);
        write(32'h3FC, 32'h55555555, 4'b1111);
        expect_read("first word", 32'h0,   32'hAAAAAAAA);
        expect_read("last word",  32'h3FC, 32'h55555555);

        // Random writes checked against the reference model
        for (int n = 0; n < 500; n++) begin
            logic [31:0] a, d;
            logic [3:0]  be;
            a = {22'b0, 8'($urandom), 2'b00};
            d = $urandom;
            be = 4'($urandom);
            write(a, d, be);
        end
        for (int i = 0; i < DEPTH; i++)
            expect_read($sformatf("random sweep word %0d", i), i * 4, model[i]);

        if (errors == 0) $display("[PASS] data_mem: all tests passed");
        else             $display("[FAIL] data_mem: %0d errors", errors);
        $finish;
    end
endmodule
