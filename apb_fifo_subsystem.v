`timescale 1ns / 1ps

//APB interface
//Like a mother board connects everything together
module apb_fifo_subsystem(

input wire PCLK,
input wire PRESETn, //ACTIVE LOW RESET
input wire PSEL,
input wire PENABLE,
input wire PWRITE,
input wire [7:0] PADDR,
input wire [31:0] PWDATA,
output wire [31:0] PRDATA,
output wire  PREADY

    );
    
 //Internal wires
 //fifo interface
 
 wire fifo_wr_en;
 wire fifo_rd_en;
 wire  [31:0] fifo_wdata;
 wire  [31:0] fifo_rdata;
 wire fifo_full;
 wire fifo_empty;
 wire [4:0] fifo_count;
 
 //counter interface
 wire counter_en;
 wire counter_up_dn;
 wire [31:0] counter_value;
 
 //APB slave instantation
 
 apb_slave_if u_apb_slave(
    .PCLK(PCLK),
    .PRESETn(PRESETn),
    .PSEL(PSEL),
    .PENABLE(PENABLE),
    .PWRITE(PWRITE),
    .PADDR(PADDR),
    .PWDATA(PWDATA),
    
    .fifo_full (fifo_full),
    .fifo_empty (fifo_empty),
    .fifo_count(fifo_count),
    .fifo_rdata(fifo_rdata),
    
    .counter_value(counter_value),
    
    .fifo_wr_en(fifo_wr_en),
    .fifo_rd_en(fifo_rd_en),
    .fifo_wdata(fifo_wdata),
    
    .counter_en(counter_en),
    .counter_up_dn(counter_up_dn),
    
    .PRDATA(PRDATA),
    .PREADY(PREADY)
 );
 
 //FIFO instance
 
 fifo #(.DATA_WIDTH(32), .DEPTH(16)) u_fifo(
    .clk(PCLK),
    .rst_n(PRESETn),
    
    .wr_en(fifo_wr_en),
    .wr_data(fifo_wdata),
    
    .rd_en(fifo_rd_en),
    .rd_data (fifo_rdata),
    
    .full(fifo_full),
    .empty(fifo_empty),
    .count(fifo_count)
 );
 
 //counter instance
 
 up_down_counter u_counter(
    .clk(PCLK),
    .rst_n (PRESETn),
    .enable(counter_en),
    .up_dn(counter_up_dn),
    .count(counter_value)
 );
 
 
 
endmodule

