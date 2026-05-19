module processor(
    input clock, 
    input reset,
    
    // GRADER OUTPUTS
    output [31:0] dmem_data_in,
    output [11:0] dmem_address,
    
    // MMIO Interface (NEW)
    output [31:0] mmio_address,
    output [31:0] mmio_writedata,
    input  [31:0] mmio_readdata,
    output mmio_write,
    output mmio_read
);

    //////////////////////////////////////
    // YOUR PROCESSOR INTERNAL SIGNALS
    //////////////////////////////////////
    
    // Example signals - adjust based on your actual processor design
    wire [31:0] pc;
    wire [31:0] instruction;
    wire [31:0] alu_result;
    wire [31:0] mem_address_full;  // 32-bit memory address from your processor
    wire [31:0] mem_writedata;
    wire [31:0] mem_readdata;
    wire mem_write_enable;
    wire mem_read_enable;
    
    //////////////////////////////////////
    // ADDRESS DECODING
    //////////////////////////////////////
    // If address starts with 0xFFFF, it's MMIO
    // Otherwise, it's regular DMEM
    
    wire is_mmio = (mem_address_full[31:16] == 16'hFFFF);
    wire is_dmem = ~is_mmio;
    
    // MMIO outputs
    assign mmio_address = mem_address_full;
    assign mmio_writedata = mem_writedata;
    assign mmio_write = mem_write_enable & is_mmio;
    assign mmio_read = mem_read_enable & is_mmio;
    
    // DMEM signals
    wire [11:0] dmem_addr = mem_address_full[11:0];  // Only lower 12 bits for DMEM
    wire dmem_wren = mem_write_enable & is_dmem;
    wire [31:0] dmem_q;
    
    // Mux between DMEM and MMIO read data
    assign mem_readdata = is_mmio ? mmio_readdata : dmem_q;
    
    //////////////////////////////////////
    // GRADER OUTPUTS
    //////////////////////////////////////
    assign dmem_address = dmem_addr;
    assign dmem_data_in = mem_writedata;
    
    //////////////////////////////////////
    // YOUR PROCESSOR CORE
    //////////////////////////////////////
    
    // TODO: Replace this with your actual processor implementation
    // This is just a placeholder structure
    
    // PC register
    reg [31:0] pc_reg;
    always @(posedge clock) begin
        if (reset)
            pc_reg <= 32'h0;
        else
            pc_reg <= pc_reg + 32'd4;  // Simple increment
    end
    assign pc = pc_reg;
    
    // For now, placeholder assignments
    assign mem_address_full = alu_result;  // Connect to your ALU result
    assign mem_writedata = 32'h0;          // Connect to your register file output
    assign mem_write_enable = 1'b0;        // Connect to your control signals
    assign mem_read_enable = 1'b0;         // Connect to your control signals
    
    //////////////////////////////////////
    // INSTRUCTION MEMORY
    //////////////////////////////////////
    imem myimem(
        .address(pc[11:0]),  // Use PC as address
        .clken(1'b1),
        .clock(clock),
        .q(instruction)
    );
    
    //////////////////////////////////////
    // DATA MEMORY
    //////////////////////////////////////
    dmem mydmem(
        .address(dmem_addr),
        .clock(clock),
        .data(mem_writedata),
        .wren(dmem_wren),
        .q(dmem_q)
    );
    
endmodule