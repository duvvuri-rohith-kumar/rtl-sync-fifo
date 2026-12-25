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
    // Decode occupancy locally so the output registers need no feedback.
    wire take = pop && (count != 0);
    wire put = push && ((count != 16) || take);
    logic [4:0] next_count;
    always_comb begin
        case ({put,take})
            2'b10: next_count = count + 1'b1;
            2'b01: next_count = count - 1'b1;
            default: next_count = count;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) begin
            head <= 0;
            tail <= 0;
            count <= 0;
            empty <= 1;
            full <= 0;
            valid <= 0;
            dout <= 0;
        end else begin
            // Flags describe occupancy after this edge, with no extra cycle.
            count <= next_count;
            empty <= next_count == 0;
            full <= next_count == 16;
            valid <= take;
            if (take) begin
                dout <= mem[head];
                head <= head + 1'b1;
            end
            if (put) begin
                mem[tail] <= din;
                tail <= tail + 1'b1;
            end
        end
    end
endmodule
