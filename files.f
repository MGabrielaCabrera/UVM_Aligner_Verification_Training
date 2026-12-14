+incdir+./agents/apb
+incdir+./agents/apb/sequences
+incdir+./env
+incdir+./tests

$UVM_HOME/src/uvm_pkg.sv
./agents/uvm_ext/uvm_ext_pkg.sv
./agents/apb/cfs_apb_pkg.sv
./agents/md/cfs_md_pkg.sv
./env/cfs_algn_env.sv
./tests/cfs_algn_test_pkg.sv
./tb/testbench.sv
./reg_model/cfs_algn_reg_pkg.sv

# First, we enable all the msg UVM_NONE
+uvm_set_verbosity=uvm_test_top*,_ALL_,UVM_NONE,time,0

//+uvm_set_verbosity=*,RX_FIFO,UVM_MEDIUM,time,0

+uvm_set_verbosity=*,REG_PREDICT,UVM_HIGH,time,0 
+uvm_set_verbosity=*md_*agent.monitor*,ITEM_END,UVM_LOW,time,0