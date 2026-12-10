module game_logic (
    input  logic       clk,
    input  logic       rst_n,

    //button pulses
    input  logic       btnc_pulse, //dice
    input  logic       btnl_pulse, //buy
    input  logic       btnr_pulse, //pass/no
    input  logic       btnd_pulse, //Start/restart


    input  logic [4:0] state_out,

    output logic       step_en,
    output logic       X,

    output logic [3:0] cur_tile,
    output logic [3:0] chance_id,

    input  logic       is_go,
    input  logic       is_free,
    input  logic       is_jail,
    input  logic       is_chance,
    input  logic       is_property,
    input  logic       is_transit,
    input  logic [3:0] partner,
    input  logic [9:0] price,
    input  logic [9:0] house_cost,
    input  logic [9:0] rent_base,
    input  logic [9:0] rent_set,
    input  logic [9:0] rent_h1,
    input  logic [9:0] rent_h2,
    input  logic [9:0] rent_hotel,
    input  logic       ch_earn,
    input  logic       ch_pay,
    input  logic       ch_jail,
    input  logic       ch_payall,
    input  logic       ch_take,
    input  logic [9:0] ch_amount,
    input  logic [3:0] ch_target_tile,

    output logic [3:0]  p1_tile,
    output logic [3:0]  p2_tile,
    output logic [11:0] p1_cash,
    output logic [11:0] p2_cash,
    output logic        active_player,      //0 = P1 (Attila), 1 = P2 (Tillie)
    output logic [1:0]  last_die1,          //1 or 2 (0 before first roll)
    output logic [1:0]  last_die2,          //1 or 2 (0 before first roll)
    output logic [3:0]  houses_left,        //Bank supply: starts at 8
    output logic [1:0]  hotels_left,        //Bank supply: starts at 3
    output logic [1:0]  tile_owner [0:15],  //0=none, 1=P1, 2=P2
    output logic [1:0]  tile_level [0:15],  //0=none, 1=1H, 2=2H, 3=Hotel
    output logic [1:0]  winner,             //0=playing, 1=P1, 2=P2
    output logic        show_chance         //1 while displaying last Chance card
);

    //taste constants
    localparam logic [4:0]
        S0  = 5'd0,  S1  = 5'd1,  S2  = 5'd2,  S3  = 5'd3,  S4  = 5'd4,
        S5  = 5'd5,  S6  = 5'd6,  S7  = 5'd7,  S8  = 5'd8,  S9  = 5'd9,
        S10 = 5'd10, S11 = 5'd11, S12 = 5'd12, S13 = 5'd13, S14 = 5'd14,
        S15 = 5'd15, S16 = 5'd16, S17 = 5'd17, S18 = 5'd18, S19 = 5'd19;

    localparam logic [11:0] START_CASH = 12'd750;
    localparam logic [3:0]  MAX_HOUSES = 4'd8;
    localparam logic [1:0]  MAX_HOTELS = 2'd3;

    //1.Free-running counter randomizers (Two 1-2 dice + 0-9 chance cards)
    logic [1:0] rng_cnt;
    logic [3:0] rand_chance;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rng_cnt     <= 2'd0;
            rand_chance <= 4'd0;
        end else begin
            rng_cnt     <= rng_cnt + 2'd1;
            rand_chance <= (rand_chance == 4'd9) ? 4'd0 : (rand_chance + 4'd1);
        end
    end

    logic [1:0] live_d1, live_d2;
    logic [2:0] spaces;
    logic       is_double;

    assign live_d1   = {1'b0, rng_cnt[0]} + 2'd1;         // 1 or 2
    assign live_d2   = {1'b0, rng_cnt[1]} + 2'd1;         // 1 or 2
    assign spaces    = {1'b0, live_d1} + {1'b0, live_d2}; // 2, 3, or 4
    assign is_double = (live_d1 == live_d2);



    logic       next_is_p1;
    logic       forced_jail;
    logic [1:0] doubles_cnt;
    logic       extra_roll;
    logic [9:0] pending_amt;
    logic       pending_payall;
    logic       pending_take;


    //2.Combinational Game Rule Checks
    logic [1:0]  cur_player_id;
    logic [11:0] cur_cash, opp_cash;
    logic [4:0]  next_pos_5b;
    logic [3:0]  next_pos;
    logic        passed_go_only;
    logic        s1_is_p1;

    logic        owned_by_self;
    logic        owned_by_other;
    logic        has_full_set;
    logic [9:0]  cur_rent;

    logic        can_afford_prop;
    logic        can_build;
    logic        can_pay_bank;
    logic        can_pay_rent;

    assign cur_player_id  = active_player ? 2'd2 : 2'd1;
    assign cur_tile       = active_player ? p2_tile : p1_tile;
    assign cur_cash       = active_player ? p2_cash : p1_cash;
    assign opp_cash       = active_player ? p1_cash : p2_cash;

    assign next_pos_5b    = {1'b0, cur_tile} + {2'b00, spaces};
    assign next_pos       = next_pos_5b[3:0];
    assign passed_go_only = (next_pos_5b > 5'd16);
    assign s1_is_p1       = extra_roll ? ~active_player : next_is_p1;

    assign owned_by_self  = (tile_owner[cur_tile] == cur_player_id);
    assign owned_by_other = (tile_owner[cur_tile] != 2'd0) && !owned_by_self;
    assign has_full_set   = (tile_owner[cur_tile] != 2'd0) &&
                            (tile_owner[cur_tile] == tile_owner[partner]);

    //Rent calculation
    always_comb begin
        if (is_transit) begin
            cur_rent = has_full_set ? rent_set : rent_base;
        end else begin
            case (tile_level[cur_tile])
                2'd0:    cur_rent = has_full_set ? rent_set : rent_base;
                2'd1:    cur_rent = rent_h1;
                2'd2:    cur_rent = rent_h2;
                default: cur_rent = rent_hotel;
            endcase
        end
    end

    //Affordability & Bank Supply
    assign can_afford_prop = (cur_cash >= {2'b00, price});

    always_comb begin
        can_build = 1'b0;
        if (is_property && !is_transit && owned_by_self && (cur_cash >= {2'b00, house_cost})) begin
            if (tile_level[cur_tile] < 2'd2)
                can_build = (houses_left > 4'd0); //Buying 1st or 2nd house
            else if (tile_level[cur_tile] == 2'd2)
                can_build = (hotels_left > 2'd0); //Upgrading to hotel : 2H -> Hotel (returns 2 houses)
        end
    end

    assign can_pay_bank = pending_payall ?
                          ((p1_cash >= {2'b00, pending_amt}) && (p2_cash >= {2'b00, pending_amt})) :
                          (cur_cash >= {2'b00, pending_amt});

    assign can_pay_rent = (cur_cash >= {2'b00, cur_rent});

    //3. FSM Input Mux (X) and Clock Enable (step_en)
    always_comb begin
        step_en = 1'b1;
        X       = 1'b0;

        case (state_out)
            S0:  X = btnd_pulse;
            S1:  X = s1_is_p1;

            S2, S3: begin
                step_en = btnc_pulse;


                X       = is_double && (doubles_cnt == 2'd2);
            end

            S4, S5: begin
                step_en = 1'b1;
                X       = 1'b1; //Instant pass for jail
            end

            S6:  X = is_go;
            S7:  X = is_free;
            S8:  X = is_jail || forced_jail;
            S9:  X = is_chance;
            S10: X = 1'b0;
            S11: X = can_pay_bank;
            S12: X = ch_earn;
            S13: X = ch_pay;
            S14: X = ch_jail;
            S15: X = owned_by_other;

            S16: begin
                if (owned_by_self) begin
                    step_en = 1'b1;
                    X       = !is_transit && (tile_level[cur_tile] < 2'd3);
                end else if (btnl_pulse && can_afford_prop) begin
                    step_en = 1'b1;
                    X       = !is_transit;
                end else if (btnr_pulse) begin
                    step_en = 1'b1;
                    X       = 1'b0;
                end else begin
                    step_en = 1'b0;
                    X       = 1'b0;
                end
            end

            S17: X = can_pay_rent;

            S18: begin
                if (btnl_pulse && can_build) begin
                    step_en = 1'b1;
                    X       = 1'b1;
                end else if (btnr_pulse) begin
                    step_en = 1'b1;
                    X       = 1'b0;
                end else begin
                    step_en = 1'b0;
                    X       = 1'b1;
                end
            end

            S19: X = btnd_pulse;

            default: begin
                step_en = 1'b1;
                X       = 1'b0;
            end
        endcase
    end

    // 4. Sequential Datapath Updates
    integer i;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            p1_tile        <= 4'd0;
            p2_tile        <= 4'd0;
            p1_cash        <= START_CASH;
            p2_cash        <= START_CASH;
            active_player  <= 1'b0;
            next_is_p1     <= 1'b1;
            last_die1      <= 2'd0;
            last_die2      <= 2'd0;
            houses_left    <= MAX_HOUSES;
            hotels_left    <= MAX_HOTELS;
            chance_id      <= 4'd0;
            show_chance    <= 1'b0;
            forced_jail    <= 1'b0;
            doubles_cnt    <= 2'd0;
            extra_roll     <= 1'b0;
            pending_amt    <= 10'd0;
            pending_payall <= 1'b0;
            pending_take   <= 1'b0;
            winner         <= 2'd0;
            for (i = 0; i < 16; i = i + 1) begin
                tile_owner[i] <= 2'd0;
                tile_level[i] <= 2'd0;
            end
        end else begin
            case (state_out)
                S0: begin
                    p1_tile        <= 4'd0;
                    p2_tile        <= 4'd0;
                    p1_cash        <= START_CASH;
                    p2_cash        <= START_CASH;
                    active_player  <= 1'b0;
                    next_is_p1     <= 1'b1;
                    last_die1      <= 2'd0;
                    last_die2      <= 2'd0;
                    houses_left    <= MAX_HOUSES;
                    hotels_left    <= MAX_HOTELS;
                    show_chance    <= 1'b0;
                    forced_jail    <= 1'b0;
                    doubles_cnt    <= 2'd0;
                    extra_roll     <= 1'b0;
                    pending_amt    <= 10'd0;
                    pending_payall <= 1'b0;
                    pending_take   <= 1'b0;
                    winner         <= 2'd0;
                    for (i = 0; i < 16; i = i + 1) begin
                        tile_owner[i] <= 2'd0;
                        tile_level[i] <= 2'd0;
                    end
                end

                S1: begin
                    active_player <= s1_is_p1 ? 1'b0 : 1'b1;
                    next_is_p1    <= ~s1_is_p1;
                    extra_roll    <= 1'b0;
                end

                S2, S3: begin
                    if (btnc_pulse) begin
                        last_die1   <= live_d1;
                        last_die2   <= live_d2;
                        show_chance <= 1'b0;

                        if (is_double && (doubles_cnt == 2'd2)) begin
                            // 3rd double in a row -> Campus Police via S4 -> S5 -> S8
                            forced_jail <= 1'b1;
                            doubles_cnt <= 2'd0;
                            extra_roll  <= 1'b0;
                        end else begin
                            if (!active_player) begin
                                p1_tile <= next_pos;
                                if (passed_go_only) p1_cash <= p1_cash + 12'd50;
                            end else begin
                                p2_tile <= next_pos;
                                if (passed_go_only) p2_cash <= p2_cash + 12'd50;
                            end

                            if (is_double) begin
                                doubles_cnt <= doubles_cnt + 2'd1;
                                extra_roll  <= 1'b1;
                            end else begin
                                doubles_cnt <= 2'd0;
                                extra_roll  <= 1'b0;
                            end
                        end
                    end
                end

                S6: begin
                    if (is_go) begin
                        pending_amt  <= 10'd50;
                        pending_take <= 1'b0;
                    end
                end

                S8: begin
                    if (is_jail || forced_jail) begin
                        forced_jail    <= 1'b0;
                        doubles_cnt    <= 2'd0;
                        extra_roll     <= 1'b0;
                        pending_amt    <= 10'd50;
                        pending_payall <= 1'b0;
                        if (!active_player) p1_tile <= 4'd4;
                        else                p2_tile <= 4'd4;
                    end
                end

                S9: begin
                    if (is_chance) begin
                        chance_id   <= rand_chance;
                        show_chance <= 1'b1;
                    end
                end

                S10: begin
                    if (pending_take) begin
                        if (opp_cash >= {2'b00, pending_amt}) begin
                            if (!active_player) begin
                                p1_cash <= p1_cash + {2'b00, pending_amt};
                                p2_cash <= p2_cash - {2'b00, pending_amt};
                            end else begin
                                p2_cash <= p2_cash + {2'b00, pending_amt};
                                p1_cash <= p1_cash - {2'b00, pending_amt};
                            end
                        end else begin
                            if (!active_player) begin
                                p1_cash <= p1_cash + p2_cash;
                                p2_cash <= 12'd0;
                            end else begin
                                p2_cash <= p2_cash + p1_cash;
                                p1_cash <= 12'd0;
                            end
                        end
                    end else begin
                        if (!active_player) p1_cash <= p1_cash + {2'b00, pending_amt};
                        else                p2_cash <= p2_cash + {2'b00, pending_amt};
                    end
                end

                S11: begin
                    if (can_pay_bank) begin
                        if (pending_payall) begin
                            p1_cash <= p1_cash - {2'b00, pending_amt};
                            p2_cash <= p2_cash - {2'b00, pending_amt};
                        end else begin
                            if (!active_player) p1_cash <= p1_cash - {2'b00, pending_amt};
                            else                p2_cash <= p2_cash - {2'b00, pending_amt};
                        end
                    end else begin
                        if (pending_payall) begin
                            if (p1_cash < {2'b00, pending_amt}) p1_cash <= 12'd0;
                            if (p2_cash < {2'b00, pending_amt}) p2_cash <= 12'd0;
                            if ((p1_cash < {2'b00, pending_amt}) && (p2_cash >= {2'b00, pending_amt}))
                                winner <= 2'd2;
                            else if ((p2_cash < {2'b00, pending_amt}) && (p1_cash >= {2'b00, pending_amt}))
                                winner <= 2'd1;
                            else
                                winner <= active_player ? 2'd1 : 2'd2;
                        end else begin
                            if (!active_player) begin
                                p1_cash <= 12'd0;
                                winner  <= 2'd2;
                            end else begin
                                p2_cash <= 12'd0;
                                winner  <= 2'd1;
                            end
                        end
                    end
                end

                S12: begin
                    if (ch_earn) begin
                        pending_amt  <= ch_amount;
                        pending_take <= ch_take;
                    end
                end

                S13: begin
                    if (ch_pay) begin
                        pending_amt    <= ch_amount;
                        pending_payall <= ch_payall;
                    end
                end

                S14: begin
                    if (ch_jail) begin
                        forced_jail <= 1'b1;
                        if (!active_player) p1_tile <= 4'd4;
                        else                p2_tile <= 4'd4;
                    end else begin
                        if (!active_player) begin
                            p1_tile <= ch_target_tile;
                            if ((ch_target_tile != 4'd0) && (ch_target_tile < p1_tile))
                                p1_cash <= p1_cash + 12'd50;
                        end else begin
                            p2_tile <= ch_target_tile;
                            if ((ch_target_tile != 4'd0) && (ch_target_tile < p2_tile))
                                p2_cash <= p2_cash + 12'd50;
                        end
                    end
                end

                S16: begin
                    if (!owned_by_self && btnl_pulse && can_afford_prop) begin
                        tile_owner[cur_tile] <= cur_player_id;
                        if (!active_player) p1_cash <= p1_cash - {2'b00, price};
                        else                p2_cash <= p2_cash - {2'b00, price};
                    end
                end

                S17: begin
                    if (can_pay_rent) begin
                        if (!active_player) begin
                            p1_cash <= p1_cash - {2'b00, cur_rent};
                            p2_cash <= p2_cash + {2'b00, cur_rent};
                        end else begin
                            p2_cash <= p2_cash - {2'b00, cur_rent};
                            p1_cash <= p1_cash + {2'b00, cur_rent};
                        end
                    end else begin
                        if (!active_player) begin
                            p2_cash <= p2_cash + p1_cash;
                            p1_cash <= 12'd0;
                            winner  <= 2'd2;
                        end else begin
                            p1_cash <= p1_cash + p2_cash;
                            p2_cash <= 12'd0;
                            winner  <= 2'd1;
                        end
                    end
                end

                S18: begin
                    if (btnl_pulse && can_build) begin
                        if (!active_player) p1_cash <= p1_cash - {2'b00, house_cost};
                        else                p2_cash <= p2_cash - {2'b00, house_cost};

                        tile_level[cur_tile] <= tile_level[cur_tile] + 2'd1;

                        if (tile_level[cur_tile] < 2'd2) begin
                            houses_left <= houses_left - 4'd1;
                        end else begin
                            houses_left <= houses_left + 4'd2;
                            hotels_left <= hotels_left - 2'd1;
                        end
                    end
                end

                default: ;
            endcase
        end
    end

endmodule