`timescale 1ns/1ps

module tb_reg_file;

    logic        clk = 0, rst = 1, reg_write = 0;
    logic [4:0]  rs1_addr = 0, rs2_addr = 0, rd_addr = 0;
    logic [31:0] rd_data = 0, rs1_data, rs2_data;
    logic [31:0] model [32];
    int errors = 0;

    reg_file uut (.*);

    always #5 clk = ~clk;

    task automatic expect_reg(input string name, input [4:0] r, input [31:0] exp);
        rs1_addr = r; rs2_addr = r; #1;
        if (rs1_data !== exp || rs2_data !== exp) begin
            $display("[FAIL] %-20s x%0d exp %h rs1 %h rs2 %h", name, r, exp, rs1_data, rs2_data); errors++;
        end
    endtask

    task automatic write(input [4:0] r, input [31:0] d, input bit we = 1);
        @(negedge clk); rd_addr = r; rd_data = d; reg_write = we;
        @(posedge clk); #1; reg_write = 0;
    endtask

    logic [4:0]  r;
    logic [31:0] d;

    initial begin
        $display("\n===== TESTING REG FILE =====");
        for (int i = 0; i < 32; i++) model[i] = 0;

        // Reset
        repeat (2) @(posedge clk);
        #1; rst = 0;
        for (int i = 0; i < 32; i++) expect_reg("after reset", i[4:0], 0);

        // Write / read each register
        for (int i = 1; i < 32; i++) begin
            model[i] = 32'hA5A50000 + i;
            write(i[4:0], model[i]);
        end
        for (int i = 0; i < 32; i++) expect_reg("readback", i[4:0], model[i]);

        // x0 is hardwired to zero
        write(5'd0, 32'hDEADBEEF);
        expect_reg("x0 write ignored", 5'd0, 0);

        // reg_write = 0 must not write
        write(5'd5, 32'h12345678, 0);
        expect_reg("write disabled", 5'd5, model[5]);

        // Two independent read ports
        rs1_addr = 3; rs2_addr = 9; #1;
        if (rs1_data !== model[3] || rs2_data !== model[9]) begin
            $display("[FAIL] dual read ports"); errors++;
        end

        // Random writes against a model
        for (int n = 0; n < 2000; n++) begin
            r = $urandom; d = $urandom;
            write(r, d);
            if (r != 0) model[r] = d;
        end
        for (int i = 0; i < 32; i++) expect_reg("final model", i[4:0], model[i]);

        // Reset clears everything again
        @(negedge clk); rst = 1;
        @(posedge clk); #1; rst = 0;
        for (int i = 0; i < 32; i++) expect_reg("second reset", i[4:0], 0);

        if (errors == 0) $display("[PASS] reg_file: all tests passed");
        else             $display("[FAIL] reg_file: %0d errors", errors);
        $finish;
    end
endmodule
