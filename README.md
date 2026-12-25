# ELE v11.1.0 — Open-System Contractive Channels, Classical Emergence & Passive Dual Bounds

> **Status: Frozen Research Archive** — Completed formal theory and energy-efficiency benchmarks; retained read-only with no active maintenance or downstream dependency locks.

**Track-B Lean-First Formal Theory (`FLOW + INFO + QUA → ELE`, `7×` Lean 4 Modules, `0 sorry`, `leanchecker` Verified):**

從早期「古典電路 vs. 量子電路雙生」升級為 **`nature` 的開放系統耗散壓縮與古典世界湧現層**——直接連結 [`PHY`](../PHY/README.md)（可逆對稱律）與 [`QUA`](../QUA/README.md)（封閉／等距疊加態、離散 Wigner 魔術負性與 `AME(4,3)` 全像隱藏），精確刻畫耗散通道（$S^\dagger S \preceq I$ / CPTP Kraus 通道）下量子魔術態塌縮進古典可模擬多胞形 $W \ge 0$ 的嚴格臨界地平線，同時保留被動多埠散射、Bode–Fano 限與交流電網鬆弛對偶證書。

---

## Repository Boundaries (`FLOW → QUA → ELE`)

| Repository | Scope & Responsibility | Explicit Boundary with `ELE` |
| :--- | :--- | :--- |
| **`FLOW`** | Domain-free Lean 4 math (`Flow.Core`, `Flow.Interval`, `Flow.CholeskySDD`, `Flow.Schema`, `Flow.Morphism`) | Supplies interval, Cholesky-SDD & fiber primitives only |
| **`QUA`** | Closed/isometric superposition & discrete Wigner magic (`Qua.WignerMagicTheory`, `Qua.HolographicMagicTheory`) | `ELE` imports `QUA` read-only without duplicating `EInt` / `phasePoint` / `holo3Encode` |
| **`PHY`** | Closed reversible discrete universes, Yang–Baxter, & `AME(4,6)` | Unitary/reversible microscopic laws; no open-system dissipation |
| **`GRID`** | Linear DC-OPF nodal LMP & BESS arbitrage (`GRID/theory/lean/Grid/GridTheory.lean`) | Independent repo with zero code dependency on `ELE` |
| **`ELE`** (**This Repo**) | **Open-system contractive channels (`OpenSystemDecoherence.lean`), dynamical magic phase transitions (`DynamicalMagicPhase.lean`), non-equilibrium thermodynamic order & KYP attractors (`ThermodynamicOrder.lean`), physical causal/Landauer call-DAG admissibility (`CausalThermoDAG.lean`), classical rail-clamp bridge (`QuantumSiliconBridge.lean`), & KYP / EM / AC-OPF dual certificates (`EleCert.lean`, `Ele.lean`)** | Owns dissipative channels ($S^\dagger S \preceq I$), classical emergence thresholds, thermodynamic self-correcting & Landauer bounds, & non-convex passive/network relaxations |

---

## Architecture & Formal Modules

