----------------------------------------------------------------------------------
-- Author: Trinh Quang Kien, BMKTVXL 2020
-- Module: TEMAC_CORE entity
-- Project: Artix-7 XC7A35T board demo
-- Begin Date: 10/18/2019 04:39:52 PM
-- Revision History Date Author Comments
--   29/11/20 manhdq changed the coding style
-- Purpose:
-- 
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VCOMPONENTS.all;
----------------------------------------------------------------------------------
-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
-- use IEEE.NUMERIC_STD.all;
-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
-- library UNISIM;
-- use UNISIM.VCOMPONENTS.all;
-- thiet ke chi su dung cho giao thuc RGMII
----------------------------------------------------------------------------------
entity TEMAC_WRAPPER is
	port(
		CLK125B              		: in  std_logic;                                -- Global CLK_125Mhz tuong ung voi gtx_clk
		CLK125B_D2N          		: in  std_logic;                                -- CLK_125Mhz with delay 2ns, tuong ung voi gtx_clk90
																					-- kiem tra neu trong mach tx_delay da 
																					-- delay 2ns thi gtx_clk90 se khong can delay 2ns nua (chi can delay 1 lan)
		-- Sync reset with CLK125B -----------------------------------------------                                             
		GLBL_RST_INTN        		: in  std_logic;                                -- Reset active 0, tuong ung voi glbl_rstn
		-- Sync reset with CLK125MHz ---------------------------------------------                                        
		VECTOR_RESETN        		: in  std_logic;                                -- Reset active 0
		-- Pinout for RGMII protocol ---------------------------------------------
		RGMII_TXD            		: out std_logic_vector( 3 downto 0);            -- tx data
		RGMII_TX_CTL         		: out std_logic;                                -- tx valid
		RGMII_TXC            		: out std_logic;                                -- tx clock
		RGMII_RXD            		: in  std_logic_vector( 3 downto 0);            -- rx data
		RGMII_RX_CTL         		: in  std_logic;                                -- rx valid
		RGMII_RXC            		: in  std_logic;                                -- rx clock
		-- AXIS interface --------------------------------------------------------
		-- Transmit side, sync with TX_MAC_ACLK ----------------------------------
		TX_MAC_ACLK          		: out std_logic;                                -- clock of tx_mac
	    TX_RESET             		: out std_logic;                                -- reset of tx_mac, active '1'
		TX_AXIS_MAC_TDATA    		: in  std_logic_vector( 7 downto 0);            -- data of tx_mac
		TX_AXIS_MAC_TVALID   		: in  std_logic;                                -- valid of tx_mac
		TX_AXIS_MAC_TLAST    		: in  std_logic;                                -- last of tx_mac
		TX_AXIS_MAC_TREADY   		: out std_logic;                                -- ready of tx_mac when tx ready to receive data
		TX_AXIS_MAC_TUSER    		: in  std_logic_vector( 0 downto 0);            -- allow MAC send an error to PHY
		-- Receive side, sync with RX_MAC_ACLK -----------------------------------
		RX_MAC_ACLK          		: out std_logic;                                -- clock of rx_mac
		RX_RESET             		: out std_logic;                                -- reset of rx_mac, active '1'
		RX_AXIS_MAC_TDATA    		: out std_logic_vector( 7 downto 0);            -- data of rx_mac
		RX_AXIS_MAC_TVALID   		: out std_logic;                                -- valid of rx_mac
		RX_AXIS_MAC_TLAST    		: out std_logic;                                -- last of rx_mac
		RX_AXIS_MAC_TUSER    		: out std_logic;                                -- frame error tuser = 1, assert with RX_AXIS_MAC_TLAST
		-- Connection status when connect with Phy -------------------------------
		LINK_STATUS          		: out std_logic;                                -- Link Status from the Temac
																					--  '0': Link down
																					--  '1': Link up
		CLOCK_SPEED          		: out std_logic_vector( 1 downto 0);            -- Link Speed from the Temac
																					--  "00": 10 Mbps
																					--  "01": 100 Mbps
																					--  "10": 1000 Mbps
	    SIM_MAC_SPEED        	    : in  std_logic_vector( 1 downto 0);            -- speed for simulation
		SIM_UPDATE_SPEED     	    : in  std_logic;                                -- update for simulation 
		SIMULATION           	    : in  std_logic                                --   '1' : simulation 
                                                                            	    --   '0' : implementation	
         );
    	
