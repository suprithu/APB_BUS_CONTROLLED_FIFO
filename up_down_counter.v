`timescale 1ns / 1ps

//Simple sync counter controlled by APB via enable & direction
//This is idependent of fifo

module up_down_counter(
input wire clk,
input wire rst_n,
input wire enable,
input wire up_dn,

output wire [31:0] count
    );

reg [31:0] count_reg; //Holds current count value, output will be driven from this register    

//Sequetial logic
//initial
//begin
//    $display("-------------------UP DOWN COUNTER ALIVE------------------------------");
//    $display("count = %0d, enable=%0b, up_dn=%0b", count_reg, enable, up_dn);
//end

//always @(posedge clk)
//begin
//    $display("$$$$$$$$$$$$$$$$$$$$ reset=%b count = %0d, enable=%0b, up_dn=%0b $$$$$$$$$$$$$$$$$$$$$$$$", rst_n, count_reg, enable, up_dn);
//end

always @(posedge clk, negedge rst_n)
begin
    if(!rst_n)
    begin
        count_reg <= 32'd0;
    end
    
    else
    begin
        count_reg <= count_reg; //default
        if(enable) //counter updates only when enable is high
        begin
            if(up_dn)
                count_reg <= count_reg + 1;
            else
                count_reg <= count_reg - 1;
        end
    end
end

assign count = count_reg; //output is continously driven

endmodule