- [`lean/OpenSystemDecoherence.lean`](lean/OpenSystemDecoherence.lean) (**Pure-Init Lean 4.36.0, `Theorems D1–D5`**, imports `Qua.WignerMagicTheory` + `Qua.HolographicMagicTheory`):
  - **`Theorem D1`（KYP 壓縮通道與古典吸收盆）**：一般 Kraus 跡保持（`kraus_trace_preserving`）、KYP 有界實壓縮能量守恆 `‖Sψ‖² + ‖Dψ‖² = s‖ψ‖²`（`kyp_contraction_energy_balance`），以及去極化 `depolarize_preserves_wigner_nonneg`、Pauli-$Z$ 三元 Kraus 退相干分解（`dephaseZ_eq_pauliZ_mixture`、`dephaseZ_preserves_wigner_nonneg`）、激發態振幅阻尼 `ampDampExcited_preserves_wigner_nonneg` 對 `WignerNonneg` 的不變性。
  - **`Theorem D2`（等魔術量態之開放通道分離：Strange $|S\rangle$ vs. Norrell $|N\rangle$）**：兩者於封閉系統具完全相等的 Wigner $L_1 = 5/3$（`equal_mana_strange_norrell`），但在開放通道出現精確臨界分離：
    - **去極化 $\mathcal{D}_p$**：$|S\rangle$ 猝死於 $p^* = 3/4$（`strange_depolarize_exact_threshold`），$|N\rangle$ 猝死於 $p^* = 3/5$（`norrell_depolarize_exact_threshold`），區間 $p \in [3/5, 3/4)$ 形成嚴格分離（`depolarize_separates_strange_norrell`）。
    - **純 $Z$-退相干 $\mathcal{Z}_\lambda$**：$|N\rangle$ 在 $\lambda^* = 1/4$（$\gamma^* = 3/4$）猝死（`norrell_dephaseZ_exact_threshold`）；$|S\rangle$ 則對任意非零相干保留 $0 < \lambda \le 1$ 皆保持 $W = -\lambda/3 < 0$（`strange_dephaseZ_immortal`）。
    - **KYP 振幅耗散 $\mathcal{A}_g$**：$|S\rangle$ 在 $g^* = 1/2$ 猝死（`strange_ampDamp_exact_threshold`）。
  - **`Theorem D3`（$L$ 層級聯被動通道地平線 — 統一 `ELE Q5` × `QUA W3`）**：構造性證明對任意嚴格損耗 $\tau < d$ 存在有限深度 $L$ 使魔術不可逆塌縮進 `WignerNonneg`（`cascaded_ampDamp_horizon`、`cascaded_ampDamp_finite_death`），而純 $Z$-退相干在任意深度 $L$ 仍保負性（`cascaded_dephaseZ_arbitrary_depth_survival`）。
  - **`Theorem D4`（全像 `AME(4,3)` 三尺度古典湧現：$p^* = 0 \to 1/2 \to 3/4$）**：
    - 單分片（`holo3_depol_scale1_always_classical`）：全相點恆為 $1/9$（$p^*_1 = 0$）。
    - 雙分片（`holo3_depol_scale2_exact_threshold`）：全 81 相點於 $p^*_2 = 1/2$ 歸於非負。
    - 三分片全域（`holo3_depol_scale3_exact_threshold`）：原點滿足精確三次式 $(4p - 3d)(3d - 2p)^2 / (729 d^3)$，全 729 相點於 $p^*_3 = 3/4$ 徹底湧現為古典態。
    - 揭示**雜訊誘發之雙分片暗魔術視窗** $p/d \in [1/2, 3/4)$（`holo3_noise_induced_2shard_dark_magic_window`）：1 分片與全部 2 分片邊緣態皆已古典化，僅 3 體全域關聯保有一切魔術負性。
  - **`Theorem D5`（`AME(4,3)` 碼保護二次 $Z$-退相干律）**：同調奇偶約束 $a+b+c \equiv 0 \pmod 3$ 鎖定各碼字單一分片於 $|0\rangle$，使 3 分片全域與 2 分片約化 Wigner 值皆受保護為 $-\lambda^2 / (27 d^2)$（`holo3_dephaseZ_quadratic_protection`），免於三次 $\lambda^3$ 衰減。

