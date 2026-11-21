#!/usr/bin/env python3

import argparse
import os
import serial
import sys

SCRIPT_PATH = os.path.dirname(os.path.realpath(__file__))
sys.path.append(f"{SCRIPT_PATH}/../src/sw")

import control_tool  # noqa: E402


def test_twos_complement_positive_number():
    temp = control_tool._twos_complement(10)
    assert temp == 10


def test_twos_complement_negative_number():
    temp = control_tool._twos_complement(4294967295)
    assert temp == -1


def test_read_file_and_check_errors_success():
    test_string = b"1010"
    with open(f"{SCRIPT_PATH}/test.bin", "wb") as f:
        f.write(test_string)

    data = control_tool._read_file_and_check_errors(f"{SCRIPT_PATH}/test.bin")
    os.remove(f"{SCRIPT_PATH}/test.bin")
    assert data == b"1010"


def test_read_file_and_check_errors_file_not_found():
    data = control_tool._read_file_and_check_errors(f"{SCRIPT_PATH}/invalid.bin")
    assert data == ""


def test_bytes_to_register():
    bytes_data = [1, 2, 3, 4]
    reg_index = 0
    data = control_tool._bytes_to_register(bytes_data, reg_index)
    assert data == 67305985


def test_load_prog_file_read_failure(mocker):
    args = control_tool._parse_args(["load_prog", "invalid"])
    mock_read_file = mocker.patch("control_tool._read_file_and_check_errors", return_value="")
    control_tool._load_prog(args)
    mock_read_file.assert_called_once()


def test_load_prog_serial_failure(mocker):
    args = control_tool._parse_args(["load_prog", "valid"])
    mock_read_file = mocker.patch("control_tool._read_file_and_check_errors", return_value=b"1010")
    mock_serial = mocker.patch("serial.Serial")
    mock_serial.side_effect = serial.SerialException()
    control_tool._load_prog(args)
    mock_read_file.assert_called_once()
    mock_serial.assert_called_once()


def test_load_prog_success(mocker):
    args = control_tool._parse_args(["load_prog", "valid"])
    mock_read_file = mocker.patch("control_tool._read_file_and_check_errors", return_value=b"1010")
    mock_instance = mocker.MagicMock()
    mock_instance.reset_output_buffer.return_value = True
    mock_instance.write.return_value = 5
    mock_instance.flush.return_value = True
    mock_instance.close.return_value = True
    mock_serial = mocker.patch("serial.Serial")
    mock_serial.return_value = mock_instance
    control_tool._load_prog(args)
    mock_read_file.assert_called_once()
    mock_serial.assert_called_once()
    mock_instance.reset_output_buffer.assert_called_once()
    mock_instance.write.assert_called_once()
    mock_instance.flush.assert_called_once()
    mock_instance.close.assert_called_once()


def test_read_regs_serial_failure(mocker):
    mock_serial = mocker.patch("serial.Serial")
    mock_serial.side_effect = serial.SerialException()
    assert control_tool._read_regs("/dev/ttyUSB0", False, False) == ({}, 0)
    mock_serial.assert_called_once()


def test_read_regs_invalid_num_bytes(mocker):
    mock_instance = mocker.MagicMock()
    mock_instance.write.return_value = 1
    mock_instance.read.return_value = b"1010"
    mock_serial = mocker.patch("serial.Serial")
    mock_serial.return_value = mock_instance
    assert control_tool._read_regs("/dev/ttyUSB0", False, False) == ({}, 0)
    mock_serial.assert_called_once()
    mock_instance.write.assert_called_once()
    mock_instance.read.assert_called_once()


def test_read_regs_success_no_print_results(mocker):
    mock_bytes_to_register = mocker.patch("control_tool._bytes_to_register", return_value=5)
    mock_print_registers = mocker.patch("control_tool._print_registers")
    mock_instance = mocker.MagicMock()
    mock_instance.write.return_value = 1
    mock_instance.read.return_value = b"1010"
    mock_instance.close.return_value = True
    mock_serial = mocker.patch("serial.Serial")
    mock_serial.return_value = mock_instance
    control_tool.NUM_OF_BYTES = 4
    control_tool.NUM_OF_REGS = 3
    assert control_tool._read_regs("/dev/ttyUSB0", False, False) == ({"x0": 5, "x1": 5, "x2": 5}, 5)
    mock_serial.assert_called_once()
    mock_instance.write.assert_called_once()
    mock_instance.read.assert_called_once()
    mock_bytes_to_register.assert_called()
    mock_instance.close.assert_called_once()
    mock_print_registers.assert_not_called()


def test_read_regs_success_with_print_results(mocker):
    mock_bytes_to_register = mocker.patch("control_tool._bytes_to_register", return_value=5)
    mock_print_registers = mocker.patch("control_tool._print_registers")
    mock_instance = mocker.MagicMock()
    mock_instance.write.return_value = 1
    mock_instance.read.return_value = b"1010"
    mock_instance.close.return_value = True
    mock_serial = mocker.patch("serial.Serial")
    mock_serial.return_value = mock_instance
    control_tool.NUM_OF_BYTES = 4
    control_tool.NUM_OF_REGS = 3
    assert control_tool._read_regs("/dev/ttyUSB0", True, False) == ({"x0": 5, "x1": 5, "x2": 5}, 5)
    mock_serial.assert_called_once()
    mock_instance.write.assert_called_once()
    mock_instance.read.assert_called_once()
    mock_bytes_to_register.assert_called()
    mock_instance.close.assert_called_once()
    mock_print_registers.assert_called_once()


def test_simulate_file_read_failure(mocker):
    mock_read_file = mocker.patch("control_tool._read_file_and_check_errors", return_value="")
    assert not control_tool._simulate("binary_path", False, False)
    mock_read_file.assert_called_once()


