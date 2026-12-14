`ifndef MEM_SEQUENCER_SV
`define MEM_SEQUENCER_SV

class mem_sequencer #(
    parameter type REQ = mem_seq_item
) extends uvm_sequencer #(REQ);

    `uvm_component_param_utils(mem_sequencer #(REQ))

    function new(string name = "mem_sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass
`endif