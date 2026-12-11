`ifndef CFS_ALGN_ENV_SV
    `define CFS_ALGN_ENV_SV
        class cfs_algn_env#(int unsigned ALGN_DATA_WIDTH = 32) extends uvm_env implements uvm_ext_reset_handler;

            // Environment configuration
            cfs_algn_env_config env_config;

            cfs_apb_agent apb_agent;

            cfs_md_agent_master#(ALGN_DATA_WIDTH) md_rx_agent;
            cfs_md_agent_slave#(ALGN_DATA_WIDTH) md_tx_agent;

            // Model handler
            cfs_algn_model model;

            // Register predictor handler
            cfs_algn_reg_predictor#(cfs_apb_item_mon) predictor;
    
            // Scoreboard handler
            cfs_algn_scoreboard scoreboard;

            // Coverage handler
            cfs_algn_coverage coverage;

            // Virtual sequencer handler
            cfs_algn_virtual_sequencer virtual_sequencer;

            // Mandatory for all the test classes to have the UVM macro to register
            // the class with the factory, enabling the core UVM infrastructure 
            // to work with your component.
            // The argument is the name of the class
            `uvm_component_param_utils(cfs_algn_env#(ALGN_DATA_WIDTH))

            function new(string name = "", uvm_component parent);
                super.new(name, parent);
            endfunction

            virtual function void build_phase(uvm_phase phase);
                super.build_phase(phase);

                env_config = cfs_algn_env_config::type_id::create("env_config", this);
                env_config.set_algn_data_width(ALGN_DATA_WIDTH);
                env_config.set_has_checks(1);

                // We create the APB agent and set it as a child of the environment
                apb_agent = cfs_apb_agent::type_id::create("apb_agent", this);
            
                // MD agents
                md_rx_agent = cfs_md_agent_master#(ALGN_DATA_WIDTH)::type_id::create("md_rx_agent", this);
                
                // This is normally how the profesional projects works in terms of the agent_configuration. 
                // However for this project, only TX agent would use the agent_config from the database:
                begin
                    cfs_md_agent_config_slave#(ALGN_DATA_WIDTH) agent_config = cfs_md_agent_config_slave#(ALGN_DATA_WIDTH)::type_id::create("agent_config", this);

                    // The struck_threshold is changed. So, the agent_config is set in the database with the new value.
                    agent_config.set_stuck_threshold(100);


                    // In the configuration of the database, it is specified that the agent_config is only for the md_tx_agent      
                    uvm_config_db#(uvm_ext_pkg::uvm_ext_agent_config#(.VIRTUAL_INTF(virtual cfs_md_if#(ALGN_DATA_WIDTH))))::set(this, "md_tx_agent", "agent_config", agent_config);
                end
                
                md_tx_agent = cfs_md_agent_slave#(ALGN_DATA_WIDTH)::type_id::create("md_tx_agent", this);

                model = cfs_algn_model::type_id::create("model", this);
            
                predictor = cfs_algn_reg_predictor#(cfs_apb_item_mon)::type_id::create("predictor", this);
            
                scoreboard = cfs_algn_scoreboard::type_id::create("scoreboard", this);
            
                if(env_config.get_has_coverage()) begin
                    coverage = cfs_algn_coverage::type_id::create("coverage", this);
                end 

                virtual_sequencer = cfs_algn_virtual_sequencer::type_id::create("virtual_sequencer", this);
            endfunction

            virtual function void connect_phase(uvm_phase phase);
                cfs_algn_vif vif;
                string vif_name = "vif";
                
                cfs_apb_reg_adapter adapter = cfs_apb_reg_adapter::type_id::create("adapter", this);
                
                super.connect_phase(phase);

                if(!uvm_config_db#(cfs_algn_vif)::get(this, "", vif_name, vif)) begin
                    `uvm_fatal("NO_VIF", $sformatf("Could not get from the database the virtual interface using name \"%0s\"", vif_name))
                end
                else begin
                    env_config.set_vif(vif);
                end

                predictor.adapter = adapter;
                predictor.map = model.reg_block.default_map;
                predictor.env_config = env_config;

                // Connection between the APB agent and the predictor, so the predictor can receive the bus transactions from the monitor
                apb_agent.monitor.output_port.connect(predictor.bus_in);

                // Connection between the reg_block and the sequencer, so the predictor can send the register operations to the sequencer
                model.reg_block.default_map.set_sequencer(apb_agent.sequencer, adapter);

                // Connecting the config pointer of the model (need for the constraints as they need the width_size)
                model.env_config = env_config;

                // Pass the information from the MD agents to the model
                md_rx_agent.monitor.output_port.connect(model.port_in_rx);
                md_tx_agent.monitor.output_port.connect(model.port_in_tx);

                // Scoreboard connections
                scoreboard.env_config = env_config;

                model.port_out_rx.connect(scoreboard.port_in_model_rx);
                model.port_out_tx.connect(scoreboard.port_in_model_tx);
                model.port_out_irq.connect(scoreboard.port_in_model_irq);
                md_rx_agent.monitor.output_port.connect(scoreboard.port_in_agent_rx);
                md_tx_agent.monitor.output_port.connect(scoreboard.port_in_agent_tx);

                if (coverage != null) begin
                    model.port_out_split_info.connect(coverage.port_in_split_info);
                end

                virtual_sequencer.apb_sequencer = apb_agent.sequencer;
                virtual_sequencer.md_rx_sequencer = cfs_md_sequencer_master_base'(md_rx_agent.sequencer);
                virtual_sequencer.md_tx_sequencer = cfs_md_sequencer_slave_base'(md_tx_agent.sequencer);
                virtual_sequencer.model = model;
   
            endfunction

            virtual function void handler_reset(uvm_phase phase);
                model.handler_reset(phase);
                scoreboard.handler_reset(phase);

                if (coverage != null) begin
                    coverage.handler_reset(phase);
                end
            endfunction

            protected virtual task wait_reset_start();
                apb_agent.agent_config.wait_reset_start();
            endtask

            protected virtual task wait_reset_end();
                apb_agent.agent_config.wait_reset_end();
            endtask

            virtual task run_phase(uvm_phase phase);
                forever begin
                    wait_reset_start();
                    handler_reset(phase);
                    wait_reset_end();
                end
            endtask
        endclass
`endif