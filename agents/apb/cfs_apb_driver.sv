`ifndef CFS_APB_DRIVER_SV
    `define CFS_APB_DRIVER_SV

    class cfs_apb_driver extends uvm_ext_driver#(.VIRTUAL_INTF(cfs_apb_vif), .ITEM_DRV(cfs_apb_item_drv));
        // Declaring agent config class to have access to the virtual 
        // interface through a pointer (in the agent class)
        cfs_apb_agent_config agent_config;

        `uvm_component_utils(cfs_apb_driver)
 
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

        // Function to handle the reset
        virtual function void handler_reset(uvm_phase phase);
            // We get the virtual interface from the agent config
            // using get_vif() to protect the encapsulation
            // of the virtual interface inside the agent config class
            cfs_apb_vif vif = agent_config.get_vif();

            super.handler_reset(phase);

            // Initialize the signals
            vif.paddr <= '0;
            vif.pwrite <= 0;
            vif.pwdata <= '0;
            vif.psel <= 0;
            vif.penable <= 0;
        endfunction

        protected virtual task driver_transaction(cfs_apb_item_drv item);
            cfs_apb_vif vif = agent_config.get_vif();

            `uvm_info("ITEM_START", $sformatf("Driving item: \"%s\": %s", item.get_full_name(), item.convert2string()), UVM_LOW)
            
            // Pre drive delay
            for (int i = 0; i < item.pre_drive_delay; i++) begin
                @(posedge vif.pclk);
            end

            // Setup phase
            vif.psel <= 1;
            vif.paddr <= item.addr;
            vif.pwrite <= bit'(item.dir);
            if (item.dir == CFS_APB_WRITE) begin
                vif.pwdata <= item.data;
            end

            @(posedge vif.pclk);
            vif.penable <= 1;

            @(posedge vif.pclk);
            // Access phase
            while(vif.pready !== 1) begin
                @(posedge vif.pclk);
            end

            // Once pready is one, we can deassert the signals
            vif.paddr <= 0;
            vif.pwrite <= 0;
            vif.pwdata <= 0;
            vif.psel <= 0;
            vif.penable <= 0;

            // Post drive delay
            for (int i = 0; i < item.post_drive_delay; i++) begin
                @(posedge vif.pclk);
            end

        endtask

    endclass
`endif