module testbench();
  logic clk, rst, rx, rx_busy, rx_done;
  logic [7:0] rx_data, data, rx_data_t;
  logic flag = 0;

  always #5 clk = ~clk;

  UART_Receiver DUT(
    .clk(clk),
    .rst(rst),
    .rx(rx),
    .rx_data(rx_data),
    .rx_busy(rx_busy),
    .rx_done(rx_done)
  );

  // Applies reset and verifies that all outputs return to their default values.

  task rst_and_check;
    begin
      rst = 1;
      @(posedge clk); @(negedge clk);

      if (rx_data !== 8'b0) begin
        flag = 1;
        $display("Error! rx_data should be 0 after reset");
      end

      if (rx_busy !== 1'b0) begin
        flag = 1;
        $display("Error! rx_busy should be 0 after reset");
      end

      if (rx_done !== 1'b0) begin
        flag = 1;
        $display("Error! rx_done should be 0 after reset");
      end

      rst = 0;
    end
  endtask

  // Verifies that rx_busy is high and rx_done is low.

  task busy_not_done_check;
    begin
      if (rx_busy !== 1'b1 || rx_done !== 1'b0) begin
        flag = 1;
        $display("Error! Receiver activity status check failed at time %0t", $time);
      end
    end
  endtask

  // Detects a START bit and verifies that the receiver enters the DATA state.

  task START;
    begin
      if (rx_busy !== 1'b0) begin
        flag = 1;
        $display("Error! START task called while receiver was busy at time %0t", $time);
      end

      rx_data_t = rx_data;
      rx = 0;

      repeat (3) begin
        @(posedge clk); @(negedge clk);
      end

      busy_not_done_check();

      if (rx_data !== rx_data_t) begin
        flag = 1;
        $display("Error! rx_data changed unexpectedly during START at time %0t", $time);
      end
    end
  endtask

  // Sends one DATA bit and verifies that the receiver remains active without changing rx_data.

  task send_data_bit;
    input logic bit_value;
    begin
      rx = bit_value;

      repeat (4) begin
        @(posedge clk); @(negedge clk);
      end

      busy_not_done_check();

      if (rx_data !== rx_data_t) begin
        flag = 1;
        $display("Error! rx_data changed unexpectedly during DATA at time %0t", $time);
      end
    end
  endtask

  // Sends all eight DATA bits, starting with the least significant bit.

  task send_data;
    integer i;
    begin
      for (i = 0; i < 8; i++) begin
        send_data_bit(data[i]);
      end
    end
  endtask

  // Sends a STOP bit and verifies successful reception and return to IDLE.

  task stop_check;
    begin
      rx = 1;

      repeat (4) begin
        @(posedge clk); @(negedge clk);
      end

      if (rx_data !== data || rx_busy !== 1'b0 || rx_done !== 1'b1) begin
        flag = 1;
        $display("Error! STOP completion check failed at time %0t", $time);
      end

      @(posedge clk); @(negedge clk);

      if (rx_data !== data || rx_busy !== 1'b0 || rx_done !== 1'b0) begin
        flag = 1;
        $display("Error! IDLE status check failed at time %0t", $time);
      end
    end
  endtask

  // Verifies that an invalid START bit is rejected.

  task invalid_start_check;
    begin
      rx = 0;
      @(posedge clk); @(negedge clk);

      rx = 1;

      repeat (2) begin
        @(posedge clk); @(negedge clk);
      end

      if (rx_busy !== 1'b0 || rx_done !== 1'b0) begin
        flag = 1;
        $display("Error! Invalid START bit was not rejected at time %0t", $time);
      end
    end
  endtask

  // Verifies that an invalid STOP bit prevents successful reception.

  task invalid_stop_check;
    begin
      rx = 0;

      repeat (4) begin
        @(posedge clk); @(negedge clk);
      end

      if (rx_busy !== 1'b0 || rx_done !== 1'b0 || rx_data !== rx_data_t) begin
        flag = 1;
        $display("Error! Invalid STOP bit was not rejected correctly at time %0t", $time);
      end

      rx = 1;
    end
  endtask

  initial begin
    clk = 0;
    rx = 1;
    rst = 0;

    rst_and_check();

    // First complete reception.
    data = 8'b10101010;
    rx_data_t = rx_data;
    START();
    send_data();
    stop_check();

    // Second complete reception.
    data = 8'b01010101;
    rx_data_t = rx_data;
    START();
    send_data();
    stop_check();

    // Invalid START bit.
    invalid_start_check();

    // Invalid STOP bit.
    data = 8'b11110000;
    rx_data_t = rx_data;
    START();
    send_data();
    invalid_stop_check();

    // Reset during reception.
    data = 8'b11001100;
    rx_data_t = rx_data;
    START();
    send_data_bit(data[0]);
    rst_and_check();

    $finish;
  end

  final begin
    if (flag == 1'b0) begin
      $display("testbench passed successfuly");
    end
  end

endmodule