- [`lean/DynamicalMagicPhase.lean`](lean/DynamicalMagicPhase.lean) (**Pure-Init Lean 4.36.0, `Theorems M1–M4`**, imports `OpenSystemDecoherence`):
  - **`Theorem M1`（驅動–耗散穩態魔術相變）**：交替去極化與 Magic 注入之穩態等價於有效去極化 $\mathcal{D}_{p_{\text{eff}}}$，給出精確相界 $\eta_c^S(p) = \frac{p}{3+p}$（`driven_steady_strange_phase_boundary`）與 $\eta_c^N(p) = \frac{2p}{3+2p}$（`driven_steady_norrell_phase_boundary`），並於 $p=d, \eta=d/3$ 嚴格分離。
  - **`Theorem M2`（糾纏加速魔術塌縮 `17p^2 - 39pd + 18d^2 = 0`）**：雖然 Clifford `CSUM` 保留封閉魔術量，但在局域雜訊 $\mathcal{D}_p^{\otimes 2}$ 下，`CSUM(|S⟩⊗|S⟩)` 於 $p^* = (39 - 3\sqrt{33})/34 \approx 0.6402$（`csumSS_depol2_exact_threshold`）即全 81 點古典化，嚴格早於未糾纏態的 $p^* = 3/4$（於 $p/d = 2/3$ 嚴格分離）。
  - **`Theorem M3`（從純古典態出發的互動誘導魔術相變 `3p^2 - 7pd + 3d^2 = 0`）**：由完全古典 $|+\rangle\otimes|+\rangle$ 經 $\mathbb{Z}[\omega]$ 非 Clifford 互動閘 `CP_ω` 與 `NL_cubic` 生成雙 qutrit 魔術，並在 $p^* = (7 - \sqrt{13})/6 \approx 0.5657$ 發生二次代數古典化相變（`cpOmega_depol2_exact_threshold`, `nlCubic_depol2_exact_threshold`）。
  - **`Theorem M4`（遠端監測誘導之測量相變）**：單體邊際全為古典態的 `CSUM(|S⟩⊗|0⟩)` 與 `CSUM(|N⟩⊗|0⟩)` 對輔助位 $B$ 施加 $Z$-監測時，前者對所有 $\gamma < 1$ 永不滅（`csumS0_remote_monitor_immortal`），後者於精確臨界監測率 $\gamma_c = 3/4$ 古典化（`csumN0_remote_monitor_exact_threshold`）。

- [`lean/ThermodynamicOrder.lean`](lean/ThermodynamicOrder.lean) (**Pure-Init Lean 4.36.0**, imports `OpenSystemDecoherence`, `DynamicalMagicPhase`, `Info.QuantumBounds`, `Flow.CholeskySDD`, `Flow.Bundle`):
  - **非平衡熱力學速限與驅動穩態地板**：`thermo_speed_limit_entropy_depth`、`passive_zero_drive_depth_collapse`（零驅動被動衰減於有限深度 `L_death` 崩塌），以及 `driven_steady_entropy_floor`（維持非古典魔術所需最小熵產生率 `(3d + p)σ̇ > pd`）。
  - **有限溫自我修正閾值與 Eastin–Knill 熱力學代價**：`self_correcting_threshold_separation`（比較 2D 常數能壘與 3D 距離線性能壘 `topoBarrier`）及 `eastin_knill_thermo_magic_cost`（串聯 `QUA` Theorem H4 `holo3_eint_diag_transversal_no_magic` 與非 Clifford 注入熵流）。
  - **KYP 耗散吸引子收斂與 ISS 擾動穩定性**：`kyp_sdd_contraction_margin`（透過 `Flow.CholeskySDD.checkCholeskySDD_sound` 認證 $D = s^2 I - M^T M$ 收縮裕度）、`kyp_attractor_exponential_contraction`、`kyp_attractor_perturbation_stability`（任意深度 $L$ 下之 Input-to-State Stability 盆域不逃逸），以及 `kyp_bundle_sqDist_attractor_contraction`。
  - **離散馬可夫隨機熱力學與熱力學不確定關係（TUR）**：`markov_edge_ep_quad_nonneg`（邊熵產生非負且於細緻平衡 $f = b$ 時為零）、`discrete_markov_tur_cauchy_schwarz`（有限 $N$ 邊整數加權 Cauchy–Schwarz TUR，證明零熵產生平衡態強制淨流為零）、`markov_tv_transport_speed_limit`（離散連續方程下 $L_1$ Total-Variation / Wasserstein 傳輸速限），以及 `markov_3state_tur_concrete_witness`（3 態驅動環 $f=4, b=1, J=3, A=5$ 之精確 TUR 飽和見證）。
  - **自重寫圖冊（`@swap`）非平衡熱力學（Theorems `T17–T19`）**：`schmitt_deadband_zero_chatter_swap_cost`（串聯 `Flow.Bundle.stepSchmitt` 與 `pure_2jet_trapped_in_false_vacuum`，證明死區 `[zExit, zEnter)` 零抖動成本而固定圖冊陷入假真空）、`adaptive_swap_atlas_iss_and_budget_separation`（精確 iff 相界 `kSwap * sigmaSwap < (fixedPenalty - adaptPenalty) * horizon` 搭配 KYP ISS 盆域不逃逸），以及 `adaptive_swap_markov_tur_augmented_budget`（含顯式切換熵庫 `sigmaSwapScaled` 的擴充 TUR 與固定/Schmitt/無遲滯抖動三方見證）。
