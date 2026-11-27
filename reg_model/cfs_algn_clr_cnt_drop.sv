`ifndef CFS_ALGN_CLR_CNT_DROP_SV
    `define CFS_ALGN_CLR_CNT_DROP_SV
    class cfs_algn_clr_cnt_drop extends uvm_reg_cbs;
        // Pointer to the CNT_DROP register field
        uvm_reg_field cnt_drop;

        `uvm_object_utils(cfs_algn_clr_cnt_drop)

        function new(string name = "");
            super.new(name);
        endfunction

        virtual function void post_predict(
            input uvm_reg_field fld,
            input uvm_reg_data_t previous,
            input uvm_reg_data_t value,
            input uvm_predict_e kind,
            input uvm_path_e path,
            input uvm_reg_map map
        );

        endfunction
    endclass

`endif