end TEMAC_WRAPPER;
----------------------------------------------------------------------------------
architecture behavioral of TEMAC_WRAPPER is
	------------------------------------------------------------------------------
	signal INBAND_CLOCK_SPEED       : 	   std_logic_vector( 1 downto 0);
	signal UPDATE_SPEED             : 	   std_logic ;
	signal MAC_SPEED                : 	   std_logic_vector( 1 downto 0);
	signal UPDATE_SPEED_SM          : 	   std_logic ;
	signal MAC_SPEED_SM             : 	   std_logic_vector( 1 downto 0);	
	-- configuration_vector interface --------------------------------------------
	signal RX_CONFIGURATION_VECTOR  : 	   std_logic_vector(79 downto 0);
	signal TX_CONFIGURATION_VECTOR  : 	   std_logic_vector(79 downto 0);
	------------------------------------------------------------------------------
	component TEMAC_CORE is
		port(
			GTX_CLK                 : in  std_logic;                                -- clk125M
			GTX_CLK90               : in  std_logic;                                -- clk125M delay 2ns, kiem tra neu trong mach tx_delay da 
			                                                                        -- delay 2ns thi gtx_clk90 se khong can delay 2ns nua (chi can delay 1 lan)
			GLBL_RSTN               : in  std_logic;                                -- active 0
			----------------------------------------------------------------------					     
			RX_MAC_ACLK             : out std_logic;
			RX_RESET                : out std_logic;
			RX_AXIS_MAC_TDATA       : out std_logic_vector( 7 downto 0);
			RX_AXIS_MAC_TVALID      : out std_logic;
			RX_AXIS_MAC_TLAST       : out std_logic;
			RX_AXIS_MAC_TUSER       : out std_logic;
			----------------------------------------------------------------------					     
			TX_MAC_ACLK             : out std_logic;
			TX_RESET                : out std_logic;
			TX_AXIS_MAC_TDATA       : in  std_logic_vector( 7 downto 0);
			TX_AXIS_MAC_TVALID      : in  std_logic;
			TX_AXIS_MAC_TLAST       : in  std_logic;
			TX_AXIS_MAC_TUSER       : in  std_logic_vector( 0 downto 0);
			TX_AXIS_MAC_TREADY      : out std_logic;
			----------------------------------------------------------------------					     
			RGMII_TXD               : out std_logic_vector( 3 downto 0);
			RGMII_TX_CTL            : out std_logic;
			RGMII_TXC               : out std_logic;
			RGMII_RXD               : in  std_logic_vector( 3 downto 0);
			RGMII_RX_CTL            : in  std_logic;
			RGMII_RXC               : in  std_logic;
			INBAND_LINK_STATUS      : out std_logic;
			INBAND_CLOCK_SPEED      : out std_logic_vector( 1 downto 0);
			----------------------------------------------------------------------					 
			RX_CONFIGURATION_VECTOR : in  std_logic_vector(79 downto 0);
			TX_CONFIGURATION_VECTOR : in  std_logic_vector(79 downto 0)		  
		);
	end component;
	------------------------------------------------------------------------------
	component TEMAC_config_vector_sm is
		port(
			GTX_CLK                 : in  std_logic;
			GTX_RESETN              : in  std_logic;			
			MAC_SPEED               : in  std_logic_vector( 1 downto 0);
			UPDATE_SPEED            : in  std_logic;			
			RX_CONFIGURATION_VECTOR : out std_logic_vector(79 downto 0);
			TX_CONFIGURATION_VECTOR : out std_logic_vector(79 downto 0)
		);
	end component;
	------------------------------------------------------------------------------
	component AUTO_SPEED is
		port(
			CLK                     : in  std_logic; 					            -- clock nay dong bo voi clk cua module configuration vector
			RESETN                  : in  std_logic; 					            -- reset active 0
			INBAND_CLOCK_SPEED      : in  std_logic_vector( 1 downto 0);            -- clk speed tu IP_core Temac
			MAC_SPEED               : out std_logic_vector( 1 downto 0);            -- noi voi mac_speed cua axi_lite
			UPDATE_SPEED            : out std_logic 					            -- noi voi update_speed cua axi_lite
		);   
	end component;                  					    
