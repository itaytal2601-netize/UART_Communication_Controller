module testbench();
  logic clk, rst, tx_start, tx, tx_busy, tx_done;
  logic [7:0] tx_data, data;
  logic flag = 0;
  always #5 clk = ~clk;
  UART_Transmitter DUT(.clk(clk),.rst(rst),.tx_start(tx_start),.tx_data(tx_data),.tx(tx),.tx_busy(tx_busy),.tx_done(tx_done));
  
  // Applies reset and verifies that all outputs return to their default values.
  
  task rst_and_check;
    begin
      rst = 1;
      @(posedge clk); @(negedge clk);
      if (tx !== 1'b1) begin
        flag = 1;
        $display("Error! tx should be 1 after reset");
      end
      if (tx_busy !== 1'b0) begin
        flag = 1;
        $display("Error! tx_busy should be 0 after reset");
      end
      if (tx_done !== 1'b0) begin
        flag = 1;
        $display("Error! tx_done should be 0 after reset");
      end
      rst = 0;
    end
  endtask
  
  // Runs three clock cycles and verifies that all outputs remain unchanged throughout.
  
  logic tx_t, tx_busy_t, tx_done_t;
  task three_clk_rounds;
    begin
      tx_t = tx;
      tx_busy_t = tx_busy;
      tx_done_t = tx_done;
      repeat (3) begin
        @(posedge clk); @(negedge clk);
        if (tx !== tx_t || tx_busy !== tx_busy_t || tx_done !== tx_done_t) begin
          flag = 1;
          $display("Error! Output changed unexpectedly at time %0t", $time);
        end
      end
    end
  endtask
  
  // Verifies that tx_busy is high and tx_done is low.

  task busy_not_done_check;
    begin
      if (tx_busy !== 1'b1 || tx_done !== 1'b0) begin
        flag = 1;
        $display("Error! Transmitter activity status check failed: tx_busy is not 1 and/or tx_done is not 0 at time %0t", $time);
      end
    end
  endtask
  
  // Starts the transmitter and verifies correct START bit output and transmitter activity status.
  
  task START;
    begin
      if (tx_busy !== 1'b0) begin
        flag = 1;
        $display("Error! START task called while transmitter was busy at time %0t", $time);
      end
      tx_start = 1;
      data = tx_data;
      @(posedge clk); @(negedge clk);
      tx_start = 0;
      busy_not_done_check();
      if (tx !== 1'b0) begin
        flag = 1;
        $display("Error! START bit check failed: tx was not set to 0 after accepting tx_start at time %0t", $time);
      end
      three_clk_rounds();
    end
  endtask
  
  // Verifies consecutive DATA bits, checking each bit and ensuring stable outputs throughout its four clock cycles.
  
  task check_data_bit;
    input integer bit_index, cycles;
    begin
      repeat (cycles) begin
        @(posedge clk); @(negedge clk);
        bit_index++;
        if (bit_index >= 8) begin
          disable check_data_bit;
        end
        if (tx!==data[bit_index]) begin
          flag = 1;
          $display("Error! DATA bit %0d verification failed: tx did not maintain the correct bit value at time %0t", bit_index, $time);
        end
        three_clk_rounds();
      end
    end
  endtask
  
  // Verifies STOP duration, transmission completion and return to IDLE.
  
  task stop_check;
    begin
      three_clk_rounds();
      @(posedge clk); @(negedge clk);
      if (tx !== 1'b1 || tx_busy !== 1'b0 || tx_done !== 1'b1) begin
        flag = 1;
        $display("Error! STOP completion check failed: expected tx=1, tx_busy=0 and tx_done=1 at time %0t", $time);
      end
      @(posedge clk); @(negedge clk);
      if (tx !== 1'b1 || tx_busy !== 1'b0 || tx_done !== 1'b0) begin
        flag = 1;
        $display("Error! IDLE status check failed: expected tx=1, tx_busy=0 and tx_done=0 at time %0t", $time);
      end
    end
  endtask
  
  initial begin
    clk = 0;
    tx_start = 0;
    tx_data = 0;
    rst_and_check();
    tx_data = 8'b10101010;
    START();
    tx_data = 8'b01010101;
    check_data_bit(-1,20);
    stop_check();
    START();
    check_data_bit(-1,2);
    rst_and_check();
    tx_data = 8'b11110000;
    START();
    check_data_bit(-1,2);
    tx_start = 1;
    check_data_bit(1,4);
    tx_start = 0;
    check_data_bit(5,8);
    busy_not_done_check();
    stop_check();
    $finish;
  end
  
  final begin
    if (flag == 1'b0) begin
      $display("testbench passed successfuly");
    end
  end
  
endmodule
