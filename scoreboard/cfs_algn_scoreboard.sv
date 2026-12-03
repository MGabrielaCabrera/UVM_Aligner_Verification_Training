`ifndef CFS_ALGN_SCOREBOARD_SV
    `define CFS_ALGN_SCOREBOARD_SV

    `uvm_analysis_imp_decl(_in_model_rx)
    `uvm_analysis_imp_decl(_in_model_tx)
    `uvm_analysis_imp_decl(_in_model_irq)
    `uvm_analysis_imp_decl(_in_agent_rx)
    `uvm_analysis_imp_decl(_in_agent_tx)

    class cfs_algn_scoreboard extends uvm_component implements uvm_ext_reset_handler;
        
        // Pointer to the environment configuration class to have access to the virtual interface
        cfs_algn_env_config env_config;

        // Analysis port for receiving RX information from the model
        uvm_analysis_imp_in_model_rx#(cfs_md_response, cfs_algn_scoreboard) port_in_model_rx;

        // Analysis port for receiving TX information from the model
        uvm_analysis_imp_in_model_tx#(cfs_md_item_mon, cfs_algn_scoreboard) port_in_model_tx;

        // Analysis port for receiving IRQ information from the model
        uvm_analysis_imp_in_model_irq#(bit, cfs_algn_scoreboard) port_in_model_irq;

        // Analysis port for receiving RX information from the agents
        uvm_analysis_imp_in_agent_rx#(cfs_md_item_mon, cfs_algn_scoreboard) port_in_agent_rx;

        // Analysis port for receiving TX information from the agents
        uvm_analysis_imp_in_agent_tx#(cfs_md_item_mon, cfs_algn_scoreboard) port_in_agent_tx;


        `uvm_component_utils(cfs_algn_scoreboard)

        function new(string name = "", uvm_component parent);
            super.new(name, parent);

            port_in_model_rx = new("port_in_model_rx", this);
            port_in_model_tx = new("port_in_model_tx", this);
            port_in_model_irq = new("port_in_model_irq", this);
            port_in_agent_rx = new("port_in_agent_rx", this);
            port_in_agent_tx = new("port_in_agent_tx", this);
        endfunction

        virtual function void handler_reset(uvm_phase phase);
        endfunction

        virtual function void write_in_model_rx(cfs_md_response response);
        endfunction    

        virtual function void write_in_model_tx(cfs_md_item_mon item_mon);
        endfunction

        virtual function void write_in_model_irq(bit irq);
        endfunction

        virtual function void write_in_agent_rx(cfs_md_item_mon item_mon);
        endfunction

        virtual function void write_in_agent_tx(cfs_md_item_mon item_mon);
        endfunction
    endclass

`endif