----------------------------------------------------------------------------------
BEGIN	
	IP_CORE: TEMAC_CORE 
	port map(
		GTX_CLK                    => CLK125B,
		GTX_CLK90                  => CLK125B_D2N,                                  -- clk125M delay 2ns, kiem tra neu trong mach tx_delay da 
									 		                                        -- delay 2ns thi gtx_clk90 se khong can delay 2ns nua (chi can delay 1 lan)
		GLBL_RSTN                  => GLBL_RST_INTN,                                -- active 0
		--------------------------------------------------------------------------						    
		RX_MAC_ACLK                => RX_MAC_ACLK,       
		RX_RESET                   => RX_RESET,      
		RX_AXIS_MAC_TDATA          => RX_AXIS_MAC_TDATA, 
		RX_AXIS_MAC_TVALID         => RX_AXIS_MAC_TVALID,
		RX_AXIS_MAC_TLAST          => RX_AXIS_MAC_TLAST, 
		RX_AXIS_MAC_TUSER          => RX_AXIS_MAC_TUSER, 
		--------------------------------------------------------------------------						    
		TX_MAC_ACLK                => TX_MAC_ACLK,        
		TX_RESET                   => TX_RESET,       
		TX_AXIS_MAC_TDATA          => TX_AXIS_MAC_TDATA,  
		TX_AXIS_MAC_TVALID         => TX_AXIS_MAC_TVALID, 
		TX_AXIS_MAC_TLAST          => TX_AXIS_MAC_TLAST,  
		TX_AXIS_MAC_TUSER          => TX_AXIS_MAC_TUSER,  
		TX_AXIS_MAC_TREADY         => TX_AXIS_MAC_TREADY, 
		--------------------------------------------------------------------------						    
		RGMII_TXD                  => RGMII_TXD,    
		RGMII_TX_CTL               => RGMII_TX_CTL, 
		RGMII_TXC                  => RGMII_TXC,    
		RGMII_RXD                  => RGMII_RXD,    
		RGMII_RX_CTL               => RGMII_RX_CTL, 
		RGMII_RXC                  => RGMII_RXC,    
		INBAND_LINK_STATUS         => LINK_STATUS,       
		INBAND_CLOCK_SPEED         => INBAND_CLOCK_SPEED,
		--------------------------------------------------------------------------						    
		RX_CONFIGURATION_VECTOR    => RX_CONFIGURATION_VECTOR,
		TX_CONFIGURATION_VECTOR    => TX_CONFIGURATION_VECTOR      
	);
	------------------------------------------------------------------------------
	config_vector_controller: TEMAC_config_vector_sm
	port map(       
		gtx_clk                    => CLK125B,
		gtx_resetn                 => VECTOR_RESETN,	
		mac_speed                  => MAC_SPEED_SM,
		update_speed               => UPDATE_SPEED_SM,	
		rx_configuration_vector    => RX_CONFIGURATION_VECTOR,
		tx_configuration_vector    => TX_CONFIGURATION_VECTOR
	);
    ------------------------------------------------------------------------------
	CREAT_SPEED: AUTO_SPEED
	port map(
		CLK                        => CLK125B,
		RESETN                     => GLBL_RST_INTN,
		INBAND_CLOCK_SPEED         => INBAND_CLOCK_SPEED,
		MAC_SPEED                  => MAC_SPEED,
		UPDATE_SPEED               => UPDATE_SPEED
	);
	------------------------------------------------------------------------------
	CLOCK_SPEED     <= INBAND_CLOCK_SPEED;	
	MAC_SPEED_SM    <= MAC_SPEED    when (SIMULATION = '0') else SIM_MAC_SPEED;
	UPDATE_SPEED_SM <= UPDATE_SPEED when (SIMULATION = '0') else SIM_UPDATE_SPEED;
	
END behavioral;
----------------------------------------------------------------------------------
