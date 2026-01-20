library ieee;
use ieee.std_logic_1164.all;

entity dff is
port (
	d 		: in std_logic;
	clk 	: in std_logic;
	reset_n : in std_logic;

	q 		: out std_logic
);
end dff;

architecture a_dff of dff is
begin
	process (clk, reset_n)
	begin
		if (reset_n = '0') then
			q <= '0';
		elsif (clk'event and clk = '1') then
			q <= d;
		end if;
	end process;
end a_dff;