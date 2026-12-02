`timescale 1ns/1ps

module tb_pc_reg;

    logic        clk = 0, rst = 1;
    logic [31:0] next_pc = 32'hFFFF_FFFF;
    logic [31:0] pc;
    int errors = 0;
    logic [31:0] rnd;

    pc_reg uut (.*);

    always #5 clk = ~clk;

    task automatic expect_pc(input string name, input [31:0] exp);
        if (pc !== exp) begin
            $display("[FAIL] %-24s exp %h got %h", name, exp, pc); errors++;
        end
    endtask

    // Drive inputs away from the clock edge, then check just after it
    task automatic step(input [31:0] npc);
        @(negedge clk); next_pc = npc;
        @(posedge clk); #1;
    endtask

    initial begin
        $display("\n===== TESTING PC REG =====");

        // Held in reset: pc must be 0 and ignore next_pc
        repeat (2) @(posedge clk);
        #1; expect_pc("reset value", 32'h0);

        // Release reset: pc follows next_pc each cycle
        @(negedge clk); rst = 0;
        step(32'h4);          expect_pc("load 0x4", 32'h4);
        step(32'h8);          expect_pc("load 0x8", 32'h8);
        step(32'hFFFF_FFFC);  expect_pc("load high address", 32'hFFFF_FFFC);
        step(32'h100);        expect_pc("branch/jump target", 32'h100);

        // Holds its value between clock edges
        @(negedge clk); next_pc = 32'h200; #2;
        expect_pc("no change before edge", 32'h100);
        @(posedge clk); #1;
        expect_pc("updates on edge", 32'h200);

        // Reset in the middle of running returns to 0
        @(negedge clk); rst = 1; next_pc = 32'h300;
        @(posedge clk); #1;
        expect_pc("mid-run reset", 32'h0);
        step(32'h304);        expect_pc("still in reset", 32'h0);
        @(negedge clk); rst = 0;
        step(32'h304);        expect_pc("resumes after reset", 32'h304);

        // Random sequence
        for (int i = 0; i < 1000; i++) begin
            rnd = $urandom;
            step(rnd); expect_pc("random", rnd);
        end

        if (errors == 0) $display("[PASS] pc_reg: all tests passed");
        else             $display("[FAIL] pc_reg: %0d errors", errors);
        $finish;
    end
endmodule