- [`lean/CausalThermoDAG.lean`](lean/CausalThermoDAG.lean) (**Pure-Init Lean 4.37.0, `Theorems C1–C3`**, imports `ThermodynamicOrder`, `Info.Causal`, `Info.Emergence`):
  - **Theorem C1（局域 `FLOW` 磚牆呼叫 DAG 之嚴格光錐無超光速）**：`brickwall_dag_strict_lightcone_nosignaling`、`superluminal_influence_vanishes_outside_cone`、`superluminal_influence_witnesses_nonlocal_dag`。
  - **Theorem C2（`FLOW → ELE` 組合 Landauer 擦除與環境容量下界）**：`reversible_embedding_fiber_cardinality`（對任何將 $r$ 個微態坍縮為單一巨觀輸出之 `IsLumpable` 或巨觀步驟，任何微觀可逆嵌入強制輸出至少 $r$ 個兩兩相異之環境微態 `r ≤ E`）、`landauer_k_to_1_heat_floor`、`erasure_lumpable_macro_requires_env_capacity`。
  - **Theorem C3（光錐 × Bekenstein × Landauer 聯合呼叫 DAG 容量上限）**：`physical_dag_admissibility_ceiling`、`zero_dissipation_erasure_inadmissible`、`area_overflow_inadmissible`、`lightcone_volume_growth_admits_capacity_scaling`。