def test_simulate_success_no_print_results(mocker):
    mock_read_file = mocker.patch("control_tool._read_file_and_check_errors", return_value=b"1010")
    mock_print_registers = mocker.patch("control_tool._print_registers")
    mock_instance = mocker.MagicMock()
    mock_tinyrv = mocker.patch("tinyrv.sim")
    mock_tinyrv.return_value = mock_instance
    control_tool._simulate("binary_path", False, False)
    mock_read_file.assert_called_once()
    mock_instance.copy_in.assert_called()
    mock_instance.step.assert_called()
    mock_print_registers.assert_not_called()


def test_simulate_success_with_print_results(mocker):
    mock_read_file = mocker.patch("control_tool._read_file_and_check_errors", return_value=b"1010")
    mock_print_registers = mocker.patch("control_tool._print_registers")
    mock_instance = mocker.MagicMock()
    mock_tinyrv = mocker.patch("tinyrv.sim")
    mock_tinyrv.return_value = mock_instance
    control_tool._simulate("binary_path", False, True)
    mock_read_file.assert_called_once()
    mock_instance.copy_in.assert_called()
    mock_instance.step.assert_called()
    mock_print_registers.assert_called_once()


def test_test_hw_one_success(mocker):
    args = control_tool._parse_args(["test_hw", "--binary", "valid_binary"])
    mock_load_prog = mocker.patch("control_tool._load_prog", return_value=None)
    mock_read_regs = mocker.patch("control_tool._read_regs", return_value=(None, 0))
    mock_simulate = mocker.patch("control_tool._simulate", return_value=None)
    control_tool._test_hw_one(args)
    mock_load_prog.assert_called_once()
    mock_read_regs.assert_called_once()
    mock_simulate.assert_called_once()


def test_test_hw_single(mocker):
    args = control_tool._parse_args(["test_hw", "--binary", "valid_binary"])
    mock_test_hw_one = mocker.patch("control_tool._test_hw_one", return_value=None)
    control_tool._test_hw(args)
    mock_test_hw_one.assert_called_once()


def test_test_hw_all(mocker):
    args = control_tool._parse_args(["test_hw", "--all"])
    mock_test_hw_one = mocker.patch("control_tool._test_hw_one", return_value=None)
    control_tool._test_hw(args)
    mock_test_hw_one.assert_called()


def test_main_load_prog(mocker):
    mock_parse_args = mocker.patch("control_tool._parse_args")
    args = {"command": "load_prog"}
    args = argparse.Namespace(**args)
    mock_parse_args.return_value = args
    mock_load_progs = mocker.patch("control_tool._load_prog", return_value=None)
    mock_read_regs = mocker.patch("control_tool._read_regs", return_value=None)
    mock_simulate = mocker.patch("control_tool._simulate", return_value=None)
    mock_test_hw = mocker.patch("control_tool._test_hw", return_value=None)
    control_tool.main()
    mock_parse_args.assert_called_once()
    mock_load_progs.assert_called_once()
    mock_read_regs.assert_not_called()
    mock_simulate.assert_not_called()
    mock_test_hw.assert_not_called()


def test_main_read_regs(mocker):
    mock_parse_args = mocker.patch("control_tool._parse_args")
    args = {"command": "read_regs", "serial_port": "/dev/ttyUSB0", "verbose": False}
    args = argparse.Namespace(**args)
    mock_parse_args.return_value = args
    mock_load_progs = mocker.patch("control_tool._load_prog", return_value=None)
    mock_read_regs = mocker.patch("control_tool._read_regs", return_value=None)
    mock_simulate = mocker.patch("control_tool._simulate", return_value=None)
    mock_test_hw = mocker.patch("control_tool._test_hw", return_value=None)
    control_tool.main()
    mock_parse_args.assert_called_once()
    mock_load_progs.assert_not_called()
    mock_read_regs.assert_called_once()
    mock_simulate.assert_not_called()
    mock_test_hw.assert_not_called()


def test_main_simulate(mocker):
    mock_parse_args = mocker.patch("control_tool._parse_args")
    args = {
        "command": "simulate",
        "serial_port": "/dev/ttyUSB0",
        "verbose": False,
        "binary": "temp",
        "trace": False,
    }
    args = argparse.Namespace(**args)
    mock_parse_args.return_value = args
    mock_load_progs = mocker.patch("control_tool._load_prog", return_value=None)
    mock_read_regs = mocker.patch("control_tool._read_regs", return_value=None)
    mock_simulate = mocker.patch("control_tool._simulate", return_value=None)
    mock_test_hw = mocker.patch("control_tool._test_hw", return_value=None)
    control_tool.main()
    mock_parse_args.assert_called_once()
    mock_load_progs.assert_not_called()
    mock_read_regs.assert_not_called()
    mock_simulate.assert_called_once()
    mock_test_hw.assert_not_called()


def test_main_test_hw(mocker):
    mock_parse_args = mocker.patch("control_tool._parse_args")
    args = {
        "command": "test_hw",
        "serial_port": "/dev/ttyUSB0",
        "verbose": False,
        "binary": "temp",
        "trace": False,
    }
    args = argparse.Namespace(**args)
    mock_parse_args.return_value = args
    mock_load_progs = mocker.patch("control_tool._load_prog", return_value=None)
    mock_read_regs = mocker.patch("control_tool._read_regs", return_value=None)
    mock_simulate = mocker.patch("control_tool._simulate", return_value=None)
    mock_test_hw = mocker.patch("control_tool._test_hw", return_value=None)
    control_tool.main()
    mock_parse_args.assert_called_once()
    mock_load_progs.assert_not_called()
    mock_read_regs.assert_not_called()
    mock_simulate.assert_not_called()
    mock_test_hw.assert_called_once()
