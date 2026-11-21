library ieee;
library vunit_lib;
    context vunit_lib.vunit_context;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.tb_common_pkg.all;

entity tb_data_memory is
    generic (
        runner_cfg : string := runner_cfg_default
    );
end entity tb_data_memory;

architecture tb of tb_data_memory is

    signal   clk                  : std_logic                     := '0';
    signal   reset                : std_logic                     := '0';
    signal   state_machine_enable : std_logic                     := '0';
    signal   address_bytes        : std_logic_vector(31 downto 0) := (others => '0');
    signal   write_data           : std_logic_vector(31 downto 0) := (others => '0');
    signal   write_enable         : std_logic                     := '0';
    signal   load_enable          : std_logic                     := '0';
    signal   write_back_enable    : std_logic                     := '0';
    signal   halt                 : std_logic                     := '0';
    signal   store_type           : std_logic_vector(2 downto 0)  := (others => '0');
    signal   mem_access_err       : std_logic_vector(31 downto 0) := (others => '0');
    signal   output               : std_logic_vector(31 downto 0) := (others => '0');
    signal   check_sig            : natural                       := 0;
    constant CLK_PERIOD           : time                          := 2 us;

    type memory is array(4095 downto 0) of std_logic_vector(31 downto 0);

    component data_memory is
        port (
            clk                  : in    std_logic;
            reset                : in    std_logic;
            state_machine_enable : in    std_logic;
            address_bytes        : in    std_logic_vector(31 downto 0);
            write_data           : in    std_logic_vector(31 downto 0);
            write_enable         : in    std_logic;
            load_enable          : in    std_logic;
            write_back_enable    : in    std_logic;
            halt                 : in    std_logic;
            store_type           : in    std_logic_vector(2 downto 0);
            mem_access_err       : out   std_logic_vector(31 downto 0);
            output               : out   std_logic_vector(31 downto 0)
        );
    end component data_memory;

