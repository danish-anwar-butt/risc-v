package ctrl_pkg;

  // Immediate format select (drives imm_gen)
  typedef enum logic [2:0] {
    IMM_I,   // 0: loads, OP-IMM, JALR
    IMM_S,   // 1: stores
    IMM_B,   // 2: branches
    IMM_U,   // 3: LUI, AUIPC
    IMM_J,   // 4: JAL
    IMM_Z    // 5: CSR immediates (zimm)
  } imm_sel_e;

  // Register write-back source
  typedef enum logic [1:0] {
    WB_ALU,  // ALU result
    WB_MEM,  // load data
    WB_PC4   // PC + 4 (JAL/JALR link)
  } wb_sel_e;

  // ALU operand A source
  typedef enum logic [1:0] {
    A_RS1,   // register rs1
    A_PC,    // program counter (AUIPC)
    A_ZERO   // constant 0 (LUI)
  } a_sel_e;

  // First-level ALU operation class (decoded further by alu_ctrl)
  typedef enum logic [1:0] {
    ALUOP_ADD,   // force add (address calc)
    ALUOP_BR,    // branch compare, uses funct3
    ALUOP_FUNC   // decode from funct3/funct7
  } alu_op_e;

  // The control word produced by ctrl_rom
  typedef struct packed {
    logic      valid;      // 0 = illegal instruction
    logic      reg_write;
    logic      alu_b_imm;  // ALU operand B: 1 = imm, 0 = rs2
    a_sel_e    a_sel;
    logic      mem_read;
    logic      mem_write;
    wb_sel_e   wb_sel;
    logic      branch;
    logic      jump;       // JAL or JALR
    logic      jalr;       // target = rs1 + imm instead of pc + imm
    imm_sel_e  imm_sel;
    alu_op_e   alu_op;
  } ctrl_t;

endpackage