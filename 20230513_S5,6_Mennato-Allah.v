//8-bit adder module
module adder_8bit(output [7:0] Sum, output CarryOut, output CarryIntoMSB, input [7:0] A, B, input Cin);
    wire c0, c1, c2, c3, c4, c5, c6, c7;
    assign {c0, Sum[0]} = A[0] + B[0] + Cin;
    assign {c1, Sum[1]} = A[1] + B[1] + c0;
    assign {c2, Sum[2]} = A[2] + B[2] + c1;
    assign {c3, Sum[3]} = A[3] + B[3] + c2;
    assign {c4, Sum[4]} = A[4] + B[4] + c3;
    assign {c5, Sum[5]} = A[5] + B[5] + c4;
    assign {c6, Sum[6]} = A[6] + B[6] + c5;
    assign {c7, Sum[7]} = A[7] + B[7] + c6;
    assign CarryIntoMSB = c6;
    assign CarryOut = c7;
endmodule

// structual Logical modules

module and_8bit(output [7:0] out_and , input [7:0] A ,B);
assign out_and = A & B;
endmodule

module or_8bit (output [7:0] out_or , input [7:0] A ,B);
assign out_or = A | B;
endmodule

module nand_8bit (output [7:0] out_nand , input [7:0] A ,B);
assign out_nand = ~(A & B);
endmodule

module not_8bit (output[7:0] out_not , input [7:0] A);
assign out_not = ~A;
endmodule

// shift and rotate modules 

module shift_left(output [7:0] out_shiftL , input [7:0] B);
assign out_shiftL = B <<< 1;
endmodule

module shift_right(output [7:0] out_shiftR , input [7:0] B);
assign out_shiftR = B >>> 1;
endmodule

module rotate_left (output [7:0] out_rotL , input [7:0] A);
assign out_rotL = {A[6:0] , A[7]};
endmodule

module rotate_right (output [7:0] out_rotR , input [7:0] A);
assign out_rotR = {A[0] , A[7:1]};
endmodule

// Multiplexers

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

// Multiplexer module (based on ALU operations)

module mux_alu (output reg [7:0] muxOut , input [7:0] op0 , op1 , op2 , op3 , op4 , op5 , op6 , op7 , op8 , op9 , opA , opB , opC , opD ,
input [3:0]AluOp);
always @(*) begin
    case (AluOp)
     4'b0000: muxOut = op0;
            4'b0001: muxOut = op1;
            4'b0010: muxOut = op2;
            4'b0101: muxOut = op3;
            4'b0110: muxOut = op4;
            4'b0111: muxOut = op5;
            4'b1000: muxOut = op8;
            4'b1001: muxOut = op9;
            4'b1010: muxOut = opA;
            4'b1011: muxOut = opB;
            4'b1100: muxOut = opC;
            4'b1101: muxOut = opD;
            default: muxOut = 8'b0;
        endcase
    end
endmodule

//flag module

