module system_top(
    input        clk,
    input        reset,
    input        inject_fail,
    input [63:0] RNT_IN,
    input [63:0] RNR_IN,
    output reg        AUTH_SUCCESS,
    output reg        AUTH_FAIL,
    output            AUTH_LOCKOUT,
    output            SK_VALID,
    output reg [19:0] ENMFRO,
    output reg [19:0] ENMFTO,
    output [19:0]     SESSION_KEY,
    output [63:0]     RNT,
    output [63:0]     RNR,
    output [2:0]      fail_count
);
    // Fixed secret password
    wire [31:0] PWD = 32'hA1B2C3D4;

    // Expose RNT RNR for waveform visibility
    assign RNT = RNT_IN;
    assign RNR = RNR_IN;

    // Dynamic SL — improvement 1
    wire SL1, SL2, ADD_SUB;
    dynamic_sl_gen dsl(
        .RNT    (RNT_IN),
        .RNR    (RNR_IN),
        .SL1    (SL1),
        .SL2    (SL2),
        .ADD_SUB(ADD_SUB)
    );

    // Encoders — purely combinational
    wire [19:0] enmfro_c, enmfto_c;

    encoder srv_enc(
        .PWD   (PWD),
        .RN    (RNT_IN),
        .SL1   (SL1),
        .SL2   (SL2),
        .EN_PWD(enmfro_c)
    );

    encoder tag_enc(
        .PWD   (PWD),
        .RN    (RNR_IN),
        .SL1   (SL1),
        .SL2   (SL2),
        .EN_PWD(enmfto_c)
    );

    // Register outputs — removes red marks, low power
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            ENMFRO       <= 20'd0;
            ENMFTO       <= 20'd0;
            AUTH_SUCCESS <= 1'b0;
            AUTH_FAIL    <= 1'b0;
        end
        else begin
            ENMFRO <= enmfro_c;
            ENMFTO <= enmfto_c;
            if (enmfro_c == enmfto_c) begin
                AUTH_SUCCESS <= 1'b1;
                AUTH_FAIL    <= 1'b0;
            end
            else begin
                AUTH_SUCCESS <= 1'b0;
                AUTH_FAIL    <= 1'b1;
            end
        end
    end

    // Fault detector — improvement 2
    // trigger only on inject_fail (testbench controlled)
    fault_detector fd(
        .clk         (clk),
        .reset       (reset),
        .trigger     (inject_fail),
        .AUTH_LOCKOUT(AUTH_LOCKOUT),
        .fail_count  (fail_count)
    );

    // Session key — improvement 3
    session_key_gen skg(
        .clk         (clk),
        .reset       (reset),
        .AUTH_SUCCESS(AUTH_SUCCESS),
        .RNT         (RNT_IN),
        .RNR         (RNR_IN),
        .PWD         (PWD),
        .SESSION_KEY (SESSION_KEY),
        .SK_VALID    (SK_VALID)
    );

endmodule