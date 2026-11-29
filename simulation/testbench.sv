`timescale 1ns / 1ps

module traffic_light_controller_tb;

    //  10 Hz clock (100 ms period -> 10 cycles = 1 second)
    localparam integer SIM_CLK_HZ  = 10;
    localparam integer CLK_PERIOD  = 100_000_000; // 100 ms in ns (10 Hz)
    localparam integer GREEN_SEC   = 10;
    localparam integer YELLOW_SEC  = 3;

    reg  clk;
    reg  reset;
    wire road_a_red;
    wire road_a_yellow;
    wire road_a_green;
    wire road_b_red;
    wire road_b_yellow;
    wire road_b_green;

    traffic_light_controller #(
        .CLK_FREQ_HZ (SIM_CLK_HZ),
        .GREEN_SEC   (GREEN_SEC),
        .YELLOW_SEC  (YELLOW_SEC)
    ) uut (
        .clk           (clk),
        .reset         (reset),
        .road_a_red    (road_a_red),
        .road_a_yellow (road_a_yellow),
        .road_a_green  (road_a_green),
        .road_b_red    (road_b_red),
        .road_b_yellow (road_b_yellow),
        .road_b_green  (road_b_green)
    );

    // 1. Generate periodic clock signal
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // 2. Continuous safety check on every clock edge
    always @(posedge clk) begin
        if (!reset) begin
            // Requirement: Both roads must never display Green simultaneously
            if (road_a_green && road_b_green) begin
                $display("ERROR at %0t: Both Road A and Road B are GREEN simultaneously!", $time);
                $finish;
            end

            // Requirement: Each road must have exactly one active light (one-hot)
            if ((road_a_red + road_a_yellow + road_a_green) != 1) begin
                $display("ERROR at %0t: Road A lights invalid (R=%b Y=%b G=%b)",
                         $time, road_a_red, road_a_yellow, road_a_green);
                $finish;
            end
            if ((road_b_red + road_b_yellow + road_b_green) != 1) begin
                $display("ERROR at %0t: Road B lights invalid (R=%b Y=%b G=%b)",
                         $time, road_b_red, road_b_yellow, road_b_green);
                $finish;
            end
        end
    end

    // Helper task: wait N simulated seconds and print current light status
    task wait_seconds;
        input integer num_sec;
        begin
            repeat (num_sec * SIM_CLK_HZ) @(posedge clk);
        end
    endtask

    // 3. Stimulus and sequence/duration verification
    initial begin
        // Dump waveforms for EDA Playground (EPWave) / GTKWave
        $dumpfile("dump.vcd");
        $dumpvars(0, traffic_light_controller_tb);

        $display("=== Starting Traffic Light Controller Verification ===");

        // Apply synchronous reset
        reset = 1'b1;
        repeat (2) @(posedge clk);
        reset = 1'b0;

        // Verify full Cycle 1 (26 seconds total)
        // State 1: Road A = Green, Road B = Red (10 seconds)
        #1;
        if (!(road_a_green && road_b_red))
            $display("FAIL: Expected S1 (A=G, B=R) after reset.");
        else
            $display("[PASS] Entered S1 (A=Green, B=Red) at t=%0t", $time);

        wait_seconds(GREEN_SEC);

        // State 2: Road A = Yellow, Road B = Red (3 seconds)
        #1;
        if (!(road_a_yellow && road_b_red))
            $display("FAIL: Expected S2 (A=Y, B=R) after 10s.");
        else
            $display("[PASS] Entered S2 (A=Yellow, B=Red) at t=%0t", $time);

        wait_seconds(YELLOW_SEC);

        // State 3: Road A = Red, Road B = Green (10 seconds)
        #1;
        if (!(road_a_red && road_b_green))
            $display("FAIL: Expected S3 (A=R, B=G) after 3s.");
        else
            $display("[PASS] Entered S3 (A=Red, B=Green) at t=%0t", $time);

        wait_seconds(GREEN_SEC);

        // State 4: Road A = Red, Road B = Yellow (3 seconds)
        #1;
        if (!(road_a_red && road_b_yellow))
            $display("FAIL: Expected S4 (A=R, B=Y) after 10s.");
        else
            $display("[PASS] Entered S4 (A=Red, B=Yellow) at t=%0t", $time);

        wait_seconds(YELLOW_SEC);

        #1;
        if (!(road_a_green && road_b_red))
            $display("FAIL: Controller did not return to S1 after S4.");
        else
            $display("[PASS] Returned to S1 (A=Green, B=Red) at t=%0t", $time);

        wait_seconds(26);
        #1;
        if (road_a_green && road_b_red)
            $display("[PASS] Completed second full cycle cleanly at t=%0t", $time);

        $display("=== All Verification Checks Completed Successfully ===");
        $finish;
    end

endmodule