- [`prototypes/causal_thermo_dag_probe.py`](prototypes/causal_thermo_dag_probe.py) & [`tests/test_causal_thermo_dag.py`](tests/test_causal_thermo_dag.py): 純 Python 3 stdlib 數值否證探針（3+1D 超立方晶格 LIV 各向異性曲線、`(3,1)` 維度穩定矩陣、指針基底洩漏與局域/Bell 分解純度分離、磚牆光錐與 Landauer 纖維檢驗）。
- [`lean/QuantumSiliconBridge.lean`](lean/QuantumSiliconBridge.lean) (**Pure-Init, `0 sorry`, `Q1–Q7`**): 2-port 無損 KYP 等價幺正演化（`lossless_kyp_iff_unitary_2port`）、被動嚴格耗散（`passive_loss_strict_dissipation`）、矽光子 MZI $\sqrt{X}$ 編譯與 CMOS rail-clamp 相干抹除（`cmos_rail_clamp_annihilates_mzi_coherence`）、$L$ 層 PDK 損耗包絡、LHV CHSH 上界 `|CHSH| ≤ 2`，及 `FLOW/core` 確定性控制時限。
- [`lean/EleCert.lean`](lean/EleCert.lean) (**Imports `Flow.CholeskySDD` + `Flow.Interval`, `E1–E20`**): Cholesky-SDD PSD 認證（`E1–E3`）、多埠散射被動性與互易性（`E4–E6`）、Tellegen/Trapezoidal/SOA/Eye（`E7–E9`）、IPMSM/Shor-1 AC-OPF/PEBS Lyapunov/Chordal 弦圖團分解/Lasserre SOS-2/Poynting/KYP/Bode–Fano（`E10–E20`）。
- [`Ele.lean`](Ele.lean): 純參數投影設定（`PdkSpec`：`sky130`, `euv7`, `sic800v`；`pdkSchema` 與 `flowCoreMorphism`）。
- [`prototypes/ele_proto.py`](prototypes/ele_proto.py): Stdlib 輕量驗證驅動程式，包含 Touchstone `.sNp` 奇異值被動性檢查／veto（`benchmarks/em/nonpassive_ai_surrogate.s2p`）、`quantum-bridge` 複數矩陣與插入損耗驗證，及 `open-decoherence` `fractions.Fraction` 精確有理數臨界驗證。
- [`prototypes/thermo_kyp_probe.py`](prototypes/thermo_kyp_probe.py) & [`tests/test_thermo_kyp.py`](tests/test_thermo_kyp.py): 純 Python 3 stdlib KYP Cholesky-SDD 驗證器（`kyp_verify_sdd`）、定點 Q16.16 雙穩態耗散鎖存器（`KYPDissipativeLatch`）、3 輸入抗噪多數／同位閘（`KYPMajorityVoter`），以及跨 $d \in \{3,5,7\}$、$\beta$、$\dot{\Sigma}$、$L \in \{10,50,200\}$ 的 2D vs. 3D 自我修正掃描。
- [`prototypes/glauber_self_correcting_mc.py`](prototypes/glauber_self_correcting_mc.py) & [`tests/test_glauber_mc.py`](tests/test_glauber_mc.py): 純 Python 3 stdlib 有限溫 Glauber 熱浴 Monte Carlo 模擬器與離散馬可夫 TUR 經驗驗證器——驗證 1D（$dE=4$ 常數能壘無成長）vs. 2D Ising（$\beta > \beta_c$ 隨 $L$ 成長）、2D Toric 弦激發 vs. 3D 立方膜能壘之指數級熱穩定分離，以及 3 態驅動環（$f=4, b=1$）經驗 TUR $2\langle J\rangle^2/\mathrm{Var}(J) \le \Sigma_{\text{quad}} \le \Sigma_{\text{KL}}$。
- [`prototypes/adaptive_atlas_thermo_probe.py`](prototypes/adaptive_atlas_thermo_probe.py) & [`tests/test_adaptive_atlas_thermo.py`](tests/test_adaptive_atlas_thermo.py): 問題 C 純 Python 3 stdlib 非平穩漂移 Glauber 熱浴與 `stepSchmitt` `@swap` 圖冊探針，實測 Schmitt `@swap`（`cost=45.27`, `swaps=11.58`）同時嚴格擊敗固定圖冊（`cost=74.93`）與無遲滯抖動（`cost=378.44`, `swaps=134.63`），滿足擴充 TUR 並透過 `MATH` CEGAR 迴圈以 `0` 反例閉合優勢相區。
- [`data/cardputer/`](data/cardputer/hardware_manifest.json): 保留的 ESP32-S3 硬體實測數據檔（`cardputer_thermal_rail.csv`, `cardputer_rf_csi.csv`, `cardputer_power_modes.csv`, `cardputer_gpio_rc_adc.csv`）。

---

## Build & Verify

```sh
make verify       # Compile & leanchecker-verify all 7 Lean modules + axiom audits + proto/KYP tests + auditor --strict
make fast-verify  # Incremental Lean + prototype/KYP tests + auditor verification
python3 prototypes/ele_proto.py selftest
python3 prototypes/ele_proto.py open-decoherence
python3 prototypes/ele_proto.py dynamical-magic
python3 prototypes/thermo_kyp_probe.py --selftest
python3 tests/test_thermo_kyp.py
python3 prototypes/glauber_self_correcting_mc.py --selftest
python3 tests/test_glauber_mc.py
python3 prototypes/adaptive_atlas_thermo_probe.py --selftest
python3 tests/test_adaptive_atlas_thermo.py
python3 prototypes/causal_thermo_dag_probe.py --selftest
python3 tests/test_causal_thermo_dag.py
```

## License

Released under the [MIT License](LICENSE).
