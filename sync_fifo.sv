`timescale 1ns/1ps
// Registered read data. A full queue can accept a write if a read frees space.
module sync_fifo(
    input logic clk, reset, push, pop,
    input logic [7:0] din,
    output logic [7:0] dout,
    output logic empty, full, valid
);
    logic [7:0] mem [0:15];
    logic [3:0] head, tail;
    logic [4:0] count;
    assign empty = count == 0;
    assign full = count == 16;
    wire take = pop && !empty;
    wire put = push && (!full || take);

    always_ff @(posedge clk) begin
        if (reset) begin
            head <= 0;
            tail <= 0;
            count <= 0;
            valid <= 0;
            dout <= 0;
        end else begin
            valid <= take;
            if (take) begin
                dout <= mem[head];
                head <= head + 1'b1;
            end
            if (put) begin
                mem[tail] <= din;
                tail <= tail + 1'b1;
            end
            case ({put,take})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
                default: count <= count;
            endcase
        end
    end
endmodule
