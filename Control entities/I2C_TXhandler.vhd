library ieee ;
	use ieee.std_logic_1164.all ;
	use ieee.numeric_std.all ;

entity I2C_TXhandler is
  port (

  	--user interface
  	data_ready:out std_logic;  --one clock wide pulse after data is ready
  	register_value:out std_logic_vector(7 downto 0); --data read from slave
  	register_to_rw:in std_logic_vector(7 downto 0);  --adress of register to read/write
  	slave_addr:in std_logic_vector(6 downto 0);  --slave adress
  	data_to_write:in std_logic_vector(7 downto 0); --data to write into register
  	read_or_write:in std_logic;  --0-write 1-read
  	start_cmd:in std_logic;  --one clock wide pulse to start transmit
  	simple_rw:in std_logic;  --read/write without specified register
  	burst_mode:in std_logic; --transmit data and register adress in one message
  	--I2C interface
  	ack_error: in std_logic;
  	busy:in std_logic;
	  ena: out std_logic;
	  busy_out: out std_logic;
	  rw: out std_logic;
	  addr: out std_logic_vector(6 downto 0);
	  data_wr: out std_logic_vector(7 downto 0);
  	data_rd:in std_logic_vector(7 downto 0);
  	--clk,rst
  	reset_n: in std_logic;
    clock: in std_logic
  ) ;
end entity ; -- I2C_TXhandler

architecture arch of I2C_TXhandler is
signal function_select: std_logic_vector(3 downto 0);
signal internal_fsm:    unsigned(3 downto 0);

begin
main : process( clock,reset_n )
begin
  if reset_n='0' then
    function_select<=x"0";
    internal_fsm<=x"0";
    ena<='0';
  
  elsif rising_edge(clock) then
    case (function_select) is
        
          when x"0" =>  --basic check for start cmd and command by read_or_write and simple_rw
            if start_cmd='1' and busy='0' then
              case( read_or_write ) is
                when '0' => --write to slave
                  case( simple_rw ) is
                    when '0' => --write after register adress write
                      if burst_mode='1' then
                        function_select<=x"5";  --burst mode
                      else
                        function_select<=x"4";  
                      end if ; 
                    when '1' => -- write without specified register
                      function_select<=x"3";
                    when others => null;
                  end case ;
                when '1' => --read from slave
                  case( simple_rw ) is
                    when '0' => --read after register adress write 
                      function_select<=x"2";
                    when '1' => -- read without specified register
                      function_select<=x"1";
                    when others => null;
                  end case ;
                when others => null;  
              end case ;
              busy_out<='1';  --entity is busy
              internal_fsm<=x"0"; --reset of internal fsm
            end if ;
  
          when x"1" => -- read without specified register(simple read)
            case( internal_fsm ) is
            
              when x"0" =>  --switches rw to 1(read) and enables I2C master
                addr<=slave_addr;
                rw<='1';
                ena<='1';
                internal_fsm<=internal_fsm+1;
              when x"1" =>  --waits for busy to go high
                if busy='1' then
                  internal_fsm<=internal_fsm+1;
                  ena<='0';
                end if ;
              when x"2" =>  --waits for busy to go low then disables I2C master,signals data are ready to read and loaded
                if busy='0' then
                  ena<='0';
                  register_value<=data_rd;
                  data_ready<='1';
                  internal_fsm<=internal_fsm+1;  
                end if ;
              when x"3" =>  --resets FSM and function to wait state
                data_ready<='0';
                internal_fsm<=x"0";
                function_select<=x"0";
                busy_out<='0';
              when others => null;  
            end case ;

          when x"2" =>  --read with specified register to write
            case( internal_fsm ) is
            
              when x"0" =>  --enables I2C master, rw set to 0(write), sends target register as data to send
                ena<='1';
                addr<=slave_addr;
                rw<='0';
                data_wr<=register_to_rw;
                internal_fsm<=internal_fsm+1;
              when x"1" =>  --waits for busy to go high
                if busy='1' then
                  internal_fsm<=internal_fsm+1;
                  ena<='0';
                end if ;
              when x"2"=> --turn on read enable after busy goes down, to start new transmit with adress etc..
                if busy='0' then
                  ena<='1';
                  rw<='1';
                  internal_fsm<=internal_fsm+1;
                end if ;
              when x"3" =>  --waits for busy to go high
                if busy='1' then
                  internal_fsm<=internal_fsm+1;
                  ena<='0';
                end if ;
              when x"4" =>  --waits for busy to low, grabs data and signals data ready
                if busy='0' then
                  register_value<=data_rd;
                  data_ready<='1';    
                  internal_fsm<=internal_fsm+1;
                end if ; 
              when x"5" =>  --returns the device to default state
                data_ready<='0';
                function_select<=x"0";
                internal_fsm<=x"0";   
                busy_out<='0';
              when others =>  null; 
            end case ;
        when x"3" => --simple write
          case( internal_fsm ) is
           
            when x"0" =>  --loads slave_addr and data, enables I2C master with RW=0 (write)
              addr<=slave_addr;
              data_wr<=data_to_write;
              rw<='0';
              ena<='1';
              internal_fsm<=internal_fsm+1;   
            when x"1"=> --waiting for busy high
               if busy='1' then
                internal_fsm<=internal_fsm+1;
                ena<='0';
              end if ;
            when x"2"=> --returns device to default state
              if busy='0' then
                internal_fsm<=x"0";
                function_select<=x"0";
                busy_out<='0';    
              end if ;  
            when others => null;        
          end case ;
        when x"4" => --complex write without burst mode
          case( internal_fsm ) is
               
            when x"0" =>  --send register adress
              ena<='1';
              addr<=slave_addr;
              rw<='0';
              data_wr<=register_to_rw;
              internal_fsm<=internal_fsm+1;

            when x"1" =>  --waiting for busy high, then ena = 0
              if busy='1' then
                internal_fsm<=internal_fsm+1;
                ena<='0';
              end if ;
               
            when x"2" =>  --send value to register
              if busy='0' then
               ena<='1';
               addr<=slave_addr;
               data_wr<=data_to_write;
               internal_fsm<=internal_fsm+1;
              end if;

            when x"3" => --waiting for busy high, then ena = 0
               if busy='1' then
                internal_fsm<=internal_fsm+1;
                ena<='0';
              end if ;


            when x"4" =>  --return device to default state
              internal_fsm<=(others=>'0');
              function_select<=(others=>'0');
              busy_out<='0'; 

            when others => null;
          end case ;     
        when x"5"=> --complex write with burst mode
          case( internal_fsm ) is
          
             when x"0" =>  --send register adress
              ena<='1';
              addr<=slave_addr;
              rw<='0';
              data_wr<=register_to_rw;
              internal_fsm<=internal_fsm+1;

            when x"1" =>  --waiting for busy high, then another data
              if busy='1' then
                data_wr<=data_to_write;
                internal_fsm<=internal_fsm+1;
               end if ;
               
            when x"2" =>  --send value to register
              if busy='0' then
               ena<='1';
               addr<=slave_addr;
               data_wr<=data_to_write;
               internal_fsm<=internal_fsm+1;
              end if;

            when x"3" => --waiting for busy high, then ena = 0
               if busy='1' then
                internal_fsm<=internal_fsm+1;
                ena<='0';
              end if ;

            when x"4" =>  --return device to default state
              internal_fsm<=(others=>'0');
              function_select<=(others=>'0');
              busy_out<='0';
              when others => null; 
          end case ;  
        when others => null;  
    end case;		
  end if ;
end process ; -- main

end architecture ; -- arch