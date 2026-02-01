`timescale 1ns / 1ps

//FIFO interface to ram(storage)

module fifo #(parameter DATA_WIDTH = 32, parameter DEPTH = 16) (

input wire clk,
input wire rst_n,

input wire wr_en,
input wire [DATA_WIDTH-1 : 0] wr_data,

input wire rd_en,
output wire [DATA_WIDTH-1 : 0] rd_data,

output wire full,
output wire empty,
output reg [$clog2(DEPTH) : 0] count
    );

localparam ADDR_WIDTH = $clog2(DEPTH);

reg [DATA_WIDTH-1 : 0] mem [0:DEPTH-1];//internal storage

reg [ADDR_WIDTH-1 : 0] wr_ptr;
reg [ADDR_WIDTH-1 : 0] rd_ptr;

//reg [ADDR_WIDTH : 0] count_reg;


assign full = (count == DEPTH);
assign empty = (count == 0);
//assign count = count_reg;



//RAM interfacing
/*wire ram_we;
assign ram_we = wr_en && !full;

wire [DATA_WIDTH-1 : 0] ram_rdata;

fifo_ram #(.DATA_WIDTH(DATA_WIDTH), .DEPTH(DEPTH)) u_fifo_ram (
    .clk(clk),
    .we(ram_we),
    .waddr(wr_ptr),
    .raddr(rd_ptr),
    .wdata(wr_data),
    .rdata(ram_rdata)
);*/

assign rd_data = mem[rd_ptr]; //Reads data output 

//Sequential logic
integer i;
always @(posedge clk, negedge rst_n)
begin
    if(!rst_n)
    begin
        wr_ptr <= 0;
        rd_ptr <= 0;
        count <= 0;
        //rd_data <= 0;
        
        for(i=0; i<DEPTH; i=i+1)
            mem[i] <= 32'b0;
    end
     
    else
    begin
        case({wr_en && !full, rd_en && !empty})
            2'b10 :
            begin
                mem[wr_ptr] <= wr_data;
                wr_ptr <= wr_ptr + 1;
                count <= count+1;
            end
            
            2'b01 :
            begin
                //rd_data <= mem[rd_ptr];
                rd_ptr <= rd_ptr + 1;
                count <= count - 1;
            end
            
            2'b11 :
            begin
                mem[wr_ptr] <= wr_data;
                wr_ptr <= wr_ptr + 1;
                //rd_data <= mem[rd_ptr];
                rd_ptr <= rd_ptr + 1;
                count <= count;
            end
            
            default:
            begin
                count <= count;
            end
            
        endcase
    end
end 

/*always @(posedge clk or negedge rst_n)
begin
    if(!rst_n)
    begin
        wr_ptr <= 0;
        rd_ptr <= 0;
        count <= 0;
        rd_data <= 0;
    end
    else
    begin
        case({wr_en && !full, rd_en && !empty})
            2'b10 :
            begin
                mem[wr_ptr] <= wr_data;
                wr_ptr <= wr_ptr + 1;
                count <= count+1;
            end
            
            2'b01 :
            begin
                rd_data <= mem[rd_ptr];
                rd_ptr <= rd_ptr + 1;
                count <= count - 1;
            end
            
            2'b11 :
            begin
                mem[wr_ptr] <= wr_data;
                wr_ptr <= wr_ptr + 1;
                rd_data <= mem[rd_ptr];
                rd_ptr <= rd_ptr + 1;
                count <= count;
            end
            
            default:
            begin
                count <= count;
            end
            
        endcase
    end
end */


    
endmodule

