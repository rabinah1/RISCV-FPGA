library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity status_register is
    port (
        clk    : in    std_logic;
        reset  : in    std_logic;
        halt   : in    std_logic;
        input  : in    std_logic_vector(31 downto 0);
        output : out   std_logic_vector(31 downto 0)
    );
end entity status_register;

architecture rtl of status_register is

    signal reg_value : std_logic_vector(31 downto 0) := (others => '0');

begin

    status_register : process (all) is
    begin

        if (reset = '1' or halt = '1') then
            reg_value <= (others => '0');
        elsif (rising_edge(clk)) then
            reg_value <= reg_value or input;
        end if;

    end process status_register;

    output <= reg_value;

end architecture rtl;
