`ifndef CFS_ALGN_ENV_CONFIG_SV
    `define CFS_ALGN_ENV_CONFIG_SV

    class cfs_algn_env_config extends uvm_component;

        // Virtual interface
        protected cfs_algn_vif vif;

        // Switch to enable checks
        local bit has_checks;

        // Switch to enable coverage

        local bit has_coverage;

        // Aligner data_width
        local int unsigned algn_data_width;

        // Threshold in clock cycles, in which to wait for the RX response (scoreboard)
        local int unsigned exp_rx_response_threshold;

       // Threshold in clock cycles, in which to wait for the TX item (scoreboard)
        local int unsigned exp_tx_item_threshold;

        // Threshold in clock cycles, in which to wait for the IRQ (scoreboard)
        local int unsigned exp_irq_threshold;

        `uvm_component_utils(cfs_algn_env_config)

        function new(string name = "", uvm_component parent = null);
            super.new(name, parent);

            has_checks = 1;
            has_coverage = 1;
            algn_data_width = 8;
            exp_rx_response_threshold = 10;
            exp_tx_item_threshold = 10;
            exp_irq_threshold = 10;
        endfunction

        virtual function bit get_has_checks();
            return has_checks;
        endfunction

        virtual function void set_has_checks(bit value);
            has_checks = value;
        endfunction

        virtual function int unsigned get_algn_data_width();
            return algn_data_width;
        endfunction

        virtual function void set_algn_data_width(int unsigned value);
            if(value < 8) begin
                `uvm_fatal("ALGORITHM_ISSUE", $sformatf("Aligner data width must be greater than or equal to 8. Current value: %0d", value));
            end
            
            if ($countones(value) != 1) begin
                `uvm_fatal("ALGORITHM_ISSUE", $sformatf("Aligner data width must be a power of 2. Current value: %0d", value));
            end

            algn_data_width = value;
        endfunction

        virtual function cfs_algn_vif get_vif();
            return vif;
        endfunction

        virtual function void set_vif(cfs_algn_vif value);
            if (vif == null) begin
                vif = value;
            end
            else begin
                `uvm_fatal("ALGORITHM_ISSUE", "Trying to set the virtual interface more than once")
            end
        endfunction

        virtual function void start_of_simulation_phase(uvm_phase phase);
            super.start_of_simulation_phase(phase);
            
            if(get_vif() == null) begin
                `uvm_fatal("ALGORITHM_ISSUE", "The Aligner virtual interface is not configured at \"Start of simulation\" phase")
            end
            else begin
                `uvm_info("ALGN_CONFIG", "The Aligner virtual interface is configured at \"Start of simulation\" phase", UVM_DEBUG)
            end
        endfunction

        virtual function int unsigned get_exp_rx_response_threshold();
            return exp_rx_response_threshold;
        endfunction

        virtual function void set_exp_rx_response_threshold(int unsigned value);
            exp_rx_response_threshold = value;
        endfunction

        virtual function int unsigned get_exp_tx_item_threshold();
            return exp_tx_item_threshold;
        endfunction

        virtual function void set_exp_tx_item_threshold(int unsigned value);
            exp_tx_item_threshold = value;
        endfunction

        virtual function int unsigned get_exp_irq_threshold();
            return exp_irq_threshold;
        endfunction

        virtual function void set_exp_irq_threshold(int unsigned value);
            exp_irq_threshold = value;
        endfunction

        virtual function bit get_has_coverage();
            return has_coverage;
        endfunction

        virtual function void set_has_coverage(bit value);
            has_coverage = value;
        endfunction
    endclass
`endif