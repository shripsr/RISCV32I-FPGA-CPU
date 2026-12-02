`timescale 1ns/1ps

module tb_shift_unit;

    // Testbench Signals matching shift_unit ports
    logic [31:0] a;
    logic [4:0]  shift_count;
    logic [1:0]  shift_fn;
    logic [31:0] shift_out;

    // Instantiate Unit Under Test (UUT)
    shift_unit uut (
        .a           (a),
        .shift_count (shift_count),
        .shift_fn    (shift_fn),
        .shift_out   (shift_out)
    );

    initial begin
        $display("\n==================================================");
        $display("           TESTING SHIFT UNIT                     ");
        $display("==================================================");

        // ------------------------------------------------------------
        // 1. Test SHIFT_SLL (2'b00) - Shift Left Logical
        // ------------------------------------------------------------
        a = 32'h0000_000F; shift_count = 5'd4; shift_fn = 2'b00; #10;
        check_result("SLL (0x0000000F << 4)", 32'h0000_00F0);

        a = 32'h0000_0001; shift_count = 5'd31; shift_fn = 2'b00; #10;
        check_result("SLL Max Shift (1 << 31)", 32'h8000_0000);

        // ------------------------------------------------------------
        // 2. Test SHIFT_SRL (2'b01) - Shift Right Logical
        // ------------------------------------------------------------
        a = 32'hF000_0000; shift_count = 5'd4; shift_fn = 2'b01; #10;
        check_result("SRL (0xF0000000 >> 4)", 32'h0F00_0000);

        a = 32'h8000_0000; shift_count = 5'd1; shift_fn = 2'b01; #10;
        check_result("SRL MSB Zero Fill (0x80000000 >> 1)", 32'h4000_0000);

        // ------------------------------------------------------------
        // 3. Test SHIFT_SRA (2'b10) - Shift Right Arithmetic
        // ------------------------------------------------------------
        // Negative Number (MSB = 1 -> Must sign-extend with 1s)
        a = 32'h8000_0000; shift_count = 5'd4; shift_fn = 2'b10; #10;
        check_result("SRA Negative (0x80000000 >>> 4)", 32'hF800_0000);

        // Positive Number (MSB = 0 -> Must fill with 0s)
        a = 32'h4000_0000; shift_count = 5'd4; shift_fn = 2'b10; #10;
        check_result("SRA Positive (0x40000000 >>> 4)", 32'h0400_0000);

        // ------------------------------------------------------------
        // 4. Test Default / Unused Case (2'b11)
        // ------------------------------------------------------------
        shift_fn = 2'b11; #10;
        check_result("DEFAULT (2'b11)", 32'h0000_0000);

        $display("==================================================");
        $display("         ALL SHIFT TESTS PASSED SUCCESSFULLY      ");
        $display("==================================================\n");
        $finish;
    end

    // Verification Task
    task check_result(input string op_name, input logic [31:0] expected);
        if (shift_out === expected) begin
            $display("[PASS] %-35s | Output: %h", op_name, shift_out);
        end else begin
            $display("[FAIL] %-35s | Expected: %h, Got: %h", op_name, expected, shift_out);
            $stop;
        end
    endtask

endmodule