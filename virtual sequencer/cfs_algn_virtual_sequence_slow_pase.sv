`ifndef CFS_ALGN_VIRTUAL_SEQUENCE_SLOW_PACE_SV
    `define CFS_ALGN_VIRTUAL_SEQUENCE_SLOW_PACE_SV

    class cfs_algn_virtual_sequence_slow_pace extends cfs_algn_virtual_sequence_base;


    `uvm_object_utils(cfs_algn_virtual_sequence_slow_pace)

    function new(string name = "");
        super.new(name);
    endfunction

    virtual task body();
        fork
            begin
            end
            begin
            end
        join
    endtask

    endclass

`endif 