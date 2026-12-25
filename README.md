# UART Communication System

## Overview

A UART-based communication system designed and implemented in SystemVerilog. The system accepts parallel 8-bit data, transmits it through a UART interface, receives it through an internally connected receiver, and makes the received data available through a parallel output interface.

## Architecture

The design consists of five main RTL modules:

- **UART_Transmitter** – Converts parallel data into UART serial frames.
- **UART_Receiver** – Reconstructs parallel data from received UART frames.
- **FIFO** – Synchronous 8-entry, 8-bit FIFO buffers for data storage.
- **Top_UART** – Connects the transmitter and receiver through an internal serial loopback.
- **UART_Communication_Controller** – Manages data flow and transmission sequencing using a finite state machine.

**Data Flow:**

Parallel Input → TX FIFO → UART TX → UART RX → RX FIFO → Parallel Output

## Key Features

- Modular RTL design with separate TX and RX paths.
- 8-bit UART transmission and reception.
- Two FIFO buffers with a total system capacity of 8 outstanding bytes.
- FSM-based transmission control.
- Full/empty status signaling and synchronous reset.

## Verification

Dedicated self-checking testbenches were developed for the individual modules and the complete system.

Test scenarios include:
- FIFO read/write operations and full/empty conditions.
- UART transmission, reception, and loopback communication.
- Single-byte and consecutive multi-byte transfers.
- Maximum-capacity handling and rejection of additional writes.
- Reset during active communication.

## Project Structure

- `rtl/` – SystemVerilog design modules.
- `tb/` – Self-checking testbenches.

## Tools

SystemVerilog | EDA Playground | Icarus Verilog
