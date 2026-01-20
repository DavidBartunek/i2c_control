library ieee ;
	use ieee.std_logic_1164.all ;
	use ieee.numeric_std.all ;

entity I2C_RXhandler is
  port (
  	compare:			out std_logic_vector(7 downto 0);
  	data_output:		out std_logic_vector(7 downto 0);
  	dac_adress_out:		out std_logic_vector(6 downto 0);
  	reload:				out std_logic_vector(15 downto 0);
  	data_ready_compare:	out std_logic;
  	data_ready_reload:	out std_logic;
  	data_dac_ready:		out std_logic;
  	dac_adress_1:		in std_logic_vector(6 downto 0);
  	dac_adress_2:		in std_logic_vector(6 downto 0);
  	dac_adress_3:		in std_logic_vector(6 downto 0);
  	dac_adress_4:		in std_logic_vector(6 downto 0);
  	data_in:			in std_logic_vector(7 downto 0);
  	rx_rdy: 			in std_logic;
  	reset_n:			in std_logic;
	clock: 				in std_logic
  ) ;
end entity ; -- I2C_RXhandler

architecture arch of I2C_RXhandler is
TYPE State_type IS (rdy, cmp, rld_H, rld_L, dac_1, dac_2, dac_3, dac_4);  -- Define the states
	SIGNAL state : State_Type;    -- Create a signal that uses 
	signal reload_reg: std_logic_vector(15 downto 0);
	SIGNAL compare_reg: std_logic_vector(7 downto 0);
	signal dacvalue_1: std_logic_vector(7 downto 0);
	signal dacvalue_2: std_logic_vector(7 downto 0);
	signal dacvalue_3: std_logic_vector(7 downto 0);
	signal dacvalue_4: std_logic_vector(7 downto 0);

begin
main : process( reset_n,clock )
begin
if reset_n='0' then
	state<=rdy;
	reload_reg<=(others=>'0');
	compare_reg<=(others=>'0');
--	register_sel<="00";
elsif rising_edge(clock) and rx_rdy='1' then
	case( state ) is
	
		when rdy =>	
				
				case( data_in ) is
					when x"00" =>
						state<=cmp;
					when x"01" =>
						state<=rld_H;
					when x"02" =>
						state<=rld_L;
					when x"03"=> 
						state<=dac_1;
					when x"04" => 
						state<=dac_2;
					when x"05" =>
						state<=dac_3;
					when x"06" =>
						state<=dac_4;
					
					when x"10" =>
						data_output<=compare_reg;
					when x"11" =>
						data_output<=reload_reg(15 downto 8);
					when x"12" =>
						data_output<=reload_reg(7 downto 0);
					when x"13" =>
						data_output<=dacvalue_1;
					when x"14" =>
						data_output<=dacvalue_2;
					when x"15" =>
						data_output<=dacvalue_3;
					when x"16" =>
						data_output<=dacvalue_4;

				
					when others =>	null;
				
				end case ;
		when cmp =>
			compare_reg<=data_in;
			data_ready_compare<='1';
			state<=rdy;
		when rld_H=>
			reload_reg(15 downto 8)<=data_in;
			state<=rdy;	
		when rld_L=>	
			reload_reg(7 downto 0)<=data_in;
			data_ready_reload<='1';
			state<=rdy;
		when dac_1=>	
			dacvalue_1<=data_in;
			data_output<=data_in;
			dac_adress_out<=dac_adress_1;
			data_dac_ready<='1';
			state<=rdy;
		when dac_2=>	
			dacvalue_2<=data_in;
			data_output<=data_in;
			dac_adress_out<=dac_adress_2;
			data_dac_ready<='1';
			state<=rdy;
		when dac_3=>	
			dacvalue_3<=data_in;
			data_output<=data_in;
			dac_adress_out<=dac_adress_3;
			data_dac_ready<='1';
			state<=rdy;
		when dac_4=>	
			dacvalue_4<=data_in;
			data_output<=data_in;
			dac_adress_out<=dac_adress_4;
			data_dac_ready<='1';
			state<=rdy;



		when others => null;
	
	end case ;

elsif rising_edge(clock) and rx_rdy='0' and state=rdy then
	data_ready_reload<='0';
	data_ready_compare<='0';
	data_dac_ready<='0';				
end if ;



end process ; -- main
compare<=compare_reg;
reload<=reload_reg;
end architecture ; -- arch