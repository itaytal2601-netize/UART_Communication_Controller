module UART_Communication_Controller(
  input logic clk, rst, data_in_valid, data_out_read,
  input logic [7:0] data_in,
  output logic [7:0] data_out,
  output logic tx_full, rx_empty
);

  logic [7:0] tx_data, rx_data;
  logic tx_busy, tx_done, rx_busy, rx_done, tx_fifo, tx_fifo_full;
  logic tx_empty, rx_full, tx_start, tx_write, rx_read;
  logic [3:0] counter;
  assign rx_read = data_out_read && !rx_empty;
  assign tx_write = data_in_valid && !tx_full;
  assign tx_full = (counter == 8);
  
  typedef enum logic [1:0] {
    IDLE,
    READ,
    START,
    WAIT
  } state_t;
  state_t state;
  
  always_ff @(posedge clk) begin
    
  if (rst) begin
    counter <= 0;
    
  end
  else begin
    case ({tx_write, rx_read})
      2'b10: counter <= counter + 1'b1;
      2'b01: counter <= counter - 1'b1;
      default: counter <= counter;
    endcase
  end
    
    if (rst) begin
      state <= IDLE;
      tx_fifo <= 0;
      tx_start <= 0;
    end
    
    else begin
      tx_fifo <= 0;
      tx_start <= 0;
      
      case (state)   
        IDLE: begin
          if (!tx_busy && !tx_empty) begin
            state <= READ;
          end
        end
      
        READ: begin
          tx_fifo <= 1;
          state <= START;
        end
      
        START: begin
          tx_fifo <= 0;
          tx_start <= 1;
          state <= WAIT;
        end
      
        WAIT: begin
          tx_start <= 0;
          if (tx_done == 1'b1) begin
            state <= IDLE;
          end
        end
      endcase
    end
  end   
    
  FIFO TX_FIFO(
    .clk(clk),
    .rst(rst),
    .wr_en(tx_write),
    .rd_en(tx_fifo),
    .data_in(data_in),
    .data_out(tx_data),
    .full(tx_fifo_full),
    .empty(tx_empty)
  );

  Top_UART UART(
    .clk(clk),
    .rst(rst),
    .tx_start(tx_start),
    .tx_data(tx_data),
    .rx_data(rx_data),
    .tx_busy(tx_busy),
    .tx_done(tx_done),
    .rx_busy(rx_busy),
    .rx_done(rx_done)
  );
    
  FIFO RX_FIFO(
    .clk(clk),
    .rst(rst),
    .wr_en(rx_done),
    .rd_en(rx_read),
    .data_in(rx_data),
    .data_out(data_out),
    .full(rx_full),
    .empty(rx_empty)
  );    
endmodule
