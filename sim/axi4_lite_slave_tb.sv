`timescale 1ns/1ps

// uncomment to enable debug logs
//`define VERBOSE

`ifdef VERBOSE
    `define LOG(X) $display("%s", $sformatf X)
`else
    `define LOG(X)
`endif

module axi4_lite_slave_tb ();

    localparam logic [1:0] OKAY = 2'b0;
    localparam logic [1:0] SLVERR = 2'b10;

    // tb variables
    localparam integer NB_REG = 32;
    localparam integer NB_REG_RW = 16;

    logic [31:0] wr_addr = '0;
    logic [31:0] actual_wr_data = '0;
    logic [31:0] rd_addr = '0;
    logic [31:0] expected_data [32];

    initial begin : init_expected_data
        for (int i = 0; i < NB_REG; i++) begin
            if (i < NB_REG_RW)
                expected_data[i] = '0;
            else
                expected_data[i] = i;
        end
    end

    // DUT signals
    logic        aclk;
    logic        aresetn;
    logic [31:0] araddr;
    logic        arvalid;
    logic        arready;
    logic [2:0]  arprot;
    logic [31:0] rdata;
    logic        rvalid;
    logic        rready;
    logic [1:0]  rresp;
    logic [31:0] awaddr;
    logic        awvalid;
    logic        awready;
    logic [2:0]  awprot;
    logic [31:0] wdata;
    logic [3:0]  wstrb;
    logic        wvalid;
    logic        wready;
    logic        bvalid;
    logic        bready;
    logic [1:0]  bresp;

    axi4_lite_slave #(
        .DATA_WIDTH(32),
        .ADDRESS_WIDTH(32)
    ) DUT (
        .aclk   (aclk),
        .aresetn(aresetn),
        .araddr (araddr),
        .arvalid(arvalid),
        .arready(arready),
        .arprot (arprot),
        .rdata  (rdata),
        .rvalid (rvalid),
        .rready (rready),
        .rresp  (rresp),
        .awaddr (awaddr),
        .awvalid(awvalid),
        .awready(awready),
        .awprot (awprot),
        .wdata  (wdata),
        .wstrb  (wstrb),
        .wvalid (wvalid),
        .wready (wready),
        .bvalid (bvalid),
        .bready (bready),
        .bresp  (bresp)
    );

    function int index_to_byte_addr(int index);
        return 4*index;
    endfunction

    function int byte_addr_to_index(logic [31:0] byte_addr);
        return int'(byte_addr >> 2);
    endfunction

    task perform_reset;
        aresetn = 1'b0;
        awaddr  = '0;
        awprot  = 3'b0;
        awvalid = 1'b0;
        wdata   = '0;
        wstrb   = 4'b0;
        wvalid  = 1'b0;
        bready  = 1'b0;
        araddr  = '0;
        arprot  = 3'b0;
        arvalid = 1'b0;
        rready  = 1'b0;
        @(posedge aclk);
        @(posedge aclk);
        aresetn = 1'b1;
    endtask

    task write(int index, logic [31:0] value, logic [3:0] mask = 4'b1111);
        fork
            begin
                awaddr  = index_to_byte_addr(index);
                awvalid = 1'b1;
                do begin
                    @(posedge aclk);
                end while (awready != 1'b1);
                awaddr  = '0;
                awvalid = 1'b0;
            end
            begin
                wdata   = value;
                wstrb   = mask;
                wvalid  = 1'b1;
                do begin
                    @(posedge aclk);
                end while (wready != 1'b1);
                wdata   = '0;
                wstrb   = 4'b0;
                wvalid  = 1'b0;
            end
        join
        bready  = 1'b1;
        do begin
            @(posedge aclk);
        end while (bvalid != 1'b1);
        bready = 1'b0;
    endtask

    task read(int index);
        araddr = index_to_byte_addr(index);
        arvalid = 1'b1;
        do begin
            @(posedge aclk);
        end while (arready != 1'b1);
        araddr = '0;
        arvalid = 1'b0;
        rready = 1'b1;
        do begin
            @(posedge aclk);
        end while (rvalid != 1'b1);
        rready = 1'b0;
    endtask

    initial begin : gen_clk
        aclk = 1'b0;
        forever #10 aclk = ~aclk;
    end

    initial begin : main
        perform_reset();
        fork
            begin
                for (int i = 0; i < 32; i++) begin
                    write(i, i);
                end
            end
            begin
                for (int i = 16; i < 32; i++) begin
                    read(i);
                end
                for (int i = 0; i < 16; i++) begin
                    read(i);
                end
            end
        join
    end

    initial begin : check_transaction
        forever begin
            @(posedge aclk);
            #1;
            if (arvalid & arready == 1'b1) begin
                rd_addr = araddr;
                `LOG(("AR channel : address is %h", araddr));
            end
            if (rvalid & rready == 1'b1) begin
                assert(rdata == expected_data[byte_addr_to_index(rd_addr)]);
                if (byte_addr_to_index(rd_addr) >= NB_REG)
                    assert(rresp == SLVERR);
                else
                    assert(rresp == OKAY);
                `LOG(("R channel : data is %h", rdata));
            end
            if (awvalid & awready == 1'b1) begin
                wr_addr = awaddr;
                `LOG(("AW channel : address is %h", awaddr));
            end
            if (wvalid & wready == 1'b1) begin
                expected_data[byte_addr_to_index(wr_addr)] = wdata & {{8{wstrb[3]}}, {8{wstrb[2]}}, {8{wstrb[1]}}, {8{wstrb[0]}}};
                `LOG(("W channel : data is %h, mask is %b", wdata, wstrb));
            end
            if (bvalid & bready == 1'b1) begin
                if (byte_addr_to_index(wr_addr) >= NB_REG_RW)
                    assert(bresp == SLVERR);
                else
                    assert(bresp == OKAY);
                `LOG(("B channel : handshake occured"));
            end
        end
    end

endmodule : axi4_lite_slave_tb