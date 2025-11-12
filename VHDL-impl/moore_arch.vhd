-- ================================================================================ --
-- module name : axi4_lite_slave                                                    --
-- version     : 1.0                                                                --
--                                                                                  --
-- description : configurable internal architecture of axi4_lite_slave              --
--    - NB_REG is used to defined how many registers are implemented independently  --
--      of their types, it is not mandatory to be a power of two                    --
--    - NB_REG_RW is used to defined how many registers among NB_REG are read-write --
--      hence 0 <= NB_REG_RW <= NB_REG, the rest of registers if any are read-only  --
-- note :                                                                           --
--    - it is possible to both read and write at the same time however there is no  --
--      protection if the same register is read and write at the same time          --
--    - arprot and awprot are not implemented                                       --
--    - some modifications are needed if there is only one register                 --
--                                                                                  --
-- reference   : ARM IHI 0022E (ID033013) "AMBA AXI and ACE Protocol Specification" --
-- ================================================================================ --

architecture moore of axi4_lite_slave is

  constant WTSRB_WIDTH : positive := DATA_WIDTH/8;

  constant NB_REG    : positive := 32;
  constant NB_REG_RW : natural  := 16;

  -- N = clog2(NB_REG), used for size of rd_index and wr_index
  constant N : natural := natural(ceil(log2(real(NB_REG))));

  type reg_rw_t is array (0 to NB_REG_RW-1)    of std_logic_vector (DATA_WIDTH-1 downto 0);
  type reg_ro_t is array (NB_REG_RW to NB_REG) of std_logic_vector (DATA_WIDTH-1 downto 0);
  type reg_t    is array (0 to NB_REG-1)       of std_logic_vector (DATA_WIDTH-1 downto 0);

  type rd_state_t is (RD_RESET, RD_IDLE, RD_READ);
  type wr_state_t is (WR_IDLE, WR_WRITE, WR_RESP);

  -----------------------------------------------------------------------------------
  -- registers definition
  -----------------------------------------------------------------------------------
  signal regs_rw : reg_rw_t; -- read-write registers
  signal regs_ro : reg_ro_t; -- read-only registers
  signal regs    : reg_t;    -- all registers (read-write + read-only)

  -----------------------------------------------------------------------------------
  -- write operation signals
  -----------------------------------------------------------------------------------
  signal wr_current_state : wr_state_t;
  signal wr_next_state    : wr_state_t;

  signal wr_error : std_logic;

  signal wr_index : unsigned (N-1 downto 0);

  -----------------------------------------------------------------------------------
  -- read operation signals
  -----------------------------------------------------------------------------------
  signal rd_current_state : rd_state_t;
  signal rd_next_state    : rd_state_t;

  signal rd_index : unsigned (N-1 downto 0);

