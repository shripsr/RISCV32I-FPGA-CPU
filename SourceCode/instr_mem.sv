module instr_mem(
    input logic [31:0] addr,
    output logic [31:0] instr
); 

    parameter DEPTH = 256; // number of 32-bit words (256 words = 1 KB) 2^8 = 256 = 8 bit

    logic [31:0] mem [DEPTH];

    initial begin
        for (int i = 0; i < DEPTH; i++)
            mem[i] = 32'b0;

        $readmemh("program.hex", mem);
    end

    assign instr = mem[addr[9:2]]; //increase first addr size according to bit size 

endmodule
