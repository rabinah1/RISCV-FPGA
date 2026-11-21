library ieee;
library vunit_lib;
    context vunit_lib.vunit_context;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.tb_common_pkg.all;

entity tb_status_register is
    generic (
        runner_cfg : string := runner_cfg_default
    );
end entity tb_status_register;

architecture tb of tb_status_register is

    signal   clk        : std_logic                     := '0';
    signal   reset      : std_logic                     := '0';
    signal   halt       : std_logic                     := '0';
    signal   input      : std_logic_vector(31 downto 0) := (others => '0');
    signal   output     : std_logic_vector(31 downto 0) := (others => '0');
    signal   check_sig  : natural                       := 0;
    constant CLK_PERIOD : time                          := 2 us;

    component status_register is
        port (
            clk    : in    std_logic;
            reset  : in    std_logic;
            halt   : in    std_logic;
            input  : in    std_logic_vector(31 downto 0);
            output : out   std_logic_vector(31 downto 0)
        );
    end component status_register;

begin

    status_register_instance : component status_register
        port map (
            clk    => clk,
            reset  => reset,
            halt   => halt,
            input  => input,
            output => output
        );

    clk_process : process is
    begin

        clk_gen(clk, check_sig, CLK_PERIOD);

    end process clk_process;

    test_runner : process is

        alias reg_value is <<signal .tb_status_register.status_register_instance.reg_value :
            std_logic_vector(31 downto 0)>>;

    begin

        test_runner_setup(runner, runner_cfg);
        show(get_logger(default_checker), display_handler, pass);

        test_cases_loop : while test_suite loop

            if run("test_outputs_are_correct_when_reset_is_enabled") then
                info("--------------------------------------------------------------------------------");
                info("TEST CASE: test_outputs_are_correct_when_reset_is_enabled");
                info("--------------------------------------------------------------------------------");
                reset     <= '1';
                halt      <= '0';
                input     <= std_logic_vector(to_unsigned(3, 32));
                wait for CLK_PERIOD * 2;
                check_equal(reg_value, std_logic_vector(to_unsigned(0, 32)));
                check_equal(output, std_logic_vector(to_unsigned(0, 32)));
                check_sig <= 1;
                info("===== TEST CASE FINISHED =====");
            elsif run("test_outputs_are_correct_when_halt_is_enabled") then
                info("--------------------------------------------------------------------------------");
                info("TEST CASE: test_outputs_are_correct_when_halt_is_enabled");
                info("--------------------------------------------------------------------------------");
                reset     <= '0';
                halt      <= '1';
                input     <= std_logic_vector(to_unsigned(3, 32));
                wait for CLK_PERIOD * 2;
                check_equal(reg_value, std_logic_vector(to_unsigned(0, 32)));
                check_equal(output, std_logic_vector(to_unsigned(0, 32)));
                check_sig <= 1;
                info("===== TEST CASE FINISHED =====");
            elsif run("test_output_follows_input") then
                info("--------------------------------------------------------------------------------");
                info("TEST CASE: test_output_follows_input");
                info("--------------------------------------------------------------------------------");
                reset     <= '1';
                halt      <= '0';
                input     <= std_logic_vector(to_unsigned(1, 32));
                wait for CLK_PERIOD * 2;
                reset     <= '0';
                input     <= std_logic_vector(to_unsigned(1, 32));
                wait for CLK_PERIOD * 2;
                check_equal(reg_value, std_logic_vector(to_unsigned(1, 32)));
                check_equal(output, std_logic_vector(to_unsigned(1, 32)));
                wait for CLK_PERIOD * 2;
                input     <= std_logic_vector(to_unsigned(2, 32));
                wait for CLK_PERIOD * 2;
                check_equal(reg_value, std_logic_vector(to_unsigned(3, 32)));
                check_equal(output, std_logic_vector(to_unsigned(3, 32)));
                check_sig <= 1;
                info("===== TEST CASE FINISHED =====");
            end if;

        end loop;

        test_runner_cleanup(runner);

    end process test_runner;

end architecture tb;
