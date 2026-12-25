module UART_Receiver(
    input  logic clk,
    input  logic rst,
    input  logic rx,
    output logic [7:0] rx_data,
    output logic rx_busy,
    output logic rx_done
);
  
  logic [7:0] data;
  logic [2:0] bit_counter;
  logic [1:0] clk_counter;
  
  typedef enum logic [1:0] {
    IDLE,
    START,
    DATA,
    STOP
  } state_t;
  
  state_t state;
  
  always_ff @(posedge clk) begin
    
    if (rst) begin
      rx_data <= 0;
      rx_busy <= 0;
      rx_done <= 0;
      data <= 0;
      bit_counter <= 0;
      clk_counter <= 0;
      state <= IDLE;
    end
    
    else begin
      
      case (state)
        
        IDLE: begin
          rx_done <= 0;
          bit_counter <= 0;
          if (rx == 1'b0) begin 
            rx_busy <= 1;
            clk_counter <= 3;
            state <= START;
          end
        end
        
        START: begin
          clk_counter <= clk_counter + 1'b1;
          if (clk_counter == 0) begin
            if (rx == 1'b0) begin
              state <= DATA;
            end
            else begin
              state <= IDLE;
              rx_busy <= 0;
            end
          end
        end
        
        DATA: begin
          clk_counter <= clk_counter + 1'b1;
          if (clk_counter == 0) begin
            data[bit_counter] <= rx;
            if (bit_counter !== 3'b111) begin
              bit_counter <= bit_counter + 1'b1;
            end
            else begin
              state <= STOP;
            end
          end
        end
        
        STOP: begin
          clk_counter <= clk_counter + 1'b1;
          if (clk_counter == 0) begin
            if (rx == 1'b1) begin
              rx_busy <= 0;
              rx_done <= 1;
              rx_data <= data;
              state <= IDLE;
            end
            else begin
              rx_busy <= 0;
              rx_done <= 0;
              state <= IDLE;
            end 
          end
        end
      endcase
    end
  end
endmodule
