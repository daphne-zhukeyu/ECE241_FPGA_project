// Store the same seven key levels that normally feed note_control.
// Each sample represents 5 ms at 50 MHz, including any silence between notes.
module piano_recorder #(
    parameter integer SAMPLE_CYCLES = 250000,
    parameter integer ADDRESS_BITS = 13
)(
    input                  clk,
    input                  reset,
    input                  demo_enable,
    input      [6:0]       manual_keys,
    input                  record_pressed,
    input                  play_pressed,
    output wire            playback_active,
    output reg [6:0]       playback_keys
);
    localparam [1:0] IDLE = 2'd0, RECORDING = 2'd1, PLAYING = 2'd2;
    localparam integer TIMER_BITS = (SAMPLE_CYCLES > 1) ? $clog2(SAMPLE_CYCLES) : 1;
    localparam [TIMER_BITS-1:0] SAMPLE_RELOAD = SAMPLE_CYCLES - 1;

    reg [1:0] state;
    reg [TIMER_BITS-1:0] timer;
    reg [ADDRESS_BITS-1:0] sample_index;
    reg [ADDRESS_BITS:0] sample_count;
    reg [6:0] samples [0:(1 << ADDRESS_BITS)-1];

    wire [ADDRESS_BITS:0] sample_number = {1'b0, sample_index} + 1'b1;
    wire sample_due = (timer == 0);
    wire controls_enabled = !reset && !demo_enable;
    wire write_sample = controls_enabled && state == RECORDING &&
                        !record_pressed && sample_due;
    wire start_playback = controls_enabled && state == IDLE &&
                          !record_pressed && play_pressed && sample_count != 0;
    wire advance_playback = controls_enabled && state == PLAYING &&
                            !record_pressed && !play_pressed &&
                            sample_due && sample_number < sample_count;
    wire [ADDRESS_BITS-1:0] memory_address = start_playback ? 0 :
                         (advance_playback ? sample_number[ADDRESS_BITS-1:0] :
                                             sample_index);

    assign playback_active = (state == PLAYING);

    // Synchronous RAM read. Fetch the next sample on the same edge that
    // advances playback. sample_count marks valid data, so RAM needs no reset.
    always @(posedge clk) begin
        if (write_sample)
            samples[memory_address] <= manual_keys;
        else if (start_playback || advance_playback)
            playback_keys <= samples[memory_address];
    end

    always @(posedge clk) begin
        if (reset) begin
            state        <= IDLE;
            timer        <= 0;
            sample_index <= 0;
            sample_count <= 0;
        end
        else if (demo_enable) begin
            state <= IDLE;
        end
        else if (record_pressed) begin
            if (state == RECORDING)
                state <= IDLE;
            else begin
                state        <= RECORDING;
                timer        <= 0;
                sample_index <= 0;
                sample_count <= 0;
            end
        end
        else if (start_playback) begin
            state        <= PLAYING;
            timer        <= SAMPLE_RELOAD;
            sample_index <= 0;
        end
        else if (state == RECORDING) begin
            if (sample_due) begin
                sample_count <= sample_number;
                timer        <= SAMPLE_RELOAD;
                if (&sample_index)
                    state <= IDLE;
                else
                    sample_index <= sample_number[ADDRESS_BITS-1:0];
            end
            else
                timer <= timer - 1'b1;
        end
        else if (state == PLAYING) begin
            if (play_pressed || (sample_due && sample_number == sample_count))
                state <= IDLE;
            else if (sample_due) begin
                sample_index <= sample_number[ADDRESS_BITS-1:0];
                timer        <= SAMPLE_RELOAD;
            end
            else
                timer <= timer - 1'b1;
        end
    end
endmodule
