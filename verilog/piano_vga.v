module piano_vga (
    input wire CLOCK_50,
    input wire resetn,
    input wire [2:0] active_note,
    output wire [7:0] VGA_R, VGA_G, VGA_B,
    output wire VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK
);
    wire [9:0] scan_x, scan_y;
    wire highlight, lower_edge;
    reg [2:0] note_meta, note_sync, frame_note;

    always @(posedge VGA_CLK or negedge resetn) begin
        if (!resetn) begin
            note_meta <= 3'd0;
            note_sync <= 3'd0;
            frame_note <= 3'd0;
        end else begin
            note_meta <= active_note;
            note_sync <= note_meta;
            if (scan_x == 10'd0 && scan_y == 10'd0)
                frame_note <= note_sync;
        end
    end

    piano_highlight keys (
        .active_note(frame_note),
        .x(scan_x), .y(scan_y), .highlight(highlight), .lower_edge(lower_edge)
    );

    vga_adapter #(
        .RESOLUTION("640x480"), .COLOR_DEPTH(9),
        .BACKGROUND_IMAGE("piano_640_9.mif")
    ) display (
        .resetn(resetn), .clock(CLOCK_50),
        .color(9'd0), .x(10'd0), .y(9'd0), .write(1'b0),
        .scan_x(scan_x), .scan_y(scan_y),
        .overlay_on(highlight), .overlay_deep(lower_edge),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_HS(VGA_HS), .VGA_VS(VGA_VS), .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N), .VGA_CLK(VGA_CLK)
    );
endmodule
