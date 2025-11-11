architecture moore of axi4_lite_slave is

  constant WTSRB_WIDTH : positive := DATA_WIDTH/8;

  constant NB_REG    : positive := 32;
  constant NB_REG_RW : positive := 16;

  type reg_rw_t is array (0 to NB_REG_RW-1)    of std_logic_vector (DATA_WIDTH-1 downto 0);
  type reg_ro_t is array (NB_REG_RW to NB_REG) of std_logic_vector (DATA_WIDTH-1 downto 0);
  type reg_t    is array (0 to NB_REG-1)       of std_logic_vector (DATA_WIDTH-1 downto 0);

  type rd_state_t is (RD_IDLE, RD_READ);
  type wr_state_t is (WR_IDLE, WR_WRITE, WR_RESP);

  signal regs_rw : reg_rw_t;
  signal regs_ro : reg_ro_t;
  signal regs    : reg_t;

  signal wr_current_state : wr_state_t;
  signal wr_next_state    : wr_state_t;

  signal wr_error : std_logic;

  signal wr_index : unsigned (4 downto 0);

  signal rd_current_state : rd_state_t;
  signal rd_next_state    : rd_state_t;

  signal rd_index : unsigned (4 downto 0);

begin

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
    -- default outputs
    awready <= '0';
    wready  <= '0';
    bvalid  <= '0';
    bresp   <= "00";
    case wr_current_state is
      when WR_WRITE =>
        awready <= '1';
        wready  <= '1';
      when WR_RESP =>
        bresp(1) <= wr_error;
        bvalid  <= '1';
      when others =>
        null;
    end case;
  end process wr_output_comb;

  wr_index <= resize(shift_right(unsigned(awaddr), 2), wr_index'length);

  wr: process(aclk, aresetn)
  begin
    if aresetn = '0' then
      wr_error <= '0';
      for i in 0 to NB_REG_RW-1 loop
        regs_rw(i) <= (others => '0');
      end loop;
    elsif rising_edge(aclk) then
      if awvalid = '1' and wvalid = '1' then
        if wr_index > NB_REG_RW-1 then
          wr_error <= '1';
        else
          wr_error <= '0';
          for i in 0 to WTSRB_WIDTH-1 loop
            if wstrb(i) = '1' then
              regs_rw(to_integer(wr_index))(8*i+7 downto 8*i) <= wdata(8*i+7 downto 8*i);
            end if;
          end loop;
        end if;
      end if;
    end if;
  end process wr;

  rd_state_seq: process(aclk, aresetn)
  begin
    if aresetn = '0' then
      rd_current_state <= RD_IDLE;
    elsif rising_edge(aclk) then
      rd_current_state <= rd_next_state;
    end if;
  end process rd_state_seq;

  rd_state_comb: process(all)
  begin
    rd_next_state <= rd_current_state;
    case rd_current_state is
      when RD_IDLE =>
        if arvalid = '1' then
          rd_next_state <= RD_READ;
        end if;
      when RD_READ =>
        if rready = '1' then
          rd_next_state <= RD_IDLE;
        end if;
      when others =>
        rd_next_state <= RD_IDLE;
    end case;
  end process rd_state_comb;

  rd_output_comb: process(all)
  begin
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
          rdata <= regs(to_integer(rd_index));
        else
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
        rd_index <= resize(shift_right(unsigned(araddr), 2), rd_index'length);
      end if;
    end if;
  end process get_rd_index;

  map_regs: for i in 0 to NB_REG-1 generate
    map_regs_rw: if i < NB_REG_RW generate
      regs(i) <= regs_rw(i);
    end generate map_regs_rw;
    map_regs_ro: if i >= NB_REG_RW generate
      regs(i) <= regs_ro(i);
    end generate map_regs_ro;
  end generate map_regs;

  -- user logic for READ ONLY registers
  gen_user_logic: for i in NB_REG_RW to NB_REG-1 generate
    regs_ro(i) <= std_logic_vector(to_unsigned(i, regs_ro(i)'length));
  end generate;

end architecture moore;