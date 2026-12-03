// Highlight the seven white keys from the first C through B in the image.
module piano_highlight (
    input wire [2:0] active_note,
    input wire [9:0] x, y,
    output wire highlight,
    output wire lower_edge
);
    reg [9:0] center_x;
    reg [9:0] left_inset, right_inset;

    always @* begin
        case (active_note)
            3'd1: center_x = 10'd203; // C (Do)
            3'd2: center_x = 10'd243; // D (Re)
            3'd3: center_x = 10'd282; // E (Mi)
            3'd4: center_x = 10'd321; // F (Fa)
            3'd5: center_x = 10'd361; // G (Sol)
            3'd6: center_x = 10'd401; // A (La)
            3'd7: center_x = 10'd441; // B (Si)
            default: center_x = 10'd0;
        endcase
    end

    wire black_on_left = active_note == 2 || active_note == 3 ||
                         active_note == 5 || active_note == 6 || active_note == 7;
    wire black_on_right = active_note == 1 || active_note == 2 ||
                          active_note == 4 || active_note == 5 || active_note == 6;

    // Above the black-key tips, keep shading inside the exposed white face.
    always @* begin
        if (y < 264 && black_on_left)
            left_inset = 10'd5;
        else
            left_inset = 10'd17;

        if (y < 264 && black_on_right)
            right_inset = 10'd5;
        else
            right_inset = 10'd17;
    end

    assign highlight = active_note != 0 && y >= 166 && y < 308 &&
        x >= center_x - left_inset && x < center_x + right_inset;

    assign lower_edge = y >= 300;
endmodule
