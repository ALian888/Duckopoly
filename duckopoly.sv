module duckopoly_top (
    input  logic       clk_100m,
    input  logic       cpu_resetn,
    input  logic       btnc,
    input  logic       btnl,
    input  logic       btnr,
    input  logic       btnd,
    output logic [3:0] vga_r,
    output logic [3:0] vga_g,
    output logic [3:0] vga_b,
    output logic       vga_hs,
    output logic       vga_vs,
    output logic [6:0] led
);
    // VGA signals
    logic       hs_next, vs_next, video_on;
    logic       hs_d1, vs_d1;
    logic [9:0] pixel_x, pixel_y;
    logic [3:0] r_next, g_next, b_next;

    // Debounced 1-cycle button pulses
    logic btnc_pulse, btnl_pulse, btnr_pulse, btnd_pulse;

    // FSM <-> game_logic wires
    logic       step_en;
    logic       fsm_x;
    logic       fsm_z;
    logic [4:0] state_out;

    // game_logic <-> tile_rom wires
    logic [3:0] cur_tile;
    logic [3:0] chance_id;
    logic       is_go, is_free, is_jail, is_chance, is_property, is_transit;
    logic [3:0] partner;
    logic [9:0] price, house_cost;
    logic [9:0] rent_base, rent_set, rent_h1, rent_h2, rent_hotel;
    logic       ch_earn, ch_pay, ch_jail, ch_payall, ch_take;
    logic [9:0] ch_amount;
    logic [3:0] ch_target_tile;

    // Game state wires
    logic [3:0]  p1_tile, p2_tile;
    logic [11:0] p1_cash, p2_cash;
    logic        active_player;
    logic [1:0]  last_die1, last_die2;
    logic [3:0]  houses_left;
    logic [1:0]  hotels_left;
    logic [1:0]  tile_owner [0:15];
    logic [1:0]  tile_level [0:15];
    logic [1:0]  winner;
    logic        show_chance;

    // 1. 4x Button Debouncers
    btn_debounce u_btnc (
        .clk_100m  (clk_100m),
        .rst_n     (cpu_resetn),
        .btn_raw   (btnc),
        .btn_pulse (btnc_pulse)
    );

    btn_debounce u_btnl (
        .clk_100m  (clk_100m),
        .rst_n     (cpu_resetn),
        .btn_raw   (btnl),
        .btn_pulse (btnl_pulse)
    );

    btn_debounce u_btnr (
        .clk_100m  (clk_100m),
        .rst_n     (cpu_resetn),
        .btn_raw   (btnr),
        .btn_pulse (btnr_pulse)
    );

    btn_debounce u_btnd (
        .clk_100m  (clk_100m),
        .rst_n     (cpu_resetn),
        .btn_raw   (btnd),
        .btn_pulse (btnd_pulse)
    );

    // 2. Game Engine (FSM + ROM + Datapath)
    gamefsm u_fsm (
        .clk       (clk_100m),
        .rst_n     (cpu_resetn),
        .step_en   (step_en),
        .X         (fsm_x),
        .Z         (fsm_z),
        .state_out (state_out)
    );

    tile_rom u_rom (
        .tile_id        (cur_tile),
        .chance_id      (chance_id),
        .is_go          (is_go),
        .is_free        (is_free),
        .is_jail        (is_jail),
        .is_chance      (is_chance),
        .is_property    (is_property),
        .is_transit     (is_transit),
        .partner        (partner),
        .price          (price),
        .house_cost     (house_cost),
        .rent_base      (rent_base),
        .rent_set       (rent_set),
        .rent_h1        (rent_h1),
        .rent_h2        (rent_h2),
        .rent_hotel     (rent_hotel),
        .ch_earn        (ch_earn),
        .ch_pay         (ch_pay),
        .ch_jail        (ch_jail),
        .ch_payall      (ch_payall),
        .ch_take        (ch_take),
        .ch_amount      (ch_amount),
        .ch_target_tile (ch_target_tile)
    );

    game_logic u_logic (
        .clk            (clk_100m),
        .rst_n          (cpu_resetn),
        .btnc_pulse     (btnc_pulse),
        .btnl_pulse     (btnl_pulse),
        .btnr_pulse     (btnr_pulse),
        .btnd_pulse     (btnd_pulse),
        .state_out      (state_out),
        .step_en        (step_en),
        .X              (fsm_x),
        .cur_tile       (cur_tile),
        .chance_id      (chance_id),
        .is_go          (is_go),
        .is_free        (is_free),
        .is_jail        (is_jail),
        .is_chance      (is_chance),
        .is_property    (is_property),
        .is_transit     (is_transit),
        .partner        (partner),
        .price          (price),
        .house_cost     (house_cost),
        .rent_base      (rent_base),
        .rent_set       (rent_set),
        .rent_h1        (rent_h1),
        .rent_h2        (rent_h2),
        .rent_hotel     (rent_hotel),
        .ch_earn        (ch_earn),
        .ch_pay         (ch_pay),
        .ch_jail        (ch_jail),
        .ch_payall      (ch_payall),
        .ch_take        (ch_take),
        .ch_amount      (ch_amount),
        .ch_target_tile (ch_target_tile),
        .p1_tile        (p1_tile),
        .p2_tile        (p2_tile),
        .p1_cash        (p1_cash),
        .p2_cash        (p2_cash),
        .active_player  (active_player),
        .last_die1      (last_die1),
        .last_die2      (last_die2),
        .houses_left    (houses_left),
        .hotels_left    (hotels_left),
        .tile_owner     (tile_owner),
        .tile_level     (tile_level),
        .winner         (winner),
        .show_chance    (show_chance)
    );

    // 3. VGA Timing & Board Renderer
    vga_controller u_vga (
        .clk_100m (clk_100m),
        .rst_n    (cpu_resetn),
        .hsync    (hs_next),
        .vsync    (vs_next),
        .video_on (video_on),
        .pixel_x  (pixel_x),
        .pixel_y  (pixel_y)
    );

    board_renderer u_render (
        .clk_100m      (clk_100m),
        .video_on      (video_on),
        .pixel_x       (pixel_x),
        .pixel_y       (pixel_y),
        .p1_tile       (p1_tile),
        .p2_tile       (p2_tile),
        .p1_cash       (p1_cash),
        .p2_cash       (p2_cash),
        .active_player (active_player),
        .last_die1     (last_die1),
        .last_die2     (last_die2),
        .houses_left   (houses_left),
        .hotels_left   (hotels_left),
        .tile_owner    (tile_owner),
        .tile_level    (tile_level),
        .state_out     (state_out),
        .winner        (winner),
        .chance_id     (chance_id),
        .show_chance   (show_chance),
        .vga_r         (r_next),
        .vga_g         (g_next),
        .vga_b         (b_next)
    );

    // Delay sync by 1 cycle to align with board_renderer BRAM read, then register VGA outputs
    always_ff @(posedge clk_100m) begin
        hs_d1  <= hs_next;
        vs_d1  <= vs_next;
        vga_hs <= hs_d1;
        vga_vs <= vs_d1;
        vga_r  <= r_next;
        vga_g  <= g_next;
        vga_b  <= b_next;
    end

    // Live hardware debug LEDs
    assign led[4:0] = state_out;
    assign led[5]   = active_player;
    assign led[6]   = fsm_z;
endmodule