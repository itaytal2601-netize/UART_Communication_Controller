module Top_UART(
  input logic clk, rst, tx_start,
  input logic [7:0] tx_data,
  output logic tx_busy, tx_done, rx_busy, rx_done,
  output logic [7:0] rx_data
);
  logic tx;

  UART_Transmitter TX(
    .clk(clk),
    .rst(rst),
    .tx_start(tx_start),
    .tx_data(tx_data),
    .tx(tx),
    .tx_busy(tx_busy),
    .tx_done(tx_done)
  );

  UART_Receiver RX(
    .clk(clk),
    .rst(rst),
    .rx(tx),
    .rx_data(rx_data),
    .rx_busy(rx_busy),
    .rx_done(rx_done)
  );
endmodule
