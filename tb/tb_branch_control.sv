`timescale 1ns/1ps

module tb_branch_control;

    logic [2:0] func3;
    logic zero, altb, altbu, take_branch;
    int errors = 0;

    branch_control uut (.*);

    function automatic logic expected();
        case (func3)
            3'b000: return zero;
            3'b001: return ~zero;
            3'b100: return altb;
            3'b101: return ~altb;
            3'b110: return altbu;
            3'b111: return ~altbu;
            default: return 1'b0;
        endcase
    endfunction

    initial begin
        $display("\n===== TESTING BRANCH CONTROL =====");
        // Exhaustive: 3 + 3 input bits
        for (int i = 0; i < 64; i++) begin
            {func3, zero, altb, altbu} = i[5:0];
            #1;
            if (take_branch !== expected()) begin
                $display("[FAIL] func3=%b z=%b lt=%b ltu=%b exp=%b got=%b",
                         func3, zero, altb, altbu, expected(), take_branch);
                errors++;
            end
        end
        if (errors == 0) $display("[PASS] branch_control: all 64 combinations passed");
        else             $display("[FAIL] branch_control: %0d errors", errors);
        $finish;
    end
endmodule
