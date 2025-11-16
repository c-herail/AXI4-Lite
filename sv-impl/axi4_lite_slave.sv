/*******************************************************************************
 * module name : axi4_lite_slave
 * version     : 1.0
 *
 * description : configurable internal architecture of axi4_lite_slave
 *    - NB_REG is used to defined how many registers are implemented independently
 *      of their types, it is not mandatory to be a power of two
 *    - NB_REG_RW is used to defined how many registers among NB_REG are read-write
 *      hence 0 <= NB_REG_RW <= NB_REG, the rest of registers if any are read-only
 * note :
 *    - it is possible to both read and write at the same time however there is no
 *      protection if the same register is read and write at the same time
 *    - arprot and awprot are not implemented
 *    - some modifications are needed if there is only one register
 *
 * reference : ARM IHI 0022E (ID033013) "AMBA AXI and ACE Protocol Specification"
 ******************************************************************************/

module axi4_lite_slave #(
    DATA_WIDTH    = 32,
    ADDRESS_WIDTH = 32
) (
    input  logic                     aclk,
    input  logic                     aresetn,
    input  logic [ADDRESS_WIDTH-1:0] araddr,
    input  logic                     arvalid,
    output logic                     arready,
    input  logic [2:0]               arprot,
    output logic [DATA_WIDTH-1:0]    rdata,
    output logic                     rvalid,
    input  logic                     rready,
    output logic [1:0]               rresp,
    input  logic [ADDRESS_WIDTH-1:0] awaddr,
    input  logic                     awvalid,
    output logic                     awready,
    input  logic [2:0]               awprot,
    input  logic [DATA_WIDTH-1:0]    wdata,
    input  logic [DATA_WIDTH/8-1:0]  wstrb,
    input  logic                     wvalid,
    output logic                     wready,
    output logic                     bvalid,
    input  logic                     bready,
    output logic [1:0]               bresp );

    localparam integer WTSRB_WIDTH = DATA_WIDTH/8;

    localparam integer NB_REG = 32;
    localparam integer NB_REG_RW = 16;

    localparam integer N = $clog2(NB_REG);

    typedef enum {RD_RESET, RD_IDLE, RD_READ} rd_state_t;
    typedef enum {WR_IDLE, WR_WRITE, WR_RESP} wr_state_t;

    /***************************************************************************
     * registers definition
     **************************************************************************/
    logic [31:0] regs_rw [0:NB_REG_RW-1];      // read-write registers
    logic [31:0] regs_ro [NB_REG_RW:NB_REG-1]; // read-only registers
    logic [31:0] regs    [0:NB_REG-1];         // all registers (read-write + read-only)

    /***************************************************************************
     * write operation signals
     **************************************************************************/
    wr_state_t wr_current_state;
    wr_state_t wr_next_state;

    logic wr_error;

    logic [N-1:0] wr_index;

    /***************************************************************************
     * read operation signals
     **************************************************************************/
    rd_state_t rd_current_state;
    rd_state_t rd_next_state;

    logic [N-1:0] rd_index;

    /***************************************************************************
     * write operations
     **************************************************************************/
    always @(posedge aclk, negedge aresetn) begin : wr_state_seq
        if (aresetn == 1'b0) begin
            wr_current_state <= WR_IDLE;
        end
        else begin
            wr_current_state <= wr_next_state;
        end
    end

    always_comb begin : wr_state_comb
        wr_next_state = wr_current_state;
        case (wr_current_state)
            WR_IDLE: begin
                if (awvalid & wvalid == 1'b1) begin
                    wr_next_state = WR_WRITE;
                end
            end
            WR_WRITE: begin
                wr_next_state = WR_RESP;
            end
            WR_RESP: begin
                if (bready == 1'b1) begin
                    wr_next_state = WR_IDLE;
                end
            end
        endcase
    end

    always_comb begin : wr_output_comb
        // default write outputs
        awready = 1'b0;
        wready  = 1'b0;
        bvalid  = 1'b0;
        bresp   = 2'b0;
        case (wr_current_state)
            WR_WRITE: begin
                awready = 1'b1;
                wready  = 1'b1;
            end
            WR_RESP: begin
                // if wr_error = 1 SLVERROR is returned else OKAY is returned
                bresp = {wr_error, 1'b0};
                bvalid = 1'b1;
            end
        endcase
    end

    always_comb begin : get_wr_index
        wr_index = awaddr >> 2;
    end

    always_ff @(posedge aclk, negedge aresetn) begin : wr
        if (aresetn == 1'b0) begin
            wr_error <= 1'b0;
            for (int i = 0; i < NB_REG_RW; i++) begin
                // reset read-write registers to default values
                regs_rw[i] <= '0;
            end
        end
        else begin
            if (awvalid & wvalid == 1'b1) begin
                if (wr_index > NB_REG_RW-1) begin
                    // error if user try to write in a read-only register
                    wr_error <= 1'b1;
                end
                else begin
                    // no error
                    wr_error <= 1'b0;
                    for (int i = 0; i < WTSRB_WIDTH; i++) begin
                        regs_rw[wr_index][(i*8) +: 8] <= wdata[(i*8) +: 8];
                    end
                end
            end
        end
    end

    /***************************************************************************
     * read operations
     **************************************************************************/
    always_ff @(posedge aclk, negedge aresetn) begin : rd_state_seq
        if (aresetn == 1'b0) begin
            rd_current_state <= RD_RESET;
        end
        else begin
            rd_current_state <= rd_next_state;
        end
    end

    always_comb begin : rd_state_comb
        rd_next_state = rd_current_state;
        case (rd_current_state)
            RD_RESET: begin
                rd_next_state = RD_IDLE;
            end
            RD_IDLE: begin
                if (arvalid == 1'b1) begin
                    rd_next_state = RD_READ;
                end
            end
            RD_READ: begin
                if (rready == 1'b1) begin
                    rd_next_state = RD_IDLE;
                end
            end
            default: begin
                rd_next_state = RD_RESET;
            end
        endcase
    end

    always_comb begin : rd_output_comb
        // default read outputs
        arready = 1'b0;
        rvalid  = 1'b0;
        rresp   = 2'b0;
        rdata   = '0;
        case (rd_current_state)
            RD_IDLE: begin
                arready = 1'b1;
            end
            RD_READ: begin
                rvalid = 1'b1;
                if (rd_index < NB_REG) begin
                    // valid data is returned
                    rdata = regs[rd_index];
                end
                else begin
                    // SLVERR response "10" is returned
                    rresp = 2'b10;
                end
            end
        endcase
    end

    always_ff @(posedge aclk, negedge aresetn) begin : get_rd_index
        if (aresetn == 1'b0) begin
            rd_index <= '0;
        end
        else begin
            if (arvalid == 1'b1) begin
                rd_index <= araddr >> 2;
            end
        end
    end

    /***************************************************************************
     * registers mapping
     **************************************************************************/
    always_comb begin : map_regs
        for (int i = 0; i < NB_REG_RW; i++) begin
            regs[i] = regs_rw[i];
        end
        for (int i = NB_REG_RW; i < NB_REG; i++) begin
            regs[i] = regs_ro[i];
        end
    end

    /***************************************************************************
     * user logic for read-only registers
     **************************************************************************/

    always_comb begin : user_logic
        for (int i = NB_REG_RW; i < NB_REG; i++) begin
            regs_ro[i] = i;
        end
    end

endmodule : axi4_lite_slave