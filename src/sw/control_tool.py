#!/usr/bin/env python3

import argparse
import os
import serial
import tinyrv
from time import sleep
from typing import Dict

SCRIPT_DIR = os.path.dirname(os.path.realpath(__file__))
BAUD_RATE = 9600
NUM_OF_REGS = 32
NUM_OF_BYTES = 132
WORD_LENGTH = 32
SERIAL_TIMEOUT = 5
MAX_PC_STALL_COUNT = 10
BYTES_PER_REGISTER = 4
UART_READ_TRIG = 1
UART_WRITE_TRIG = 0
PROGRAMS = [
    f"{SCRIPT_DIR}/test_1_arithmetic_extended",
    f"{SCRIPT_DIR}/test_2_branches_extended",
    f"{SCRIPT_DIR}/test_3_memory_jumps",
    f"{SCRIPT_DIR}/test_4_structs",
    f"{SCRIPT_DIR}/test_5_arrays_2d",
    f"{SCRIPT_DIR}/test_6_linked_lists",
    f"{SCRIPT_DIR}/test_7_pointers_advanced",
    f"{SCRIPT_DIR}/test_8_recursion",
    f"{SCRIPT_DIR}/test_9_mixed",
    f"{SCRIPT_DIR}/test_10_edge_cases",
    f"{SCRIPT_DIR}/test",
    f"{SCRIPT_DIR}/game_of_life",
    f"{SCRIPT_DIR}/ma_filter",
]


