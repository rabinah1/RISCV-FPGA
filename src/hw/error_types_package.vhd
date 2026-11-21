library ieee;
use ieee.std_logic_1164.all;

package error_types_package is

    constant UNKNOWN_INSTR_ERR : std_logic_vector(31 downto 0) := "00000000000000000000000000000001";
    constant INVALID_MEM_ADDR  : std_logic_vector(31 downto 0) := "00000000000000000000000000000010";
    constant UNKNOWN_ALU_OPER  : std_logic_vector(31 downto 0) := "00000000000000000000000000000100";

end package error_types_package;
