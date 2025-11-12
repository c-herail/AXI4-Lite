#!/bin/bash

function init_lib {
    LIB_PATH="."
    # remove current lib
    rm -rf $LIB_PATH/rtl_lib $LIB_PATH/tb_lib
    # create lib again
    mkdir $LIB_PATH/rtl_lib $LIB_PATH/tb_lib
    vlib $LIB_PATH/rtl_lib
    vlib $LIB_PATH/tb_lib
    vmap rtl_lib $LIB_PATH/rtl_lib
    vmap tb_lib $LIB_PATH/tb_lib
}

function compile_src_vhdl {
    vcom -2008 -work rtl_lib ../VHDL-impl/axi4_lite_slave.vhd
    vcom -2008 -work rtl_lib ../VHDL-impl/moore_arch.vhd
}

function compile_src_sv {
    vlog -sv +acc -svinputport=net -work LIB_RTL ../sv-impl/axi4_lite_slave.sv
}

function compile_tb {
    vlog -sv +acc -L rtl_lib -svinputport=net -work tb_lib ./axi4_lite_slave_tb.sv
}

function run {
    vsim -L rtl_lib -do axi4_lite_slave.do tb_lib.axi4_lite_slave_tb
}

for option in "$@"; do
    case $option in
        vhdl)
            init_lib
            compile_src_vhdl
            compile_tb;;
        sv)
            init_lib
            compile_src_sv
            compile_tb;;
        run)
            run;;
    esac
done