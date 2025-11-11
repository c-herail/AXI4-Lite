library ieee;
    use ieee.std_logic_1164.all;
    use ieee.numeric_std.all;

entity axi4_lite_slave is
  generic (
    DATA_WIDTH    : positive := 32;
    ADDRESS_WIDTH : positive := 32
  );
  port (
    aclk    : in  std_logic;
    aresetn : in  std_logic;
    araddr  : in  std_logic_vector (ADDRESS_WIDTH-1 downto 0);
    arvalid : in  std_logic;
    arready : out std_logic;
    arprot  : in  std_logic_vector (2 downto 0);
    rdata   : out std_logic_vector (DATA_WIDTH-1 downto 0);
    rvalid  : out std_logic;
    rready  : in  std_logic;
    rresp   : out std_logic_vector (1 downto 0);
    awaddr  : in  std_logic_vector (ADDRESS_WIDTH-1 downto 0);
    awvalid : in  std_logic;
    awready : out std_logic;
    awprot  : in  std_logic_vector (2 downto 0);
    wdata   : in  std_logic_vector (DATA_WIDTH-1 downto 0);
    wstrb   : in  std_logic_vector (DATA_WIDTH/8-1 downto 0);
    wvalid  : in  std_logic;
    wready  : out std_logic;
    bvalid  : out std_logic;
    bready  : in  std_logic;
    bresp   : out std_logic_vector (1 downto 0)
  );
end entity axi4_lite_slave;