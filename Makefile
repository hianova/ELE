export PATH := $(HOME)/.elan/bin:$(PATH)

FLOW_DIR ?= ../FLOW
FLOW_LEAN_DIR := $(FLOW_DIR)/build/lean
FLOW_OLEAN := $(FLOW_LEAN_DIR)/Flow.olean
INFO_DIR ?= ../INFO
INFO_LEAN_DIR := $(INFO_DIR)/build/lean
QUA_DIR ?= ../QUA
QUA_LEAN_DIR := $(QUA_DIR)/build/lean
QUA_HOLO_OLEAN := $(QUA_LEAN_DIR)/Qua/HolographicMagicTheory.olean
BUILD := build
JOBS ?= 4
LEAN_BIN ?= $(or $(shell command -v lean 2>/dev/null),$(HOME)/.elan/bin/lean)
LEANCHECKER ?= $(or $(shell command -v leanchecker 2>/dev/null),$(HOME)/.elan/bin/leanchecker)
PYTHON ?= python3
AUDITOR ?= $(or $(wildcard ../Auditor/build/auditor),$(shell command -v auditor 2>/dev/null),$(HOME)/.local/bin/auditor)

.PHONY: all lean fast-lean test verify fast-verify clean

all: lean

$(FLOW_OLEAN):
	$(MAKE) -C $(FLOW_DIR) lean

$(QUA_HOLO_OLEAN):
	$(MAKE) -C $(QUA_DIR) lean

$(INFO_LEAN_DIR)/Info/QuantumBounds.olean:
	$(MAKE) -C $(INFO_DIR) build/lean/Info/QuantumBounds.olean

$(INFO_LEAN_DIR)/Info/Causal.olean:
	$(MAKE) -C $(INFO_DIR) build/lean/Info/Causal.olean

$(INFO_LEAN_DIR)/Info/Emergence.olean: $(INFO_DIR)/Info/Emergence.lean
	@mkdir -p $(INFO_LEAN_DIR)/Info
	LEAN_PATH=$(INFO_LEAN_DIR) $(LEAN_BIN) -DwarningAsError=true --root=$(INFO_DIR) -o $@ $<

