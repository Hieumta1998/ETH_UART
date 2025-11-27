-----------------------------------------------------------------------
-- Author: Trinh Quang Kien, BMKTVXL 2020
-- Module: TEMAC_CORE entity
-- Project: Artix-7 XC7A35T board demo
-- Begin Date: 10/18/2019 04:13:02 PM
-- Revision History Date Author Comments
--   29/11/20 manhdq changed the coding style
-- Purpose:
-- 
-----------------------------------------------------------------------
-----------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.all;
use IEEE.STD_LOGIC_UNSIGNED.all;
library UNISIM;
use UNISIM.VCOMPONENTS.all;
-----------------------------------------------------------------------
-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
-- use IEEE.NUMERIC_STD.all;
-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
-- library UNISIM;
-- use UNISIM.VCOMPONENTS.all;
-----------------------------------------------------------------------
entity TEMAC_CORE is
	port(
		GTX_CLK                    : in  std_logic;                      -- clk125M
		GTX_CLK90                  : in  std_logic;                      -- clk125M delay 2ns, kiem tra neu trong mach tx_delay da 
								    	                                 -- delay 2ns thi gtx_clk90 se khong can delay 2ns nua (chi can delay 1 lan)
		GLBL_RSTN                  : in  std_logic;                      -- active 0
		---------------------------------------------------------------
		RX_MAC_ACLK                : out std_logic;
		RX_RESET                   : out std_logic;
		RX_AXIS_MAC_TDATA          : out std_logic_vector(7  downto 0);
		RX_AXIS_MAC_TVALID         : out std_logic;
		RX_AXIS_MAC_TLAST          : out std_logic;
		RX_AXIS_MAC_TUSER          : out std_logic;
		---------------------------------------------------------------
		TX_MAC_ACLK                : out std_logic;
		TX_RESET                   : out std_logic;
		TX_AXIS_MAC_TDATA          : in  std_logic_vector(7  downto 0);
		TX_AXIS_MAC_TVALID         : in  std_logic;
		TX_AXIS_MAC_TLAST          : in  std_logic;
		TX_AXIS_MAC_TUSER          : in  std_logic_vector(0  downto 0);
		TX_AXIS_MAC_TREADY         : out std_logic;
		---------------------------------------------------------------
		RGMII_TXD                  : out std_logic_vector(3  downto 0);
		RGMII_TX_CTL               : out std_logic;
		RGMII_TXC                  : out std_logic;
		RGMII_RXD                  : in  std_logic_vector(3  downto 0);
		RGMII_RX_CTL               : in  std_logic;
		RGMII_RXC                  : in  std_logic;
		INBAND_LINK_STATUS         : out std_logic;
		INBAND_CLOCK_SPEED         : out std_logic_vector(1  downto 0);
		---------------------------------------------------------------
		RX_CONFIGURATION_VECTOR    : in  std_logic_vector(79 downto 0);
		TX_CONFIGURATION_VECTOR    : in  std_logic_vector(79 downto 0)      
	);
