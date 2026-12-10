module board_renderer (
    input  logic        clk_100m,
    input  logic        video_on,
    input  logic [9:0]  pixel_x,
    input  logic [9:0]  pixel_y,
    input  logic [3:0]  p1_tile,
    input  logic [3:0]  p2_tile,
    input  logic [11:0] p1_cash,
    input  logic [11:0] p2_cash,
    input  logic        active_player,
    input  logic [1:0]  last_die1,
    input  logic [1:0]  last_die2,
    input  logic [3:0]  houses_left,
    input  logic [1:0]  hotels_left,
    input  logic [1:0]  tile_owner [0:15],
    input  logic [1:0]  tile_level [0:15],
    input  logic [4:0]  state_out,
    input  logic [1:0]  winner,
    input  logic [3:0]  chance_id,
    input  logic        show_chance,
    output logic [3:0]  vga_r,
    output logic [3:0]  vga_g,
    output logic [3:0]  vga_b
);
    localparam logic [4:0]
        S0  = 5'd0,  S2  = 5'd2,  S3  = 5'd3,  S4  = 5'd4,
        S5  = 5'd5,  S16 = 5'd16, S18 = 5'd18, S19 = 5'd19;

    // 1.Block RAMs for Board Background + Attila (P1) + Tillie (P2)
    (* rom_style = "block" *) logic [5:0] bg_rom     [0:230399]; // 480x480
    (* rom_style = "block" *) logic [5:0] attila_rom [0:1599];   // 40x40
    (* rom_style = "block" *) logic [5:0] tillie_rom [0:1599];   // 40x40

    initial begin
        $readmemb("duckopoly_bg.mem", bg_rom);
        $readmemb("attila.mem",       attila_rom);
        $readmemb("tillie.mem",       tillie_rom);
    end

    //Map each tile (0..15) to sprite top-left (x, y) matched to duckopoly_bg.mem
    logic [9:0] p1_x0, p1_y0;
    logic [9:0] p2_x0, p2_y0;

    always_comb begin
        case (p1_tile)
            4'd0:  begin p1_x0 = 10'd0;   p1_y0 = 10'd422; end //GO
            4'd1:  begin p1_x0 = 10'd1;   p1_y0 = 10'd318; end //Palmer Hall
            4'd2:  begin p1_x0 = 10'd1;   p1_y0 = 10'd220; end //Chance L
            4'd3:  begin p1_x0 = 10'd1;   p1_y0 = 10'd122; end //Jonas Hall
            4'd4:  begin p1_x0 = 10'd0;   p1_y0 = 10'd18;  end //Just Visiting
            4'd5:  begin p1_x0 = 10'd96;  p1_y0 = 10'd18;  end //EAS
            4'd6:  begin p1_x0 = 10'd211; p1_y0 = 10'd2;   end //Ferry
            4'd7:  begin p1_x0 = 10'd292; p1_y0 = 10'd18;  end //Babbio
            4'd8:  begin p1_x0 = 10'd405; p1_y0 = 10'd18;  end //Free Parking
            4'd9:  begin p1_x0 = 10'd406; p1_y0 = 10'd122; end //Pierce
            4'd10: begin p1_x0 = 10'd406; p1_y0 = 10'd220; end //Chance R
            4'd11: begin p1_x0 = 10'd406; p1_y0 = 10'd318; end //Library
            4'd12: begin p1_x0 = 10'd405; p1_y0 = 10'd422; end //Go to Police
            4'd13: begin p1_x0 = 10'd292; p1_y0 = 10'd422; end //North Tower
            4'd14: begin p1_x0 = 10'd211; p1_y0 = 10'd406; end //Lackawanna
            4'd15: begin p1_x0 = 10'd96;  p1_y0 = 10'd422; end //South Tower
            default: begin p1_x0 = 10'd0; p1_y0 = 10'd422; end
        endcase

        case (p2_tile)
            4'd0:  begin p2_x0 = 10'd35;  p2_y0 = 10'd422; end //GO
            4'd1:  begin p2_x0 = 10'd35;  p2_y0 = 10'd318; end //Palmer Hall
            4'd2:  begin p2_x0 = 10'd35;  p2_y0 = 10'd220; end //Chance L
            4'd3:  begin p2_x0 = 10'd35;  p2_y0 = 10'd122; end //Jonas Hall
            4'd4:  begin p2_x0 = 10'd35;  p2_y0 = 10'd18;  end //Just Visiting
            4'd5:  begin p2_x0 = 10'd146; p2_y0 = 10'd18;  end //EAS
            4'd6:  begin p2_x0 = 10'd229; p2_y0 = 10'd34;  end //Ferry
            4'd7:  begin p2_x0 = 10'd342; p2_y0 = 10'd18;  end //Babbio
            4'd8:  begin p2_x0 = 10'd439; p2_y0 = 10'd18;  end //Free Parking
            4'd9:  begin p2_x0 = 10'd439; p2_y0 = 10'd122; end //Pierce
            4'd10: begin p2_x0 = 10'd439; p2_y0 = 10'd220; end //Chance R
            4'd11: begin p2_x0 = 10'd439; p2_y0 = 10'd318; end //Library
            4'd12: begin p2_x0 = 10'd439; p2_y0 = 10'd422; end //Go to Police
            4'd13: begin p2_x0 = 10'd342; p2_y0 = 10'd422; end //North Tower
            4'd14: begin p2_x0 = 10'd229; p2_y0 = 10'd438; end //Lackawanna
            4'd15: begin p2_x0 = 10'd146; p2_y0 = 10'd422; end //South Tower
            default: begin p2_x0 = 10'd35; p2_y0 = 10'd422; end
        endcase
    end

    // Address generation (shift-add/sub, no hardware multipliers needed)
    logic        in_board;
    logic [17:0] bg_addr;
    logic        p1_in_box, p2_in_box;
    logic [5:0]  p1_dx, p1_dy, p2_dx, p2_dy;
    logic [10:0] p1_addr, p2_addr;

    assign in_board  = (pixel_x < 10'd480) && (pixel_y < 10'd480);
    assign bg_addr   = in_board
                       ? (({8'd0, pixel_y} << 9) - ({8'd0, pixel_y} << 5) + {8'd0, pixel_x})
                       : 18'd0;

    assign p1_in_box = (pixel_x >= p1_x0) && (pixel_x < (p1_x0 + 10'd40)) &&
                       (pixel_y >= p1_y0) && (pixel_y < (p1_y0 + 10'd40));
    assign p2_in_box = (pixel_x >= p2_x0) && (pixel_x < (p2_x0 + 10'd40)) &&
                       (pixel_y >= p2_y0) && (pixel_y < (p2_y0 + 10'd40));

    assign p1_dx     = p1_in_box ? 6'(pixel_x - p1_x0) : 6'd0;
    assign p1_dy     = p1_in_box ? 6'(pixel_y - p1_y0) : 6'd0;
    assign p2_dx     = p2_in_box ? 6'(pixel_x - p2_x0) : 6'd0;
    assign p2_dy     = p2_in_box ? 6'(pixel_y - p2_y0) : 6'd0;

    assign p1_addr   = ({5'd0, p1_dy} << 5) + ({5'd0, p1_dy} << 3) + {5'd0, p1_dx};
    assign p2_addr   = ({5'd0, p2_dy} << 5) + ({5'd0, p2_dy} << 3) + {5'd0, p2_dx};

    // Synchronous 1-cycle BRAM read + aligned coordinate pipeline
    logic [5:0] bg_px, p1_px, p2_px;
    logic [9:0] px_x, px_y;
    logic       vid_on;
    logic       p1_hit, p2_hit;

    always_ff @(posedge clk_100m) begin
        bg_px  <= bg_rom[bg_addr];
        p1_px  <= attila_rom[p1_addr];
        p2_px  <= tillie_rom[p2_addr];
        px_x   <= pixel_x;
        px_y   <= pixel_y;
        vid_on <= video_on;
        p1_hit <= p1_in_box;
        p2_hit <= p2_in_box;
    end

    // Expand 6-bit RRGGBB -> 12-bit RRRRGGGGBBBB
    function automatic logic [11:0] rgb6_to_12(input logic [5:0] p);
        return {p[5:4], p[5:4], p[3:2], p[3:2], p[1:0], p[1:0]};
    endfunction

    // Chroma-key transparency check (magenta 110011 + pink edge halo)
    function automatic logic is_transparent(input logic [5:0] p);
        return (p == 6'b110011) || (p == 6'b110111) || (p == 6'b111011);
    endfunction

    // 2. Helper: 12-bit Binary to 4-Digit BCD (Double-Dabble)
    function automatic logic [15:0] bin12_to_bcd(input logic [11:0] bin);
        logic [15:0] bcd;
        integer i;
        bcd = 16'd0;
        for (i = 11; i >= 0; i = i - 1) begin
            if (bcd[3:0]   >= 4'd5) bcd[3:0]   = bcd[3:0]   + 4'd3;
            if (bcd[7:4]   >= 4'd5) bcd[7:4]   = bcd[7:4]   + 4'd3;
            if (bcd[11:8]  >= 4'd5) bcd[11:8]  = bcd[11:8]  + 4'd3;
            if (bcd[15:12] >= 4'd5) bcd[15:12] = bcd[15:12] + 4'd3;
            bcd = {bcd[14:0], bin[i]};
        end
        return bcd;
    endfunction

    // 3. Helper: 5x7 Pixel Font Lookup
    function automatic logic font_pixel(
        input logic [7:0] ch,
        input logic [2:0] r,
        input logic [2:0] c
    );
        logic [4:0] row_bits;
        row_bits = 5'b00000;

        case (ch)
            "0": case (r) 3'd0: row_bits=5'h0E; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h13; 3'd3: row_bits=5'h15; 3'd4: row_bits=5'h19; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h0E; default:; endcase
            "1": case (r) 3'd0: row_bits=5'h04; 3'd1: row_bits=5'h0C; 3'd2: row_bits=5'h04; 3'd3: row_bits=5'h04; 3'd4: row_bits=5'h04; 3'd5: row_bits=5'h04; 3'd6: row_bits=5'h0E; default:; endcase
            "2": case (r) 3'd0: row_bits=5'h0E; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h01; 3'd3: row_bits=5'h06; 3'd4: row_bits=5'h08; 3'd5: row_bits=5'h10; 3'd6: row_bits=5'h1F; default:; endcase
            "3": case (r) 3'd0: row_bits=5'h1E; 3'd1: row_bits=5'h01; 3'd2: row_bits=5'h01; 3'd3: row_bits=5'h0E; 3'd4: row_bits=5'h01; 3'd5: row_bits=5'h01; 3'd6: row_bits=5'h1E; default:; endcase
            "4": case (r) 3'd0: row_bits=5'h02; 3'd1: row_bits=5'h06; 3'd2: row_bits=5'h0A; 3'd3: row_bits=5'h12; 3'd4: row_bits=5'h1F; 3'd5: row_bits=5'h02; 3'd6: row_bits=5'h02; default:; endcase
            "5": case (r) 3'd0: row_bits=5'h1F; 3'd1: row_bits=5'h10; 3'd2: row_bits=5'h1E; 3'd3: row_bits=5'h01; 3'd4: row_bits=5'h01; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h0E; default:; endcase
            "6": case (r) 3'd0: row_bits=5'h0E; 3'd1: row_bits=5'h10; 3'd2: row_bits=5'h1E; 3'd3: row_bits=5'h11; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h0E; default:; endcase
            "7": case (r) 3'd0: row_bits=5'h1F; 3'd1: row_bits=5'h01; 3'd2: row_bits=5'h02; 3'd3: row_bits=5'h04; 3'd4: row_bits=5'h08; 3'd5: row_bits=5'h08; 3'd6: row_bits=5'h08; default:; endcase
            "8": case (r) 3'd0: row_bits=5'h0E; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h0E; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h0E; default:; endcase
            "9": case (r) 3'd0: row_bits=5'h0E; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h0F; 3'd4: row_bits=5'h01; 3'd5: row_bits=5'h01; 3'd6: row_bits=5'h0E; default:; endcase
            "$": case (r) 3'd0: row_bits=5'h04; 3'd1: row_bits=5'h0F; 3'd2: row_bits=5'h14; 3'd3: row_bits=5'h0E; 3'd4: row_bits=5'h05; 3'd5: row_bits=5'h1E; 3'd6: row_bits=5'h04; default:; endcase
            ":": case (r) 3'd0: row_bits=5'h00; 3'd1: row_bits=5'h04; 3'd2: row_bits=5'h04; 3'd3: row_bits=5'h00; 3'd4: row_bits=5'h04; 3'd5: row_bits=5'h04; 3'd6: row_bits=5'h00; default:; endcase
            "!": case (r) 3'd0: row_bits=5'h04; 3'd1: row_bits=5'h04; 3'd2: row_bits=5'h04; 3'd3: row_bits=5'h04; 3'd4: row_bits=5'h04; 3'd5: row_bits=5'h00; 3'd6: row_bits=5'h04; default:; endcase
            "+": case (r) 3'd0: row_bits=5'h00; 3'd1: row_bits=5'h04; 3'd2: row_bits=5'h04; 3'd3: row_bits=5'h1F; 3'd4: row_bits=5'h04; 3'd5: row_bits=5'h04; 3'd6: row_bits=5'h00; default:; endcase
            "-": case (r) 3'd0: row_bits=5'h00; 3'd1: row_bits=5'h00; 3'd2: row_bits=5'h00; 3'd3: row_bits=5'h1F; 3'd4: row_bits=5'h00; 3'd5: row_bits=5'h00; 3'd6: row_bits=5'h00; default:; endcase
            "A": case (r) 3'd0: row_bits=5'h0E; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h1F; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h11; default:; endcase
            "B": case (r) 3'd0: row_bits=5'h1E; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h1E; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h1E; default:; endcase
            "C": case (r) 3'd0: row_bits=5'h0E; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h10; 3'd3: row_bits=5'h10; 3'd4: row_bits=5'h10; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h0E; default:; endcase
            "D": case (r) 3'd0: row_bits=5'h1C; 3'd1: row_bits=5'h12; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h11; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h12; 3'd6: row_bits=5'h1C; default:; endcase
            "E": case (r) 3'd0: row_bits=5'h1F; 3'd1: row_bits=5'h10; 3'd2: row_bits=5'h10; 3'd3: row_bits=5'h1E; 3'd4: row_bits=5'h10; 3'd5: row_bits=5'h10; 3'd6: row_bits=5'h1F; default:; endcase
            "F": case (r) 3'd0: row_bits=5'h1F; 3'd1: row_bits=5'h10; 3'd2: row_bits=5'h10; 3'd3: row_bits=5'h1E; 3'd4: row_bits=5'h10; 3'd5: row_bits=5'h10; 3'd6: row_bits=5'h10; default:; endcase
            "G": case (r) 3'd0: row_bits=5'h0E; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h10; 3'd3: row_bits=5'h17; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h0F; default:; endcase
            "H": case (r) 3'd0: row_bits=5'h11; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h1F; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h11; default:; endcase
            "I": case (r) 3'd0: row_bits=5'h0E; 3'd1: row_bits=5'h04; 3'd2: row_bits=5'h04; 3'd3: row_bits=5'h04; 3'd4: row_bits=5'h04; 3'd5: row_bits=5'h04; 3'd6: row_bits=5'h0E; default:; endcase
            "J": case (r) 3'd0: row_bits=5'h07; 3'd1: row_bits=5'h02; 3'd2: row_bits=5'h02; 3'd3: row_bits=5'h02; 3'd4: row_bits=5'h12; 3'd5: row_bits=5'h12; 3'd6: row_bits=5'h0C; default:; endcase
            "K": case (r) 3'd0: row_bits=5'h11; 3'd1: row_bits=5'h12; 3'd2: row_bits=5'h14; 3'd3: row_bits=5'h18; 3'd4: row_bits=5'h14; 3'd5: row_bits=5'h12; 3'd6: row_bits=5'h11; default:; endcase
            "L": case (r) 3'd0: row_bits=5'h10; 3'd1: row_bits=5'h10; 3'd2: row_bits=5'h10; 3'd3: row_bits=5'h10; 3'd4: row_bits=5'h10; 3'd5: row_bits=5'h10; 3'd6: row_bits=5'h1F; default:; endcase
            "M": case (r) 3'd0: row_bits=5'h11; 3'd1: row_bits=5'h1B; 3'd2: row_bits=5'h15; 3'd3: row_bits=5'h15; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h11; default:; endcase
            "N": case (r) 3'd0: row_bits=5'h11; 3'd1: row_bits=5'h19; 3'd2: row_bits=5'h15; 3'd3: row_bits=5'h13; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h11; default:; endcase
            "O": case (r) 3'd0: row_bits=5'h0E; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h11; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h0E; default:; endcase
            "P": case (r) 3'd0: row_bits=5'h1E; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h1E; 3'd4: row_bits=5'h10; 3'd5: row_bits=5'h10; 3'd6: row_bits=5'h10; default:; endcase
            "R": case (r) 3'd0: row_bits=5'h1E; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h1E; 3'd4: row_bits=5'h14; 3'd5: row_bits=5'h12; 3'd6: row_bits=5'h11; default:; endcase
            "S": case (r) 3'd0: row_bits=5'h0F; 3'd1: row_bits=5'h10; 3'd2: row_bits=5'h10; 3'd3: row_bits=5'h0E; 3'd4: row_bits=5'h01; 3'd5: row_bits=5'h01; 3'd6: row_bits=5'h1E; default:; endcase
            "T": case (r) 3'd0: row_bits=5'h1F; 3'd1: row_bits=5'h04; 3'd2: row_bits=5'h04; 3'd3: row_bits=5'h04; 3'd4: row_bits=5'h04; 3'd5: row_bits=5'h04; 3'd6: row_bits=5'h04; default:; endcase
            "U": case (r) 3'd0: row_bits=5'h11; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h11; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h0E; default:; endcase
            "V": case (r) 3'd0: row_bits=5'h11; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h11; 3'd4: row_bits=5'h11; 3'd5: row_bits=5'h0A; 3'd6: row_bits=5'h04; default:; endcase
            "W": case (r) 3'd0: row_bits=5'h11; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h11; 3'd3: row_bits=5'h15; 3'd4: row_bits=5'h15; 3'd5: row_bits=5'h1B; 3'd6: row_bits=5'h11; default:; endcase
            "X": case (r) 3'd0: row_bits=5'h11; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h0A; 3'd3: row_bits=5'h04; 3'd4: row_bits=5'h0A; 3'd5: row_bits=5'h11; 3'd6: row_bits=5'h11; default:; endcase
            "Y": case (r) 3'd0: row_bits=5'h11; 3'd1: row_bits=5'h11; 3'd2: row_bits=5'h0A; 3'd3: row_bits=5'h04; 3'd4: row_bits=5'h04; 3'd5: row_bits=5'h04; 3'd6: row_bits=5'h04; default:; endcase
            default: row_bits = 5'b00000;
        endcase

        if (c < 3'd5) return row_bits[3'd4 - c];
        else          return 1'b0;
    endfunction

    // 4. BCD Cash Digits (Leading-Zero Suppressed)
    logic [15:0] p1_bcd, p2_bcd;
    logic [7:0]  p1_c3, p1_c2, p1_c1, p1_c0;
    logic [7:0]  p2_c3, p2_c2, p2_c1, p2_c0;

    assign p1_bcd = bin12_to_bcd(p1_cash);
    assign p2_bcd = bin12_to_bcd(p2_cash);

    assign p1_c3 = (p1_bcd[15:12] == 4'd0)  ? " " : (8'd48 + {4'd0, p1_bcd[15:12]});
    assign p1_c2 = (p1_bcd[15:8]  == 8'd0)  ? " " : (8'd48 + {4'd0, p1_bcd[11:8]});
    assign p1_c1 = (p1_bcd[15:4]  == 12'd0) ? " " : (8'd48 + {4'd0, p1_bcd[7:4]});
    assign p1_c0 = 8'd48 + {4'd0, p1_bcd[3:0]};

    assign p2_c3 = (p2_bcd[15:12] == 4'd0)  ? " " : (8'd48 + {4'd0, p2_bcd[15:12]});
    assign p2_c2 = (p2_bcd[15:8]  == 8'd0)  ? " " : (8'd48 + {4'd0, p2_bcd[11:8]});
    assign p2_c1 = (p2_bcd[15:4]  == 12'd0) ? " " : (8'd48 + {4'd0, p2_bcd[7:4]});
    assign p2_c0 = 8'd48 + {4'd0, p2_bcd[3:0]};

    // 5. HUD Text Coordinate Slicer (12 chars across x=492..635)
    logic [7:0] hud_x;
    logic [7:0] tx_in;
    logic [3:0] ch_idx;
    logic [3:0] ch_sub_x;
    logic [2:0] f_col, f_row;
    logic [7:0] cur_ch;

    assign hud_x = (px_x >= 10'd480) ? 8'(px_x - 10'd480) : 8'd0;

    always_comb begin
        tx_in = (px_x >= 10'd492 && px_x < 10'd636) ? 8'(px_x - 10'd492) : 8'd255;

        if      (tx_in < 8'd12)  begin ch_idx = 4'd0;  ch_sub_x = 4'(tx_in);          end
        else if (tx_in < 8'd24)  begin ch_idx = 4'd1;  ch_sub_x = 4'(tx_in - 8'd12);  end
        else if (tx_in < 8'd36)  begin ch_idx = 4'd2;  ch_sub_x = 4'(tx_in - 8'd24);  end
        else if (tx_in < 8'd48)  begin ch_idx = 4'd3;  ch_sub_x = 4'(tx_in - 8'd36);  end
        else if (tx_in < 8'd60)  begin ch_idx = 4'd4;  ch_sub_x = 4'(tx_in - 8'd48);  end
        else if (tx_in < 8'd72)  begin ch_idx = 4'd5;  ch_sub_x = 4'(tx_in - 8'd60);  end
        else if (tx_in < 8'd84)  begin ch_idx = 4'd6;  ch_sub_x = 4'(tx_in - 8'd72);  end
        else if (tx_in < 8'd96)  begin ch_idx = 4'd7;  ch_sub_x = 4'(tx_in - 8'd84);  end
        else if (tx_in < 8'd108) begin ch_idx = 4'd8;  ch_sub_x = 4'(tx_in - 8'd96);  end
        else if (tx_in < 8'd120) begin ch_idx = 4'd9;  ch_sub_x = 4'(tx_in - 8'd108); end
        else if (tx_in < 8'd132) begin ch_idx = 4'd10; ch_sub_x = 4'(tx_in - 8'd120); end
        else if (tx_in < 8'd144) begin ch_idx = 4'd11; ch_sub_x = 4'(tx_in - 8'd132); end
        else                     begin ch_idx = 4'd15; ch_sub_x = 4'd15;              end
    end

    // 6. Active Tile Lookup (for Owner Bars & Houses on Board)
    logic [3:0] prop_tile;
    logic       in_owner_bar;
    logic       in_house1, in_house2, in_hotel, in_hotel_roof;

    always_comb begin
        prop_tile     = 4'd0;
        in_owner_bar  = 1'b0;
        in_house1     = 1'b0;
        in_house2     = 1'b0;
        in_hotel      = 1'b0;
        in_hotel_roof = 1'b0;

        // Left properties: Tile 1 (Palmer y=272..402) & Tile 3 (Jonas y=76..207)
        if (px_x >= 10'd56 && px_x < 10'd75) begin
            if (px_y >= 10'd276 && px_y < 10'd399) begin
                prop_tile = 4'd1;
                if (px_x >= 10'd68 && px_y >= 10'd290 && px_y < 10'd386) in_owner_bar = 1'b1;
                if (px_x < 10'd66) begin
                    if (px_y >= 10'd316 && px_y < 10'd328) in_house1 = 1'b1;
                    if (px_y >= 10'd344 && px_y < 10'd356) in_house2 = 1'b1;
                    if (px_y >= 10'd316 && px_y < 10'd356) begin
                        in_hotel      = 1'b1;
                        in_hotel_roof = (px_x < 10'd59);
                    end
                end
            end else if (px_y >= 10'd80 && px_y < 10'd204) begin
                prop_tile = 4'd3;
                if (px_x >= 10'd68 && px_y >= 10'd94 && px_y < 10'd190) in_owner_bar = 1'b1;
                if (px_x < 10'd66) begin
                    if (px_y >= 10'd120 && px_y < 10'd132) in_house1 = 1'b1;
                    if (px_y >= 10'd148 && px_y < 10'd160) in_house2 = 1'b1;
                    if (px_y >= 10'd120 && px_y < 10'd160) begin
                        in_hotel      = 1'b1;
                        in_hotel_roof = (px_x < 10'd59);
                    end
                end
            end
        end

        // Top properties: Tile 5 (EAS x=76..207), Tile 6 (Ferry x=209..270), Tile 7 (Babbio x=272..403)
        if (px_y >= 10'd56 && px_y < 10'd75) begin
            if (px_x >= 10'd80 && px_x < 10'd204) begin
                prop_tile = 4'd5;
                if (px_y >= 10'd68 && px_x >= 10'd94 && px_x < 10'd190) in_owner_bar = 1'b1;
                if (px_y < 10'd66) begin
                    if (px_x >= 10'd120 && px_x < 10'd132) in_house1 = 1'b1;
                    if (px_x >= 10'd148 && px_x < 10'd160) in_house2 = 1'b1;
                    if (px_x >= 10'd120 && px_x < 10'd160) begin
                        in_hotel      = 1'b1;
                        in_hotel_roof = (px_y < 10'd59);
                    end
                end
            end else if (px_x >= 10'd213 && px_x < 10'd267) begin
                prop_tile = 4'd6;
                if (px_y >= 10'd68) in_owner_bar = 1'b1;
            end else if (px_x >= 10'd276 && px_x < 10'd400) begin
                prop_tile = 4'd7;
                if (px_y >= 10'd68 && px_x >= 10'd290 && px_x < 10'd386) in_owner_bar = 1'b1;
                if (px_y < 10'd66) begin
                    if (px_x >= 10'd316 && px_x < 10'd328) in_house1 = 1'b1;
                    if (px_x >= 10'd344 && px_x < 10'd356) in_house2 = 1'b1;
                    if (px_x >= 10'd316 && px_x < 10'd356) begin
                        in_hotel      = 1'b1;
                        in_hotel_roof = (px_y < 10'd59);
                    end
                end
            end
        end

        // Right properties: Tile 9 (Pierce y=77..207) & Tile 11 (Library y=272..402)
        if (px_x >= 10'd405 && px_x < 10'd424) begin
            if (px_y >= 10'd80 && px_y < 10'd204) begin
                prop_tile = 4'd9;
                if (px_x < 10'd412 && px_y >= 10'd94 && px_y < 10'd190) in_owner_bar = 1'b1;
                if (px_x >= 10'd414) begin
                    if (px_y >= 10'd120 && px_y < 10'd132) in_house1 = 1'b1;
                    if (px_y >= 10'd148 && px_y < 10'd160) in_house2 = 1'b1;
                    if (px_y >= 10'd120 && px_y < 10'd160) begin
                        in_hotel      = 1'b1;
                        in_hotel_roof = (px_x >= 10'd421);
                    end
                end
            end else if (px_y >= 10'd276 && px_y < 10'd399) begin
                prop_tile = 4'd11;
                if (px_x < 10'd412 && px_y >= 10'd290 && px_y < 10'd386) in_owner_bar = 1'b1;
                if (px_x >= 10'd414) begin
                    if (px_y >= 10'd316 && px_y < 10'd328) in_house1 = 1'b1;
                    if (px_y >= 10'd344 && px_y < 10'd356) in_house2 = 1'b1;
                    if (px_y >= 10'd316 && px_y < 10'd356) begin
                        in_hotel      = 1'b1;
                        in_hotel_roof = (px_x >= 10'd421);
                    end
                end
            end
        end

        // Bottom properties: Tile 13 (North Tower x=272..403), Tile 14 (Lackawanna x=209..270), Tile 15 (South Tower x=76..207)
        if (px_y >= 10'd405 && px_y < 10'd424) begin
            if (px_x >= 10'd276 && px_x < 10'd400) begin
                prop_tile = 4'd13;
                if (px_y < 10'd412 && px_x >= 10'd290 && px_x < 10'd386) in_owner_bar = 1'b1;
                if (px_y >= 10'd414) begin
                    if (px_x >= 10'd316 && px_x < 10'd328) in_house1 = 1'b1;
                    if (px_x >= 10'd344 && px_x < 10'd356) in_house2 = 1'b1;
                    if (px_x >= 10'd316 && px_x < 10'd356) begin
                        in_hotel      = 1'b1;
                        in_hotel_roof = (px_y < 10'd417);
                    end
                end
            end else if (px_x >= 10'd213 && px_x < 10'd267) begin
                prop_tile = 4'd14;
                if (px_y < 10'd412) in_owner_bar = 1'b1;
            end else if (px_x >= 10'd80 && px_x < 10'd204) begin
                prop_tile = 4'd15;
                if (px_y < 10'd412 && px_x >= 10'd94 && px_x < 10'd190) in_owner_bar = 1'b1;
                if (px_y >= 10'd414) begin
                    if (px_x >= 10'd120 && px_x < 10'd132) in_house1 = 1'b1;
                    if (px_x >= 10'd148 && px_x < 10'd160) in_house2 = 1'b1;
                    if (px_x >= 10'd120 && px_x < 10'd160) begin
                        in_hotel      = 1'b1;
                        in_hotel_roof = (px_y < 10'd417);
                    end
                end
            end
        end
    end

    // 7. Main Painter (480x480 Board BG + Sprites + 160x480 HUD)
    logic [11:0] rgb;
    logic [5:0]  die_dx, die_dy;
    logic [1:0]  die_val;
    logic        is_dbl;
    logic [2:0]  h_slot;
    logic [3:0]  h_sub;

    assign is_dbl = (last_die1 != 2'd0) && (last_die1 == last_die2);

    always_comb begin
        rgb     = 12'h000;
        f_col   = ch_sub_x[3:1];
        f_row   = 3'd0;
        cur_ch  = " ";
        die_dx  = 6'd0;
        die_dy  = 6'd0;
        die_val = 2'd0;
        h_slot  = 3'd0;
        h_sub   = 4'd0;

        if (!vid_on) begin
            rgb = 12'h000;

        // A. RIGHT-HAND 160x480 SIDE GUI (px_x: 480..639)
        end else if (px_x >= 10'd480) begin
            if (hud_x < 8'd3) begin
                rgb = 12'hFFF; // White divider
            end else begin
                rgb = 12'h123; // Dark slate background

                // --- 1. Turn / Status Banner (y: 8..39) ---
                if (hud_x >= 8'd10 && hud_x < 8'd152 && px_y >= 10'd8 && px_y < 10'd40) begin
                    if (hud_x < 8'd12 || hud_x >= 8'd150 || px_y < 10'd10 || px_y >= 10'd38)
                        rgb = 12'hFFF;
                    else if (state_out == S0 || state_out == S19)
                        rgb = 12'h960;
                    else if (!active_player)
                        rgb = 12'hA11; // P1 Attila Red
                    else
                        rgb = 12'h14A; // P2 Tillie Blue

                    if (px_y >= 10'd17 && px_y < 10'd31 && ch_sub_x < 4'd10) begin
                        f_row = 3'((px_y - 10'd17) >> 1);
                        if (state_out == S0) begin
                            case (ch_idx)
                                4'd3: cur_ch="S"; 4'd4: cur_ch="T"; 4'd5: cur_ch="A";
                                4'd6: cur_ch="R"; 4'd7: cur_ch="T"; default: cur_ch=" ";
                            endcase
                        end else if (state_out == S19) begin
                            case (ch_idx)
                                4'd1: cur_ch="G"; 4'd2: cur_ch="A"; 4'd3: cur_ch="M"; 4'd4: cur_ch="E";
                                4'd6: cur_ch="O"; 4'd7: cur_ch="V"; 4'd8: cur_ch="E"; 4'd9: cur_ch="R";
                                default: cur_ch=" ";
                            endcase
                        end else begin
                            case (ch_idx)
                                4'd2: cur_ch="P";
                                4'd3: cur_ch = active_player ? "2" : "1";
                                4'd5: cur_ch="T"; 4'd6: cur_ch="U"; 4'd7: cur_ch="R"; 4'd8: cur_ch="N";
                                default: cur_ch=" ";
                            endcase
                        end
                        if (font_pixel(cur_ch, f_row, f_col)) rgb = 12'hFFF;
                    end
                end

                // --- 2. Live Action Prompt Box (y: 45..76) ---
                if (hud_x >= 8'd10 && hud_x < 8'd152 && px_y >= 10'd45 && px_y < 10'd77) begin
                    if (hud_x < 8'd12 || hud_x >= 8'd150 || px_y < 10'd47 || px_y >= 10'd75)
                        rgb = 12'hFD0;
                    else
                        rgb = 12'h124;

                    if (px_y >= 10'd54 && px_y < 10'd68 && ch_sub_x < 4'd10) begin
                        f_row = 3'((px_y - 10'd54) >> 1);
                        if (state_out == S0) begin
                            case (ch_idx)
                                4'd1: cur_ch="P"; 4'd2: cur_ch="R"; 4'd3: cur_ch="E"; 4'd4: cur_ch="S";
                                4'd5: cur_ch="S"; 4'd7: cur_ch="B"; 4'd8: cur_ch="T"; 4'd9: cur_ch="N";
                                4'd10: cur_ch="D"; default: cur_ch=" ";
                            endcase
                        end else if (state_out == S19) begin
                            case (ch_idx)
                                4'd2: cur_ch="P";
                                4'd3: cur_ch = (winner == 2'd2) ? "2" : "1";
                                4'd5: cur_ch="W"; 4'd6: cur_ch="I"; 4'd7: cur_ch="N";
                                4'd8: cur_ch="S"; 4'd9: cur_ch="!"; default: cur_ch=" ";
                            endcase
                        end else if (state_out == S16) begin
                            case (ch_idx)
                                4'd0: cur_ch="L"; 4'd1: cur_ch=":"; 4'd2: cur_ch="B"; 4'd3: cur_ch="U";
                                4'd4: cur_ch="Y"; 4'd6: cur_ch="R"; 4'd7: cur_ch=":"; 4'd8: cur_ch="P";
                                4'd9: cur_ch="A"; 4'd10: cur_ch="S"; 4'd11: cur_ch="S"; default: cur_ch=" ";
                            endcase
                        end else if (state_out == S18) begin
                            case (ch_idx)
                                4'd0: cur_ch="L"; 4'd1: cur_ch=":"; 4'd2: cur_ch="B"; 4'd3: cur_ch="L";
                                4'd4: cur_ch="D"; 4'd6: cur_ch="R"; 4'd7: cur_ch=":"; 4'd8: cur_ch="D";
                                4'd9: cur_ch="O"; 4'd10: cur_ch="N"; 4'd11: cur_ch="E"; default: cur_ch=" ";
                            endcase
                        end else if (state_out == S2 || state_out == S3 || state_out == S4 || state_out == S5) begin
                            case (ch_idx)
                                4'd0: cur_ch="B"; 4'd1: cur_ch="T"; 4'd2: cur_ch="N"; 4'd3: cur_ch="C";
                                4'd5: cur_ch="T"; 4'd6: cur_ch="O"; 4'd8: cur_ch="R"; 4'd9: cur_ch="O";
                                4'd10: cur_ch="L"; 4'd11: cur_ch="L"; default: cur_ch=" ";
                            endcase
                        end
                        if (font_pixel(cur_ch, f_row, f_col)) rgb = 12'hFD0;
                    end
                end

                // --- 3. Player 1 (Attila) Cash Box (y: 82..117) ---
                if (hud_x >= 8'd10 && hud_x < 8'd152 && px_y >= 10'd82 && px_y < 10'd118) begin
                    if (hud_x < 8'd12 || hud_x >= 8'd150 || px_y < 10'd84 || px_y >= 10'd116)
                        rgb = (!active_player && state_out != S0 && state_out != S19) ? 12'hFD0 : 12'h567;
                    else if (hud_x < 8'd18)
                        rgb = 12'hE11;
                    else
                        rgb = 12'h234;

                    if (px_y >= 10'd93 && px_y < 10'd107 && ch_sub_x < 4'd10) begin
                        f_row = 3'((px_y - 10'd93) >> 1);
                        case (ch_idx)
                            4'd1: cur_ch = "P";
                            4'd2: cur_ch = "1";
                            4'd5: cur_ch = "$";
                            4'd6: cur_ch = p1_c3;
                            4'd7: cur_ch = p1_c2;
                            4'd8: cur_ch = p1_c1;
                            4'd9: cur_ch = p1_c0;
                            default: cur_ch = " ";
                        endcase
                        if (font_pixel(cur_ch, f_row, f_col)) rgb = 12'hFFF;
                    end
                end

                // --- 4. Player 2 (Tillie) Cash Box (y: 123..158) ---
                if (hud_x >= 8'd10 && hud_x < 8'd152 && px_y >= 10'd123 && px_y < 10'd159) begin
                    if (hud_x < 8'd12 || hud_x >= 8'd150 || px_y < 10'd125 || px_y >= 10'd157)
                        rgb = (active_player && state_out != S0 && state_out != S19) ? 12'hFD0 : 12'h567;
                    else if (hud_x < 8'd18)
                        rgb = 12'h16F;
                    else
                        rgb = 12'h234;

                    if (px_y >= 10'd134 && px_y < 10'd148 && ch_sub_x < 4'd10) begin
                        f_row = 3'((px_y - 10'd134) >> 1);
                        case (ch_idx)
                            4'd1: cur_ch = "P";
                            4'd2: cur_ch = "2";
                            4'd5: cur_ch = "$";
                            4'd6: cur_ch = p2_c3;
                            4'd7: cur_ch = p2_c2;
                            4'd8: cur_ch = p2_c1;
                            4'd9: cur_ch = p2_c0;
                            default: cur_ch = " ";
                        endcase
                        if (font_pixel(cur_ch, f_row, f_col)) rgb = 12'hFFF;
                    end
                end

                // --- 5. Dice Panel (y: 164..240) ---
                if (hud_x >= 8'd10 && hud_x < 8'd152 && px_y >= 10'd164 && px_y < 10'd241) begin
                    if (hud_x < 8'd12 || hud_x >= 8'd150 || px_y < 10'd166 || px_y >= 10'd239)
                        rgb = 12'h567;
                    else
                        rgb = 12'h234;

                    if (px_y >= 10'd170 && px_y < 10'd184 && ch_sub_x < 4'd10) begin
                        f_row = 3'((px_y - 10'd170) >> 1);
                        case (ch_idx)
                            4'd4: cur_ch="D"; 4'd5: cur_ch="I"; 4'd6: cur_ch="C"; 4'd7: cur_ch="E";
                            default: cur_ch=" ";
                        endcase
                        if (font_pixel(cur_ch, f_row, f_col)) rgb = is_dbl ? 12'hFD0 : 12'hDDD;
                    end

                    if (px_y >= 10'd192 && px_y < 10'd228 &&
                       ((hud_x >= 8'd28 && hud_x < 8'd64) || (hud_x >= 8'd96 && hud_x < 8'd132))) begin
                        die_dy = 6'(px_y - 10'd192);
                        if (hud_x < 8'd64) begin
                            die_dx  = 6'(hud_x - 8'd28);
                            die_val = last_die1;
                        end else begin
                            die_dx  = 6'(hud_x - 8'd96);
                            die_val = last_die2;
                        end

                        if (die_dx < 6'd2 || die_dx >= 6'd34 || die_dy < 6'd2 || die_dy >= 6'd34)
                            rgb = is_dbl ? 12'hFD0 : 12'h000;
                        else
                            rgb = 12'hFFF;

                        if (die_val == 2'd1) begin
                            if (die_dx >= 6'd14 && die_dx < 6'd22 && die_dy >= 6'd14 && die_dy < 6'd22)
                                rgb = 12'h111;
                        end else if (die_val == 2'd2) begin
                            if ((die_dx >= 6'd7  && die_dx < 6'd15 && die_dy >= 6'd7  && die_dy < 6'd15) ||
                                (die_dx >= 6'd21 && die_dx < 6'd29 && die_dy >= 6'd21 && die_dy < 6'd29))
                                rgb = 12'h111;
                        end else begin
                            if (die_dx >= 6'd12 && die_dx < 6'd24 && die_dy >= 6'd16 && die_dy < 6'd20)
                                rgb = 12'h888;
                        end
                    end
                end

                // --- 6. Bank Supply: 8 Houses & 3 Hotels (y: 246..358) ---
                if (hud_x >= 8'd10 && hud_x < 8'd152 && px_y >= 10'd246 && px_y < 10'd359) begin
                    if (hud_x < 8'd12 || hud_x >= 8'd150 || px_y < 10'd248 || px_y >= 10'd357)
                        rgb = 12'h567;
                    else
                        rgb = 12'h234;

                    if (px_y >= 10'd254 && px_y < 10'd268 && ch_sub_x < 4'd10) begin
                        f_row = 3'((px_y - 10'd254) >> 1);
                        case (ch_idx)
                            4'd1: cur_ch="H"; 4'd2: cur_ch="O"; 4'd3: cur_ch="U";
                            4'd4: cur_ch="S"; 4'd5: cur_ch="E"; 4'd6: cur_ch="S";
                            4'd7: cur_ch=":"; 4'd9: cur_ch = 8'd48 + {4'd0, houses_left};
                            default: cur_ch=" ";
                        endcase
                        if (font_pixel(cur_ch, f_row, f_col)) rgb = 12'h9F9;
                    end

                    if (px_y >= 10'd274 && px_y < 10'd292 && hud_x >= 8'd18 && hud_x < 8'd146) begin
                        h_slot = 3'((hud_x - 8'd18) >> 4);
                        h_sub  = 4'((hud_x - 8'd18) & 8'h0F);
                        if (h_sub < 4'd12) begin
                            if ({1'b0, h_slot} < houses_left)
                                rgb = (h_sub == 4'd0 || h_sub == 4'd11 || px_y == 10'd274 || px_y == 10'd291)
                                      ? 12'h050 : 12'h2D2;
                            else
                                rgb = 12'h122;
                        end
                    end

                    if (px_y >= 10'd302 && px_y < 10'd316 && ch_sub_x < 4'd10) begin
                        f_row = 3'((px_y - 10'd302) >> 1);
                        case (ch_idx)
                            4'd1: cur_ch="H"; 4'd2: cur_ch="O"; 4'd3: cur_ch="T";
                            4'd4: cur_ch="E"; 4'd5: cur_ch="L"; 4'd6: cur_ch="S";
                            4'd7: cur_ch=":"; 4'd9: cur_ch = 8'd48 + {6'd0, hotels_left};
                            default: cur_ch=" ";
                        endcase
                        if (font_pixel(cur_ch, f_row, f_col)) rgb = 12'hFB8;
                    end

                    if (px_y >= 10'd322 && px_y < 10'd342) begin
                        if (hud_x >= 8'd18 && hud_x < 8'd54)
                            rgb = (hotels_left >= 2'd1) ? ((px_y < 10'd325) ? 12'hFD0 : 12'hE22) : 12'h122;
                        else if (hud_x >= 8'd62 && hud_x < 8'd98)
                            rgb = (hotels_left >= 2'd2) ? ((px_y < 10'd325) ? 12'hFD0 : 12'hE22) : 12'h122;
                        else if (hud_x >= 8'd106 && hud_x < 8'd142)
                            rgb = (hotels_left >= 2'd3) ? ((px_y < 10'd325) ? 12'hFD0 : 12'hE22) : 12'h122;
                    end
                end

                // --- 7. Chance Card Readout Box (y: 364..418) ---
                if (hud_x >= 8'd10 && hud_x < 8'd152 && px_y >= 10'd364 && px_y < 10'd419) begin
                    if (hud_x < 8'd12 || hud_x >= 8'd150 || px_y < 10'd366 || px_y >= 10'd417)
                        rgb = show_chance ? 12'h4DF : 12'h456;
                    else
                        rgb = show_chance ? 12'h147 : 12'h123;

                    // Line 1 (y: 372..385)
                    if (px_y >= 10'd372 && px_y < 10'd386 && ch_sub_x < 4'd10) begin
                        f_row = 3'((px_y - 10'd372) >> 1);
                        if (!show_chance) begin
                            case (ch_idx)
                                4'd0: cur_ch="C"; 4'd1: cur_ch="H"; 4'd2: cur_ch="A"; 4'd3: cur_ch="N";
                                4'd4: cur_ch="C"; 4'd5: cur_ch="E"; 4'd7: cur_ch="C"; 4'd8: cur_ch="A";
                                4'd9: cur_ch="R"; 4'd10: cur_ch="D"; default: cur_ch=" ";
                            endcase
                        end else begin
                            case (chance_id)
                                4'd0: case (ch_idx) 4'd1:cur_ch="W";4'd2:cur_ch="A";4'd3:cur_ch="T";4'd4:cur_ch="E";4'd5:cur_ch="R";4'd7:cur_ch="M";4'd8:cur_ch="A";4'd9:cur_ch="I";4'd10:cur_ch="N"; default:cur_ch=" "; endcase
                                4'd1: case (ch_idx) 4'd1:cur_ch="J";4'd2:cur_ch="E";4'd3:cur_ch="F";4'd4:cur_ch="F";4'd6:cur_ch="O";4'd7:cur_ch="B";4'd8:cur_ch="E";4'd9:cur_ch="R"; default:cur_ch=" "; endcase
                                4'd2: case (ch_idx) 4'd2:cur_ch="E";4'd3:cur_ch="X";4'd4:cur_ch="P";4'd5:cur_ch="O";4'd7:cur_ch="2";4'd8:cur_ch="N";4'd9:cur_ch="D"; default:cur_ch=" "; endcase
                                4'd3: case (ch_idx) 4'd2:cur_ch="F";4'd3:cur_ch="O";4'd4:cur_ch="U";4'd5:cur_ch="N";4'd6:cur_ch="T";4'd7:cur_ch="A";4'd8:cur_ch="I";4'd9:cur_ch="N"; default:cur_ch=" "; endcase
                                4'd4, 4'd5, 4'd9: case (ch_idx) 4'd1:cur_ch="A";4'd2:cur_ch="D";4'd3:cur_ch="V";4'd4:cur_ch="A";4'd5:cur_ch="N";4'd6:cur_ch="C";4'd7:cur_ch="E";4'd9:cur_ch="T";4'd10:cur_ch="O"; default:cur_ch=" "; endcase
                                4'd6: case (ch_idx) 4'd1:cur_ch="H";4'd2:cur_ch="O";4'd3:cur_ch="N";4'd4:cur_ch="O";4'd5:cur_ch="R";4'd7:cur_ch="C";4'd8:cur_ch="O";4'd9:cur_ch="D";4'd10:cur_ch="E"; default:cur_ch=" "; endcase
                                4'd7: case (ch_idx) 4'd0:cur_ch="S";4'd1:cur_ch="C";4'd2:cur_ch="H";4'd3:cur_ch="O";4'd4:cur_ch="L";4'd5:cur_ch="A";4'd6:cur_ch="R";4'd7:cur_ch="S";4'd8:cur_ch="H";4'd9:cur_ch="I";4'd10:cur_ch="P"; default:cur_ch=" "; endcase
                                4'd8: case (ch_idx) 4'd2:cur_ch="S";4'd3:cur_ch="G";4'd4:cur_ch="A";4'd6:cur_ch="P";4'd7:cur_ch="R";4'd8:cur_ch="E";4'd9:cur_ch="S"; default:cur_ch=" "; endcase
                                default: cur_ch=" ";
                            endcase
                        end
                        if (font_pixel(cur_ch, f_row, f_col)) rgb = show_chance ? 12'hFD0 : 12'h789;
                    end

                    // Line 2 (y: 394..407)
                    if (px_y >= 10'd394 && px_y < 10'd408 && ch_sub_x < 4'd10 && show_chance) begin
                        f_row = 3'((px_y - 10'd394) >> 1);
                        case (chance_id)
                            4'd0: case (ch_idx) 4'd2:cur_ch="P";4'd3:cur_ch="A";4'd4:cur_ch="Y";4'd6:cur_ch="$";4'd7:cur_ch="2";4'd8:cur_ch="0"; default:cur_ch=" "; endcase
                            4'd1: case (ch_idx) 4'd1:cur_ch="E";4'd2:cur_ch="A";4'd3:cur_ch="R";4'd4:cur_ch="N";4'd6:cur_ch="+";4'd7:cur_ch="$";4'd8:cur_ch="2";4'd9:cur_ch="0"; default:cur_ch=" "; endcase
                            4'd2: case (ch_idx) 4'd1:cur_ch="E";4'd2:cur_ch="A";4'd3:cur_ch="R";4'd4:cur_ch="N";4'd6:cur_ch="+";4'd7:cur_ch="$";4'd8:cur_ch="1";4'd9:cur_ch="0"; default:cur_ch=" "; endcase
                            4'd3: case (ch_idx) 4'd0:cur_ch="A";4'd1:cur_ch="L";4'd2:cur_ch="L";4'd4:cur_ch="P";4'd5:cur_ch="A";4'd6:cur_ch="Y";4'd8:cur_ch="$";4'd9:cur_ch="5";4'd10:cur_ch="0"; default:cur_ch=" "; endcase
                            4'd4: case (ch_idx) 4'd0:cur_ch="S";4'd1:cur_ch="O";4'd2:cur_ch="U";4'd3:cur_ch="T";4'd4:cur_ch="H";4'd6:cur_ch="T";4'd7:cur_ch="O";4'd8:cur_ch="W";4'd9:cur_ch="E";4'd10:cur_ch="R"; default:cur_ch=" "; endcase
                            4'd5: case (ch_idx) 4'd2:cur_ch="E";4'd3:cur_ch="A";4'd4:cur_ch="S";4'd6:cur_ch="H";4'd7:cur_ch="A";4'd8:cur_ch="L";4'd9:cur_ch="L"; default:cur_ch=" "; endcase
                            4'd6: case (ch_idx) 4'd0:cur_ch="G";4'd1:cur_ch="O";4'd3:cur_ch="T";4'd4:cur_ch="O";4'd6:cur_ch="J";4'd7:cur_ch="A";4'd8:cur_ch="I";4'd9:cur_ch="L";4'd10:cur_ch="!"; default:cur_ch=" "; endcase
                            4'd7: case (ch_idx) 4'd1:cur_ch="E";4'd2:cur_ch="A";4'd3:cur_ch="R";4'd4:cur_ch="N";4'd6:cur_ch="+";4'd7:cur_ch="$";4'd8:cur_ch="5";4'd9:cur_ch="0"; default:cur_ch=" "; endcase
                            4'd8: case (ch_idx) 4'd2:cur_ch="T";4'd3:cur_ch="A";4'd4:cur_ch="K";4'd5:cur_ch="E";4'd7:cur_ch="$";4'd8:cur_ch="1";4'd9:cur_ch="0"; default:cur_ch=" "; endcase
                            4'd9: case (ch_idx) 4'd2:cur_ch="G";4'd3:cur_ch="O";4'd4:cur_ch="!";4'd6:cur_ch="+";4'd7:cur_ch="$";4'd8:cur_ch="5";4'd9:cur_ch="0"; default:cur_ch=" "; endcase
                            default: cur_ch=" ";
                        endcase
                        if (font_pixel(cur_ch, f_row, f_col)) rgb = 12'hFFF;
                    end
                end

                // --- 8. Controls Legend (y: 424..474) ---
                if (hud_x >= 8'd10 && hud_x < 8'd152 && px_y >= 10'd424 && px_y < 10'd475) begin
                    if (hud_x < 8'd12 || hud_x >= 8'd150 || px_y < 10'd426 || px_y >= 10'd473)
                        rgb = 12'h567;
                    else
                        rgb = 12'h123;

                    if (px_y >= 10'd432 && px_y < 10'd446 && ch_sub_x < 4'd10) begin
                        f_row = 3'((px_y - 10'd432) >> 1);
                        case (ch_idx)
                            4'd0: cur_ch="C"; 4'd1: cur_ch=":"; 4'd2: cur_ch="R"; 4'd3: cur_ch="O";
                            4'd4: cur_ch="L"; 4'd5: cur_ch="L"; 4'd7: cur_ch="D"; 4'd8: cur_ch=":";
                            4'd9: cur_ch="R"; 4'd10: cur_ch="S"; 4'd11: cur_ch="T"; default: cur_ch=" ";
                        endcase
                        if (font_pixel(cur_ch, f_row, f_col)) rgb = 12'hCDE;
                    end else if (px_y >= 10'd452 && px_y < 10'd466 && ch_sub_x < 4'd10) begin
                        f_row = 3'((px_y - 10'd452) >> 1);
                        case (ch_idx)
                            4'd0: cur_ch="L"; 4'd1: cur_ch=":"; 4'd2: cur_ch="B"; 4'd3: cur_ch="U";
                            4'd4: cur_ch="Y"; 4'd7: cur_ch="R"; 4'd8: cur_ch=":";
                            4'd9: cur_ch="N"; 4'd10: cur_ch="O"; default: cur_ch=" ";
                        endcase
                        if (font_pixel(cur_ch, f_row, f_col)) rgb = 12'hCDE;
                    end
                end
            end

        // B. 480x480 BOARD ARTWORK + OVERLAYS + SPRITES
        end else begin
            // Base layer: duckopoly_bg.mem from Block RAM
            rgb = rgb6_to_12(bg_px);

            // Overlay 1: Property Owner Strip (Red=P1 Attila, Blue=P2 Tillie)
            if (in_owner_bar && tile_owner[prop_tile] != 2'd0) begin
                rgb = (tile_owner[prop_tile] == 2'd1) ? 12'hE11 : 12'h16F;
            end

            // Overlay 2: Houses (Green) & Hotel (Red + Gold roof)
            if (tile_level[prop_tile] == 2'd1 && in_house1) begin
                rgb = 12'h1D1;
            end else if (tile_level[prop_tile] == 2'd2 && (in_house1 || in_house2)) begin
                rgb = 12'h1D1;
            end else if (tile_level[prop_tile] == 2'd3 && in_hotel) begin
                rgb = in_hotel_roof ? 12'hFD0 : 12'hD11;
            end

            // Overlay 3: Player 2 Sprite (Tillie)
            if (p2_hit && !is_transparent(p2_px)) begin
                rgb = rgb6_to_12(p2_px);
            end

            // Overlay 4: Player 1 Sprite (Attila)
            if (p1_hit && !is_transparent(p1_px)) begin
                rgb = rgb6_to_12(p1_px);
            end
        end
    end

    assign {vga_r, vga_g, vga_b} = rgb;
endmodule