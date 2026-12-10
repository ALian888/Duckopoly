module vga_controller (
    input  logic       clk_100m,
    input  logic       rst_n,     // active-low reset (0 = reset)
    output logic       hsync,
    output logic       vsync,
    output logic       video_on,
    output logic [9:0] pixel_x,
    output logic [9:0] pixel_y
);
//port and rulebook
    localparam int H_ACTIVE = 640;  //width of 640 pixel
    localparam int H_FP =16;    //front proch
    localparam int H_SYNC =96; //sync pulse
    localparam int H_TOTAL = 800; //full row length of H
    
    localparam int V_ACTIVE = 480;  //width of 640 pixel
    localparam int V_FP =10;    //front proch
    localparam int V_SYNC =2; //sync pulse
    localparam int V_TOTAL = 525; //full row column of V 
    
    //slow 100MHz to 25MHz
    logic [1:0] div_cnt;
    logic pix_en;
    
    always_ff @(posedge clk_100m or negedge rst_n) begin
        if(!rst_n) div_cnt <= 2'd0;
        else div_cnt <= div_cnt + 2'd1;
    end
    assign pix_en = (div_cnt ==2'd3);
    
    logic [9:0] h_cnt, v_cnt;
    //reading the screen pixel by pixel
    always_ff @(posedge clk_100m or negedge rst_n) begin
        if(!rst_n)begin
            h_cnt <= 10'd0;
            v_cnt <= 10'd0;
        end else if (pix_en) begin
            if(h_cnt == H_TOTAL -1)begin
                h_cnt <=10'd0;
                if (v_cnt == V_TOTAL -1) v_cnt <= 10'd0;
                else v_cnt <= v_cnt + 10'd1; 
            end else begin
                h_cnt <= h_cnt + 10'd1;
            end
        end
    end
    //communicating between monitor and painter
    assign pixel_x = h_cnt;
    assign pixel_y = v_cnt;
    assign video_on = (h_cnt < H_ACTIVE) && (v_cnt < V_ACTIVE);
    assign hsync    = ~((h_cnt >= (H_ACTIVE + H_FP)) &&
                        (h_cnt <  (H_ACTIVE + H_FP + H_SYNC)));
    assign vsync    = ~((v_cnt >= (V_ACTIVE + V_FP)) &&
                        (v_cnt <  (V_ACTIVE + V_FP + V_SYNC)));

    
endmodule