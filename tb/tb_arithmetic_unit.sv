`timescale 1ns/1ps

module tb_arithmetic_unit;

    logic [31:0] a, b;
    logic        add_sub;
    logic [31:0] sum;
    logic        zero, altb, altbu;
    int          errors = 0;

    arithmetic_unit uut (
        .a(a), .b(b), .add_sub(add_sub),
        .sum(sum), .zero(zero), .altb(altb), .altbu(altbu)
    );

    // Checks every output against behavioural reference expressions
    task automatic apply(input [31:0] ta, input [31:0] tb_, input sub, input string name);
        logic [31:0] exp_sum;
        a = ta; b = tb_; add_sub = sub;
        exp_sum = sub ? (ta - tb_) : (ta + tb_);
        #1;
        if (sum !== exp_sum) begin
            $display("[FAIL] %-24s sum: a=%h b=%h exp %h got %h", name, a, b, exp_sum, sum); errors++;
        end
        if (zero !== (exp_sum == 0)) begin
            $display("[FAIL] %-24s zero: a=%h b=%h sub=%b got %b", name, a, b, sub, zero); errors++;
        end
        if (sub) begin
            if (altb  !== ($signed(a) < $signed(b))) begin $display("[FAIL] %-24s altb  a=%h b=%h got %b", name, a, b, altb);  errors++; end
            if (altbu !== (a < b))                   begin $display("[FAIL] %-24s altbu a=%h b=%h got %b", name, a, b, altbu); errors++; end
        end
    endtask

    initial begin
        $display("\n===== TESTING ARITHMETIC UNIT =====");

        // Directed cases
        apply(100, 100, 1, "equal");
        apply(5, 10, 1, "5 < 10");
        apply(32'hFFFFFFFF, 5, 1, "-1 < 5 (signed only)");
        apply(32'h7FFFFFFF, 32'hFFFFFFFE, 1, "pos overflow on sub");
        apply(32'hFFFFFFF6, 32'hFFFFFFFB, 1, "-10 < -5");
        apply(32'h80000000, 32'h7FFFFFFF, 1, "INT_MIN - INT_MAX");
        apply(0, 32'h80000000, 1, "0 - INT_MIN");
        apply(32'h80000000, 32'h80000000, 1, "INT_MIN == INT_MIN");
        apply(32'h7FFFFFFF, 1, 0, "add overflow wrap");
        apply(32'hFFFFFFFF, 1, 0, "add -> zero");
        apply(0, 0, 0, "0 + 0");

        // Random sweep
        for (int i = 0; i < 20000; i++)
            apply($urandom, $urandom, $urandom_range(1, 0), "random");

        if (errors == 0) $display("[PASS] arithmetic_unit: all tests passed");
        else             $display("[FAIL] arithmetic_unit: %0d errors", errors);
        $finish;
    end
endmodule
