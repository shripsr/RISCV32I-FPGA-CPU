`timescale 1ns/1ps

module tb_logic_unit;

    // Testbench Signals
    logic [31:0] a;
    logic [31:0] b;
    logic [1:0]  log_fn;
    logic [31:0] log_out;

    // Instantiate Unit Under Test (UUT)
    logic_unit uut (
        .a       (a),
        .b       (b),
        .log_fn  (log_fn),
        .log_out (log_out)
    );

    // Test Execution
    initial begin
        $display("\n==================================================");
        $display("           TESTING LOGIC UNIT                     ");
        $display("==================================================");

        // Assign Test Vector Operands
        a = 32'hF0F0_AAAA;
        b = 32'hFF00_5555;

        // 1. Test OP_XOR (2'b00)
        log_fn = 2'b00; #10;
        check_result("OP_XOR (2'b00)", (a ^ b));

        // 2. Test OP_OR (2'b01)
        log_fn = 2'b01; #10;
        check_result("OP_OR  (2'b01)", (a | b));

        // 3. Test OP_AND (2'b10)
        log_fn = 2'b10; #10;
        check_result("OP_AND (2'b10)", (a & b));

        // 4. Test Default / Unused Case (2'b11)
        log_fn = 2'b11; #10;
        check_result("DEFAULT (2'b11)", 32'h0000_0000);

        $display("==================================================");
        $display("         ALL LOGIC TESTS PASSED SUCCESSFULLY       ");
        $display("==================================================\n");
        $finish;
    end

    // Verification Task
    task check_result(input string op_name, input logic [31:0] expected);
        if (log_out === expected) begin
            $display("[PASS] %-16s | Output: %h", op_name, log_out);
        end else begin
            $display("[FAIL] %-16s | Expected: %h, Got: %h", op_name, expected, log_out);
            $stop;
        end
    endtask

endmodule