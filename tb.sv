`timescale 1ns/1ps
module tb;
    bit clk, reset, push, pop;
    logic [7:0] din, dout;
    logic empty, full, valid;
    sync_fifo dut(.*);
    always #5 clk = ~clk;
    byte unsigned model[$];
    int cycles;
    task automatic step(input bit wr, rd, rst);
        bit accept_read;
        byte unsigned expected;
        @(negedge clk);
        push = wr;
        pop = rd;
        reset = rst;
        din = $urandom;
        accept_read = !rst && rd && model.size() != 0;
        if (rst) model.delete();
        else begin
            if (accept_read) expected = model.pop_front();
            if (wr && model.size() < 16) model.push_back(din);
        end
        @(posedge clk);
        #1;
        cycles++;
        if (valid !== accept_read || empty !== (model.size()==0) ||
            full !== (model.size()==16) || (accept_read && dout !== expected))
            $fatal(1,"FIFO mismatch at cycle %0d",cycles);
    endtask
    initial begin
        step(0,0,1);
        step(0,1,0);
        step(1,1,0);
        repeat (16) step(1,0,0);
        repeat (32) step(1,1,0);
        repeat (17) step(0,1,0);
        repeat (1000) step($urandom, $urandom, 0);
        step(1,0,0);
        step(1,1,1);
        $display("PASS %0d cycles",cycles);
        $finish;
    end
endmodule
