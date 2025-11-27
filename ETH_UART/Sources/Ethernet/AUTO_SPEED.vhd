-------------------------------------------------------------------
-- Author: Trinh Quang Kien, BMKTVXL 2020
-- Module: RESET_TEMAC_cfg_vector entity
-- Project: Artix-7 XC7A35T board demo
-- Begin Date: 08/13/2019 09:00:54 AM
-- Revision History Date Author Comments
--   29/11/20 manhdq changed the coding style
-- Purpose:
-- 
------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.all;
------------------------------------------------------------------
-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
-- use IEEE.NUMERIC_STD.all;
-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
-- library UNISIM;
-- use UNISIM.VCOMPONENTS.all;
-----------------------------------------------------------------
entity AUTO_SPEED is
	port(
		CLK                : in  std_logic;                    -- clock nay dong bo voi clk cua module axi_lite
		RESETN             : in  std_logic;                    -- reset active 0
		INBAND_CLOCK_SPEED : in  std_logic_vector(1 downto 0); -- clk speed tu IP_core Temac
		MAC_SPEED          : out std_logic_vector(1 downto 0); -- noi voi mac_speed cua axi_lite
		UPDATE_SPEED       : out std_logic                     -- noi voi update_speed cua axi_lite
	);
end AUTO_SPEED;
----------------------------------------------------------------
architecture behavioral of AUTO_SPEED is
    constant COUNTER_LIMIT         : integer:= 25_000_000;
	signal INBAND_CLOCK_SPEED_cross: std_logic_vector(1 downto 0);
	signal INBAND_CLOCK_SPEED_d    : std_logic_vector(1 downto 0);
	signal SPEED                   : std_logic_vector(1 downto 0);
    signal STATE                   : std_logic:= '0';
    signal CNT                     : integer range 0 to COUNTER_LIMIT:= 0;
---------------------------------------------------------------
BEGIN             
	pro_update: process(CLK)
	begin
		if rising_edge(CLK) then
			if RESETN = '0' then
				UPDATE_SPEED <= '0';
				STATE        <= '0';
				CNT          <=  0;
			else
				case STATE is 
					---------------------------------------------
					when '0' => 
						INBAND_CLOCK_SPEED_cross <= INBAND_CLOCK_SPEED;
						INBAND_CLOCK_SPEED_d     <= INBAND_CLOCK_SPEED_cross;
						SPEED                    <= INBAND_CLOCK_SPEED_d;
						if SPEED /= INBAND_CLOCK_SPEED_d then
							UPDATE_SPEED         <= '1';
							MAC_SPEED            <= INBAND_CLOCK_SPEED_d;
							STATE                <= '1';
						else
							UPDATE_SPEED         <= '0';
							STATE                <= '0';
						end if;
					-----------------------------------------------
					when '1' => 
							UPDATE_SPEED         <= '0';
						if CNT = COUNTER_LIMIT then
							CNT                  <=  0;
							STATE                <= '0';
						else
							STATE                <= '1'; 
							CNT                  <= CNT + 1;
						end if;  
					when others => 
							STATE                <= '0';
					----------------------------------------------
				end case;
			end if;
		end if;  
	end process;
END behavioral;
------------------------------------------------------------------
