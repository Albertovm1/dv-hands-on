`ifndef RST_SEQUENCER_SV
`define RST_SEQUENCER_SV

class rst_sequencer #(
    parameter type REQ = rst_seq_item
) extends uvm_sequencer #(REQ);

    `uvm_component_param_utils(rst_sequencer #(REQ))

    function new(string name = "rst_sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass
`endif