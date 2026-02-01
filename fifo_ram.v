`timescale 1ns / 1ps

//Single port sync write and Async read RAM
//Indexed by FIFO read/write pointers

module fifo_ram #(parameter DATA_WIDTH = 32, parameter DEPTH = 16)(
input wire clk,
input wire we,
input wire [$clog2(DEPTH)-1 : 0] waddr,
input wire [$clog2(DEPTH)-1 : 0] raddr,
input wire [DATA_WIDTH-1 : 0] wdata,

output wire [DATA_WIDTH-1 : 0] rdata
    );
    
reg [DATA_WIDTH-1 : 0] mem [0:DEPTH-1]; //Internal Storage
integer i;
initial //onlly for simulation
begin
    for(i=0; i< DEPTH; i=i+1)
    begin
        mem[i] = 0;
    end
end

//Wrie Logic

always @(posedge clk)
begin
    if(we)
    begin
        mem[waddr] <= wdata; //writes the data to address given from waddr
    end
end

//Read logic async

assign rdata = mem[rdata]; //read data is available immediately no clock
//Even though read data is always driven fifo must only use it when rd_en && !empty
    
endmodule

