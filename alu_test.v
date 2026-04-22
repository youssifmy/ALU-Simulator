// 8-bit ALU implementation (modular style) with testbench

`timescale 1ns/1ps

// -----------------------------
// Basic 8-bit logic modules
// -----------------------------
module and_8(output [7:0] Out, input [7:0] A, B);
    assign Out = A & B;
endmodule

module or_8(output [7:0] Out, input [7:0] A, B);
    assign Out = A | B;
endmodule

module not_8(output [7:0] Out, input [7:0] A);
    assign Out = ~A;
endmodule

module nand_8(output [7:0] Out, input [7:0] A, B);
    assign Out = ~(A & B);
endmodule

// -----------------------------
// Shifts and rotates
// -----------------------------
module sll1_8(output [7:0] Out, input [7:0] B);
    assign Out = {B[6:0], 1'b0};
endmodule

module sra1_8(output [7:0] Out, input [7:0] B);
    assign Out = {B[7], B[7:1]};
endmodule

module rol1_8(output [7:0] Out, input [7:0] A);
    assign Out = {A[6:0], A[7]};
endmodule

module ror1_8(output [7:0] Out, input [7:0] A);
    assign Out = {A[0], A[7:1]};
endmodule

// -----------------------------
// Full adder and 8-bit adder
// -----------------------------
module full_adder(input a, b, cin, output sum, cout);
    assign {cout, sum} = a + b + cin;
endmodule

module adder_8(
    output [7:0] Sum,
    output CarryOut,
    output CarryIntoMSB,
    input [7:0] A,
    input [7:0] B,
    input Cin
);
    wire c0, c1, c2, c3, c4, c5, c6, c7;
    full_adder fa0(.a(A[0]), .b(B[0]), .cin(Cin), .sum(Sum[0]), .cout(c0));
    full_adder fa1(.a(A[1]), .b(B[1]), .cin(c0),  .sum(Sum[1]), .cout(c1));
    full_adder fa2(.a(A[2]), .b(B[2]), .cin(c1),  .sum(Sum[2]), .cout(c2));
    full_adder fa3(.a(A[3]), .b(B[3]), .cin(c2),  .sum(Sum[3]), .cout(c3));
    full_adder fa4(.a(A[4]), .b(B[4]), .cin(c3),  .sum(Sum[4]), .cout(c4));
    full_adder fa5(.a(A[5]), .b(B[5]), .cin(c4),  .sum(Sum[5]), .cout(c5));
    full_adder fa6(.a(A[6]), .b(B[6]), .cin(c5),  .sum(Sum[6]), .cout(c6));
    full_adder fa7(.a(A[7]), .b(B[7]), .cin(c6),  .sum(Sum[7]), .cout(c7));

    assign CarryIntoMSB = c6;
    assign CarryOut = c7;
endmodule

// -----------------------------
// Multiplexers
// -----------------------------
module mux8_2to1(output [7:0] Out, input [7:0] A, B, input Sel);
    assign Out = Sel ? B : A;
endmodule

module mux8_4to1(output [7:0] Out, input [7:0] D0, D1, D2, D3, input [1:0] Sel);
    wire [7:0] m0, m1;
    mux8_2to1 u0(m0, D0, D1, Sel[0]);
    mux8_2to1 u1(m1, D2, D3, Sel[0]);
    mux8_2to1 u2(Out, m0, m1, Sel[1]);
endmodule

module mux8_8to1(output [7:0] Out,
                 input [7:0] D0, D1, D2, D3, D4, D5, D6, D7,
                 input [2:0] Sel);
    wire [7:0] mlow, mhigh;
    mux8_4to1 low(mlow, D0, D1, D2, D3, Sel[1:0]);
    mux8_4to1 high(mhigh, D4, D5, D6, D7, Sel[1:0]);
    mux8_2to1 final(Out, mlow, mhigh, Sel[2]);
endmodule

module mux1_2to1(output Out, input A, B, input Sel);
    assign Out = Sel ? B : A;
endmodule

// -----------------------------
// ALU top module
// -----------------------------
module ALU_8 (output [7:0] Result, output Zero, Negative, Overflow,
              input [7:0] A, B, input [3:0] AluOp);

    // decode operations
    wire op_add   = (AluOp == 4'b0000);
    wire op_bsuba = (AluOp == 4'b0001);
    wire op_ainc  = (AluOp == 4'b0010);
    wire op_seq   = (AluOp == 4'b0101);
    wire op_bsll  = (AluOp == 4'b0110);
    wire op_bsra  = (AluOp == 4'b0111);
    wire op_rol   = (AluOp == 4'b1100);
    wire op_ror   = (AluOp == 4'b1101);
    wire op_not   = (AluOp == 4'b1000);
    wire op_and   = (AluOp == 4'b1001);
    wire op_or    = (AluOp == 4'b1010);
    wire op_nand  = (AluOp == 4'b1011);

    // compute non-adder results
    wire [7:0] and_res, or_res, not_res, nand_res;
    wire [7:0] sll_res, sra_res, rol_res, ror_res;
    and_8  u_and   (.Out(and_res), .A(A), .B(B));
    or_8   u_or    (.Out(or_res),  .A(A), .B(B));
    not_8  u_not   (.Out(not_res), .A(A));
    nand_8 u_nand  (.Out(nand_res),.A(A), .B(B));

    sll1_8 u_sll (.Out(sll_res), .B(B));
    sra1_8 u_sra (.Out(sra_res), .B(B));
    rol1_8 u_rol (.Out(rol_res), .A(A));
    ror1_8 u_ror (.Out(ror_res), .A(A));

    // Prepare adder inputs
    wire [7:0] zero8 = 8'b00000000;
    wire [7:0] notA = ~A;
    wire [7:0] notB = ~B;

    wire [7:0] adB_d0 = B;
    wire [7:0] adB_d1 = notA;
    wire [7:0] adB_d2 = zero8;
    wire [7:0] adB_d3 = notB;

    wire [1:0] adB_sel;
    assign adB_sel[1] = op_ainc | op_seq;
    assign adB_sel[0] = op_bsuba | op_seq;

    wire [7:0] adB_selected;
    mux8_4to1 select_adB(adB_selected, adB_d0, adB_d1, adB_d2, adB_d3, adB_sel);

    wire ad_cin = (op_add) ? 1'b0 : ( (op_bsuba | op_ainc | op_seq) ? 1'b1 : 1'b0 );
    wire [7:0] adA_selected = (op_bsuba) ? B : A;

    wire [7:0] ad_sum;
    wire ad_cout, ad_cin_to_msb;
    adder_8 single_adder (
        .Sum(ad_sum),
        .CarryOut(ad_cout),
        .CarryIntoMSB(ad_cin_to_msb),
        .A(adA_selected),
        .B(adB_selected),
        .Cin(ad_cin)
    );

    wire ad_overflow = ad_cin_to_msb ^ ad_cout;

    // Equality result
    wire equal_flag = (ad_sum == 8'b00000000) & op_seq;
    wire [7:0] seq_res = equal_flag ? 8'b00000001 : 8'b00000000;

    wire [7:0] add_res = ad_sum;
    wire [7:0] arith_result;
    mux8_2to1 pick_seq_or_add(.Out(arith_result), .A(add_res), .B(seq_res), .Sel(op_seq));

    // Final result selection
    wire [2:0] index_select = (op_add)   ? 3'b000 :
                              (op_bsuba) ? 3'b001 :
                              (op_ainc)  ? 3'b010 :
                              (op_seq)   ? 3'b011 :
                              (op_bsll)  ? 3'b100 :
                              (op_bsra)  ? 3'b101 :
                              (op_rol)   ? 3'b110 :
                              (op_ror)   ? 3'b111 :
                              3'b000;

    wire [7:0] cand0 = add_res;
    wire [7:0] cand1 = add_res;
    wire [7:0] cand2 = add_res;
    wire [7:0] cand3 = seq_res;
    wire [7:0] cand4 = sll_res;
    wire [7:0] cand5 = sra_res;
    wire [7:0] cand6 = rol_res;
    wire [7:0] cand7 = ror_res;

    wire [7:0] part1_out;
    mux8_8to1 part1_mux(.Out(part1_out),
                       .D0(cand0), .D1(cand1), .D2(cand2), .D3(cand3),
                       .D4(cand4), .D5(cand5), .D6(cand6), .D7(cand7),
                       .Sel(index_select));

    // Bitwise ops
    wire [1:0] bitwise_sel = (op_not)  ? 2'b00 :
                             (op_and)  ? 2'b01 :
                             (op_or)   ? 2'b10 :
                             (op_nand) ? 2'b11 :
                             2'b00;

    wire [7:0] bitwise_mux_out;
    mux8_4to1 tmp_bitwise(.Out(bitwise_mux_out),
                         .D0(not_res), .D1(and_res), .D2(or_res), .D3(nand_res),
                         .Sel(bitwise_sel));

    wire use_bitwise = op_not | op_and | op_or | op_nand;
    mux8_2to1 final_mux(.Out(Result), .A(part1_out), .B(bitwise_mux_out), .Sel(use_bitwise));

    // Flags
    assign Zero = (Result == 8'b00000000);
    assign Negative = Result[7];
    assign Overflow = (op_add | op_bsuba | op_ainc) ? ad_overflow : 1'b0;

endmodule

// -----------------------------
// Testbench
// -----------------------------
module tb_ALU_8();
    reg [7:0] A, B;
    reg [3:0] AluOp;
    wire [7:0] Result;
    wire Zero, Negative, Overflow;

    ALU_8 uut (.Result(Result), .Zero(Zero), .Negative(Negative), .Overflow(Overflow),
               .A(A), .B(B), .AluOp(AluOp));

    wire signed [7:0] A_s = A;
    wire signed [7:0] B_s = B;
    wire signed [7:0] R_s = Result;

    initial begin
        $display("Starting ALU_8 testbench...");
        $display("Time | AluOp | A       | B       | Result  | Zero Neg Ovf");
        $monitor("%4t | %04b | %0d (%08b) | %0d (%08b) | %0d (%08b) | %b %b %b",
                 $time, AluOp, A_s, A, B_s, B, R_s, Result, Zero, Negative, Overflow);

        // simple tests
        A = 8'sd10; B = 8'sd5; AluOp = 4'b0000; #10;
        A = 8'sd100; B = 8'sd50; AluOp = 4'b0000; #10;
        A = 8'sd127; B = 8'sd1; AluOp = 4'b0000; #10;
        A = 8'sd5; B = 8'sd10; AluOp = 4'b0001; #10;
        A = 8'sd0; AluOp = 4'b0010; #10;
        A = 8'd7; B = 8'd7; AluOp = 4'b0101; #10;

        $display("Testbench finished.");
        $finish;
    end
endmodule
