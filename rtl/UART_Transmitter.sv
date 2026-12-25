module UART_Transmitter(
  input logic clk, rst, tx_start,
  input logic [7:0] tx_data,
  output logic tx, tx_busy, tx_done
);
  
  logic [1:0] clk_counter;
  logic [2:0] bit_counter;
  logic [7:0] data;
  
  typedef enum logic [1:0] {
    IDLE,
    START,
    DATA,
    STOP
  } state_t;
  
  state_t state;
  
  always_ff @(posedge clk) begin
    
    if (rst) begin
      tx_busy <= 0;
      tx_done <= 0;
      tx <= 1;
      state <= IDLE;
      clk_counter <= 0;
      bit_counter <= 0;
      data <= 0;
    end
    
    else begin
      
      case (state) 
      
      IDLE: begin
        tx_done <= 0;
        bit_counter <= 0;
        
        if (tx_start) begin
          data <= tx_data;
          tx <= 0;
          tx_busy <= 1;
          state <= START;
          clk_counter <= 1;
        end
      end
      
      START: begin 
        clk_counter <= clk_counter + 1'b1;
        
        if (clk_counter == 0) begin
          tx <= data[0];
          state <= DATA;
        end
      end
        
      DATA: begin
        clk_counter <= clk_counter + 1'b1;
        
        if (clk_counter == 0) begin
          
          if (bit_counter == 7) begin
            tx <= 1;
            state <= STOP;
          end
          
          else begin
            tx <= data[bit_counter + 1'b1];
            bit_counter <= bit_counter + 1'b1;
          end
        end
      end
        
      STOP: begin
        clk_counter <= clk_counter + 1'b1;
          
        if (clk_counter == 0) begin
          tx_busy <= 0;
          tx_done <= 1;
          state <= IDLE;
        end
      end
      
      endcase
    end
  end
endmodule