def _parse_args(args=None) -> argparse.Namespace:
    descr = """
This script can be used to interact with the implemented CPU.
"""
    parser = argparse.ArgumentParser(
        description=descr, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    subparsers = parser.add_subparsers(dest="command")

    parser.add_argument("--verbose", action="store_true", help="Enable more verbose logging.")

    load_parser = subparsers.add_parser(
        "load_prog", help="Load a program binary to the program memory."
    )
    load_parser.add_argument("binary", type=str, help="Path to the binary file.")
    load_parser.add_argument(
        "--serial_port",
        type=str,
        default="/dev/ttyUSB0",
        help="Serial port. Default is /dev/ttyUSB0.",
    )

    read_regs_parser = subparsers.add_parser(
        "read_regs", help="Dump the contents of the register file."
    )
    read_regs_parser.add_argument(
        "--serial_port",
        type=str,
        default="/dev/ttyUSB0",
        help="Serial port. Default is /dev/ttyUSB0.",
    )

    simulation_parser = subparsers.add_parser("simulate", help="Simulate a program binary.")
    simulation_parser.add_argument("binary", type=str, help="Path to the binary file.")
    simulation_parser.add_argument(
        "--trace", action="store_true", help="Print all the instructions that are executed."
    )

    hw_test_parser = subparsers.add_parser(
        "test_hw", help="Run a binary on HW and compare the results against a reference model."
    )
    hw_test_parser.add_argument("--binary", type=str, help="Path to the binary file.")
    hw_test_parser.add_argument("--all", action="store_true", help="Run all binaries.")
    hw_test_parser.add_argument(
        "--serial_port",
        type=str,
        default="/dev/ttyUSB0",
        help="Serial port. Default is /dev/ttyUSB0.",
    )
    hw_test_parser.add_argument(
        "--print_result", action="store_true", help="Print the register values."
    )
    args = parser.parse_args(args)

    return args


def _read_file_and_check_errors(binary: str) -> str:
    try:
        with open(binary, "rb") as f:
            data = f.read()
    except FileNotFoundError:
        print(f"Error: The file {binary} was not found")
        return ""
    except Exception as e:
        print(f"An unexpected error occurred when opening file {binary}: {e}")
        return ""

    return data


def _load_prog(args: argparse.Namespace) -> None:
    data = _read_file_and_check_errors(args.binary)
    if not data:
        return

    try:
        ser = serial.Serial(args.serial_port, BAUD_RATE, timeout=SERIAL_TIMEOUT)
    except serial.SerialException as e:
        print(f"Serial communication error when loading program {args.binary}: {e}")
        return
    ser.reset_output_buffer()
    num_bytes = ser.write(bytes([UART_WRITE_TRIG]) + data)
    if args.verbose:
        print(f"Wrote {num_bytes} bytes when loading {args.binary}")
    ser.flush()
    ser.close()
    if args.verbose:
        print(f"Successfully loaded {args.binary}")

    return


def _print_registers(registers: Dict[str, int]) -> None:
    for reg_name, reg_value in registers.items():
        print(f"{reg_name} : {reg_value}")


def _twos_complement(reg_value: int) -> int:
    if reg_value & (1 << (WORD_LENGTH - 1)) != 0:
        reg_value = reg_value - (1 << WORD_LENGTH)
    return reg_value


def _bytes_to_register(bytes_data: list[int], reg_index: int) -> int:
    offset = reg_index * BYTES_PER_REGISTER
    reg_value = (
        (bytes_data[offset + 3] << 24)
        | (bytes_data[offset + 2] << 16)
        | (bytes_data[offset + 1] << 8)
        | (bytes_data[offset])
    )
    return _twos_complement(reg_value)


def _read_regs(serial_port: str, print_result: bool, verbose: bool) -> tuple(Dict[str, int], int):
    try:
        ser = serial.Serial(serial_port, BAUD_RATE, timeout=SERIAL_TIMEOUT)
    except serial.SerialException as e:
        print(f"Serial communication error when reading registers: {e}")
        return {}, 0
    num_bytes = ser.write(bytes([UART_READ_TRIG]))
    if verbose:
        print(f"Wrote {num_bytes} for triggering register dumping")
    regs = ser.read(NUM_OF_BYTES)
    regs = [i for i in regs]
    reg_values = {}
    if len(regs) != NUM_OF_BYTES:
        print(
            f"Something went wrong with fetching the registers: received {len(regs)} bytes, "
            f"expected {NUM_OF_BYTES}."
        )
        return reg_values, 0
    reg_values = {f"x{idx}": _bytes_to_register(regs, idx) for idx in range(0, NUM_OF_REGS)}
    status_reg = _bytes_to_register(regs, 32)
    ser.close()
    if print_result:
        _print_registers(reg_values)
        print(f"Status register: {status_reg}")

    return reg_values, status_reg


def _simulate(binary: str, trace: bool, print_result: bool) -> Dict[str, int]:
    data = _read_file_and_check_errors(binary)
    if not data:
        return

    rv = tinyrv.sim(xlen=WORD_LENGTH)
    rv.pc = 0x0
    rv.copy_in(rv.pc, data)

    previous_pc = rv.pc
    no_pc_change_count = 0
    while no_pc_change_count <= MAX_PC_STALL_COUNT:
        rv.step(trace)
        if rv.pc == previous_pc:
            no_pc_change_count += 1
        else:
            no_pc_change_count = 0
        previous_pc = rv.pc

    regs = {f"x{idx}": rv.x[idx] for idx in range(0, NUM_OF_REGS)}
    if print_result:
        _print_registers(regs)

    return regs


def _test_hw_one(args: argparse.Namespace) -> None:
    print(f"Loading binary {args.binary} to the board...")
    _load_prog(args)
    sleep(3)
    print("Dumping register file contents from the board...")
    hw_result, status_reg = _read_regs(args.serial_port, args.print_result, args.verbose)
    sleep(1)
    print("Running simulation...")
    simulation_result = _simulate(args.binary, False, args.print_result)

    if hw_result == simulation_result and status_reg == 0:
        print("**************************************************************")
        print(f"Tests passed for {args.binary}")
        print("**************************************************************\n")
    else:
        print("**************************************************************")
        print(f"Tests failed for {args.binary}")
        print("**************************************************************")
        print("Registers dumped from HW:")
        print(hw_result)
        print("Status register:")
        print(status_reg)
        print("Registers based on reference model:")
        print(simulation_result)
        print("\n")


def _test_hw(args: argparse.Namespace) -> None:
    if args.all:
        for program in PROGRAMS:
            args.binary = program
            _test_hw_one(args)
    elif args.binary:
        _test_hw_one(args)
    else:
        print("Either '--all' or '--binary' flag must be provided.")


def main():
    args = _parse_args()
    if args.command == "load_prog":
        _load_prog(args)
    elif args.command == "read_regs":
        _read_regs(args.serial_port, True, args.verbose)
    elif args.command == "simulate":
        _simulate(args.binary, args.trace, True)
    elif args.command == "test_hw":
        _test_hw(args)


if __name__ == "__main__":
    main()
