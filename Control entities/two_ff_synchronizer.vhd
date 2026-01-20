library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
------------------------------------------------------------
entity two_ff_synchronizer is
  port (
    clk             : in std_logic;
    reset_n         : in std_logic;
    synch_in		: in std_logic;
	synch_out 		: out std_logic
  );
end entity two_ff_synchronizer;

architecture a_two_ff_synchronizer of two_ff_synchronizer is

	component dff is
	port (
		d 		: in std_logic;
		clk 	: in std_logic;
		reset_n : in std_logic;

		q 		: out std_logic
	);
	end component;

  	signal dff2_d : std_logic;
	signal dff1_q, dff2_q : std_logic;
  
begin
	
	dff1 : dff port map (
	d => synch_in,
	clk => clk,
	reset_n => reset_n,
	q => dff1_q
	);

	dff2 : dff port map (
	d => dff2_d,
	clk => clk,
	reset_n => reset_n,
	q => synch_out
	);

	dff2_d <= dff1_q;
	
end architecture a_two_ff_synchronizer;
