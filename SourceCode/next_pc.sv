module next_pc(
    input logic [31:0] pc,
    input logic [31:0] imm,
    input logic [31:0] alu_out,
    input logic  branch,
    input logic  take_branch,
    input logic  jump,
    input logic  jalr,
    output logic [31:0] next_pc,
    output logic [31:0] pc_4
);

    logic [31:0] pc_target;

    assign pc_4 = pc + 32'd4;
    assign pc_target = pc + imm;

    always_comb begin
        if (jalr && jump)
            next_pc = alu_out & 32'hFFFFFFFE;
        else if (jump || (branch && take_branch))
            next_pc = pc_target;
        else 
            next_pc = pc_4;
    end

endmodule