begin

    data_memory_instance : component data_memory
        port map (
            clk                  => clk,
            reset                => reset,
            state_machine_enable => state_machine_enable,
            address_bytes        => address_bytes,
            write_data           => write_data,
            write_enable         => write_enable,
            load_enable          => load_enable,
            write_back_enable    => write_back_enable,
            halt                 => halt,
            store_type           => store_type,
            mem_access_err       => mem_access_err,
            output               => output
        );

    clk_process : process is
    begin

        clk_gen(clk, check_sig, CLK_PERIOD);

    end process clk_process;

    test_runner : process is

        alias data_mem is <<signal .tb_data_memory.data_memory_instance.data_mem : memory>>;
        alias temp_mem is <<signal .tb_data_memory.data_memory_instance.temp_mem : std_logic_vector(31 downto 0)>>;

    begin

        test_runner_setup(runner, runner_cfg);
        show(get_logger(default_checker), display_handler, pass);

        test_cases_loop : while test_suite loop

            if run("test_outputs_are_zero_if_reset_is_enabled") then
                info("--------------------------------------------------------------------------------");
                info("TEST CASE: test_outputs_are_zero_if_reset_is_enabled");
                info("--------------------------------------------------------------------------------");
                reset             <= '1';
                halt              <= '0';
                write_enable      <= '0';
                write_back_enable <= '0';
                address_bytes     <= std_logic_vector(to_signed(100, 32));
                write_data        <= std_logic_vector(to_signed(123, 32));
                wait for CLK_PERIOD * 2;
                check_equal(output, std_logic_vector(to_signed(0, 32)));
                check_equal(mem_access_err, std_logic_vector(to_signed(0, 32)));
                check_sig         <= 1;
                info("===== TEST CASE FINISHED =====");
            elsif run("test_outputs_are_zero_if_halt_is_enabled") then
                info("--------------------------------------------------------------------------------");
                info("TEST CASE: test_outputs_are_zero_if_halt_is_enabled");
                info("--------------------------------------------------------------------------------");
                reset             <= '0';
                halt              <= '1';
                write_enable      <= '0';
                write_back_enable <= '0';
                address_bytes     <= std_logic_vector(to_signed(100, 32));
                write_data        <= std_logic_vector(to_signed(123, 32));
                wait for CLK_PERIOD * 2;
                check_equal(output, std_logic_vector(to_signed(0, 32)));
                check_equal(mem_access_err, std_logic_vector(to_signed(0, 32)));
                check_sig         <= 1;
                info("===== TEST CASE FINISHED =====");
            elsif run("test_address_check_fail") then
                info("--------------------------------------------------------------------------------");
                info("TEST CASE: test_address_check_fail");
                info("--------------------------------------------------------------------------------");
                reset                <= '1';
                write_enable         <= '0';
                load_enable          <= '1';
                write_back_enable    <= '0';
                state_machine_enable <= '1';
                write_data           <= (others => '0');
                address_bytes        <= std_logic_vector(to_signed(20000, 32));
                wait for CLK_PERIOD * 2;
                reset                <= '0';
                wait for CLK_PERIOD * 2;
                check_equal(mem_access_err, std_logic_vector(to_unsigned(2, 32)));
                check_sig            <= 1;
                info("===== TEST CASE FINISHED =====");
            elsif run("test_address_check_pass") then
                info("--------------------------------------------------------------------------------");
                info("TEST CASE: test_address_check_pass");
                info("--------------------------------------------------------------------------------");
                reset                <= '1';
                write_enable         <= '0';
                load_enable          <= '0';
                write_back_enable    <= '0';
                state_machine_enable <= '1';
                write_data           <= (others => '0');
                address_bytes        <= std_logic_vector(to_signed(4000, 32));
                wait for CLK_PERIOD * 2;
                reset                <= '0';
                wait for CLK_PERIOD * 2;
                check_equal(mem_access_err, std_logic_vector(to_unsigned(0, 32)));
                check_sig            <= 1;
                info("===== TEST CASE FINISHED =====");
            elsif run("test_read_data") then
                info("--------------------------------------------------------------------------------");
                info("TEST CASE: test_read_data");
                info("--------------------------------------------------------------------------------");
                reset                <= '1';
                write_enable         <= '0';
                load_enable          <= '1';
                write_back_enable    <= '0';
                state_machine_enable <= '1';
                write_data           <= (others => '0');
                data_mem(12)         <= force std_logic_vector(to_signed(100, 32));
                address_bytes        <= std_logic_vector(to_signed(48, 32));
                wait for CLK_PERIOD * 2;
                reset                <= '0';
                wait for CLK_PERIOD * 2;
                check_equal(output, std_logic_vector(to_signed(100, 32)));
                check_equal(mem_access_err, std_logic_vector(to_unsigned(0, 32)));
                check_equal(temp_mem, std_logic_vector(to_signed(100, 32)));
                check_sig            <= 1;
                info("===== TEST CASE FINISHED =====");
            elsif run("test_write_data_sw") then
                info("--------------------------------------------------------------------------------");
                info("TEST CASE: test_write_data_sw");
                info("--------------------------------------------------------------------------------");
                reset             <= '1';
                wait for CLK_PERIOD * 2;
                reset             <= '0';
                write_enable      <= '1';
                write_back_enable <= '1';
                store_type        <= "010";
                write_data        <= std_logic_vector(to_signed(500160, 32));
                address_bytes     <= std_logic_vector(to_signed(24, 32));
                wait for CLK_PERIOD * 2;
                write_enable      <= '0';
                wait for CLK_PERIOD * 2;
                check_equal(data_mem(6), std_logic_vector(to_signed(500160, 32)));
                check_equal(mem_access_err, std_logic_vector(to_unsigned(0, 32)));
                check_sig         <= 1;
                info("===== TEST CASE FINISHED =====");
            elsif run("test_write_data_sb") then
                info("--------------------------------------------------------------------------------");
                info("TEST CASE: test_write_data_sb");
                info("--------------------------------------------------------------------------------");
                reset             <= '1';
                wait for CLK_PERIOD * 2;
                reset             <= '0';
                write_enable      <= '1';
                write_back_enable <= '1';
                store_type        <= "010";
                write_data        <= std_logic_vector(to_signed(964160, 32));
                address_bytes     <= std_logic_vector(to_signed(24, 32));
                wait for CLK_PERIOD * 2;
                store_type        <= "000";
                write_data        <= std_logic_vector(to_signed(500160, 32));
                wait for CLK_PERIOD * 2;
                write_enable      <= '0';
                wait for CLK_PERIOD * 2;
                check_equal(data_mem(6), std_logic_vector(to_signed(964288, 32)));
                check_equal(mem_access_err, std_logic_vector(to_unsigned(0, 32)));
                check_sig         <= 1;
            elsif run("test_write_data_sh") then
                info("--------------------------------------------------------------------------------");
                info("TEST CASE: test_write_data_sh");
                info("--------------------------------------------------------------------------------");
                reset             <= '1';
                wait for CLK_PERIOD * 2;
                reset             <= '0';
                write_enable      <= '1';
                write_back_enable <= '1';
                store_type        <= "010";
                write_data        <= std_logic_vector(to_signed(964160, 32));
                address_bytes     <= std_logic_vector(to_signed(24, 32));
                wait for CLK_PERIOD * 2;
                store_type        <= "001";
                write_data        <= std_logic_vector(to_signed(500160, 32));
                address_bytes     <= std_logic_vector(to_signed(24, 32));
                wait for CLK_PERIOD * 2;
                write_enable      <= '0';
                wait for CLK_PERIOD * 2;
                check_equal(data_mem(6), std_logic_vector(to_signed(958912, 32)));
                check_equal(mem_access_err, std_logic_vector(to_unsigned(0, 32)));
                check_sig         <= 1;
                info("===== TEST CASE FINISHED =====");
            end if;

        end loop;

        test_runner_cleanup(runner);

    end process test_runner;

end architecture tb;
