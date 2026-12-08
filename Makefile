export PATH := $(HOME)/.elan/bin:$(PATH)

FLOW_DIR ?= ../FLOW
FLOW_LEAN_DIR := $(FLOW_DIR)/build/lean
FLOW_OLEAN := $(FLOW_LEAN_DIR)/Flow.olean
BUILD := build
LEAN_BIN ?= $(or $(shell command -v lean 2>/dev/null),$(HOME)/.elan/bin/lean)
LEANCHECKER ?= $(or $(shell command -v leanchecker 2>/dev/null),$(HOME)/.elan/bin/leanchecker)
PYTHON ?= python3
AUDITOR ?= $(or $(wildcard ../Auditor/build/auditor),$(shell command -v auditor 2>/dev/null),$(HOME)/.local/bin/auditor)

.PHONY: all lean test verify clean

all: lean

$(FLOW_OLEAN):
	$(MAKE) -C $(FLOW_DIR) lean

$(BUILD)/Ele.olean: Ele.lean $(FLOW_OLEAN)
	@mkdir -p $(BUILD)
	LEAN_PATH=$(FLOW_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true -o $@ $<

$(BUILD)/EleCert.olean: lean/EleCert.lean $(FLOW_OLEAN)
	@mkdir -p $(BUILD)
	LEAN_PATH=$(FLOW_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true -o $@ $<

lean: $(BUILD)/Ele.olean $(BUILD)/EleCert.olean
	LEAN_PATH=$(FLOW_LEAN_DIR):$(BUILD) $(LEANCHECKER) Ele
	LEAN_PATH=$(FLOW_LEAN_DIR):$(BUILD) $(LEANCHECKER) EleCert
	@echo "[ELE] PASS: Ele + EleCert compiled & leanchecker verified"

test:
	$(PYTHON) prototypes/ele_proto.py selftest
	$(PYTHON) prototypes/ele_proto.py passivity benchmarks/em/nonpassive_ai_surrogate.s2p

verify: lean test
	$(AUDITOR) scan -C . --bugs --strict
	@echo "=== ELE Track B: Lean 4 + Prototype + Auditor PASS ==="

clean:
	rm -rf $(BUILD)
