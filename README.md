# AXI4-Lite slave implementation

## Introduction

AXI4-Lite is a subset of the AXI4 protocol defined in the [AMBA 4 specifications](https://developer.arm.com/documentation/ihi0022/latest). The protocol defines five channels:
- AW - Write address channel
- W - Write channel
- B - Write response channel
- AR - Address read channel
- R - Read channel

## Purpose of this repository

This repository provides a template for an AXI4-Lite slave implementation available in both VHDL and SystemVerilog. The two versions offer equivalent functionality and serve as a basis for integrating custom logic with a standards-compliant AXI4-Lite interface.

## How to

### ... test it

A SystemVerilog testbench is provided for both implementations. Simulations use ModelSim (free 32-bit version), and a `.do` script is included for convenience.

To simulate the VHDL implementation:

```bash
bash ./sim/simulation.sh vhdl run
```

To simulate the SystemVerilog implementation:

```bash
bash ./sim/simulation.sh sv run
```

The first argument (`vhdl` or `sv`) selects which implementation and testbench to compile.
The second argument (`run`) starts the simulation.

### ... modify it

To adjust the number of registers, update the parameter `NB_REG`. This value must be at least two and does not need to be a power of two. The parameter `NB_REG_RW` specifies how many of these registers are read-write. It may range from zero to `NB_REG`.

```vhdl
constant NB_REG    : positive := 32;
constant NB_REG_RW : natural  := 16;
```

Read-write registers occupy the lower address space and are contiguous.

To integrate your custom IP, modify the user-logic generate block:

```vhdl
gen_user_logic: for i in NB_REG_RW to NB_REG-1 generate
  regs_ro(i) <= std_logic_vector(to_unsigned(i, regs_ro(i)'length));
end generate;
```

The example above maps each read-only register to its index. In practice, you would map outputs of your IP to read-only registers and map inputs of your IP to the read-write registers.

## Features and limitations

Configurable parameters/features:
- Data width
- Address width
- Number and type of registers
- User logic for read-only registers

With minor modifications, you can also:
- Implement a read-only or write-only AXI interface
- Add support for arprot and awprot signals

Limitations:
- A minimum of two registers is required
- No protection is implemented for simultaneous read and write access to the same register in the same cycle

## How it works

The IP uses two independent Moore state machines to manage read and write operations. Read and write transactions can proceed concurrently.

### Write operation

A write transaction needs at least three clock cycles.

The slave waits for both `awaddr` and `wdata` to become valid before asserting `awready` and `wready`. On the next cycle, `bresp` becomes valid. If `bready` is asserted, the slave returns to its idle state. Otherwise, it waits until `bready` is asserted. Writes to read-only or out-of-range registers return `SLVERR`.

![axi4_lite_wr](./assets/axi4_lite_wr.png)


### Read operation

A read transaction need at least two clock cycles.

The slave asserts `arready` immediately (except during reset). Once `araddr` becomes valid, `rdata` is returned on the next cycle. Reads targeting invalid register addresses return `SLVERR`.

![axi4_lite_rd](./assets/axi4_lite_rd.png)

## Use of AI

Artificial intelligence was used exclusively to make the documentation looks more professional. All design, implementation, and verification work remain fully authored and controlled by the developer.