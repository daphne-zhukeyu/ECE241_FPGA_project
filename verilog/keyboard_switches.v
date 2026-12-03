// Map the PS/2 Set 2 number row to SW[9:0] and emit pulses for R and P.
module keyboard_switches (
    input             clk,
    input             reset,
    inout             PS2_CLK,
    inout             PS2_DAT,
    output wire [9:0] switches,
    output reg        record_pressed,
    output reg        play_pressed
);
    wire [7:0] scan_code;
    wire scan_valid;

    PS2_Controller keyboard (
        .CLOCK_50                      (clk),
        .reset                         (reset),
        .the_command                   (8'h00),
        .send_command                  (1'b0),
        .PS2_CLK                       (PS2_CLK),
        .PS2_DAT                       (PS2_DAT),
        .command_was_sent              (),
        .error_communication_timed_out (),
        .received_data                 (scan_code),
        .received_data_en              (scan_valid)
    );

    reg [3:0] digit;
    always @(*) begin
        case (scan_code)
            8'h16: digit = 4'd0;
            8'h1E: digit = 4'd1;
            8'h26: digit = 4'd2;
            8'h25: digit = 4'd3;
            8'h2E: digit = 4'd4;
            8'h36: digit = 4'd5;
            8'h3D: digit = 4'd6;
            8'h3E: digit = 4'd8;
            8'h46: digit = 4'd9;
            default: digit = 4'd15;
        endcase
    end

    reg release_pending;
    reg extended_pending;
    reg [9:0] held;
    reg [9:8] demo_switches;

    localparam [7:0] RECORD_CODE = 8'h2D;
    localparam [7:0] PLAY_CODE   = 8'h4D;
    reg record_held;
    reg play_held;

    // Note switches follow the held keys. Demo switches toggle once per press.
    assign switches = {demo_switches, held[7:0]};

    // Pulse once per press, even when the keyboard sends typematic repeats.
    always @(posedge clk) begin
        record_pressed <= 1'b0;
        play_pressed   <= 1'b0;
        if (reset) begin
            record_held <= 1'b0;
            play_held   <= 1'b0;
        end
        else if (scan_valid && !extended_pending) begin
            case (scan_code)
                RECORD_CODE: begin
                    record_pressed <= !release_pending && !record_held;
                    record_held    <= !release_pending;
                end
                PLAY_CODE: begin
                    play_pressed <= !release_pending && !play_held;
                    play_held    <= !release_pending;
                end
                default: begin end
            endcase
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            release_pending  <= 1'b0;
            extended_pending <= 1'b0;
            held             <= 10'd0;
            demo_switches    <= 2'b00;
        end
        else if (scan_valid) begin
            case (scan_code)
                8'hE0: extended_pending <= 1'b1;
                8'hF0: release_pending <= 1'b1;
                default: begin
                    if (!extended_pending && digit < 4'd10) begin
                        held[digit] <= !release_pending;
                        if (digit >= 4'd8 && !release_pending && !held[digit])
                            demo_switches[digit] <= ~demo_switches[digit];
                    end
                    release_pending  <= 1'b0;
                    extended_pending <= 1'b0;
                end
            endcase
        end
    end
endmodule
