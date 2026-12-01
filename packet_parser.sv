
module packet_parser (
    input logic clk,
    input logic reset,
    input logic data_valid,
    input logic [7:0] data_in,

    output logic [7:0] address,
    output logic [7:0] payload,
    output logic packet_valid,
    output logic crc_error
);

    typedef enum logic [1:0] {
        IDLE,
        ADDRESS,
        PAYLOAD,
        CRC_CHECK
    } state_t;

    state_t state;
    logic [7:0] calculated_crc;

    function automatic logic [7:0] crc8(
        input logic [7:0] crc_in,
        input logic [7:0] data
    );
        logic [7:0] temp;
        integer i;
        begin
            temp = crc_in ^ data;

            for (i = 0; i < 8; i = i + 1) begin
                if (temp[7])
                    temp = (temp << 1) ^ 8'h07;
                else
                    temp = temp << 1;
            end

            crc8 = temp;
        end
    endfunction

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state          <= IDLE;
            address        <= 8'h00;
            calculated_crc <= 8'h00;
            payload        <= 8'h00;
            packet_valid   <= 1'b0;
            crc_error      <= 1'b0;
        end
        else begin
            packet_valid <= 1'b0;
            crc_error    <= 1'b0;

            if (data_valid) begin
                case (state)

                    IDLE: begin
                        if (data_in == 8'hAA)
                            state <= ADDRESS;
                    end

                    ADDRESS: begin
                        address        <= data_in;
                        calculated_crc <= crc8(8'h00, data_in);
                        state          <= PAYLOAD;
                    end

                    PAYLOAD: begin
                        payload        <= data_in;
                        calculated_crc <= crc8(calculated_crc, data_in);
                        state          <= CRC_CHECK;
                    end

                    CRC_CHECK: begin
                        if (data_in == calculated_crc)
                            packet_valid <= 1'b1;
                        else
                            crc_error <= 1'b1;

                        state <= IDLE;
                    end

                    default: state <= IDLE;

                endcase
            end
        end
    end

endmodule