begin

  -----------------------------------------------------------------------------------
  -- WRITE OPERATIONS
  -----------------------------------------------------------------------------------
  wr_state_seq: process(aclk, aresetn)
  begin
    if aresetn = '0' then
      wr_current_state <= WR_IDLE;
    elsif rising_edge(aclk) then
      wr_current_state <= wr_next_state;
    end if;
  end process wr_state_seq;

  wr_state_comb: process(all)
  begin
    wr_next_state <= wr_current_state;
    case wr_current_state is
      when WR_IDLE =>
        if awvalid ='1' and wvalid = '1' then
          wr_next_state <= WR_WRITE;
        end if;
      when WR_WRITE =>
          wr_next_state <= WR_RESP;
      when WR_RESP =>
        if bready = '1' then
          wr_next_state <= WR_IDLE;
        end if;
      when others =>
        wr_next_state <= WR_IDLE;
    end case;
  end process wr_state_comb;

  wr_output_comb: process(all)
  begin
    -- default write outputs
    awready <= '0';
    wready  <= '0';
    bvalid  <= '0';
    bresp   <= "00";
    case wr_current_state is
      when WR_WRITE =>
        awready <= '1';
        wready  <= '1';
      when WR_RESP =>
        -- if wr_error = 1 SLVERROR is returned else OKAY is returned
        bresp(1) <= wr_error;
        bvalid   <= '1';
      when others =>
        null;
    end case;
  end process wr_output_comb;

  -- index = addr >> 2
  wr_index <= resize(shift_right(unsigned(awaddr), 2), wr_index'length);

  wr: process(aclk, aresetn)
  begin
    if aresetn = '0' then
      wr_error <= '0';
      for i in 0 to NB_REG_RW-1 loop
        -- reset read-write registers to default values
        regs_rw(i) <= (others => '0');
      end loop;
    elsif rising_edge(aclk) then
      if awvalid = '1' and wvalid = '1' then
        if wr_index > NB_REG_RW-1 then
          -- error if user try to write in a read-only register
          wr_error <= '1';
        else
          -- no error
          wr_error <= '0';
          for i in 0 to WTSRB_WIDTH-1 loop
            if wstrb(i) = '1' then
              -- write valid strobes of data
              regs_rw(to_integer(wr_index))(8*i+7 downto 8*i) <= wdata(8*i+7 downto 8*i);
            end if;
          end loop;
        end if;
      end if;
    end if;
  end process wr;

  -----------------------------------------------------------------------------------
  -- READ OPERATIONS
  -----------------------------------------------------------------------------------
  rd_state_seq: process(aclk, aresetn)
  begin
    if aresetn = '0' then
      rd_current_state <= RD_RESET;
    elsif rising_edge(aclk) then
      rd_current_state <= rd_next_state;
    end if;
  end process rd_state_seq;

  rd_state_comb: process(all)
  begin
    rd_next_state <= rd_current_state;
    case rd_current_state is
      when RD_RESET =>
          rd_next_state <= RD_IDLE;
      when RD_IDLE =>
        if arvalid = '1' then
          rd_next_state <= RD_READ;
        end if;
      when RD_READ =>
        if rready = '1' then
          rd_next_state <= RD_IDLE;
        end if;
      when others =>
        rd_next_state <= RD_RESET;
    end case;
  end process rd_state_comb;

  rd_output_comb: process(all)
  begin
    -- default read outputs
    arready <= '0';
    rvalid  <= '0';
    rresp   <= "00";
    rdata   <= (others => '0');
    case rd_current_state is
      when RD_IDLE =>
        arready <= '1';
      when RD_READ =>
        rvalid <= '1';
        if rd_index < NB_REG then
          -- valid data is returned
          rdata <= regs(to_integer(rd_index));
        else
          -- SLVERR response "10" is returned
          rresp(1) <= '1';
        end if;
      when others =>
        null;
    end case;
  end process rd_output_comb;

  get_rd_index: process(aclk, aresetn)
  begin
    if aresetn = '0' then
      rd_index <= (others => '0');
    elsif rising_edge(aclk) then
      if arvalid = '1' then
        -- index = addr >> 2
        rd_index <= resize(shift_right(unsigned(araddr), 2), rd_index'length);
      end if;
    end if;
  end process get_rd_index;

  -----------------------------------------------------------------------------------
  -- REGISTERS MAPPING
  -----------------------------------------------------------------------------------
  map_regs: for i in 0 to NB_REG-1 generate
    map_regs_rw: if i < NB_REG_RW generate
      regs(i) <= regs_rw(i);
    end generate map_regs_rw;
    map_regs_ro: if i >= NB_REG_RW generate
      regs(i) <= regs_ro(i);
    end generate map_regs_ro;
  end generate map_regs;

  -----------------------------------------------------------------------------------
  -- USER LOGIC FOR READ-ONLY REGISTERS
  -----------------------------------------------------------------------------------

  gen_user_logic: for i in NB_REG_RW to NB_REG-1 generate
    regs_ro(i) <= std_logic_vector(to_unsigned(i, regs_ro(i)'length));
  end generate;

end architecture moore;