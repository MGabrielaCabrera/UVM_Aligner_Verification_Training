`ifndef CFS_ALGN_VIRTUAL_SEQUENCE_REG_CONFIG_SV
    `define CFS_ALGN_VIRTUAL_SEQUENCE_REG_CONFIG_SV

    class cfs_algn_virtual_sequence_reg_config extends cfs_algn_virtual_sequence_base;

        `uvm_object_utils(cfs_algn_virtual_sequence_reg_config)

        function new(string name = "");
            super.new(name);
        endfunction

        virtual task body();
            uvm_reg registers[$];
            uvm_status_e status;
            
            p_sequencer.model.reg_block.get_registers(registers); // Getting all the registers
            
            for(int reg_idx = registers.size() - 1; reg_idx >= 0; reg_idx--) begin
                // We filter for the write option registers
                if(!(registers[reg_idx].get_rights() inside {"RW", "WO"})) begin
                    registers.delete(reg_idx);
                end
            end
            
            registers.shuffle(); // To access them in a random order
            
            foreach(registers[reg_idx]) begin
                void'(registers[reg_idx].randomize()); // Randomizing the register value
                registers[reg_idx].update(status);
            end 
        endtask
    endclass

`endif