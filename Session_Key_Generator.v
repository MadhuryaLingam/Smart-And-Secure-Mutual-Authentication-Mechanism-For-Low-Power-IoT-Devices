module session_key_gen(
    input             clk,
    input             reset,
    input             AUTH_SUCCESS,
    input  [63:0]     RNT,
    input  [63:0]     RNR,
    input  [31:0]     PWD,
    output reg [19:0] SESSION_KEY,
    output reg        SK_VALID
);
    wire [15:0] sk_x = RNT[15:0]  ^ RNR[15:0];
    wire [15:0] sk_y = RNT[47:32] ^ RNR[47:32];
    wire [19:0] sk_raw;

    multifunction_circuit mfc_sk(
        .X      (sk_x),
        .Y      (sk_y),
        .SL1    (RNT[3]  ^ RNR[7]),
        .SL2    (RNT[11] ^ RNR[19]),
        .ADD_SUB(RNT[0]  ^ RNR[0]),
        .Z      (sk_raw)
    );

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            SESSION_KEY <= 20'd0;
            SK_VALID    <= 1'b0;
        end
        else if (AUTH_SUCCESS) begin
            SESSION_KEY <= sk_raw ^ PWD[19:0];
            SK_VALID    <= 1'b1;
        end
        else begin
            SESSION_KEY <= 20'd0;
            SK_VALID    <= 1'b0;
        end
    end
endmodule