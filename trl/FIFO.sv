module FIFO (
  input logic clk, rst, wr_en, rd_en,
  input logic [7:0] data_in,
  output logic [7:0] data_out,
  output logic full, empty
);
  logic [7:0] mem [0:7];
  logic [2:0] r_pointer, w_pointer;
  logic r_sign, w_sign;
  always_comb begin
    if (r_pointer != w_pointer) begin
      full = 0;
      empty = 0;
    end
    else begin
      if (r_sign == w_sign) begin
        full = 0;
        empty = 1;
      end
      else begin
        full = 1;
        empty = 0;
      end
    end
  end
  always_ff @(posedge clk) begin
    if (rst) begin
      r_sign <=0;
      w_sign <=0;
      data_out <=0;
      r_pointer <=0;
      w_pointer <= 0;
      for (int i=0;i<8;i++) begin
        mem[i] <= 0;
      end
    end
    else begin
      if (r_pointer == 7 && rd_en == 1&&!empty) begin
      r_sign <= ~r_sign;
    end
      if (w_pointer == 7 && wr_en == 1&&!full) begin
        w_sign <= ~w_sign;
    end 
      if (rd_en&&!empty) begin
        data_out <= mem[r_pointer];
        r_pointer <= r_pointer + 1;
      end
      if (wr_en&&!full) begin
        mem[w_pointer] <= data_in;
        w_pointer <= w_pointer + 1;
      end
    end
  end
endmodule
