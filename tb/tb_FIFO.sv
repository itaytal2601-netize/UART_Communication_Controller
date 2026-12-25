
module testbench();

  logic clk, rst, wr_en, rd_en, empty, full;
  logic [7:0] data_in, data_out, previous_data;
  logic flag = 0;
  logic [7:0] mem [0:7];

  always #5 clk = ~clk;

  FIFO DUT(.clk(clk),.rst(rst),.wr_en(wr_en),.rd_en(rd_en),
           .data_in(data_in),.data_out(data_out),.full(full),.empty(empty));

  initial begin
    clk = 0;
    rst = 1;
    wr_en = 0;
    rd_en = 0;
    data_in = 0;

    // 1. Initial reset: verify that FIFO starts empty and not full.
    @(posedge clk);
    @(negedge clk);
    rst = 0;

    if (!empty) begin
      flag = 1;
      $display("Error! mem is not empty after reset");
    end
    if (full) begin
      flag = 1;
      $display("Error! mem is full after reset");
    end

    // 2. Basic write/read operations: verify data order, full/empty flags and data retention.
    for (int i=0;i<4;i++) begin
      @(negedge clk);
      wr_en = (i%2 == 0);
      rd_en = (i%2 == 1);

      for (int j=0;j<9;j++) begin
        if (wr_en) begin
          if (j!=8) begin
            data_in++;
            @(posedge clk);
            @(negedge clk);
            mem[j] = data_in;
          end
          else begin
            @(posedge clk);
            @(negedge clk);
            if (!full) begin
              flag = 1;
              $display("Error! FIFO is full but failed to show its full");
            end
          end
        end

        if (rd_en) begin
          @(posedge clk);
          @(negedge clk);
          if (j!=8) begin
            if (data_out !== mem[j]) begin
              flag = 1;
              $display("Failed reading as well!");
              $display("Expected: %8b",mem[j]);
              $display("Result: %8b", data_out);
            end
          end
          else begin
            if (!empty) begin
              flag = 1;
              $display("Error! FIFO is not empty but it should be");
            end
            else if (data_out !== mem[7]) begin
              flag = 1;
              $display("Error! FIFO is empty but data_out changed");
              $display("Expected: %8b", mem[7]);
              $display("Result: %8b", data_out);
            end
          end
        end

        if (i == 2&&data_out !== mem[7]&&j==0) begin
          flag = 1;
          $display("Error! writing changed data_out");
          $display("Expected: %8b", mem[7]);
          $display("Result: %8b", data_out);
        end
      end
    end

    // 3. Simultaneous read/write in a partially filled FIFO: verify both operations succeed.
    @(negedge clk);
    wr_en = 1;
    rd_en = 0;

    for (int j=0; j<4; j++) begin
      data_in++;
      @(posedge clk);
      @(negedge clk);
      mem[j] = data_in;

      if (empty || full) begin
        flag = 1;
        $display("Error! Incorrect flags while FIFO is partially filled");
      end
    end

    wr_en = 1;
    rd_en = 1;
    data_in++;
    @(posedge clk);
    @(negedge clk);

    if (data_out !== mem[0]) begin
      flag = 1;
      $display("Error! Simultaneous operation: incorrect read data");
      $display("Expected: %8b, Got: %8b", mem[0], data_out);
    end

    mem[4] = data_in;

    if (empty || full) begin
      flag = 1;
      $display("Error! FIFO flags incorrect after simultaneous operation");
    end

    wr_en = 0;
    rd_en = 1;

    for (int j=1; j<5; j++) begin
      @(posedge clk);
      @(negedge clk);
      if (data_out !== mem[j]) begin
        flag = 1;
        $display("Error! Incorrect data after simultaneous operation");
        $display("Expected: %8b, Got: %8b", mem[j], data_out);
      end
    end

    if (!empty) begin
      flag = 1;
      $display("Error! FIFO should be empty after reading all elements");
    end

    // 4. Simultaneous read/write in a full FIFO: read should succeed while write is blocked.
    wr_en = 1;
    rd_en = 0;

    for (int j=0; j<8; j++) begin
      data_in++;
      @(posedge clk);
      @(negedge clk);
      mem[j] = data_in;
    end

    if (!full) begin
      flag = 1;
      $display("Error! FIFO should be full");
    end

    wr_en = 1;
    rd_en = 1;
    data_in++;
    @(posedge clk);
    @(negedge clk);

    if (data_out !== mem[0]) begin
      flag = 1;
      $display("Error! Read failed during simultaneous operation at FULL");
      $display("Expected: %8b, Got: %8b", mem[0], data_out);
    end

    if (full) begin
      flag = 1;
      $display("Error! FIFO should no longer be full after the read");
    end

    wr_en = 0;
    rd_en = 1;

    for (int j=1; j<8; j++) begin
      @(posedge clk);
      @(negedge clk);
      if (data_out !== mem[j]) begin
        flag = 1;
        $display("Error! Data corrupted after simultaneous operation at FULL");
        $display("Expected: %8b, Got: %8b", mem[j], data_out);
      end
    end

    if (!empty) begin
      flag = 1;
      $display("Error! FIFO should be empty");
    end

    // 5. Simultaneous read/write in an empty FIFO: write should succeed while read is blocked.
    wr_en = 1;
    rd_en = 1;
    data_in++;
    previous_data = data_out;

    @(posedge clk);
    @(negedge clk);

    if (data_out !== previous_data) begin
      flag = 1;
      $display("Error! data_out changed during simultaneous operation at EMPTY");
    end

    mem[0] = data_in;

    if (empty || full) begin
      flag = 1;
      $display("Error! FIFO flags incorrect after writing into empty FIFO");
    end

    wr_en = 0;
    rd_en = 1;
    @(posedge clk);
    @(negedge clk);

    if (data_out !== mem[0]) begin
      flag = 1;
      $display("Error! Incorrect data after simultaneous operation at EMPTY");
      $display("Expected: %8b, Got: %8b", mem[0], data_out);
    end

    if (!empty) begin
      flag = 1;
      $display("Error! FIFO should be empty after reading its only element");
    end

    // 6. Mid-operation reset: verify that reset clears stored data and FIFO recovers correctly.
    wr_en = 1;
    rd_en = 0;

    for (int j=0; j<4; j++) begin
      data_in++;
      @(posedge clk);
      @(negedge clk);
      mem[j] = data_in;
    end

    wr_en = 0;
    rd_en = 0;
    rst = 1;
    @(posedge clk);
    @(negedge clk);
    rst = 0;

    if (!empty) begin
      flag = 1;
      $display("Error! FIFO is not empty after mid-operation reset");
    end

    if (full) begin
      flag = 1;
      $display("Error! FIFO is full after reset");
    end

    if (data_out !== 8'b0) begin
      flag = 1;
      $display("Error! data_out was not reset to zero");
      $display("Result: %8b", data_out);
    end

    rd_en = 1;
    @(posedge clk);
    @(negedge clk);

    if (!empty || data_out !== 8'b0) begin
      flag = 1;
      $display("Error! Reading after reset produced unexpected behavior");
    end

    rd_en = 0;
    wr_en = 1;
    data_in = 8'hA5;
    @(posedge clk);
    @(negedge clk);

    wr_en = 0;
    rd_en = 1;
    @(posedge clk);
    @(negedge clk);

    if (data_out !== 8'hA5) begin
      flag = 1;
      $display("Error! FIFO did not recover correctly after reset");
      $display("Expected: %8b, Got: %8b", 8'hA5, data_out);
    end

    if (!empty) begin
      flag = 1;
      $display("Error! FIFO should be empty after the final read");
    end
    
    // 7. Write pointer phase test.
    rst = 1;
    @(posedge clk);
    @(negedge clk);
    rst = 0;

    wr_en = 1;
    rd_en = 0;

    for (int j=0; j<7; j++) begin
        data_in++;
        @(posedge clk);
        @(negedge clk);
    end

    wr_en = 0;
    @(posedge clk);
    @(negedge clk);

    wr_en = 1;
    data_in++;
    @(posedge clk);
    @(negedge clk);

    if (!full || empty) begin
        flag = 1;
        $display("Error! Incorrect flags after idle cycle at write pointer 7");
    end

    // 8. Read pointer phase test.
    rst = 1;
    @(posedge clk);
    @(negedge clk);
    rst = 0;

    wr_en = 1;
    rd_en = 0;

    for (int j=0; j<8; j++) begin
        data_in++;
        @(posedge clk);
        @(negedge clk);
    end

    wr_en = 0;
    rd_en = 1;

    for (int j=0; j<7; j++) begin
        @(posedge clk);
        @(negedge clk);
    end

    rd_en = 0;
    @(posedge clk);
    @(negedge clk);

    rd_en = 1;
    @(posedge clk);
    @(negedge clk);

    if (!empty || full) begin
        flag = 1;
        $display("Error! Incorrect flags after idle cycle at read pointer 7");
    end
        // 9. Verify that read phase does not toggle when reading from an empty FIFO.
    rst = 1;
    @(posedge clk);
    @(negedge clk);
    rst = 0;

    wr_en = 1;
    rd_en = 0;
    for (int j=0; j<7; j++) begin
        data_in++;
        @(posedge clk);
        @(negedge clk);
    end

    wr_en = 0;
    rd_en = 1;
    for (int j=0; j<7; j++) begin
        @(posedge clk);
        @(negedge clk);
    end

    rd_en = 0;
    if (!empty) begin
        flag = 1;
        $display("Error! FIFO should be empty at read pointer 7");
    end

    rd_en = 1;
    @(posedge clk);
    @(negedge clk);

    if (!empty || full) begin
        flag = 1;
        $display("Error! Read phase changed during a blocked read at EMPTY");
    end

    // 10. Verify that write phase does not toggle when writing to a full FIFO.
    rd_en = 0;
    wr_en = 1;

    for (int j=0; j<8; j++) begin
        data_in++;
        @(posedge clk);
        @(negedge clk);
    end

    if (!full || empty) begin
        flag = 1;
        $display("Error! FIFO should be full at write pointer 7");
    end

    data_in++;
    @(posedge clk);
    @(negedge clk);

    if (!full || empty) begin
        flag = 1;
        $display("Error! Write phase changed during a blocked write at FULL");
    end

    rd_en = 0;
    $finish;
  end

  final begin
    if (!flag) begin
      $display("FIFO testbenches passed successfully");
    end
    else begin
      $display("FIFO testbenches FAILED");
    end
  end
endmodule
