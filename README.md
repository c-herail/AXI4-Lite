# AXI4-Lite slave implementation

## Introduction

AXI4-Lite is a subset of the AXI4 protocol defined in the [AMBA 4 specifications](https://developer.arm.com/documentation/ihi0022/latest). The protocol defines five channels:
- AW - Write address channel
- W - Write channel
- B - Write response channel
- AR - Address read channel
- R - Read channel

## Purpose of this repository

The goal of this repository is to provide a modular axi4-lite slave implementation in VHDL and SystemVerilog. For the moment only the VHDL implementation is provided but the SystemVerilog implementation is coming soon.