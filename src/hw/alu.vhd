library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.opcode_pkg.all;
use work.arithmetic_pkg.all;
use work.error_types_package.all;

entity alu is
    port (
        clk          : in    std_logic;
        reset        : in    std_logic;
        enable       : in    std_logic;
        input_1      : in    std_logic_vector(31 downto 0);
        input_2      : in    std_logic_vector(31 downto 0);
        pc_in_words  : in    std_logic_vector(31 downto 0);
        operator     : in    std_logic_vector(16 downto 0);
        halt         : in    std_logic;
        result       : out   std_logic_vector(31 downto 0);
        unknown_oper : out   std_logic_vector(31 downto 0)
    );
end entity alu;

architecture rtl of alu is

begin

    alu : process (all) is
    begin

        if (reset = '1' or halt = '1') then
            result       <= (others => '0');
            unknown_oper <= (others => '0');
        elsif (rising_edge(clk)) then
            if (enable = '1') then

                case operator is

                    when ADD =>

                        result       <= add_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when ADDI =>

                        result       <= add_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when MY_SUB =>

                        result       <= sub_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when MY_SLL =>

                        result       <= shift_left_logical(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when SLLI =>

                        result       <= shift_left_logical(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when SLT =>

                        result       <= is_less_than_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when SLTI =>

                        result       <= is_less_than_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when SLTU =>

                        result       <= is_less_than_unsigned(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when SLTIU =>

                        result       <= is_less_than_unsigned(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when MY_XOR =>

                        result       <= input_1 xor input_2;
                        unknown_oper <= (others => '0');

                    when XORI =>

                        result       <= input_1 xor input_2;
                        unknown_oper <= (others => '0');

                    when MY_SRL =>

                        result       <= shift_right_logical(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when MY_SRA =>

                        result       <= shift_right_arithmetic(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when SRLI =>

                        result       <= shift_right_logical(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when SRAI =>

                        result       <= shift_right_arithmetic(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when MY_OR =>

                        result       <= input_1 or input_2;
                        unknown_oper <= (others => '0');

                    when ORI =>

                        result       <= input_1 or input_2;
                        unknown_oper <= (others => '0');

                    when MY_AND =>

                        result       <= input_1 and input_2;
                        unknown_oper <= (others => '0');

                    when ANDI =>

                        result       <= input_1 and input_2;
                        unknown_oper <= (others => '0');

                    when LB =>

                        result       <= add_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when LBU =>

                        result       <= add_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when LH =>

                        result       <= add_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when LHU =>

                        result       <= add_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when LW =>

                        result       <= add_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when SW =>

                        result       <= add_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when SB =>

                        result       <= add_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when SH =>

                        result       <= add_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when BEQ =>

                        result       <= is_equal(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when BNE =>

                        result       <= is_not_equal(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when BLT =>

                        result       <= is_less_than_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when BGE =>

                        result       <= is_greater_equal_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when BLTU =>

                        result       <= is_less_than_unsigned(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when BGEU =>

                        result       <= is_greater_equal_unsigned(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when JAL =>

                        result       <= std_logic_vector(signed(word_addr_to_byte_addr(pc_in_words)) +
                                                         to_signed(4, 32));
                        unknown_oper <= (others => '0');

                    when JALR =>

                        result       <= std_logic_vector(signed(word_addr_to_byte_addr(pc_in_words)) +
                                                         to_signed(4, 32));
                        unknown_oper <= (others => '0');

                    when LUI =>

                        result       <= input_2;
                        unknown_oper <= (others => '0');

                    when AUIPC =>

                        result       <= std_logic_vector(signed(word_addr_to_byte_addr(pc_in_words)) + signed(input_2));
                        unknown_oper <= (others => '0');

                    when MUL =>

                        result       <= mul_signed_low(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when MULH =>

                        result       <= mul_signed_high(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when MULSU =>

                        result       <= mul_signed_unsigned_high(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when MULU =>

                        result       <= mul_unsigned_high(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when DIV =>

                        result       <= div_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when DIVU =>

                        result       <= div_unsigned(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when MY_REM =>

                        result       <= rem_signed(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when REMU =>

                        result       <= rem_unsigned(input_1, input_2);
                        unknown_oper <= (others => '0');

                    when others =>

                        result       <= (others => '0');
                        unknown_oper <= UNKNOWN_ALU_OPER;

                end case;

            end if;
        end if;

    end process alu;

end architecture rtl;
