module testbench();

  logic clk, rst, tx_start;
  logic [7:0] tx_data, rx_data;
  logic tx, tx_busy, tx_done, rx_busy, rx_done;
  logic flag = 0;

  Top_UART DUT(
    .clk(clk), .rst(rst), .tx_start(tx_start), .tx_data(tx_data),
    .tx(tx), .tx_busy(tx_busy), .tx_done(tx_done),
    .rx_busy(rx_busy), .rx_done(rx_done), .rx_data(rx_data)
  );
  always #5 clk = ~clk;

  task reset_and_check();
    begin
      @(negedge clk);
      rst = 1;
      tx_start = 0;
      tx_data = 0;
      repeat(2) @(negedge clk);
      rst = 0;
      @(negedge clk);
      if (tx !== 1'b1 || tx_busy !== 0 || tx_done !== 0 ||
          rx_busy !== 0 || rx_done !== 0 || rx_data !== 0) begin
        flag = 1;
        $display("Error! Reset failed at time %0t", $time);
      end
    end
  endtask

  task send_and_check(input logic [7:0] value);
    integer i;
    logic rx_seen, tx_seen;
    begin
      rx_seen = 0;
      tx_seen = 0;
      @(negedge clk);
      tx_data = value;
      tx_start = 1;
      @(negedge clk);
      tx_start = 0;
      if (tx_busy !== 1 || tx !== 0) begin
        flag = 1;
        $display("Error! TX did not start correctly at time %0t", $time);
      end

      @(negedge clk);
      if (rx_busy !== 1 || tx_busy !== 1) begin
        flag = 1;
        $display("Error! TX/RX busy signals incorrect at time %0t", $time);
      end

      for (i = 0; i < 50 && !(rx_seen && tx_seen); i = i + 1) begin
        @(negedge clk);
        if (rx_done === 1'b1) begin
          rx_seen = 1;
          if (rx_data !== value) begin
            flag = 1;
            $display("Error! Expected RX=%d, received RX=%d at time %0t",
                     value, rx_data, $time);
          end

          if (rx_busy !== 0) begin
            flag = 1;
            $display("Error! RX busy remained high at time %0t", $time);
          end
        end

        if (tx_done === 1'b1) begin
          tx_seen = 1;

          if (tx_busy !== 0) begin
            flag = 1;
            $display("Error! TX busy remained high at time %0t", $time);
          end
        end
      end

      if (!rx_seen) begin
        flag = 1;
        $display("Error! RX timeout while receiving %d at time %0t",
                 value, $time);
      end

      if (!tx_seen) begin
        flag = 1;
        $display("Error! TX timeout while transmitting %d at time %0t",
                 value, $time);
      end
    end
  endtask


  task reset_during_transmission();
    begin
      @(negedge clk);
      tx_data = 150;
      tx_start = 1;

      @(negedge clk);
      tx_start = 0;

      repeat(5) @(negedge clk);

      rst = 1;
      repeat(2) @(negedge clk);

      rst = 0;
      @(negedge clk);

      if (tx !== 1'b1 || tx_busy !== 0 || tx_done !== 0 ||
          rx_busy !== 0 || rx_done !== 0 || rx_data !== 0) begin
        flag = 1;
        $display("Error! Reset during transmission failed at time %0t",
                 $time);
      end
    end
  endtask


  initial begin
    clk = 0;
    rst = 1;
    tx_start = 0;
    tx_data = 0;

    repeat(2) @(negedge clk);
    rst = 0;
    @(negedge clk);

    if (tx !== 1'b1 || tx_busy !== 0 || tx_done !== 0 ||
        rx_busy !== 0 || rx_done !== 0 || rx_data !== 0) begin
      flag = 1;
      $display("Error! Initial reset failed at time %0t", $time);
    end

    send_and_check(165);
    send_and_check(60);
    send_and_check(240);
    send_and_check(0);
    send_and_check(255);
    send_and_check(150);
    reset_during_transmission();

    if (flag == 0)
      $display("All Top_UART tests passed!");
    else
      $display("Top_UART tests failed!");
    $finish;
  end
endmodule
