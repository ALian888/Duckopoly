module tile_rom(
    input logic [3:0] tile_id,
    input logic [3:0] chance_id,
    
    //what property landed
    output logic is_go,
    output logic is_free,
    output logic is_jail,
    output logic is_chance,
    output logic is_property,
    output logic is_transit,
    
    //pricing
    output logic [3:0] partner,
    output logic [9:0] price,
    output logic [9:0] house_cost,
    output logic [9:0] rent_base,
    output logic [9:0] rent_set,
    output logic [9:0] rent_h1, //house1
    output logic [9:0] rent_h2, //house2
    output logic [9:0] rent_hotel, //hotel

    //chance
    output logic ch_earn,
    output logic ch_pay,
    output logic ch_jail,
    output logic ch_payall,
    output logic ch_take,
    output logic [9:0] ch_amount,
    output logic [3:0] ch_target_tile
);
    
    always_comb begin
        is_go = 1'b0;
        is_free = 1'b0;
        is_jail = 1'b0;
        is_chance = 1'b0;
        is_property = 1'b0;
        is_transit = 1'b0;
        partner = 4'd0;
        price = 10'd0;
        house_cost = 10'd0;
        rent_base = 10'd0;
        rent_set = 10'd0;
        rent_h1 = 10'd0;
        rent_h2 = 10'd0;
        rent_hotel = 10'd0;
        
        case(tile_id)
            4'd0: begin //go
                is_go = 1'b1;
            end
            
            4'd1:begin //palmer
            is_property =1'b1;
            partner = 4'd3;
            price = 10'd40;
            house_cost =10'd25;
            rent_base =10'd1;
            rent_set = 10'd2;
            rent_h1 =10'd5;
            rent_h2 =10'd10;
            rent_hotel = 10'd30;
            end
            
            4'd2:begin //chance
            is_chance =1'b1;
            end
            
            4'd3:begin //jonas
            is_property = 1'b1;
            partner = 4'd1;
            price = 10'd40;
            house_cost = 10'd25;
            rent_base =10'd2;
            rent_set = 10'd4;
            rent_h1 =10'd10;
            rent_h2 =10'd30;
            rent_hotel = 10'd90;
            end
            
            4'd4:begin //jail or visiting
            is_free = 1'b1;
            end
            
            4'd5:begin //EAS
            is_property = 1'b1;
            partner = 4'd7;
            price = 10'd80;
            house_cost = 10'd50;
            rent_base =10'd6;
            rent_set = 10'd12;
            rent_h1 =10'd30;
            rent_h2 =10'd60;
            rent_hotel = 10'd180;
            end
            
            4'd6:begin //ferry (transit)
            is_property = 1'b1;
            is_transit =1'b1;
            partner =4'd14;
            price = 10'd100;
            rent_base =10'd25;
            rent_set = 10'd50;
            end
            
            4'd7:begin //babbio
            is_property =1'b1;
            partner =4'd5;
            price =10'd100;
            house_cost = 10'd50;
            rent_base =10'd8;
            rent_set = 10'd16;
            rent_h1 =10'd40;
            rent_h2 =10'd120;
            rent_hotel = 10'd360;
            end
            
            4'd8:begin //FREE PARKING!
            is_free = 1'b1;
            end
            
            4'd9:begin //Pierce Dining Hall
            is_property =1'b1;
            partner =4'd11;
            price =10'd120;
            house_cost = 10'd75;
            rent_base =10'd10;
            rent_set = 10'd20;
            rent_h1 =10'd50;
            rent_h2 =10'd150;
            rent_hotel = 10'd450;
            end
            
            4'd10:begin //chance
            is_chance = 1'b1;
            end
            
            4'd11:begin //Samuel C. Williams Library
            is_property =1'b1;
            partner =4'd9;
            price =10'd140;
            house_cost = 10'd75;
            rent_base =10'd12;
            rent_set = 10'd24;
            rent_h1 =10'd60;
            rent_h2 =10'd180;
            rent_hotel = 10'd540;
            end
            
            4'd12:begin //UHOH police
            is_jail =1'b1;
            end
            
            4'd13:begin //North Tower
            is_property =1'b1;
            partner =4'd15;
            price =10'd160;
            house_cost = 10'd100;
            rent_base =10'd14;
            rent_set = 10'd28;
            rent_h1 =10'd70;
            rent_h2 =10'd210;
            rent_hotel = 10'd630;
            end
            
            4'd14:begin //Lakawana (Transit)
            is_property =1'b1;
            is_transit = 1'b1;
            partner =4'd6;
            price =10'd100;
            rent_base =10'd25;
            rent_set =10'd50;
            end
            
            4'd15:begin //South Tower
            is_property =1'b1;
            partner =4'd13;
            price =10'd180;
            house_cost = 10'd100;
            rent_base =10'd16;
            rent_set = 10'd32;
            rent_h1 =10'd80;
            rent_h2 =10'd240;
            rent_hotel = 10'd720;
            end
            
            default: begin
            is_free = 1'b1;
            end
        endcase
    end
        
    always_comb begin
        ch_earn = 1'b0;
        ch_pay = 1'b0;
        ch_jail = 1'b0;
        ch_payall = 1'b0;
        ch_take = 1'b0;
        ch_amount = 10'd0;
        ch_target_tile = 4'd0;
        
        case(chance_id)
        
            4'd0:begin //WaterMain Breaks - 20
            ch_pay = 1'b1;
            ch_amount =10'd20;
            end
            
            4'd1:begin //Mayor Jeffrey Ober gives +20
            ch_earn = 1'b1;
            ch_amount =10'd20;
            end
            
            4'd2:begin //Second place in innocation expo heres +10
            ch_earn = 1'b1;
            ch_amount =10'd10;
            end
            
            4'd3:begin //Campus Fountain breaks all pay -50
            ch_pay =1'b1;
            ch_payall = 1'b1;
            ch_amount =10'd50;
            end
            
            4'd4:begin //Advance to South Tower
            ch_target_tile = 4'd15;
            end
            
            4'd5:begin //Advance to EAS
            ch_target_tile = 4'd5;
            end
            
            4'd6:begin //You got caught violating the Stevens Honor System, GO to campus police
            ch_jail = 1'b1;
            ch_target_tile = 4'd4;
            end
            
            4'd7:begin //Woohoo Scholarship! Earn 50
            ch_earn =1'b1;
            ch_amount =10'd50;
            end
            
            4'd8:begin
            ch_earn =1'b1;
            ch_take =1'b1;
            ch_amount = 10'd10;
            end
    
            4'd9:begin //ADVANCE TO GO
            ch_target_tile = 4'd0;
            end
            
            default: begin
                ch_earn   = 1'b1;
                ch_amount = 10'd0;
            end  
       endcase
   end  
endmodule