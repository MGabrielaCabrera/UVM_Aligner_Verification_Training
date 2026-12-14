`ifndef CFS_APB_MONITOR_SV
    `define CFS_APB_MONITOR_SV

    class cfs_apb_monitor extends uvm_ext_monitor#(.VIRTUAL_INTF(cfs_apb_vif), .ITEM_MON(cfs_apb_item_mon));
        
        cfs_apb_agent_config agent_config;

        `uvm_component_utils(cfs_apb_monitor)

        function new(string name = "", uvm_component parent);
            super.new(name, parent);

        endfunction

        // Temporary solution for the agent.config to be accessible from the monitor class
        virtual function void end_of_elaboration_phase(uvm_phase phase);
            super.end_of_elaboration_phase(phase);

            if($cast(agent_config, super.agent_config) == 0) begin
            `uvm_fatal("ALGORITHM_ISSUE", $sformatf("Could not cast %0s to %0s", 
                super.agent_config.get_type_name(), cfs_apb_agent_config::type_id::type_name))
            end
        endfunction

        protected virtual task collect_transaction();
            cfs_apb_vif vif = agent_config.get_vif();

            cfs_apb_item_mon item = ITEM_MON::type_id::create("item", this);

            while(vif.psel == 0) begin
                @(posedge vif.pclk);
                item.prev_item_delay++;
            end
            
            // We sample the address and data
            item.addr = vif.paddr;
            item.dir = cfs_apb_dir'(vif.pwrite);

            if (item.dir == CFS_APB_WRITE) begin
                item.data = vif.pwdata;
            end

            // The length is initialize to one
            item.length = 1;

            @(posedge vif.pclk);
            item.length++;

            // We wait for the transaction to complete by waiting for pready to be high
            while(vif.pready == 0) begin
                @(posedge vif.pclk);
                item.length++;

                if (agent_config.get_has_checks()) begin
                    if (item.length > agent_config.get_stuck_threshold()) begin
                        `uvm_error("PROTOCOL_ERROR", $sformatf("APB transfer reached the stuck threshold of %0d clock cycles", item.length))
                    end
                end
            end

            // We sample the response
            item.response = cfs_apb_response'(vif.pslverr);

            if (item.dir == CFS_APB_READ) begin
                item.data = vif.prdata;
            end

            output_port.write(item);
            
            
            `uvm_info("ITEM_END", $sformatf("Monitored item:: %0s", item.convert2string()), UVM_LOW)

            // Waiting one clock cycle before exiting the task
            @(posedge vif.pclk);
        endtask

    endclass
`endif