// ---------------------------------------------------------------------------
// ccnoc_pkg : shared types and constants
// ---------------------------------------------------------------------------
`timescale 1ns/1ps
package ccnoc_pkg;

  localparam int ID_W    = 4;              // up to 16 nodes
  localparam int ADDR_W  = 16;             // byte address
  localparam int WORD_W  = 32;
  localparam int LINE_W  = 128;            // 4 words per line
  localparam int OFF_W   = 4;              // byte offset inside a line
  localparam int LADDR_W = ADDR_W - OFF_W; // line address

  // Router port numbering
  localparam int P_LOCAL = 0;
  localparam int P_NORTH = 1;
  localparam int P_EAST  = 2;
  localparam int P_SOUTH = 3;
  localparam int P_WEST  = 4;
  localparam int N_PORTS = 5;

  // Core operations
  localparam logic [1:0] OP_LOAD    = 2'd0;
  localparam logic [1:0] OP_STORE   = 2'd1;
  localparam logic [1:0] OP_AMOADD  = 2'd2;  // returns old value
  localparam logic [1:0] OP_AMOSWAP = 2'd3;  // returns old value

  // MESI states (L1)
  localparam logic [1:0] ST_I = 2'd0;
  localparam logic [1:0] ST_S = 2'd1;
  localparam logic [1:0] ST_E = 2'd2;
  localparam logic [1:0] ST_M = 2'd3;

  // Directory states
  localparam logic [1:0] DS_I  = 2'd0;  // no cached copy
  localparam logic [1:0] DS_S  = 2'd1;  // one or more shared copies
  localparam logic [1:0] DS_EM = 2'd2;  // single owner, E or M

  // Message types
  // VN0 : L1 -> home directory
  localparam logic [3:0] MSG_GETS     = 4'd0;
  localparam logic [3:0] MSG_GETM     = 4'd1;
  localparam logic [3:0] MSG_PUTM     = 4'd2;   // dirty eviction, carries data
  localparam logic [3:0] MSG_PUTE     = 4'd3;   // clean-exclusive eviction
  // VN1 : home directory -> L1
  localparam logic [3:0] MSG_INV      = 4'd4;
  localparam logic [3:0] MSG_FWD_GETS = 4'd5;
  localparam logic [3:0] MSG_FWD_GETM = 4'd6;
  // VN2 : responses, always sunk by the receiver
  localparam logic [3:0] MSG_DATA_S   = 4'd8;   // to L1, grant S
  localparam logic [3:0] MSG_DATA_E   = 4'd9;   // to L1, grant E
  localparam logic [3:0] MSG_DATA_M   = 4'd10;  // to L1, grant M
  localparam logic [3:0] MSG_WB_ACK   = 4'd11;  // to L1
  localparam logic [3:0] MSG_INV_ACK  = 4'd12;  // to directory
  localparam logic [3:0] MSG_WB_DATA  = 4'd13;  // to directory
  localparam logic [3:0] MSG_UNBLOCK  = 4'd14;  // to directory

  typedef struct packed {
    logic [ID_W-1:0]    dst;
    logic [ID_W-1:0]    src;
    logic [ID_W-1:0]    req;    // original requester (used by forwards)
    logic [3:0]         mtype;
    logic [LADDR_W-1:0] laddr;
    logic [LINE_W-1:0]  data;
  } flit_t;

  // The control fields come first, so a network whose messages carry no data
  // only needs the top CTRL_W bits of a flit.
  localparam int CTRL_W = 3*ID_W + 4 + LADDR_W;
  localparam int FLIT_W = CTRL_W + LINE_W;

endpackage