$(BUILD)/Ele.olean: Ele.lean $(FLOW_OLEAN)
	@mkdir -p $(BUILD)
	LEAN_PATH=$(FLOW_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true -o $@ $<

$(BUILD)/EleCert.olean: lean/EleCert.lean $(FLOW_OLEAN)
	@mkdir -p $(BUILD)
	LEAN_PATH=$(FLOW_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true -o $@ $<

$(BUILD)/QuantumSiliconBridge.olean: lean/QuantumSiliconBridge.lean
	@mkdir -p $(BUILD)
	LEAN_PATH=$(BUILD) $(LEAN_BIN) -DwarningAsError=true -o $@ $<

$(BUILD)/OpenSystemDecoherence.olean: lean/OpenSystemDecoherence.lean $(QUA_HOLO_OLEAN)
	@mkdir -p $(BUILD)
	LEAN_PATH=$(QUA_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true -o $@ $<

$(BUILD)/DynamicalMagicPhase.olean: lean/DynamicalMagicPhase.lean $(BUILD)/OpenSystemDecoherence.olean
	@mkdir -p $(BUILD)
	LEAN_PATH=$(QUA_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true -o $@ $<

$(BUILD)/ThermodynamicOrder.olean: lean/ThermodynamicOrder.lean $(BUILD)/OpenSystemDecoherence.olean $(BUILD)/DynamicalMagicPhase.olean $(FLOW_OLEAN) $(QUA_HOLO_OLEAN) $(INFO_LEAN_DIR)/Info/QuantumBounds.olean
	@mkdir -p $(BUILD)
	LEAN_PATH=$(FLOW_LEAN_DIR):$(INFO_LEAN_DIR):$(QUA_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true -o $@ $<

$(BUILD)/CausalThermoDAG.olean: lean/CausalThermoDAG.lean $(BUILD)/ThermodynamicOrder.olean $(INFO_LEAN_DIR)/Info/Causal.olean $(INFO_LEAN_DIR)/Info/Emergence.olean
	@mkdir -p $(BUILD)
	LEAN_PATH=$(FLOW_LEAN_DIR):$(INFO_LEAN_DIR):$(QUA_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true -o $@ $<

$(BUILD)/ele_lean.checked: $(BUILD)/Ele.olean $(BUILD)/EleCert.olean $(BUILD)/QuantumSiliconBridge.olean $(BUILD)/OpenSystemDecoherence.olean $(BUILD)/DynamicalMagicPhase.olean $(BUILD)/ThermodynamicOrder.olean $(BUILD)/CausalThermoDAG.olean
	@printf '%s\n' Ele EleCert QuantumSiliconBridge OpenSystemDecoherence DynamicalMagicPhase ThermodynamicOrder CausalThermoDAG | xargs -n 1 -P $(JOBS) -I{} sh -c 'LEAN_PATH="$(FLOW_LEAN_DIR):$(INFO_LEAN_DIR):$(QUA_LEAN_DIR):$(BUILD)" "$(LEANCHECKER)" "{}"'
	@$(PYTHON) -c 'import re; txt=open("lean/QuantumSiliconBridge.lean").read(); code=re.sub(r"/-[\s\S]*?-/", "", txt); code=re.sub(r"--.*", "", code); bad=re.findall(r"\b(sorry|axiom|native_decide)\b", code); assert not bad, f"Forbidden tokens: {bad}"; ns=[]; thms=[]; [ns.append(m.group(1)) if (m:=re.match(r"^\s*namespace\s+(\S+)", l)) else (ns.pop() if re.match(r"^\s*end\s+\S+", l) and ns else (thms.append(".".join(ns+[mt.group(1)])) if (mt:=re.match(r"^\s*theorem\s+(\S+)", l)) else None)) for l in code.splitlines()]; assert len(thms)>=15; open("$(BUILD)/AxiomAuditQB.lean","w").write("import QuantumSiliconBridge\n" + "".join(f"#print axioms {t}\n" for t in thms)); print(f"  [ELE] Auditing {len(thms)} QuantumSiliconBridge theorems...")'
	@ax_out="$$(LEAN_PATH=$(BUILD) $(LEAN_BIN) -DwarningAsError=true $(BUILD)/AxiomAuditQB.lean)" && \
		! printf '%s\n' "$$ax_out" | grep -Eq 'sorryAx|Lean\.ofReduceBool|Lean\.trustCompiler'
	@$(PYTHON) -c 'import re; txt=open("lean/OpenSystemDecoherence.lean").read(); code=re.sub(r"/-[\s\S]*?-/", "", txt); code=re.sub(r"--.*", "", code); bad=re.findall(r"\b(sorry|axiom|native_decide|set_option)\b", code); assert not bad, f"Forbidden tokens: {bad}"; ns=[]; thms=[]; [ns.append(m.group(1)) if (m:=re.match(r"^\s*namespace\s+(\S+)", l)) else (ns.pop() if re.match(r"^\s*end\s+\S+", l) and ns else (thms.append(".".join(ns+[mt.group(1)])) if (mt:=re.match(r"^\s*theorem\s+(\S+)", l)) else None)) for l in code.splitlines()]; assert len(thms)>=15; open("$(BUILD)/AxiomAuditOSD.lean","w").write("import OpenSystemDecoherence\n" + "".join(f"#print axioms {t}\n" for t in thms)); print(f"  [ELE] Auditing {len(thms)} OpenSystemDecoherence theorems...")'
	@ax_osd="$$(LEAN_PATH=$(QUA_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true $(BUILD)/AxiomAuditOSD.lean)" && \
		! printf '%s\n' "$$ax_osd" | grep -Eq 'sorryAx|Lean\.ofReduceBool|Lean\.trustCompiler'
	@$(PYTHON) -c 'import re; txt=open("lean/DynamicalMagicPhase.lean").read(); code=re.sub(r"/-[\s\S]*?-/", "", txt); code=re.sub(r"--.*", "", code); bad=re.findall(r"\b(sorry|axiom|native_decide|set_option)\b", code); assert not bad, f"Forbidden tokens: {bad}"; ns=[]; thms=[]; [ns.append(m.group(1)) if (m:=re.match(r"^\s*namespace\s+(\S+)", l)) else (ns.pop() if re.match(r"^\s*end\s+\S+", l) and ns else (thms.append(".".join(ns+[mt.group(1)])) if (mt:=re.match(r"^\s*theorem\s+(\S+)", l)) else None)) for l in code.splitlines()]; assert len(thms)>=10; open("$(BUILD)/AxiomAuditDMP.lean","w").write("import DynamicalMagicPhase\n" + "".join(f"#print axioms {t}\n" for t in thms)); print(f"  [ELE] Auditing {len(thms)} DynamicalMagicPhase theorems...")'
	@ax_dmp="$$(LEAN_PATH=$(QUA_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true $(BUILD)/AxiomAuditDMP.lean)" && \
		! printf '%s\n' "$$ax_dmp" | grep -Eq 'sorryAx|Lean\.ofReduceBool|Lean\.trustCompiler'
	@$(PYTHON) -c 'import re; txt=open("lean/ThermodynamicOrder.lean").read(); code=re.sub(r"/-[\s\S]*?-/", "", txt); code=re.sub(r"--.*", "", code); bad=re.findall(r"\b(sorry|axiom|native_decide|set_option)\b", code); assert not bad, f"Forbidden tokens: {bad}"; ns=[]; thms=[]; [ns.append(m.group(1)) if (m:=re.match(r"^\s*namespace\s+(\S+)", l)) else (ns.pop() if re.match(r"^\s*end\s+\S+", l) and ns else (thms.append(".".join(ns+[mt.group(1)])) if (mt:=re.match(r"^\s*theorem\s+(\S+)", l)) else None)) for l in code.splitlines()]; assert len(thms)>=10; open("$(BUILD)/AxiomAuditTO.lean","w").write("import ThermodynamicOrder\n" + "".join(f"#print axioms {t}\n" for t in thms)); print(f"  [ELE] Auditing {len(thms)} ThermodynamicOrder theorems...")'
	@ax_to="$$(LEAN_PATH=$(FLOW_LEAN_DIR):$(INFO_LEAN_DIR):$(QUA_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true $(BUILD)/AxiomAuditTO.lean)" && \
		! printf '%s\n' "$$ax_to" | grep -Eq 'sorryAx|Lean\.ofReduceBool|Lean\.trustCompiler'
	@$(PYTHON) -c 'import re; txt=open("lean/CausalThermoDAG.lean").read(); code=re.sub(r"/-[\s\S]*?-/", "", txt); code=re.sub(r"--.*", "", code); bad=re.findall(r"\b(sorry|axiom|native_decide|set_option)\b", code); assert not bad, f"Forbidden tokens: {bad}"; ns=[]; thms=[]; [ns.append(m.group(1)) if (m:=re.match(r"^\s*namespace\s+(\S+)", l)) else (ns.pop() if re.match(r"^\s*end\s+\S+", l) and ns else (thms.append(".".join(ns+[mt.group(1)])) if (mt:=re.match(r"^\s*theorem\s+(\S+)", l)) else None)) for l in code.splitlines()]; assert len(thms)>=10; open("$(BUILD)/AxiomAuditCTD.lean","w").write("import CausalThermoDAG\n" + "".join(f"#print axioms {t}\n" for t in thms)); print(f"  [ELE] Auditing {len(thms)} CausalThermoDAG theorems...")'
	@ax_ctd="$$(LEAN_PATH=$(FLOW_LEAN_DIR):$(INFO_LEAN_DIR):$(QUA_LEAN_DIR):$(BUILD) $(LEAN_BIN) -DwarningAsError=true $(BUILD)/AxiomAuditCTD.lean)" && \
		! printf '%s\n' "$$ax_ctd" | grep -Eq 'sorryAx|Lean\.ofReduceBool|Lean\.trustCompiler'
	@touch $@
	@echo "[ELE] PASS: Ele + EleCert + QuantumSiliconBridge + OpenSystemDecoherence + DynamicalMagicPhase + ThermodynamicOrder + CausalThermoDAG compiled, leanchecker (JOBS=$(JOBS)) & axiom audited"

lean: $(BUILD)/ele_lean.checked

fast-lean: $(BUILD)/ele_lean.checked

test:
	$(PYTHON) prototypes/ele_proto.py selftest
	$(PYTHON) prototypes/ele_proto.py quantum-bridge
	$(PYTHON) prototypes/ele_proto.py open-decoherence
	$(PYTHON) prototypes/ele_proto.py dynamical-magic
	$(PYTHON) prototypes/ele_proto.py passivity benchmarks/em/nonpassive_ai_surrogate.s2p
	$(PYTHON) prototypes/thermo_kyp_probe.py --selftest
	$(PYTHON) tests/test_thermo_kyp.py
	$(PYTHON) prototypes/glauber_self_correcting_mc.py --selftest
	$(PYTHON) tests/test_glauber_mc.py
	$(PYTHON) prototypes/adaptive_atlas_thermo_probe.py --selftest
	$(PYTHON) tests/test_adaptive_atlas_thermo.py
	$(PYTHON) prototypes/causal_thermo_dag_probe.py --selftest
	$(PYTHON) tests/test_causal_thermo_dag.py

verify: lean test
	$(AUDITOR) scan -C . --bugs --strict
	@echo "=== ELE Track B: Lean 4 + Prototype + Auditor PASS ==="

fast-verify: fast-lean test
	$(AUDITOR) scan -C . --bugs --strict
	@echo "=== ELE Track B (fast-verify): Lean 4 + Prototype + Auditor PASS ==="

clean:
	rm -rf $(BUILD)
