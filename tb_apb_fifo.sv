`timescale 1ns / 1ps

module tb_apb_fifo;
logic PCLK;
logic PRESETn;
logic PSEL;
logic PENABLE;
logic PWRITE;
logic [7:0] PADDR;
logic [31:0] PWDATA;
logic [31:0] PRDATA;
logic PREADY;

apb_fifo_subsystem dut (.PCLK(PCLK), .PRESETn(PRESETn), .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE), .PADDR(PADDR), .PWDATA(PWDATA), .PRDATA(PRDATA), .PREADY(PREADY));

//clock generation
initial
begin
    PCLK = 1'b0;
    
    forever #5 PCLK = ~PCLK; //100 MHz clock 10ns time period
end

//Reset Generation

initial
begin
    PRESETn = 1'b0;
    
    //Initializing APB signals
    
    PSEL = 1'b0;
    PENABLE = 1'b0;
    PWRITE = 1'b0;
    PADDR = '0;
    PWDATA = '0;
    
    //Hold reset for few cycles
    
    repeat (5) @(posedge PCLK);
    PRESETn = 1'b1;
    
end

always @(posedge PCLK)
begin
    if(PSEL && PENABLE)
    begin
        $display("APB: addr=%h write=%0d PRDATA=&H", PADDR, PWRITE, PRDATA);
    end
end

//always @(posedge PCLK)
//begin
//    $display("time=%0t presetN=%b prdata=%h", $time, PRESETn, PRDATA);
//end


//APB write back task 

task apb_write(input logic [7:0] addr, input logic [31:0] data);
begin
    //setup phase
    @(posedge PCLK);
    PSEL <= 1'b1;
    PENABLE <= 1'b0;
    PWRITE <= 1'b1;
    PADDR <= addr;
    PWDATA <= data;
    
    //enable phase
    @(posedge PCLK);
    PENABLE <= 1'b1;
    
    //complete trannsfer
    @(posedge PCLK);
    PSEL <= 1'b0;
    PENABLE <= 1'b0;
    PWRITE <= 1'b0;
    PADDR <= '0;
    PWDATA <= '0;
end
endtask

//APB read task

task apb_read(input logic [7:0] addr, output logic [31:0] data);
begin
    //setup phase
    @(posedge PCLK);
    PSEL <= 1'b1;
    PENABLE <= 1'b0;
    PWRITE <= 1'b0;
    PADDR <= addr;
    
    
    //enable phase
    @(posedge PCLK);
    PENABLE <= 1'b1;
    
    //sample read data
    @(posedge PCLK);
    data = PRDATA; //CHECK HERE IF ERROR OR BUG
    
    //complete trannsfer
    
    PSEL <= 1'b0;
    PENABLE <= 1'b0;
    //PWRITE <= 0;
    PADDR <= '0;
    
end
endtask

//Sanity test

/*initial
begin
    logic [31:0] rdata;
    
    //Wait for reset release
    @(posedge PRESETn);
    
    //write control reg (en=1, up_dn=1)
    //app_write(8'h00, 32'h3);
    
    //read status
    apb_read(8'h0C, rdata);
    $display("STATUS = %h", rdata);
    
    #50;
    $finish;
end */

initial
begin
   @(posedge PRESETn);
    test_reset();
    
    
    test_fifo_basic();
    test_counter();
    
    $display("\n ALL DIRECTED TESTS COMPLETED");
    apb_random_stress(1000);
    #50 $finish;
end 

//-------------------------
//score board
//-------------------------

int unsigned exp_counter;
logic [31:0] fifo_q[$]; //queue = FIFO reference model

//scoreboard update helpers

//puah into expected FIFO
task sb_fifo_push(input logic [31:0] data);
    fifo_q.push_back(data);
endtask

//pop from expected fifo
task sb_fifo_pop(output logic [31:0] data);
begin
    if(fifo_q.size() == 0)
    begin
        $error("SCOREBOARD ERROR: Pop from empty FIFO");
        data = '0;
    end
    else
    begin
        data = fifo_q.pop_front();
    end
 end
endtask

//Score board checks
//FIFO read check

task check_fifo_read(input logic [31:0] dut_data);
    logic [31:0] exp_data;
    begin
        sb_fifo_pop(exp_data);
    
        if(dut_data !== exp_data)
        begin
            $error("FIFO DATA MISMATCH : exp=%h dut=%h", exp_data, dut_data);
        end
        else
        begin
            $display("FIFO READ OK: %h", dut_data); 
        end
    
    end
endtask

//counter check
task check_counter(input int exp_count);
    logic [31:0] rdata;
begin
apb_read(8'h10, rdata);

    if(rdata !== exp_count)
    begin
        $error("COUNTER MISMATCH: exp=%0d, dut=%0d", exp_count, rdata);
    end
    else
    begin
        $display("Counter OK : %0d", rdata);
    end
end
endtask

//DIRECTED TEST-1 RESET TEST

task test_reset;
    logic [31:0] rdata;
    
    begin
        $display("\n---- Test: RESET ----");
        
        fifo_q.delete();
        exp_counter = 0;
        
        apb_read(8'h0C, rdata); //status
        if(rdata !== 32'h0)
            $error("Reset Status NOT Zero : %h", rdata);
        else    
            $display("RESET STATUS OK");
    end
endtask

//DIRECTED TEST-2 FIFO WRITE/READ
task test_fifo_basic;
    logic [31:0] rdata;
    begin
        $display("\n--- TEST: FIFO BASIC");
        
        //wRITE 3 VALUES
        
        apb_write(8'h04, 32'hA1);
        sb_fifo_push(32'hA1);
        
        apb_write(8'h04, 32'hB2);
        sb_fifo_push(32'hB2);
        
        apb_write(8'h04, 32'hC3);
        sb_fifo_push(32'hC3);
        
        //Read back
        
        apb_read(8'h08, rdata);
        check_fifo_read(rdata);
        
        apb_read(8'h08, rdata);
        check_fifo_read(rdata);
        
        apb_read(8'h08, rdata);
        check_fifo_read(rdata);
    end
    
endtask

//DIRECTED SEQUEENCE3 COUNTER UP/DOWN

task test_counter;
    logic [31:0] rdata;
    begin
        $display("\n---- TEST: COUNTER ---");
        
        //Enable counter, count up
        apb_write(8'h00, 32'h3); // enable=1, up_dn=1;
        
        repeat (5)
        begin
            @(posedge PCLK);
            exp_counter++;
        end
        
       apb_read(8'h10, rdata); // STatus 
       check_counter(rdata);
        
        //count down
        
        apb_write(8'h00, 32'h1); // enable=1, up_dn=1;
        
        repeat (3)
        begin
            @(posedge PCLK);
            exp_counter--;
        end
        
           apb_read(8'h10, rdata); // STatus 
           check_counter(rdata);
        
    end
endtask



//------------------SVA-------------------

property apb_enable_follows_select;
    @(posedge PCLK) PSEL && !PENABLE |=> PENABLE;
endproperty

assert_apb_enable: assert property(apb_enable_follows_select)
                        $display("--------Enable follow select Passed----");
                   else $error("APB Violation: PENABLE without proper SETUP");

//-----------------------------------

property apb_stable_during_enable;
    @(posedge PCLK) PSEL && PENABLE |-> $stable({PADDR, PWRITE, PWDATA});
endproperty

assert_apb_stable: assert property(apb_stable_during_enable)
                         $display("-------APB Stable Passed-------");
                   else $error("APB Signals are changing during enable phase");

//-------------------------------------------------

property prdata_not_x; //prdata must not be x during Enable
    @(posedge PCLK)
        (PSEL && PENABLE && !PWRITE) |-> !$isunknown(PRDATA);
endproperty

assert_prdata_known: assert property (prdata_not_x)
                            $display("-------Prdata is known during READ-------");
                     else $error("PRDATA IS X during READ");

//------------------------------------------------------

property fifo_write_when_not_full;
        @(posedge PCLK)
            dut.u_apb_slave.fifo_wr_en |-> !dut.u_apb_slave.fifo_full;
endproperty

assert_fifo_wr: assert property(fifo_write_when_not_full)
                       $display("----------FIFO write when not full PASSED-------------");
                else $error("FIFO WRITE ATTEMPTED WHEN FIFO IS FULL");

//--------------------------------------------------------------------

property fifo_read_when_not_empty;
        @(posedge PCLK)
            dut.u_apb_slave.fifo_rd_en |-> !dut.u_apb_slave.fifo_empty;
endproperty

assert_fifo_rd: assert property(fifo_read_when_not_empty)
                       $display("----------FIFO READ when IS NOT EMPTY PASSED-------------");
                else $error("FIFO READ ATTEMPTED WHEN FIFO IS EMPTY");
                       
//-------------------------------------------------------------------------

property fifo_count_bounds;
        @(posedge PCLK)
            (dut.u_fifo.count >= 0) && (dut.u_fifo.count <= dut.u_fifo.DEPTH)
            //dut.u_fifo.count |-> !dut.u_fifo.DEPTH;
endproperty

assert_fifo_count: assert property(fifo_count_bounds)
                       $display("----------FIFO count is within depth PASSED------------- count=%0d, depth=%0d", dut.u_fifo.count, dut.u_fifo.DEPTH);
                else $error("Count is out of depth count=%0d depth=%0d", dut.u_fifo.count, dut.u_fifo.DEPTH);
                
//---------------------------------------------------------------------------------
property counter_up;
    @(posedge PCLK)
        dut.u_counter.enable && dut.u_counter.up_dn |-> dut.u_counter.count == $past(dut.u_counter.count) +1;
       
        
endproperty

assert_counter_up: assert property(counter_up)
                          $display("---counter UP behavior correct");
                    else
                    begin 
                       $display("Counter UP behavior WRONG past=%0d present=%0d", dut.u_counter.count , dut.u_counter.count);
                        $error("Counter UP behavior WRONG ");
                    end
//------------------------------------------------------------------------------------

property counter_down;
    @(posedge PCLK)
        dut.u_counter.enable && !dut.u_counter.up_dn |-> dut.u_counter.count == $past(dut.u_counter.count) - 1;
endproperty

assert_counter_down: assert property(counter_down)
                          $display("---counter DOWN behavior CORRECT--------------");
                    else $error("Counter DOWN behavior WRONG");
                    
//---------------------------------------------------------------------------------
assert_counter_unknown: assert property(
    @(posedge PCLK)
        !$isunknown(exp_counter)
) $display("counter Value is Known count=%0d", dut.u_counter.count);
else $error("Counter went to X");

//---------------------------------FUNCTIONAL COVERAGE---------------------------------------------------

covergroup apb_cg @(posedge PCLK);
    option.per_instance = 1;
    
    coverpoint PADDR
    {
        bins ctrl = {8'h00};
        bins fifo_w = {8'h04};
        bins fifo_r = {8'h08};
        bins status = {8'h0C};
        bins count = {8'h10};
        
    }
    
    coverpoint PWRITE
    {
        bins read = {0};
        bins write = {1};
    }
    
    cross PADDR, PWRITE;
    
endgroup

apb_cg apb_cov = new();

//-----------------------------------------------------------------------

covergroup fifo_cg @(posedge PCLK);
    coverpoint dut.fifo_full;
    coverpoint dut.fifo_empty;
    coverpoint dut.fifo_count
    {
        bins zero = {0};
        bins mid = {[1:15]};
        bins full = {16};
    }
endgroup

fifo_cg fifo_cov = new();

//--------------------------------------------------------------------------
covergroup counter_cg @(posedge PCLK);
    coverpoint dut.counter_en;
    coverpoint dut.counter_up_dn;
endgroup

counter_cg counter_cov = new();

//-----------------RANDOM TEST GENERATOR-----------------------------------

task apb_random_stress(int n);
    repeat(n)
    begin
        logic [7:0] addr;
        logic wr;
        logic [31:0] data;
        
        addr = $urandom_range(0,4) * 4;
        wr = $urandom_range(0,1);
        data = $urandom;
        
        if(wr)
            apb_write(addr, data);
         else
            apb_read(addr, data);
            
         repeat ($urandom_range(0,3))
            @(posedge PCLK);
    end
endtask

endmodule

