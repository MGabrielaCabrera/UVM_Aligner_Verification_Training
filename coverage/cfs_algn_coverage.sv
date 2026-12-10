`ifndef CFS_ALGN_COVERAGE_SV
    `define CFS_ALGN_COVERAGE_SV

    class cfs_algn_coverage extends uvm_component implements uvm_ext_reset_handler;
        `uvm_component_utils(cfs_algn_coverage)

        function new(string name = "", uvm_component parent);
            super.new(name, parent);
        endfunction

        virtual function void handler_reset(uvm_phase phase);
        endfunction
    
    endclass

`endif