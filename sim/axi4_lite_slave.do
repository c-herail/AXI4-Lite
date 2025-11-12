onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -noupdate /axi4_lite_slave_tb/DUT/aclk
add wave -noupdate /axi4_lite_slave_tb/DUT/aresetn

add wave -noupdate -divider {AR channel}
add wave -noupdate                    /axi4_lite_slave_tb/DUT/arprot
add wave -noupdate -radix hexadecimal /axi4_lite_slave_tb/DUT/araddr
add wave -noupdate                    /axi4_lite_slave_tb/DUT/arvalid
add wave -noupdate                    /axi4_lite_slave_tb/DUT/arready

add wave -noupdate -divider {R channel}
add wave -noupdate -radix hexadecimal /axi4_lite_slave_tb/DUT/rdata
add wave -noupdate                    /axi4_lite_slave_tb/DUT/rvalid
add wave -noupdate                    /axi4_lite_slave_tb/DUT/rready
add wave -noupdate                    /axi4_lite_slave_tb/DUT/rresp

add wave -noupdate -divider {AW channel}
add wave -noupdate                    /axi4_lite_slave_tb/DUT/awprot
add wave -noupdate -radix hexadecimal /axi4_lite_slave_tb/DUT/awaddr
add wave -noupdate                    /axi4_lite_slave_tb/DUT/awvalid
add wave -noupdate                    /axi4_lite_slave_tb/DUT/awready

add wave -noupdate -divider {W channel}
add wave -noupdate                    /axi4_lite_slave_tb/DUT/wstrb
add wave -noupdate -radix hexadecimal /axi4_lite_slave_tb/DUT/wdata
add wave -noupdate                    /axi4_lite_slave_tb/DUT/wvalid
add wave -noupdate                    /axi4_lite_slave_tb/DUT/wready

add wave -noupdate -divider {B channel}
add wave -noupdate /axi4_lite_slave_tb/DUT/bresp
add wave -noupdate /axi4_lite_slave_tb/DUT/bvalid
add wave -noupdate /axi4_lite_slave_tb/DUT/bready

add wave -noupdate -divider {REGISTERS}
add wave -noupdate -radix hexadecimal /axi4_lite_slave_tb/DUT/regs

add wave -noupdate -divider {INTERNAL SIGNALS}
add wave -noupdate                /axi4_lite_slave_tb/DUT/wr_current_state
add wave -noupdate                /axi4_lite_slave_tb/DUT/wr_next_state
add wave -noupdate                /axi4_lite_slave_tb/DUT/wr_error
add wave -noupdate -radix unsigned /axi4_lite_slave_tb/DUT/wr_index
add wave -noupdate                /axi4_lite_slave_tb/DUT/rd_current_state
add wave -noupdate                /axi4_lite_slave_tb/DUT/rd_next_state
add wave -noupdate -radix unsigned /axi4_lite_slave_tb/DUT/rd_index

run 500 ns