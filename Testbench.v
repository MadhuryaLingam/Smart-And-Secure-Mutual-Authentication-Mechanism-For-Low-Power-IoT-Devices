`timescale 1ns/1ps
module tb_system_top;

    reg        clk, reset, inject_fail;
    reg [63:0] RNT_IN, RNR_IN;

    wire        AUTH_SUCCESS, AUTH_FAIL, AUTH_LOCKOUT, SK_VALID;
    wire [19:0] ENMFRO, ENMFTO, SESSION_KEY;
    wire [63:0] RNT, RNR;
    wire [2:0]  fail_count;

    system_top uut(
        .clk         (clk),
        .reset       (reset),
        .inject_fail (inject_fail),
        .RNT_IN      (RNT_IN),
        .RNR_IN      (RNR_IN),
        .AUTH_SUCCESS(AUTH_SUCCESS),
        .AUTH_FAIL   (AUTH_FAIL),
        .AUTH_LOCKOUT(AUTH_LOCKOUT),
        .SK_VALID    (SK_VALID),
        .ENMFRO      (ENMFRO),
        .ENMFTO      (ENMFTO),
        .SESSION_KEY (SESSION_KEY),
        .RNT         (RNT),
        .RNR         (RNR),
        .fail_count  (fail_count)
    );

    always #5 clk = ~clk;

    initial begin
        //==============================================
        // PHASE 1 — Reset
        // Expected: all outputs = 0, no red marks
        //==============================================
        clk          = 0;
        reset        = 1;
        inject_fail  = 0;
        RNT_IN       = 64'hACEB00C123456789;
        RNR_IN       = 64'hACEB00C123456789;
        #40;
        reset = 0;
        #20;

        //==============================================
        // PHASE 2 — Authentication SUCCESS
        // RNT = RNR = same value
        // Both encoders use same RN → ENMFRO = ENMFTO
        // Expected: AUTH_SUCCESS=1, SK_VALID=1,
        //           SESSION_KEY non-zero
        //==============================================
        RNT_IN = 64'hACEB00C123456789;
        RNR_IN = 64'hACEB00C123456789;
        #100;

        //==============================================
        // PHASE 3 — Authentication FAIL
        // Change RNR to different value
        // ENMFRO != ENMFTO → AUTH_FAIL=1
        // Expected: AUTH_SUCCESS=0, AUTH_FAIL=1,
        //           SESSION_KEY=0, SK_VALID=0
        //==============================================
        RNR_IN = 64'hDEADBEEF98765432;
        #60;

        //==============================================
        // PHASE 4 — Fault injection → LOCKOUT
        // inject_fail pulses 3 times
        // Expected: fail_count 0→1→2→3, LOCKOUT=1
        //==============================================
        // First keep RNR different so AUTH_FAIL stays 1
        @(posedge clk); #1;
        inject_fail = 1;
        @(posedge clk); #1;
        inject_fail = 0;
        #20;

        @(posedge clk); #1;
        inject_fail = 1;
        @(posedge clk); #1;
        inject_fail = 0;
        #20;

        @(posedge clk); #1;
        inject_fail = 1;
        @(posedge clk); #1;
        inject_fail = 0;
        #40;
        // AUTH_LOCKOUT should be 1 now and stay 1

        //==============================================
        // PHASE 5 — Reset clears lockout
        // New session with same RNT=RNR
        // Expected: new AUTH_SUCCESS=1, NEW SESSION_KEY
        //==============================================
        reset = 1;
        #30;
        reset  = 0;
        RNT_IN = 64'h1234567890ABCDEF;
        RNR_IN = 64'h1234567890ABCDEF;
        #100;

        $finish;
    end

    // Print to transcript window
    initial begin
        $monitor(
          "t=%4.0fns | RST=%b | AUTH_S=%b AUTH_F=%b LOCK=%b | ENMFRO=%h ENMFTO=%h | SK=%b KEY=%h | cnt=%0d",
          $realtime, reset,
          AUTH_SUCCESS, AUTH_FAIL, AUTH_LOCKOUT,
          ENMFRO, ENMFTO,
          SK_VALID, SESSION_KEY,
          fail_count
        );
    end

endmodule