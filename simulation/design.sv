`timescale 1ns / 1ps

module traffic_light_controller #(
    parameter integer CLK_FREQ_HZ = 50_000_000, // System clock frequency (default: 50 MHz)
    parameter integer GREEN_SEC   = 10,         // Duration for Green states (S1 and S3)
    parameter integer YELLOW_SEC  = 3           // Duration for Yellow states (S2 and S4)
)(
    input  wire clk,
    input  wire reset,         // Active-high synchronous reset
    output reg  road_a_red,
    output reg  road_a_yellow,
    output reg  road_a_green,
    output reg  road_b_red,
    output reg  road_b_yellow,
    output reg  road_b_green
);

    // State encoding (Moore FSM)
    localparam [1:0] S1 = 2'b00; // Road A: Green (10s), Road B: Red
    localparam [1:0] S2 = 2'b01; // Road A: Yellow (3s), Road B: Red
    localparam [1:0] S3 = 2'b10; // Road A: Red, Road B: Green (10s)
    localparam [1:0] S4 = 2'b11; // Road A: Red, Road B: Yellow (3s)

    reg [1:0] state, next_state;

    localparam integer DIV_MAX = (CLK_FREQ_HZ > 0) ? (CLK_FREQ_HZ - 1) : 0;
    reg [$clog2(CLK_FREQ_HZ + 1)-1:0] div_cnt;
    wire sec_tick = (div_cnt == DIV_MAX);

    // Elapsed seconds counter within the current state
    localparam integer MAX_SEC = (GREEN_SEC > YELLOW_SEC) ? GREEN_SEC : YELLOW_SEC;
    reg [$clog2(MAX_SEC + 1)-1:0] sec_cnt;

    // Active state target duration in seconds
    reg [$clog2(MAX_SEC + 1)-1:0] target_sec;
    wire state_done = sec_tick && (sec_cnt + 1 >= target_sec);

    // 1. Clock divider (1 Hz tick generator)
    always @(posedge clk) begin
        if (reset) begin
            div_cnt <= 0;
        end else if (sec_tick) begin
            div_cnt <= 0;
        end else begin
            div_cnt <= div_cnt + 1'b1;
        end
    end

    // 2. State duration counter
    always @(posedge clk) begin
        if (reset) begin
            sec_cnt <= 0;
        end else if (state != next_state) begin
            sec_cnt <= 0;
        end else if (sec_tick) begin
            sec_cnt <= sec_cnt + 1'b1;
        end
    end

    // 3. Sequential state register
    always @(posedge clk) begin
        if (reset) begin
            state <= S1;
        end else begin
            state <= next_state;
        end
    end

    // 4. Combinational target duration & next-state logic
    always @(*) begin
        target_sec = GREEN_SEC;
        next_state = state;

        case (state)
            S1: begin
                target_sec = GREEN_SEC;
                if (state_done)
                    next_state = S2;
            end
            S2: begin
                target_sec = YELLOW_SEC;
                if (state_done)
                    next_state = S3;
            end
            S3: begin
                target_sec = GREEN_SEC;
                if (state_done)
                    next_state = S4;
            end
            S4: begin
                target_sec = YELLOW_SEC;
                if (state_done)
                    next_state = S1;
            end
            default: begin
                target_sec = GREEN_SEC;
                next_state = S1;
            end
        endcase
    end

    // 5. Moore output logic 
    always @(*) begin
        road_a_red    = 1'b0;
        road_a_yellow = 1'b0;
        road_a_green  = 1'b0;
        road_b_red    = 1'b0;
        road_b_yellow = 1'b0;
        road_b_green  = 1'b0;

        case (state)
            S1: begin // Road A Green, Road B Red
                road_a_green = 1'b1;
                road_b_red   = 1'b1;
            end
            S2: begin // Road A Yellow, Road B Red
                road_a_yellow = 1'b1;
                road_b_red    = 1'b1;
            end
            S3: begin // Road A Red, Road B Green
                road_a_red   = 1'b1;
                road_b_green = 1'b1;
            end
            S4: begin // Road A Red, Road B Yellow
                road_a_red    = 1'b1;
                road_b_yellow = 1'b1;
            end
            default: begin // Safe fallback to S1
                road_a_green = 1'b1;
                road_b_red   = 1'b1;
            end
        endcase
    end

endmodule