module flag_gen(output Zero, output Negative , output Overflow , input [7:0] Result , input [3:0] AluOp, input [7:0] A, input [7:0] B);
    // Zero flag: result equals zero
    assign Zero = (Result == 8'b0);
    // Negative flag: sign bit of result
    assign Negative = Result[7];
    
    assign Overflow = ((AluOp == 4'b0000) && ((A[7] == B[7]) && (Result[7] != A[7]))) ||
                      ((AluOp == 4'b0001) && ((A[7] != B[7]) && (Result[7] != A[7])));
endmodule


//ALU module

module ALU_8bit (output [7:0]Result , output Zero , output Negative , output Overflow , 
input [7:0] A , input [7:0] B , input [3:0] AluOp);


//wires 
// decode operations
wire add_op   = (AluOp == 4'b0000);
wire sub_op = (AluOp == 4'b0001);
wire inc_op  = (AluOp == 4'b0010);
wire eq_op   = (AluOp == 4'b0101);
wire sll_op  = (AluOp == 4'b0110);
wire sra_op  = (AluOp == 4'b0111);
wire rol_op   = (AluOp == 4'b1100);
wire ror_op   = (AluOp == 4'b1101);
wire not_op   = (AluOp == 4'b1000);
wire and_op   = (AluOp == 4'b1001);
wire or_op    = (AluOp == 4'b1010);
wire nand_op  = (AluOp == 4'b1011);

// compute non-adder results
wire [7:0] and_result, or_result, not_result, nand_result;
wire [7:0] sll_result, sra_result, rol_result, ror_result;
and_8bit  and_unit (and_result, A, B);
or_8bit   or_unit  (or_result, A, B);
not_8bit  not_unit (not_result, A);
nand_8bit nand_unit(nand_result, A, B);

shift_left sll_unit (sll_result, B);
shift_right sra_unit (sra_result, B);
rotate_left rol_unit (rol_result, A);
rotate_right ror_unit (ror_result, A);

// Prepare adder inputs
wire [7:0] zero = 8'b00000000;
wire [7:0] not_a = ~A;
wire [7:0] not_b = ~B;

wire [7:0] adder_b_input0 = B;
wire [7:0] adder_b_input1 = not_a;
wire [7:0] adder_b_input2 = zero;
wire [7:0] adder_b_input3 = not_b;

wire [1:0] adder_b_select;
assign adder_b_select[1] = inc_op | eq_op;
assign adder_b_select[0] = sub_op | eq_op;

wire [7:0] adder_b_selected;
mux8_4to1 select_adder_b(adder_b_selected, adder_b_input0, adder_b_input1, adder_b_input2, adder_b_input3, adder_b_select);

wire adder_carry_in = (add_op) ? 1'b0 : ( (sub_op | inc_op | eq_op) ? 1'b1 : 1'b0 );
wire [7:0] adder_a_selected = (sub_op) ? B : A;

wire [7:0] adder_sum;
wire adder_carry_out, adder_carry_into_msb;
adder_8bit single_adder (adder_sum, adder_carry_out, adder_carry_into_msb, adder_a_selected, adder_b_selected, adder_carry_in);

wire adder_overflow = adder_carry_into_msb ^ adder_carry_out;

// Equality result
wire equality_flag = (adder_sum == 8'b00000000) & eq_op;
wire [7:0] equality_result = equality_flag ? 8'b00000001 : 8'b00000000;

wire [7:0] add_result = adder_sum;
wire [7:0] arithmetic_result;
mux8_2to1 pick_eq_or_add(arithmetic_result, add_result, equality_result, eq_op);

// Final result selection
wire [2:0] operation_select = (add_op)   ? 3'b000 : (sub_op) ? 3'b001 :(inc_op)  ? 3'b010 :
(eq_op)   ? 3'b011 :(sll_op)  ? 3'b100 :(sra_op)  ? 3'b101 :(rol_op)   ? 3'b110 :(ror_op)   ? 3'b111 :3'b000;

wire [7:0] candidate0 = add_result;
wire [7:0] candidate1 = add_result;
wire [7:0] candidate2 = add_result;
wire [7:0] candidate3 = equality_result;
wire [7:0] candidate4 = sll_result;
wire [7:0] candidate5 = sra_result;
wire [7:0] candidate6 = rol_result;
wire [7:0] candidate7 = ror_result;

wire [7:0] primary_result;
mux8_8to1 primary_mux(primary_result,
                   candidate0, candidate1, candidate2, candidate3,
                   candidate4, candidate5, candidate6, candidate7,
                   operation_select);

// Bitwise ops
wire [1:0] bitwise_select = (not_op)  ? 2'b00 :
                         (and_op)  ? 2'b01 :
                         (or_op)   ? 2'b10 :
                         (nand_op) ? 2'b11 :
                         2'b00;

wire [7:0] bitwise_result;
mux8_4to1 bitwise_mux(bitwise_result,
                     not_result, and_result, or_result, nand_result,
                     bitwise_select);

wire is_bitwise_op = not_op | and_op | or_op | nand_op;
mux8_2to1 final_result_mux(Result, primary_result, bitwise_result, is_bitwise_op);

// Flags
assign Zero = (Result == 8'b00000000);
assign Negative = Result[7];
assign Overflow = (add_op | sub_op | inc_op) ? adder_overflow : 1'b0;


endmodule


// Testbench 

module testbench;
    reg [7:0] A, B;
    reg [3:0] AluOp;
    wire [7:0] Result;
    wire Zero, Negative, Overflow;

    ALU_8bit DUT(Result, Zero, Negative, Overflow, A, B, AluOp);

    wire signed [7:0] A_s = A;
    wire signed [7:0] B_s = B;
    wire signed [7:0] R_s = Result;

    initial begin
    $display("---------------------------------------------------------------------------------------------");
$display("|       A             |        B         | Op      |   Result        | Z     | N   | Ovf |");
$display("---------------------------------------------------------------------------------------------");
$display("Test Case 1");
$display("---------------------------------------------------------------------------------------------");
       $monitor("A=%b (%0d) | B=%b (%0d) | AluOp=%b | Result=%b (%0d) | Z=%b | N=%b | Ovf=%b",
         A, A_s, B, B_s, AluOp, Result, R_s, Zero, Negative, Overflow);

         //First test case

        A = 8'b00001010; B = 8'b00000101;

        AluOp = 4'b0000; #10;
        AluOp = 4'b0001; #10;
        AluOp = 4'b0010; #10;
        AluOp = 4'b0101; #10;
        AluOp = 4'b0110; #10;
        AluOp = 4'b0111; #10;
        AluOp = 4'b1100; #10;
        AluOp = 4'b1101; #10;
        AluOp = 4'b1000; #10;
        AluOp = 4'b1001; #10;
        AluOp = 4'b1010; #10;
        AluOp = 4'b1011; #10;

    $display("---------------------------------------------------------------------------------------------");
    $display("Test Case 2");
    $display("---------------------------------------------------------------------------------------------");
        //Second test case
        A = 8'b00001010; B = 8'b00001010;   
        AluOp = 4'b0000; #10;  
        AluOp = 4'b0001; #10;  
        AluOp = 4'b0010; #10;  
        AluOp = 4'b0101; #10;  
        AluOp = 4'b0110; #10;  
        AluOp = 4'b0111; #10;  
        AluOp = 4'b1100; #10;  
        AluOp = 4'b1101; #10;  
        AluOp = 4'b1000; #10;
        AluOp = 4'b1001; #10;  
        AluOp = 4'b1010; #10;  
        AluOp = 4'b1011; #10;  

    $display("---------------------------------------------------------------------------------------------");
    $display("Test Case 3 - Overflow Check");
    $display("---------------------------------------------------------------------------------------------");
        //third test case - overflow check
        A = 8'b01111111; B = 8'b00000001;  
        AluOp = 4'b0000; #10;  
        A = 8'b10000000; B = 8'b00000001;  
        AluOp = 4'b0001; #10;  

        $finish;
    end
endmodule