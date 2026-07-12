library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_sentinel_v3 is
-- No ports for testbench
end tb_sentinel_v3;

architecture Behavioral of tb_sentinel_v3 is

    component Sentinel_v3
        Port (
            clk           : in  std_logic;
            reset         : in  std_logic;
            targets_in    : in  std_logic_vector(15 downto 0);
            engage_out    : out std_logic;
            jammer_out    : out std_logic;
            alarm_sector  : out std_logic_vector(3 downto 0);
            event_code    : out std_logic_vector(7 downto 0);
            stock_display : out std_logic_vector(3 downto 0)
        );
    end component;

    signal clk           : std_logic := '0';
    signal reset         : std_logic := '0';
    signal targets_in    : std_logic_vector(15 downto 0) := (others => '0');
    signal engage_out    : std_logic;
    signal jammer_out    : std_logic;
    signal alarm_sector  : std_logic_vector(3 downto 0);
    signal event_code    : std_logic_vector(7 downto 0);
    signal stock_display : std_logic_vector(3 downto 0);

    constant clk_period : time := 20 ns;

begin

    uut: Sentinel_v3 Port Map (clk, reset, targets_in, engage_out, jammer_out, alarm_sector, event_code, stock_display);

    -- Clock Generation
    clk_process : process
    begin
        clk <= '0'; wait for clk_period/2;
        clk <= '1'; wait for clk_period/2;
    end process;

    -- Stimulus Process
    stim_proc: process
    begin		
        -- System Reset
        reset <= '1'; wait for 40 ns;
        reset <= '0'; wait for 20 ns;

        -- CASE 1: 1 SENSOR ACTIVE (Low Threat)
        -- Expected: Jammer pulses. Stock stays at 5.
        targets_in <= x"0001"; -- West Sector
        wait for 300 ns; 
        targets_in <= x"0000"; wait for 100 ns;

        -- CASE 2: 2 SENSORS ACTIVE (Medium Threat)
        -- Expected: Jammer pulses. Stock stays at 5.
        targets_in <= x"0060"; -- South Sector (0110)
        wait for 300 ns;
        targets_in <= x"0000"; wait for 100 ns;

        -- CASE 3: 3 SENSORS ACTIVE (High Threat)
        -- Expected: Missile pulses (engage_out). Stock 5 -> 4.
        targets_in <= x"0700"; -- East Sector (0111)
        wait for 300 ns;
        targets_in <= x"0000"; wait for 100 ns;

        -- CASE 4: STOCK DEPLETION RUN
        -- Firing remaining 4 missiles to reach empty state.
        for i in 1 to 4 loop
            targets_in <= x"F000"; -- North Sector (1111)
            wait for 300 ns;
            targets_in <= x"0000"; wait for 100 ns;
        end loop;

        -- CASE 5: STOCK OUT TEST (High Threat while Stock = 0)
        -- Expected: Jammer pulses (Fail-safe). engage_out stays low.
        targets_in <= x"F000"; 
        wait for 300 ns;
        targets_in <= x"0000";

        wait;
    end process;

end Behavioral;