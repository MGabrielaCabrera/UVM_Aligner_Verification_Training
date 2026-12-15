`ifndef CFS_ALGN_TEST_REG_ACCESS_SV
    `define CFS_ALGN_TEST_REG_ACCESS_SV
     class cfs_algn_test_reg_access extends cfs_algn_test_base;

        // Number of register accesses
        protected int unsigned num_reg_accesses;

        // Number of unmapped accesses
        protected int unsigned num_unmapped_accesses;

        // Mandatory for all the test classes to have the UVM macro to register
        // the class with the factory, enabling the core UVM infrastructure 
        // to work with your component.
        // The argument is the name of the class
        `uvm_component_utils(cfs_algn_test_reg_access)

        function new(string name = "", uvm_component parent);
            super.new(name, parent);

            num_reg_accesses = 100;
            num_unmapped_accesses = 100;
        endfunction
        
        // The run phase is where the main stimulus generation and checking happens.
        virtual task run_phase(uvm_phase phase);

            uvm_status_e status;
            uvm_reg_data_t data;

            // Objection mechanim to control when the test ends. An objection
            // is like a counter. When you raise an objection, you are 
            // incrementing the counter, and when you drop an objection
            // you are decrementing the counter. When the counter goes
            // to zero, the test ends. 
            // As all the run_phases run in parallel, the UVM needs to know
            // when to finish, this is why the objection are used.
            phase.raise_objection(this, "TEST_DONE");
 
            #100ns;

            // We want to create illigal situations, to be able to trigger the 
            // callback.
            repeat(2) begin
                cfs_md_sequence_simple_master seq_simple = cfs_md_sequence_simple_master::type_id::create("seq_simple");
                seq_simple.set_sequencer(env.md_rx_agent.sequencer);

                void'(seq_simple.randomize() with { 
                item.data.size() == 3; // Illigal
                item.offset      == 0;
                });
                seq_simple.start(env.md_rx_agent.sequencer);
            end

            // DONT do this in real projects, this is normally done by the model
            void'(env.model.reg_block.STATUS.CNT_DROP.predict(2));

            // Reading the STATUS register
            env.model.reg_block.STATUS.read(status, data);

            // Clear the drop count
            env.model.reg_block.CTRL.CLR.set(1);
            env.model.reg_block.CTRL.update(status);

            // Reading the STATUS register
            env.model.reg_block.STATUS.read(status, data);

            // Writing in the CTRL register
            begin

                cfs_algn_seq_reg_config seq = cfs_algn_seq_reg_config::type_id::create("seq", this);

                seq.reg_block = env.model.reg_block;

                seq.start(env.model.reg_block.default_map.get_sequencer());

                /*cfs_apb_sequence_simple seq_simple = cfs_apb_sequence_simple::type_id::create("seq_simple");

                void'(seq_simple.randomize() with {
                    item.addr == 'h0;
                    item.dir  == CFS_APB_WRITE;
                    item.data == 32'h00000200;
                });

                seq_simple.start(env.apb_agent.sequencer);*/
            end

            //Read from CTRL register
            begin

                env.model.reg_block.CTRL.read(status, data);

                /*cfs_apb_sequence_simple seq_simple = cfs_apb_sequence_simple::type_id::create("seq_simple");

                void'(seq_simple.randomize() with {
                    item.addr == 'h0;
                    item.dir  == CFS_APB_READ;
                });

                seq_simple.start(env.apb_agent.sequencer);*/
            end      
          
            #100ns;

            phase.drop_objection(this, "TEST_DONE");
        endtask
     endclass

`endif