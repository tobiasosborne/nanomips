# =============================================================================
# Nano MIPS Top-Level Makefile
# =============================================================================
# Target: Lattice iCE40UP5K (UPduino v3.1)
# =============================================================================

# Project settings
PROJECT     = nanomips
TOP         = nanomips_top
DEVICE      = up5k
PACKAGE     = sg48
FREQ        = 12

# Directories
RTL_DIR     = rtl
TB_DIR      = tb
SYNTH_DIR   = synth
BUILD_DIR   = build
SW_DIR      = sw

# Source files
RTL_CORE    = $(wildcard $(RTL_DIR)/core/*.v)
RTL_MEM     = $(wildcard $(RTL_DIR)/mem/*.v)
RTL_PERIPH  = $(wildcard $(RTL_DIR)/periph/*.v)
RTL_TOP     = $(wildcard $(RTL_DIR)/*.v)
RTL_SRCS    = $(RTL_TOP) $(RTL_CORE) $(RTL_MEM) $(RTL_PERIPH)

# Include paths
INCLUDES    = -I$(RTL_DIR)

# Constraint file
PCF         = $(SYNTH_DIR)/upduino.pcf

# Default program to load into instruction memory
PROGRAM     ?= $(BUILD_DIR)/led_cycle.hex

# Build outputs
JSON        = $(BUILD_DIR)/$(PROJECT).json
ASC         = $(BUILD_DIR)/$(PROJECT).asc
BIN         = $(BUILD_DIR)/$(PROJECT).bin
RPT         = $(BUILD_DIR)/$(PROJECT).rpt

# Simulation outputs
SIM_VVP     = $(BUILD_DIR)/sim.vvp
SIM_VCD     = $(BUILD_DIR)/sim.vcd

# Tools
YOSYS       = yosys
NEXTPNR     = nextpnr-ice40
ICEPACK     = icepack
ICEPROG     = iceprog
IVERILOG    = iverilog
VVP         = vvp
GTKWAVE     = gtkwave

# =============================================================================
# Default target
# =============================================================================
.PHONY: all
all: $(BIN)

# =============================================================================
# Build directory
# =============================================================================
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

# =============================================================================
# Synthesis
# =============================================================================
.PHONY: synth
synth: $(JSON)

$(JSON): $(RTL_SRCS) $(PROGRAM) | $(BUILD_DIR)
	@echo "=== Synthesizing with Yosys ==="
	@echo "Loading program: $(PROGRAM)"
	$(YOSYS) -p "read_verilog -DIMEM_INIT_FILE=\"$(PROGRAM)\" $(INCLUDES) $(RTL_SRCS); \
	             synth_ice40 -top $(TOP) -json $@" \
	         2>&1 | tee $(BUILD_DIR)/synth.log

# =============================================================================
# Place and Route
# =============================================================================
.PHONY: pnr
pnr: $(ASC)

$(ASC): $(JSON) $(PCF)
	@echo "=== Place and Route with nextpnr ==="
	$(NEXTPNR) --$(DEVICE) --package $(PACKAGE) \
	           --json $(JSON) \
	           --pcf $(PCF) \
	           --asc $@ \
	           --freq $(FREQ) \
	           2>&1 | tee $(BUILD_DIR)/pnr.log

# =============================================================================
# Bitstream generation
# =============================================================================
$(BIN): $(ASC)
	@echo "=== Generating bitstream ==="
	$(ICEPACK) $(ASC) $@

# =============================================================================
# Resource report
# =============================================================================
.PHONY: report
report: $(ASC)
	@echo "=== Resource Usage ==="
	icebox_stat $(ASC)

# =============================================================================
# Program FPGA
# =============================================================================
.PHONY: prog
prog: $(BIN)
	@echo "=== Programming FPGA ==="
	$(ICEPROG) $(BIN)

# Program to flash
.PHONY: flash
flash: $(BIN)
	@echo "=== Programming Flash ==="
	$(ICEPROG) -S $(BIN)

# =============================================================================
# Simulation
# =============================================================================
.PHONY: sim
sim: $(SIM_VVP)
	@echo "=== Running simulation ==="
	$(VVP) $(SIM_VVP)

# Compile testbench
TB_SRCS = $(wildcard $(TB_DIR)/*.v)

$(SIM_VVP): $(RTL_SRCS) $(TB_SRCS) | $(BUILD_DIR)
	@echo "=== Compiling simulation ==="
	$(IVERILOG) -o $@ $(INCLUDES) -I$(TB_DIR) \
	            -DSIMULATION \
	            $(RTL_SRCS) $(TB_SRCS)

# View waveforms
.PHONY: wave
wave: $(SIM_VCD)
	$(GTKWAVE) $(SIM_VCD) &

$(SIM_VCD): sim

# =============================================================================
# Individual module tests
# =============================================================================
.PHONY: test-alu
test-alu: $(BUILD_DIR)
	$(IVERILOG) -o $(BUILD_DIR)/tb_alu.vvp $(INCLUDES) \
	            $(RTL_DIR)/core/alu.v $(TB_DIR)/tb_alu.v
	$(VVP) $(BUILD_DIR)/tb_alu.vvp

.PHONY: test-regfile
test-regfile: $(BUILD_DIR)
	$(IVERILOG) -o $(BUILD_DIR)/tb_regfile.vvp $(INCLUDES) \
	            $(RTL_DIR)/core/regfile.v $(TB_DIR)/tb_regfile.v
	$(VVP) $(BUILD_DIR)/tb_regfile.vvp

# =============================================================================
# Software/Assembler
# =============================================================================
.PHONY: asm
asm:
	@echo "Assembler not yet implemented"

# =============================================================================
# Lint (syntax check only)
# =============================================================================
.PHONY: lint
lint:
	@echo "=== Syntax check ==="
	$(IVERILOG) -t null $(INCLUDES) $(RTL_SRCS)

# =============================================================================
# Clean
# =============================================================================
.PHONY: clean
clean:
	rm -rf $(BUILD_DIR)

.PHONY: clean-all
clean-all: clean
	rm -f *.vcd

# =============================================================================
# Help
# =============================================================================
.PHONY: help
help:
	@echo "Nano MIPS Build System"
	@echo ""
	@echo "Targets:"
	@echo "  all       - Build bitstream (default)"
	@echo "  synth     - Synthesize design"
	@echo "  pnr       - Place and route"
	@echo "  prog      - Program FPGA (SRAM)"
	@echo "  flash     - Program Flash"
	@echo "  report    - Show resource usage"
	@echo ""
	@echo "  sim       - Run simulation"
	@echo "  wave      - View waveforms in GTKWave"
	@echo "  lint      - Syntax check"
	@echo ""
	@echo "  test-alu     - Test ALU module"
	@echo "  test-regfile - Test register file"
	@echo ""
	@echo "  clean     - Remove build artifacts"
	@echo "  clean-all - Remove all generated files"
	@echo "  help      - Show this message"
