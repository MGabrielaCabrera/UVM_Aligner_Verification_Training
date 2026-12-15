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

            fork
                begin
                    cfs_algn_virtual_sequence_reg_access_random seq = cfs_algn_virtual_sequence_reg_access_random::type_id::create("seq");

                    void'(seq.randomize() with {
                        num_accesses == num_reg_accesses;
                    });

                    seq.start(env.virtual_sequencer);
                end
                begin
                    cfs_algn_virtual_sequence_reg_access_unmapped seq = cfs_algn_virtual_sequence_reg_access_unmapped::type_id::create("seq");

                    void'(seq.randomize() with {
                        num_accesses == num_unmapped_accesses;
                    });

                    seq.start(env.virtual_sequencer);
                end
            join

            #100ns;

            phase.drop_objection(this, "TEST_DONE");
        endtask
     endclass

`endif