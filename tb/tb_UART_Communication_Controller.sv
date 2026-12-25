module testbench();

  logic clk, rst;
  logic data_in_valid, data_out_read;
  logic [7:0] data_in, data_out;
  logic tx_full, rx_empty;
  logic flag = 0;
  localparam EMPTY = 1'b1;
  localparam NOT_EMPTY = 1'b0;
  localparam FULL = 1'b1;
  localparam NOT_FULL = 1'b0;
  always #5 clk = ~clk;

  UART_Communication_Controller DUT(
    .clk(clk),
    .rst(rst),
    .data_in_valid(data_in_valid),
    .data_out_read(data_out_read),
    .data_in(data_in),
    .data_out(data_out),
    .tx_full(tx_full),
    .rx_empty(rx_empty)
  );
  
  // Check the expected empty status of the RX FIFO.
  task check_status_empty(input logic expected_empty);
    begin
      if (rx_empty !== expected_empty) begin
        flag = 1;
        $display("ERROR: RX FIFO empty mismatch at time %0t. Expected: %b, Got: %b",
         $time, expected_empty, rx_empty);
      end
    end
  endtask

  // Check the expected full status of the TX FIFO.
  task check_status_full(input logic expected_full);
    begin
      if (tx_full !== expected_full) begin
        flag = 1;
          $display("ERROR: TX FIFO full status mismatch at time %0t. Expected: %b, Got: %b",
         $time, expected_full, tx_full);
      end
    end
  endtask
  
  // Reset the controller and verify the initial FIFO status and output.
  task rst_and_check();
    begin
      rst = 1;
      data_in_valid = 0;
      data_out_read = 0;
      data_in = 0;

      repeat (2) @(posedge clk);
      @(negedge clk);

      rst = 0;
      @(negedge clk);

      check_status_full(NOT_FULL);
      check_status_empty(EMPTY);

      if (data_out !== 8'd0) begin
        flag = 1;
        $display("ERROR: Initial reset failed at time %0t", $time);
      end
      else begin
        $display("PASS: Initial reset");
      end
    end
  endtask
  
  // Send one byte through the UART communication system and read it back.
  task send_and_read_one(input logic [7:0] value);
    begin
      data_in = value;
      data_in_valid = 1;

      @(posedge clk); @(negedge clk);
      data_in_valid = 0;

      check_status_empty(EMPTY);
      check_status_full(NOT_FULL);

      repeat (45) @(negedge clk);

      check_status_empty(NOT_EMPTY);

      data_out_read = 1;
      @(posedge clk); @(negedge clk);
      data_out_read = 0;

      if (data_out !== value) begin
        flag = 1;
        $display("ERROR: Incorrect received data at time %0t. Expected %0d, Got %0d",
                 $time, value, data_out);
      end
    end
  endtask
  
    task burst_transfer_and_read();
    logic [7:0] expected_data [0:4];
    begin
      expected_data[0] = 8'd165;
      expected_data[1] = 8'd60;
      expected_data[2] = 8'd240;
      expected_data[3] = 8'd25;
      expected_data[4] = 8'd190;

      // Enqueue five bytes consecutively
      for (int i = 0; i < 5; i++) begin
        data_in = expected_data[i];
        data_in_valid = 1;
        @(posedge clk); @(negedge clk);
      end
      
      data_in_valid = 0;
      check_status_full(NOT_FULL);
      
      repeat (100) @(negedge clk);
      check_status_empty(NOT_EMPTY);
      data_out_read = 1;
      @(posedge clk); @(negedge clk);
      data_out_read = 0;

      if (data_out !== expected_data[0]) begin
        flag = 1;
        $display("ERROR: First byte mismatch. Expected %0d, got %0d",
                 expected_data[0], data_out);
      end else begin
        $display("PASS: First byte received correctly");
      end

      repeat (150) @(negedge clk);
      check_status_empty(NOT_EMPTY);
      for (int i = 1; i < 5; i++) begin
        check_status_empty(NOT_EMPTY);
        data_out_read = 1;
        @(posedge clk); @(negedge clk);
        data_out_read = 0;
        if (data_out !== expected_data[i]) begin
          flag = 1;
          $display("ERROR: Byte %0d mismatch. Expected %0d, got %0d",
                   i + 1, expected_data[i], data_out);
        end else begin
          $display("PASS: Byte %0d received correctly", i + 1);
        end
      end
      check_status_empty(EMPTY);
    end
  endtask
  
  // Enqueue ten bytes consecutively and verify FULL status.
  task full_capacity_test();
    logic [7:0] expected_data [0:9];
    logic [7:0] last_output;
    begin
      expected_data[0] = 8'b00000000;
      expected_data[1] = 8'd60;
      expected_data[2] = 8'd165;
      expected_data[3] = 8'd25;
      expected_data[4] = 8'd190;
      expected_data[5] = 8'd73;
      expected_data[6] = 8'd210;
      expected_data[7] = 8'b11111111;
      expected_data[8] = 8'd137;
      expected_data[9] = 8'd42;

      for (int i = 0; i < 10; i++) begin
        if (i < 8) begin
          check_status_full(NOT_FULL);
        end else begin
          check_status_full(FULL);
        end

        data_in = expected_data[i];
        data_in_valid = 1;
        @(posedge clk); @(negedge clk);
      end

      data_in_valid = 0;
      check_status_full(FULL);
      repeat (400) @(negedge clk);
      check_status_full(FULL);
      check_status_empty(NOT_EMPTY);

      for (int i = 0; i < 10; i++) begin
        if (i < 8) begin
          check_status_empty(NOT_EMPTY);
        end else begin
          check_status_empty(EMPTY);
        end

        data_out_read = 1;
        @(posedge clk); @(negedge clk);
        data_out_read = 0;

        if (i < 8) begin
          if (data_out !== expected_data[i]) begin
            flag = 1;
            $display("ERROR: Byte %0d mismatch. Expected %0d, got %0d",
                     i + 1, expected_data[i], data_out);
          end else begin
            $display("PASS: Byte %0d received correctly", i + 1);
          end

          if (i == 0) begin
            check_status_full(NOT_FULL);
          end

          if (i == 7) begin
            last_output = data_out;
          end
        end else if (i >= 8) begin
          if (data_out !== last_output) begin
            flag = 1;
            $display("ERROR: Output changed after an invalid read at time %0t",
                     $time);
          end
        end
      end
    end
  endtask
  
  // Reset the system during an active transfer and verify that all pending data is cleared.
  task reset_during_transfer();
    begin
      data_in = 8'd73;
      data_in_valid = 1;
      @(posedge clk); @(negedge clk);
      data_in = 8'd165;
      @(posedge clk); @(negedge clk);
      data_in = 8'd240;
      @(posedge clk); @(negedge clk);
      data_in_valid = 0;

      repeat (60) @(negedge clk);
      rst = 1;
      @(posedge clk); @(negedge clk);
      rst = 0;

      if (data_out !== 8'd0) begin
        flag = 1;
        $display("ERROR: Output was not cleared by reset at time %0t", $time);
      end
      check_status_full(NOT_FULL);
      check_status_empty(EMPTY);

      repeat (200) @(negedge clk);

      if (data_out !== 8'd0) begin
        flag = 1;
        $display("ERROR: Old data appeared after reset at time %0t", $time);
      end
      check_status_full(NOT_FULL);
      check_status_empty(EMPTY);
    end
  endtask
  
    initial begin
    clk = 0;
    flag = 0;
    rst_and_check();
    send_and_read_one(8'd137);
    burst_transfer_and_read();
    full_capacity_test();
    burst_transfer_and_read();
    reset_during_transfer();
    $finish;
  end

  final begin
    if (flag == 0) begin
      $display("ALL TESTS PASSED!");
    end else begin
      $display("TESTBENCH FAILED!");
    end
  end
endmodule
