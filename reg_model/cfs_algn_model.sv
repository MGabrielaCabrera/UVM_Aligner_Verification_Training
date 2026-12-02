`ifndef CFS_ALGN_MODEL_SV
    `define CFS_ALGN_MODEL_SV

    `uvm_analysis_imp_decl(_in_rx)
    `uvm_analysis_imp_decl(_in_tx)

    class cfs_algn_model extends uvm_component implements uvm_ext_reset_handler;

        `uvm_component_utils(cfs_algn_model)

        // The register block must be declared as rand
        rand cfs_algn_reg_block reg_block;
        
        // Pointer to the env configuration so the register can have access
        // to information like the data width (used in the constraints)
        cfs_algn_env_config env_config;

        // Analysis implementation port for receiving information from the RX side
        uvm_analysis_imp_in_rx#(cfs_md_item_mon, cfs_algn_model) port_in_rx;
        
        // Analysis implementation port for receiving information from the TX side
        uvm_analysis_imp_in_tx#(cfs_md_item_mon, cfs_algn_model) port_in_tx;

        // Port for sneding the expected response on the RX interface
        uvm_analysis_port#(cfs_md_response) port_out_rx;

        // Port for sneding the expected response on the TX interface
        uvm_analysis_port#(cfs_md_item_mon) port_out_tx;

        // Port for sneding the expected interrupt request
        uvm_analysis_port#(bit) port_out_irq;

        // Model of the RX FIFO
        protected uvm_tlm_fifo#(cfs_md_item_mon) rx_fifo;

        // Intermediate buffer containing information ready to be aligned
        protected cfs_md_item_mon buffer[$];

        // Pointer to the process of the task pust_to_rx_fifo()
        local process process_push_to_rx_fifo;

        // Pointer to the process of the task build_buffer()
        local process process_build_buffer;
        
        function new(string name = "", uvm_component parent = null);
            super.new(.name(name), .parent(parent));

            port_in_rx = new("port_in_rx", this);
            port_in_tx = new("port_in_tx", this);
            port_out_rx = new("port_out_rx", this);
            port_out_tx = new("port_out_tx", this);
            port_out_irq = new("port_out_irq", this);

            rx_fifo = new("rx_fifo", this, 8);
        endfunction

        function  void build_phase(uvm_phase phase);
            super.build_phase(phase);

            if (reg_block ==null) begin
                reg_block = cfs_algn_reg_block::type_id::create(.name("reg_block"), .parent(this));
                reg_block.build();
                reg_block.lock_model(); // No more changes are wanted
            end
        endfunction

        virtual function void connect_phase(uvm_phase phase);
            cfs_algn_clr_cnt_drop cbs = cfs_algn_clr_cnt_drop::type_id::create("cbs", this);
            
            super.connect_phase(phase);
            
            //Connect the pointer to CNT_DROP
            cbs.cnt_drop = reg_block.STATUS.CNT_DROP;

            uvm_callbacks#(uvm_reg_field, cfs_algn_clr_cnt_drop)::add(reg_block.CTRL.CLR, cbs);
        endfunction

        virtual function void end_of_elaboration_phase(uvm_phase phase);
            super.end_of_elaboration_phase(phase);

            // Configuration of the data_width so the constraints can be set
            reg_block.CTRL.SET_ALGN_DATA_WIDTH(env_config.get_algn_data_width());
        endfunction

        virtual function void handler_reset(uvm_phase phase);
            reg_block.reset("HARD");

            kill_process(process_push_to_rx_fifo);
            kill_process(process_build_buffer);

            rx_fifo.flush();
            buffer = {};

            // Starting the intermediate buffer forever task, which will be used to store the 
            //incoming data from the RX FIFO
            build_buffer_nb();
        endfunction

        // Function to kill a process
        virtual function void kill_process(process p);
            if(p != null) begin
                p.kill();
                p = null;
            end
        endfunction

        // Get the expected RX response
        protected virtual function cfs_md_response get_exp_response(cfs_md_item_mon item);
            //Size of the access is 0.
            if(item.data.size() == 0) begin
                return CFS_MD_ERR;
            end
            
            //Illegal combination between size and offset: (aligner data width + offset) % size != 0
            if(((env_config.get_algn_data_width() / 8) + item.offset) % item.data.size() != 0) begin
                return CFS_MD_ERR;
            end
            
            //Illegal combination between size and offset: size + offset > aligner data width
            if(item.offset + item.data.size() > (env_config.get_algn_data_width() / 8)) begin
                return CFS_MD_ERR;
            end
            
            return CFS_MD_OKAY;
        endfunction

        // Function for setting IRQ.MAX_DROP flag
        protected virtual function void set_max_drop();
            void'(reg_block.IRQ.MAX_DROP.predict(1));
            
            `uvm_info("DEBUG", $sformatf("Drop counter reached max value - %0s: %0d",
                                        reg_block.IRQEN.MAX_DROP.get_full_name(),
                                        reg_block.IRQEN.MAX_DROP.get_mirrored_value()), UVM_NONE)
            
            if(reg_block.IRQEN.MAX_DROP.get_mirrored_value() == 1) begin
                port_out_irq.write(1);
            end
        endfunction

        // Function for setting the IRQ.RX_FIFO_FULL flag
        protected virtual function void set_rx_fifo_full();
            void'(reg_block.IRQ.RX_FIFO_FULL.predict(1));
            
            `uvm_info("DEBUG", $sformatf("RX FIFO became full - %0s: %0d",
                                        reg_block.IRQEN.RX_FIFO_FULL.get_full_name(),
                                        reg_block.IRQEN.RX_FIFO_FULL.get_mirrored_value()), UVM_NONE)
            
            if(reg_block.IRQEN.RX_FIFO_FULL.get_mirrored_value() == 1) begin
                port_out_irq.write(1);
            end
        endfunction

        //Function for setting IRQ.RX_FIFO_EMPTY flag
        protected virtual function void set_rx_fifo_empty();
            void'(reg_block.IRQ.RX_FIFO_EMPTY.predict(1));
            
            `uvm_info("DEBUG", $sformatf("RX FIFO became empty - %0s: %0d",
                                        reg_block.IRQEN.RX_FIFO_EMPTY.get_full_name(),
                                        reg_block.IRQEN.RX_FIFO_EMPTY.get_mirrored_value()), UVM_NONE)
            
            if(reg_block.IRQEN.RX_FIFO_EMPTY.get_mirrored_value() == 1) begin
                port_out_irq.write(1);
            end
        endfunction

        // Function for incrementing STATUS.CNT_DROP whenever an error is detected
        protected virtual function void inc_cnt_drop(cfs_md_response response);
            uvm_reg_data_t max_value = ('h1 << reg_block.STATUS.CNT_DROP.get_n_bits()) - 1;
            
            if(reg_block.STATUS.CNT_DROP.get_mirrored_value() < max_value) begin
                void'(reg_block.STATUS.CNT_DROP.predict(reg_block.STATUS.CNT_DROP.get_mirrored_value() + 1));
                
                `uvm_info("DEBUG", $sformatf("Increment %9s: %0d due to: %0s",
                                            reg_block.STATUS.CNT_DROP.get_full_name(),
                                            reg_block.STATUS.CNT_DROP.get_mirrored_value,
                                            response.name()), UVM_NONE)
                
                if(reg_block.STATUS.CNT_DROP.get_mirrored_value() == max_value) begin
                    set_max_drop();
                end
            end
        
        endfunction

        // Function to increment STATUS.RX_LVL whenever new data is pushed in Rx FIFO
        protected virtual function void inc_rx_lvl();
            void'(reg_block.STATUS.RX_LVL.predict(reg_block.STATUS.RX_LVL.get_mirrored_value() + 1));
            
            if(reg_block.STATUS.RX_LVL.get_mirrored_value() == rx_fifo.size()) begin
                set_rx_fifo_full();
            end
        endfunction

        //Function to decrement STATS.RX_LVL whenever data is popped from RX FIFO
        protected virtual function void dec_rx_lvl();
            void'(reg_block.STATUS.RX_LVL.predict(reg_block.STATUS.RX_LVL.get_mirrored_value() - 1));
            
            if(reg_block.STATUS.RX_LVL.get_mirrored_value() == 0) begin
                set_rx_fifo_empty();
            end
        endfunction

        // Task to push to RX FIFO the incoming data
        protected virtual task push_to_rx_fifo(cfs_md_item_mon item);
            rx_fifo.put(item); // push_to_rx_fifo is a task because put() is a task that
                               // waits until there is space in the FIFO.
            
            inc_rx_lvl();
            
            `uvm_info("DEBUG", $sformatf("RX FIFO push - new level: %0d, pushed entry: %0s",
                                        reg_block.STATUS.RX_LVL.get_mirrored_value(),
                                        item.convert2string()), UVM_NONE)
            
            port_out_rx.write(CFS_MD_OKAY);
        endtask

        //Task to pop from RX FIFO
        protected virtual task pop_from_rx_fifo(ref cfs_md_item_mon item);
            rx_fifo.get(item);
            
            dec_rx_lvl();
            
            `uvm_info("DEBUG", $sformatf("RX FIFO pop - new level: %0d, popped entry: %0s",
                                        reg_block.STATUS.RX_LVL.get_mirrored_value(),
                                        item.convert2string()), UVM_NONE)
        endtask

        //Task for building the buffer
        protected virtual task build_buffer(); 
            cfs_algn_vif vif = env_config.get_vif();
            
            forever begin // !!!
                int unsigned ctrl_size   = reg_block.CTRL.SIZE.get_mirrored_value();
                int unsigned ctrl_offset = reg_block.CTRL.OFFSET.get_mirrored_value();
                
                if((buffer.sum() with (item.data.size())) <= ctrl_size) begin
                    cfs_md_item_mon rx_item;
                    pop_from_rx_fifo(rx_item);
                    buffer.push_back(rx_item);
                end
                else begin
                    @(posedge vif.clk);
                end
            end
        endtask

        //Function start the build_buffer() task (non blocking)
        local virtual function void build_buffer_nb();
            if(process_build_buffer != null) begin
                `uvm_fatal("ALGORITHM_ISSUE", "Can not start two instances of build_buffer() tasks")
            end
            
            fork
                begin
                    process_build_buffer = process::self();
                    build_buffer();
                    process_build_buffer = null;
                end
            join_none
        
        endfunction

        // Function to push to RX FIFO incoming data (non blocking)
        local virtual function void push_to_rx_fifo_nb(cfs_md_item_mon item);
            if(process_push_to_rx_fifo != null) begin
                `uvm_fatal("ALGORITHM_ISSUE", "push_to_rx_fifo_nb() called while previous process is still running")
            end
            fork
                begin
                    process_push_to_rx_fifo = process::self();
                    push_to_rx_fifo(item);
                    process_push_to_rx_fifo = null;
                end
            join_none
        endfunction

        // Function called when the rx monitor sends information to the model.
        virtual function void write_in_rx(cfs_md_item_mon item_mon);
            if(item_mon.is_active()) begin
                cfs_md_response exp_response = get_exp_response(item_mon);
                
                case(exp_response)
                    CFS_MD_ERR : begin
                        inc_cnt_drop(exp_response);
                        
                        port_out_rx.write(exp_response);
                    end
                    CFS_MD_OKAY : begin
                        push_to_rx_fifo_nb(item_mon);
                    end
                    default : begin
                        `uvm_fatal("ALGORITHM_ISSUE", $sformatf("Un-supported value for response: %0s", exp_response.name()))
                    end
                endcase
            end
        endfunction

        // Function called when the tx monitor sends information to the model.
        virtual function void write_in_tx(cfs_md_item_mon item_mon);
            `uvm_info("DEBUG", $sformatf("Model received information from the TX agent: %0s", item_mon.convert2string()), UVM_NONE)
        endfunction


    endclass


`endif