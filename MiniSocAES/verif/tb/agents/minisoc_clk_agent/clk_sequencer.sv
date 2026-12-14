`ifndef CLK_SEQUENCER_SV
`define CLK_SEQUENCER_SV

class clk_sequencer #(
    parameter type REQ = clk_seq_item
) extends uvm_sequencer #(REQ);

    `uvm_component_param_utils(clk_sequencer #(REQ))

    function new(string name = "clk_sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass
`endif