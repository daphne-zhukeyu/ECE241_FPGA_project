// piano_top.v
//
// Controls (PS/2 keyboard number row):
//   KEY[0]   : reset 
//   1..7     : hold to play Do..Si
//   8        : toggle Ode to Joy
//   9        : toggle Twinkle Twinkle Little Star (priority if both are on)
//   R        : start or stop recording manual keys
//   P        : start or stop playback
//   LEDR[6:0]: which keys are held,  LEDR[9:7]: active note number
//   HEX0     : active note letter (C d E F G A b), '-' when silent


module piano_top (
    input         CLOCK_50,
    input  [3:0]  KEY,
    inout         PS2_CLK,
    inout         PS2_DAT,
    output [9:0]  LEDR,
    output reg [6:0] HEX0,

    // audio codec
    input         AUD_ADCDAT,
    inout         AUD_BCLK,
    inout         AUD_ADCLRCK,
    inout         AUD_DACLRCK,
    inout         FPGA_I2C_SDAT,
    output        AUD_XCK,
    output        AUD_DACDAT,
    output        FPGA_I2C_SCLK,

    // VGA
    output [7:0]  VGA_R,
    output [7:0]  VGA_G,
    output [7:0]  VGA_B,
    output        VGA_HS,
    output        VGA_VS,
    output        VGA_BLANK_N,
    output        VGA_SYNC_N,
    output        VGA_CLK
);

    wire reset = ~KEY[0];

    // The keyboard adapter generates the original switch levels on CLOCK_50.
    wire [9:0] sw_sync;
    wire record_pressed, play_pressed;
    keyboard_switches keyboard_input (
        .clk      (CLOCK_50),
        .reset    (reset),
        .PS2_CLK  (PS2_CLK),
        .PS2_DAT  (PS2_DAT),
        .switches (sw_sync),
        .record_pressed (record_pressed),
        .play_pressed   (play_pressed)
    );

    wire [6:0] sw_keys = sw_sync[6:0];
    wire [6:0] demo_keys;

    wire demo_enable = sw_sync[9] | sw_sync[8];
    wire song_sel = sw_sync[8] & ~sw_sync[9];

    demo_player demo (
        .clk      (CLOCK_50),
        .reset    (reset),
        .enable   (demo_enable),
        .song_sel (song_sel),
        .key_down (demo_keys)
    );

    wire playback_active;
    wire [6:0] playback_keys;

    piano_recorder recorder (
        .clk            (CLOCK_50),
        .reset          (reset),
        .demo_enable    (demo_enable),
        .manual_keys    (sw_keys),
        .record_pressed (record_pressed),
        .play_pressed   (play_pressed),
        .playback_active (playback_active),
        .playback_keys   (playback_keys)
    );

    reg [6:0] key_down;
    always @(*) begin
        if (demo_enable)
            key_down = demo_keys;
        else if (playback_active)
            key_down = playback_keys;
        else
            key_down = sw_keys;
    end

    wire [2:0] active_note;

    note_control nc (.clk (CLOCK_50),.reset (reset),.key_down (key_down),.active_note (active_note));

    // ---------------- audio ----------------
    wire [31:0] sample;

    tone_generator tg (.clk    (CLOCK_50),.reset  (reset),.note   (active_note),.sample (sample));

    wire        audio_in_available;
    wire [31:0] left_channel_audio_in;
    wire [31:0] right_channel_audio_in;
    wire        audio_out_allowed;

    Audio_Controller Audio_Controller (
        .CLOCK_50                (CLOCK_50),
        .reset                   (reset),
        .clear_audio_in_memory   (1'b0),
        .read_audio_in           (audio_in_available),   // just drain the ADC FIFO
        .clear_audio_out_memory  (1'b0),
        .left_channel_audio_out  (sample),
        .right_channel_audio_out (sample),
        .write_audio_out         (audio_out_allowed),
        .AUD_ADCDAT              (AUD_ADCDAT),
        .AUD_BCLK                (AUD_BCLK),
        .AUD_ADCLRCK             (AUD_ADCLRCK),
        .AUD_DACLRCK             (AUD_DACLRCK),
        .audio_in_available      (audio_in_available),
        .left_channel_audio_in   (left_channel_audio_in),
        .right_channel_audio_in  (right_channel_audio_in),
        .audio_out_allowed       (audio_out_allowed),
        .AUD_XCK                 (AUD_XCK),
        .AUD_DACDAT              (AUD_DACDAT)
    );

    avconf #(.USE_MIC_INPUT(0)) avc (.FPGA_I2C_SCLK (FPGA_I2C_SCLK),.FPGA_I2C_SDAT (FPGA_I2C_SDAT),.CLOCK_50 (CLOCK_50),.reset(reset));

    // ---------------- VGA ----------------
    piano_vga vga (
        .CLOCK_50    (CLOCK_50),
        .resetn      (~reset),
        .active_note (active_note),
        .VGA_R       (VGA_R),
        .VGA_G       (VGA_G),
        .VGA_B       (VGA_B),
        .VGA_HS      (VGA_HS),
        .VGA_VS      (VGA_VS),
        .VGA_BLANK_N (VGA_BLANK_N),
        .VGA_SYNC_N  (VGA_SYNC_N),
        .VGA_CLK     (VGA_CLK)
    );

    // ---------------- debug outputs ----------------
    assign LEDR[6:0] = key_down;
    assign LEDR[9:7] = active_note;

    // HEX0 (active-low, {g,f,e,d,c,b,a})
    always @(*) begin
        case (active_note)
            3'd1:    HEX0 = 7'b1000110;  // C
            3'd2:    HEX0 = 7'b0100001;  // d
            3'd3:    HEX0 = 7'b0000110;  // E
            3'd4:    HEX0 = 7'b0001110;  // F
            3'd5:    HEX0 = 7'b1000010;  // G
            3'd6:    HEX0 = 7'b0001000;  // A
            3'd7:    HEX0 = 7'b0000011;  // b
            default: HEX0 = 7'b0111111;  // -
        endcase
    end

endmodule
