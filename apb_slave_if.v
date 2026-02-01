`timescale 1ns / 1ps

//It has two phases
//PSEL = 1, 0;


module apb_slave_if(
input wire PCLK,
input wire PRESETn,
input wire PSEL,
input wire PENABLE,
input wire PWRITE,
input wire [7:0] PADDR,
input wire [31:0] PWDATA,

input wire fifo_full,
input wire fifo_empty,
input wire [4:0] fifo_count,
input wire [31:0] fifo_rdata,

input wire [31:0] counter_value,

output reg fifo_wr_en,
output reg fifo_rd_en,
output reg [31:0] fifo_wdata,

output reg counter_en,
output reg counter_up_dn,

output reg [31:0] PRDATA,
output wire  PREADY

    );

    
assign PREADY = 1'b1; //slave is aways ready

reg [7:0] rd_addr_q;
reg rd_valid_q;
reg [31:0] rd_data_q;
reg [1:0] control_reg;



 //BUG fix
always @(posedge PCLK)
begin
    //$display("APB_SLAVE alive : PRESTn=%b PRDATA=%h", PRESETn, PRDATA);
    if(PSEL && PENABLE && PWRITE)
        $display("APB write HIT: addr=%h data=%h", PADDR, PWDATA);
    if(PSEL && PENABLE && !PWRITE)
        $display("APB READ HIT: addr=%h PRDATA=%h", PADDR, PRDATA);
end

//fifo read data pipe line

always @(posedge PCLK, negedge PRESETn)
begin
    if(!PRESETn)
    begin
        //fifo_rdata_d <= 32'd0;
        fifo_rd_en <= 1'b0;
        fifo_wr_en <= 1'b0;
        fifo_wdata <= 32'd0;
        
        control_reg <= 2'b00;
        counter_en <= 1'b0;
        counter_up_dn <= 1'b0;
        
        rd_addr_q <= 8'd0;
        rd_valid_q <= 1'b0;
        rd_data_q <= 32'd0;
        
        PRDATA <= 32'd0; 
    end
        
    else
    begin
        //fifo_rdata_d <= fifo_rdata;
         fifo_rd_en <= 1'b0;
         fifo_wr_en <= 1'b0;
         
         counter_en <= control_reg[0];
         counter_up_dn <= control_reg[1];
         
         if(rd_addr_q)
         begin
            case(rd_addr_q)
                8'h08: rd_data_q <= fifo_rdata;
                default: rd_data_q <= 32'd0;
            endcase
            rd_valid_q <= 1'b0;
         end
         
         if(PSEL && PENABLE)
         begin
            if(PWRITE)
            begin
               case(PADDR)
                
                    //control register
                    8'h00 : 
                    begin
                        control_reg <= PWDATA[1:0];    
                    end
                    
                    //FIFO Write
                    8'h04 :
                    begin
                        if(!fifo_full)
                        begin
                            fifo_wr_en <= 1'b1;
                            fifo_wdata <= PWDATA;
                        end
                    end
                    default:
                    begin
                        //do nothing
                    end 
                endcase
            end
            
            else
            begin
                case(PADDR)
                    8'h08:
                    begin
                        if(!fifo_empty)
                        begin
                            fifo_rd_en <= 1'b1;
                            rd_valid_q <= 1'b1;
                            rd_addr_q <= PADDR;
                        end
                        PRDATA <= rd_data_q;
                    end
                    
                    8'h0C:
                    begin
                        PRDATA <= {26'd0, fifo_count, fifo_full, fifo_empty};
                    end
                    
                    8'h10:
                        PRDATA  <= counter_value;
                        
                    default:
                        PRDATA <= 32'd0;
                endcase
            end
            
         end
         
    end
end


/*always @(posedge PCLK, negedge PRESETn)
begin
    if(!PRESETn)
    begin
        fifo_wr_en <= 1'b0;
        fifo_rd_en <= 1'b0;
        fifo_wdata <= 32'b0;
        
        control_reg <= 2'b0;
        
        counter_en <= 1'b0;
        counter_up_dn <= 1'b0;
        
        PRDATA <= 32'd0;
        
       // PRDATA <= 0;
    end
    
    else
    begin
        //defaults every clock
        
        fifo_wr_en <= 1'b0;
        fifo_rd_en <= 1'b0; //prevents repeated writes if APB holds data
        PRDATA <= 32'd0;
        
        //counter outputs follow control register
        counter_en <= control_reg[0];
        counter_up_dn <= control_reg[1];
        
        if(PSEL && PENABLE )
        begin
            if(PWRITE)
            begin
                case(PADDR)
                
                    //control register
                    8'h00 : 
                    begin
                        control_reg <= PWDATA[1:0];    
                    end
                    
                    //FIFO Write
                    8'h04 :
                    begin
                        if(!fifo_full)
                        begin
                            fifo_wr_en <= 1'b1;
                            fifo_wdata <= PWDATA;
                        end
                    end
                    default:
                    begin
                        //do nothing
                    end 
                endcase
        
            end
            
            else 
            begin
                case(PADDR)
                
                    //fifo read
                    8'h08:
                    begin
                        if(!fifo_empty)
                        begin
                            fifo_rd_en <= 1'b1;
                            PRDATA <= fifo_rdata_d;
                        end
                    end
                    
                    //Status register
                    
                    8'h0c:
                    begin
                        PRDATA <= {26'd0, fifo_count, fifo_full, fifo_empty};
                    end
                    
                    //Counter read
                    8'h10 :
                    begin
                        PRDATA <= counter_value;
                    end
                    
                    default:
                    begin
                        PRDATA <= 32'd0;
                    end
                    
                endcase
            end
        end  
end

end */

endmodule

