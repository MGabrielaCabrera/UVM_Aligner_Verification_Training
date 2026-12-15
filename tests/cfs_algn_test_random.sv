`ifndef CFS_ALGN_TEST_RANDOM_SV
    `define CFS_ALGN_TEST_RANDOM_SV

class cfs_algn_test_random extends cfs_algn_test_base;
        
        // Number of MD RX transactions 
        protected int unsigned num_md_rx_transactions;

        // Mandatory for all the test classes to have the UVM macro to register
        // the class with the factory, enabling the core UVM infrastructure 
        // to work with your component.
        // The argument is the name of the class
        `uvm_component_utils(cfs_algn_test_random)

        function new(string name = "", uvm_component parent);
            super.new(name, parent);
            num_md_rx_transactions = 300;
        endfunction
        
        // The run phase is where the main stimulus generation and checking happens.
        virtual task run_phase(uvm_phase phase);
            uvm_status_e status;
            
            // Objection mechanim to control when the test ends. An objection
            // is like a counter. When you raise an objection, you are 
            // incrementing the counter, and when you drop an objection
            // you are decrementing the counter. When the counter goes
            // to zero, the test ends. 
            // As all the run_phases run in parallel, the UVM needs to know
            // when to finish, this is why the objection are used.
            phase.raise_objection(this, "TEST_DONE");
 
            #100ns;
            
            // In the background:
            fork 
                begin
                    cfs_md_sequence_response_forever_slave seq = cfs_md_sequence_response_forever_slave::type_id::create("seq");
                    seq.start(env.md_tx_agent.sequencer);
                end
            join_none

            repeat(2) begin
                if(env.model.is_empty() == 1) begin // If there is data to be processed in the model, we cannot configure the register,
                                                    // this could bring unpredictable scenariuous.
                    cfs_algn_virtual_sequence_reg_config seq = cfs_algn_virtual_sequence_reg_config::type_id::create("seq");
                    
                    void'(seq.randomize());
                    seq.start(env.virtual_sequencer);
                end

                repeat (num_md_rx_transactions)             begin
                    cfs_algn_virtual_sequence_rx seq = cfs_algn_virtual_sequence_rx::type_id::create("seq");
                    
                    seq.set_sequencer(env.virtual_sequencer);
                    void'(seq.randomize());
                    seq.start(env.virtual_sequencer);
                end

                // We wait sometime for the transactiosn to finish
                begin
                    cfs_algn_vif vif = env.env_config.get_vif();

                    repeat(100) begin
                        @(posedge vif.clk);
                    end
                end

                begin
                    cfs_algn_virtual_sequence_reg_status seq = cfs_algn_virtual_sequence_reg_status::type_id::create("seq");
                    
                    void'(seq.randomize());
                    seq.start(env.virtual_sequencer);
                end
            end

            #(500ns);
 
            phase.drop_objection(this, "TEST_DONE");
        endtask
     endclass

`endif