end TEMAC_CORE;
-----------------------------------------------------------------------
architecture behavioral of TEMAC_CORE is
	component TEMAC_IP
		port(
			GTX_CLK                : IN  STD_LOGIC;
			GTX_CLK90              : IN  STD_LOGIC;
			-----------------------------------------------------------
			GLBL_RSTN              : IN  STD_LOGIC;
			-----------------------------------------------------------
			RX_AXI_RSTN            : IN  STD_LOGIC;
			TX_AXI_RSTN            : IN  STD_LOGIC;
			RX_STATISTICS_VECTOR   : OUT STD_LOGIC_VECTOR(27 DOWNTO 0);
			RX_STATISTICS_VALID    : OUT STD_LOGIC;
			RX_MAC_ACLK            : OUT STD_LOGIC;
			RX_RESET               : OUT STD_LOGIC;
			RX_ENABLE              : OUT STD_LOGIC;
			RX_AXIS_MAC_TDATA      : OUT STD_LOGIC_VECTOR(7  DOWNTO 0);
			RX_AXIS_MAC_TVALID     : OUT STD_LOGIC;
			RX_AXIS_MAC_TLAST      : OUT STD_LOGIC;
			RX_AXIS_MAC_TUSER      : OUT STD_LOGIC;
			-----------------------------------------------------------
			TX_IFG_DELAY           : IN  STD_LOGIC_VECTOR (7 DOWNTO 0);
			TX_STATISTICS_VECTOR   : OUT STD_LOGIC_VECTOR(31 DOWNTO 0);
			TX_STATISTICS_VALID    : OUT STD_LOGIC;
			TX_MAC_ACLK            : OUT STD_LOGIC;
			TX_RESET               : OUT STD_LOGIC;
			TX_ENABLE              : OUT STD_LOGIC;
			TX_AXIS_MAC_TDATA      : IN  STD_LOGIC_VECTOR(7  DOWNTO 0);
			TX_AXIS_MAC_TVALID     : IN  STD_LOGIC;
			TX_AXIS_MAC_TLAST      : IN  STD_LOGIC;
			TX_AXIS_MAC_TUSER      : IN  STD_LOGIC_VECTOR(0  DOWNTO 0);
			TX_AXIS_MAC_TREADY     : OUT STD_LOGIC;
			-----------------------------------------------------------
			PAUSE_REQ              : IN  STD_LOGIC;
			PAUSE_VAL              : IN  STD_LOGIC_VECTOR(15 DOWNTO 0);
			-----------------------------------------------------------
			SPEEDIS100             : OUT STD_LOGIC;
			SPEEDIS10100           : OUT STD_LOGIC;
			-----------------------------------------------------------
			RGMII_TXD              : OUT STD_LOGIC_VECTOR(3  DOWNTO 0);
			RGMII_TX_CTL           : OUT STD_LOGIC;
			RGMII_TXC              : OUT STD_LOGIC;
			RGMII_RXD              : IN  STD_LOGIC_VECTOR(3  DOWNTO 0);
			RGMII_RX_CTL           : IN  STD_LOGIC;
			RGMII_RXC              : IN  STD_LOGIC;
			-----------------------------------------------------------
			INBAND_LINK_STATUS     : OUT STD_LOGIC;
			INBAND_CLOCK_SPEED     : OUT STD_LOGIC_VECTOR(1  DOWNTO 0);
			INBAND_DUPLEX_STATUS   : OUT STD_LOGIC;
			RX_CONFIGURATION_VECTOR: IN  STD_LOGIC_VECTOR(79 DOWNTO 0);
			-----------------------------------------------------------
			TX_CONFIGURATION_VECTOR: IN  STD_LOGIC_VECTOR(79 DOWNTO 0)
		);
	end component;
-----------------------------------------------------------------------
BEGIN
	TEMAC: TEMAC_IP
	port map(
		GTX_CLK                   => GTX_CLK,
		GTX_CLK90                 => GTX_CLK90,
		GLBL_RSTN                 => GLBL_RSTN,
		RX_AXI_RSTN               => '1',
		TX_AXI_RSTN               => '1',
		RX_STATISTICS_VECTOR      => open,
		RX_STATISTICS_VALID       => open,
		RX_MAC_ACLK               => RX_MAC_ACLK,
		RX_RESET                  => RX_RESET,
		RX_ENABLE                 => open,
		RX_AXIS_MAC_TDATA         => RX_AXIS_MAC_TDATA,
		RX_AXIS_MAC_TVALID        => RX_AXIS_MAC_TVALID,
		RX_AXIS_MAC_TLAST         => RX_AXIS_MAC_TLAST,
		RX_AXIS_MAC_TUSER         => RX_AXIS_MAC_TUSER,
		TX_IFG_DELAY              => (others => '0'),
		TX_STATISTICS_VECTOR      => open,
		TX_STATISTICS_VALID       => open,
		TX_MAC_ACLK               => TX_MAC_ACLK,
		TX_RESET                  => TX_RESET,
		TX_ENABLE                 => open,
		TX_AXIS_MAC_TDATA         => TX_AXIS_MAC_TDATA,
		TX_AXIS_MAC_TVALID        => TX_AXIS_MAC_TVALID,
		TX_AXIS_MAC_TLAST         => TX_AXIS_MAC_TLAST,
		TX_AXIS_MAC_TUSER         => TX_AXIS_MAC_TUSER,
		TX_AXIS_MAC_TREADY        => TX_AXIS_MAC_TREADY,
		PAUSE_REQ                 => '0',
		PAUSE_VAL                 => (others => '0'),
		SPEEDIS100                => open,
		SPEEDIS10100              => open,
		RGMII_TXD                 => RGMII_TXD,
		RGMII_TX_CTL              => RGMII_TX_CTL,
		RGMII_TXC                 => RGMII_TXC,
		RGMII_RXD                 => RGMII_RXD,
		RGMII_RX_CTL              => RGMII_RX_CTL,
		RGMII_RXC                 => RGMII_RXC,
		INBAND_LINK_STATUS        => INBAND_LINK_STATUS,
		INBAND_CLOCK_SPEED        => INBAND_CLOCK_SPEED,
		INBAND_DUPLEX_STATUS      => open,
		RX_CONFIGURATION_VECTOR   => RX_CONFIGURATION_VECTOR,
		TX_CONFIGURATION_VECTOR   => TX_CONFIGURATION_VECTOR
	);
END behavioral;
-----------------------------------------------------------------------
-----------------------------------------------------------------------
