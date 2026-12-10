module gamefsm (
    input logic clk,
    input logic rst_n,
    input logic step_en,
    input logic X,
    output logic Z,
    output logic [4:0] state_out
);


//when z is 1 that means balance/account is changed when it's 0 nothing happens to money 
    typedef enum logic [4:0]{
        S0,
        S1,
        S2,
        S3,
        S4,
        S5,
        S6,
        S7,
        S8,
        S9,
        S10,
        S11,
        S12,
        S13,
        S14,
        S15,
        S16,
        S17,
        S18,
        S19
    } state_t;

    state_t present_state, next_state;
    always_ff @(posedge clk, negedge rst_n) begin
        if (!rst_n) present_state <= S0;
        else if(step_en) present_state <= next_state;
    end
    
    always_comb begin
        Z =1'b0;
        next_state =S0;
        
        case (present_state)
            S0: begin
                Z = 1'b0;
                if (X) next_state = S1;
                else next_state = S0;
            end
            
            S1: begin
                Z = 1'b0;
                if (X) next_state = S2;
                else next_state = S3;
            end
                       
            S2: begin
                Z = 1'b0;
                if (X) next_state = S4;
                else next_state = S6;
            end
            
             S3: begin
                Z = 1'b0;
                if (X) next_state = S4;
                else next_state = S6;
            end
            
            S4: begin
                Z = 1'b0;
                if (X) next_state = S5;
                else next_state = S6;
            end
            
            S5: begin
                Z = 1'b0;
                if (X) next_state = S8;
                else next_state = S6;
            end
            
            S6: begin
                Z = 1'b0;
                if (X) next_state = S10;
                else next_state = S7;
            end
            
            S7: begin
                Z = 1'b0;
                if (X) next_state = S1;
                else next_state = S8;
            end
            
            S8: begin
                Z = 1'b0;
                if (X) next_state = S11;
                else next_state = S9;
            end
            
            S9: begin
                Z = 1'b0;
                if (X) next_state = S12;
                else next_state = S15;
            end
            
            S10: begin
                Z = 1'b1;
                if (X) next_state = S1;
                else next_state = S1;
            end
            
            S11: begin
                Z = 1'b1;
                if (X) next_state = S1;
                else next_state = S19;
            end
            
            S12: begin
                Z = 1'b0;
                if (X) next_state = S10;
                else next_state = S13;
            end
            
            S13: begin
                Z = 1'b0;
                if (X) next_state = S11;
                else next_state = S14;
            end
            
            S14: begin
                Z = 1'b0;
                if (X) next_state = S8;
                else next_state = S6;
            end
            
            S15: begin
                Z = 1'b0;
                if (X) next_state = S17;
                else next_state = S16;
            end
            
            S16: begin
                Z = 1'b1;
                if (X) next_state = S18;
                else next_state = S1;
            end
            
            S17: begin
                Z = 1'b1;
                if (X) next_state = S1;
                else next_state = S19;
            end
            
            S18: begin
                Z = 1'b1;
                if (X) next_state = S18;
                else next_state = S1;
            end
            
            S19: begin
                Z = 1'b0;
                if (X) next_state = S0;
                else next_state = S19;
            end
        endcase
    end
    
    assign state_out = present_state;
endmodule