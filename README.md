# SystemVerilog-Packet-Parser-CRC8
SystemVerilog-based packet parser verification using CRC-8 with a modular testbench.

## Project Overview

This project focuses on the design and functional verification of a packet parser using SystemVerilog.

The packet parser receives serial byte data and identifies valid packets based on a predefined packet format. It detects the start of a packet, extracts the address and payload fields, and verifies data integrity using CRC-8 (Cyclic Redundancy Check).

A Finite State Machine (FSM) is used to control the packet reception and verification process. A modular SystemVerilog testbench is developed to verify the design under different test scenarios.

## Packet Format

Each packet consists of four 8-bit fields:

| Field | Description |
|---|---|
| Start Byte | Identifies the beginning of a packet (`8'hAA`) |
| Address | Contains the address information |
| Payload | Contains the actual data |
| CRC-8 | Used for error detection |

## Design Implementation

The packet parser is implemented using a four-state Finite State Machine:

- **IDLE:** Waits for the start byte (`8'hAA`).
- **ADDRESS:** Receives and stores the address byte.
- **PAYLOAD:** Receives and stores the payload byte.
- **CRC_CHECK:** Compares the received CRC with the calculated CRC and determines whether the packet is valid or corrupted.

The CRC-8 calculation uses the polynomial `8'h07` to detect data transmission errors.

## Verification Environment

A modular SystemVerilog testbench is developed with the following components:

- **Interface:** Groups the signals, events, and counters used for communication.
- **Driver:** Generates packet data, including valid and corrupted CRC packets.
- **Monitor:** Observes the DUT outputs and reports packet acceptance or CRC errors.
- **Scoreboard:** Checks the DUT outputs against the expected results.
- **Test:** Executes different packet verification scenarios.
- **Environment:** Integrates the testbench components and connects them to the DUT.

## Test Scenarios

The design is verified using three test cases:

1. **Valid Packet:** Checks whether a correctly formatted packet is accepted.
2. **Corrupted CRC Packet:** Checks whether a packet with an incorrect CRC is rejected.
3. **Valid Packet:** Verifies packet acceptance with another set of address and payload values.

The scoreboard checks packet acceptance, address, payload, and CRC error detection.

## Tools & Technologies

- SystemVerilog
- Cadence SimVision
- RTL Design
- Functional Verification
- Finite State Machine (FSM)
- CRC-8 Error Detection

## Project Files

| File | Description |
|---|---|
| `packet_parser.sv` | Packet parser design (DUT) |
| `tb_packet_parser.sv` | SystemVerilog testbench |
| `packet_parser.pdf` | Complete project documentation |

## Learning Outcomes

- Designed an FSM-based packet parser.
- Implemented CRC-8 error detection.
- Developed a modular SystemVerilog verification environment.
- Applied driver, monitor, and scoreboard concepts.
- Verified valid and corrupted packet scenarios.
