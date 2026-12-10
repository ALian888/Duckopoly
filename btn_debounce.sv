module btn_debounce #(
    parameter int DEBOUNCE_CYCLES = 2_000_000 // 20 ms @ 100 MHz
) (
    input  logic clk_100m,
    input  logic rst_n,
    input  logic btn_raw,
    output logic btn_pulse
);
    logic sync_0, sync_1;
    logic stable_state, prev_stable;
    logic [20:0] cnt;

    always_ff @(posedge clk_100m or negedge rst_n) begin
        if (!rst_n) begin
            sync_0       <= 1'b0;
            sync_1       <= 1'b0;
            stable_state <= 1'b0;
            prev_stable  <= 1'b0;
            cnt          <= '0;
        end else begin
            sync_0 <= btn_raw;
            sync_1 <= sync_0;

            if (sync_1 == stable_state) begin
                cnt <= '0;
            end else if (cnt == DEBOUNCE_CYCLES - 1) begin
                stable_state <= sync_1;
                cnt          <= '0;
            end else begin
                cnt <= cnt + 21'd1;
            end

            prev_stable <= stable_state;
        end
    end

    assign btn_pulse = stable_state && !prev_stable;
endmodule