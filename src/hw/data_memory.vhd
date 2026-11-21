library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.arithmetic_pkg.all;
use work.error_types_package.all;

entity data_memory is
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
end entity data_memory;

architecture rtl of data_memory is

    constant DATA_MEMORY_SIZE_WORDS : integer := 4096;

    type memory is array(DATA_MEMORY_SIZE_WORDS - 1 downto 0) of std_logic_vector(31 downto 0);

    signal data_mem : memory := (others => (others => '0'));

    signal temp_mem : std_logic_vector(31 downto 0) := (others => '0');

begin

    temp_mem_process : process (all) is

        variable address_words : std_logic_vector(31 downto 0) := (others => '0');

    begin

        if (reset = '1' or halt = '1') then
            temp_mem      <= (others => '0');
            address_words := (others => '0');
        elsif (falling_edge(clk)) then
            address_words := byte_addr_to_word_addr(address_bytes);
            if (to_integer(signed(address_words)) < DATA_MEMORY_SIZE_WORDS) then
                temp_mem <= data_mem(to_integer(signed(address_words)));
            end if;
        end if;

    end process temp_mem_process;

    read_process : process (all) is

        variable address_words : std_logic_vector(31 downto 0) := (others => '0');

    begin

        if (reset = '1' or halt = '1') then
            mem_access_err <= (others => '0');
            output         <= (others => '0');
            address_words  := (others => '0');
        elsif (rising_edge(clk)) then
            address_words := byte_addr_to_word_addr(address_bytes);
            if (load_enable = '1' and state_machine_enable = '1') then
                if (to_integer(signed(address_words)) >= DATA_MEMORY_SIZE_WORDS) then
                    mem_access_err <= INVALID_MEM_ADDR;
                    address_words  := (others => '0');
                else
                    mem_access_err <= (others => '0');
                end if;
                output <= data_mem(to_integer(signed(address_words)));
            end if;
        end if;

    end process read_process;

    write_process : process (all) is

        variable address_words : std_logic_vector(31 downto 0) := (others => '0');

    begin

        if (reset = '1' or halt = '1') then
            address_words := (others => '0');
        elsif (rising_edge(clk)) then
            address_words := byte_addr_to_word_addr(address_bytes);
            if (write_enable = '1' and write_back_enable = '1' and
                mem_access_err = std_logic_vector(to_unsigned(0, 32))) then
                if (store_type = "010") then
                    data_mem(to_integer(signed(address_words))) <= write_data;
                elsif (store_type = "000") then
                    data_mem(to_integer(signed(address_words))) <= temp_mem(31 downto 8) & write_data(7 downto 0);
                elsif (store_type = "001") then
                    data_mem(to_integer(signed(address_words))) <= temp_mem(31 downto 16) & write_data(15 downto 0);
                else
                    data_mem(to_integer(signed(address_words))) <= (others => '0');
                end if;
            end if;
        end if;

    end process write_process;

end architecture rtl;
