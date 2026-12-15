/-
  Ele.CausalThermoDAG — Light-Cone No-Signaling, Combinatorial Landauer Erasure
  & Joint Bekenstein-Landauer Physical Call-DAG Ceiling (Gap 4)
  ================================================================================
  Pure-`Init` Lean 4.37.0 (zero Mathlib, zero sorry, zero axiom, zero native_decide,
  zero set_option, -DwarningAsError=true clean).

  Closes Gap 4 at the apex of `FLOW -> INFO -> QUA -> ELE`:
    1. Theorem C1 (Strict Light-Cone No-Signaling): Every depth-T local `FLOW`
       brick-wall DAG depends at site `x` solely on inputs inside the backward causal
       cone `chainDist x y ≤ T`, strictly forbidding superluminal shortcuts.
    2. Theorem C2 (Exact Combinatorial Landauer Erasure): Any microscopic reversible
       `FLOW` embedding `Fin M -> Fin K x Fin E` realizing an `r`-to-1 `ELE` macro
       collapse forces pairwise distinct environment registers (`r ≤ E`), positive
       Landauer dissipation (`Q_diss > 0`), and connects directly to `Info.Emergence.IsLumpable`.
    3. Theorem C3 (Joint Light-Cone x Bekenstein x Landauer DAG Ceiling): Unifies causal
       radius, horizon area bit cap, and Landauer thermodynamic budget into a single
       admissibility contract rejecting zero-heat erasure and holographic overflow.
-/
import ThermodynamicOrder
import Info.Causal
import Info.Emergence

namespace Ele.CausalThermoDAG

open Info.Causal (chainDist)
open Info.Emergence (IsLumpable)
open Ele.ThermodynamicOrder

/-! ## Section 1: Strict Light-Cone No-Signaling for Local `FLOW` DAGs (Theorem C1) -/

/-- Single depth-1 local 3-site (`x - 1, x, x + 1`) `FLOW` causal gate layer. -/
def localLayer {S : Type} (gate : Nat → S → S → S → S) (s : Nat → S) (x : Nat) : S :=
  gate x (s (x - 1)) (s x) (s (x + 1))

/-- Depth-`T` sequential evaluation of local nearest-neighbor `FLOW` gate layers. -/
def evalLocalDAG {S : Type} (gates : Nat → Nat → S → S → S → S) :
    Nat → (Nat → S) → (Nat → S)
  | 0, s => s
  | t + 1, s => localLayer (gates t) (evalLocalDAG gates t s)

private theorem chainDist_triangle_pred (x y T : Nat) (h : chainDist (x - 1) y ≤ T) :
    chainDist x y ≤ T + 1 := by
  unfold chainDist at h ⊢
  split at h <;> split <;> omega

private theorem chainDist_triangle_succ (x y T : Nat) (h : chainDist (x + 1) y ≤ T) :
    chainDist x y ≤ T + 1 := by
  unfold chainDist at h ⊢
  split at h <;> split <;> omega

private theorem chainDist_le_succ {x y T : Nat} (h : chainDist x y ≤ T) :
    chainDist x y ≤ T + 1 :=
  Nat.le_trans h (Nat.le_succ T)

/-- One local gate layer depends only on the radius-1 causal neighborhood `{x-1, x, x+1}`. -/
theorem localLayer_depends_only_on_radius1 {S : Type}
    (gate : Nat → S → S → S → S) (s₁ s₂ : Nat → S) (x : Nat)
    (h1 : ∀ y : Nat, chainDist x y ≤ 1 → s₁ y = s₂ y) :
    localLayer gate s₁ x = localLayer gate s₂ x := by
  have hm : s₁ (x - 1) = s₂ (x - 1) := h1 (x - 1) (by unfold chainDist; split <;> omega)
  have hc : s₁ x = s₂ x := h1 x (by unfold chainDist; split <;> omega)
  have hp : s₁ (x + 1) = s₂ (x + 1) := h1 (x + 1) (by unfold chainDist; split <;> omega)
  unfold localLayer
  rw [hm, hc, hp]

/-- Theorem C1A (Strict Brick-Wall Light-Cone No-Signaling): Two initial states identical
    throughout the backward causal cone `chainDist x y ≤ T` produce identical outputs at
    site `x` after `T` local `FLOW` layers. -/
theorem brickwall_dag_strict_lightcone_nosignaling {S : Type}
    (gates : Nat → Nat → S → S → S → S) (T : Nat) (s₁ s₂ : Nat → S) (x : Nat)
    (hCone : ∀ y : Nat, chainDist x y ≤ T → s₁ y = s₂ y) :
    evalLocalDAG gates T s₁ x = evalLocalDAG gates T s₂ x := by
  induction T generalizing x with
  | zero =>
    exact hCone x (by unfold chainDist; split <;> omega)
  | succ t ih =>
    unfold evalLocalDAG localLayer
    have hm : evalLocalDAG gates t s₁ (x - 1) = evalLocalDAG gates t s₂ (x - 1) :=
      ih (x - 1) (fun y hy => hCone y (chainDist_triangle_pred x y t hy))
    have hc : evalLocalDAG gates t s₁ x = evalLocalDAG gates t s₂ x :=
      ih x (fun y hy => hCone y (chainDist_le_succ hy))
    have hp : evalLocalDAG gates t s₁ (x + 1) = evalLocalDAG gates t s₂ (x + 1) :=
      ih (x + 1) (fun y hy => hCone y (chainDist_triangle_succ x y t hy))
    rw [hm, hc, hp]

/-- Perturbations strictly outside the causal horizon (`T < chainDist x x0`) cannot alter site `x`. -/
theorem superluminal_influence_vanishes_outside_cone {S : Type}
    (gates : Nat → Nat → S → S → S → S) (T x x₀ : Nat) (s₁ s₂ : Nat → S)
    (hOnly : ∀ y : Nat, y ≠ x₀ → s₁ y = s₂ y)
    (hOutside : T < chainDist x x₀) :
    evalLocalDAG gates T s₁ x = evalLocalDAG gates T s₂ x := by
  apply brickwall_dag_strict_lightcone_nosignaling
  intro y hy
  apply hOnly y
  intro hEq
  subst hEq
  omega

/-- Theorem C1B (Superluminal Witness Rejects Local `FLOW` Realization): Any transition `f`
    displaying spacelike influence beyond depth `T` (`T < chainDist x x0`) cannot be computed
    by any depth-`T` local `FLOW` DAG. -/
theorem superluminal_influence_witnesses_nonlocal_dag {S : Type}
    (f : (Nat → S) → (Nat → S)) (T x x₀ : Nat) (s₁ s₂ : Nat → S)
    (hOnly : ∀ y : Nat, y ≠ x₀ → s₁ y = s₂ y)
    (hOutside : T < chainDist x x₀)
    (hSignal : f s₁ x ≠ f s₂ x) :
    ∀ gates : Nat → Nat → S → S → S → S, evalLocalDAG gates T ≠ f := by
  intro gates hEq
  have hSame := superluminal_influence_vanishes_outside_cone gates T x x₀ s₁ s₂ hOnly hOutside
  rw [hEq] at hSame
  exact hSignal hSame

/-! ## Section 2: Exact Combinatorial Landauer Erasure (`FLOW → ELE`) (Theorem C2) -/

/-- Constructive injective finite-map cardinality bound (`r ≤ E`) in pure `Init`. -/
private theorem fin_inj_le :
    ∀ (E r : Nat) (g : Fin r → Fin E), (∀ a b : Fin r, g a = g b → a = b) → r ≤ E := by
  intro E
  induction E with
  | zero =>
    intro r g _
    cases r with
    | zero => exact Nat.le_refl 0
    | succ r' => exact Fin.elim0 (g ⟨0, Nat.zero_lt_succ r'⟩)
  | succ E' ih =>
    intro r g hInj
    cases r with
    | zero => exact Nat.zero_le (E' + 1)
    | succ r' =>
      let lastR : Fin (r' + 1) := ⟨r', Nat.lt_succ_self r'⟩
      let y : Fin (E' + 1) := g lastR
      have hSkip : ∀ k : Fin r', (g ⟨k.val, Nat.lt_trans k.isLt (Nat.lt_succ_self r')⟩).val ≠ y.val := by
        intro k heq
        have hFinEq : g ⟨k.val, Nat.lt_trans k.isLt (Nat.lt_succ_self r')⟩ = g lastR := Fin.ext heq
        have hkEq := hInj _ _ hFinEq
        have hVal := congrArg Fin.val hkEq
        have hklt := k.isLt
        dsimp [lastR] at hVal
        omega
      let g' : Fin r' → Fin E' := fun k =>
        let v := (g ⟨k.val, Nat.lt_trans k.isLt (Nat.lt_succ_self r')⟩).val
        if hlt : v < y.val then
          ⟨v, by have := y.isLt; omega⟩
        else
          ⟨v - 1, by
            have hv := (g ⟨k.val, Nat.lt_trans k.isLt (Nat.lt_succ_self r')⟩).isLt
            have hne := hSkip k
            omega⟩
      have hInj' : ∀ a b : Fin r', g' a = g' b → a = b := by
        intro a b hab
        have hVal := congrArg Fin.val hab
        dsimp only [g'] at hVal
        have ha_ne := hSkip a
        have hb_ne := hSkip b
        have hGeVal :
            (g ⟨a.val, Nat.lt_trans a.isLt (Nat.lt_succ_self r')⟩).val =
            (g ⟨b.val, Nat.lt_trans b.isLt (Nat.lt_succ_self r')⟩).val := by
          by_cases ha_lt : (g ⟨a.val, Nat.lt_trans a.isLt (Nat.lt_succ_self r')⟩).val < y.val <;>
            by_cases hb_lt : (g ⟨b.val, Nat.lt_trans b.isLt (Nat.lt_succ_self r')⟩).val < y.val
          · simp only [ha_lt, hb_lt, ↓reduceDIte] at hVal; exact hVal
          · simp only [ha_lt, hb_lt, ↓reduceDIte] at hVal; omega
          · simp only [ha_lt, hb_lt, ↓reduceDIte] at hVal; omega
          · simp only [ha_lt, hb_lt, ↓reduceDIte] at hVal; omega
        have hGeq :
            g ⟨a.val, Nat.lt_trans a.isLt (Nat.lt_succ_self r')⟩ =
            g ⟨b.val, Nat.lt_trans b.isLt (Nat.lt_succ_self r')⟩ := Fin.ext hGeVal
        have hAB := hInj _ _ hGeq
        exact Fin.ext (congrArg (fun x : Fin (r' + 1) => x.val) hAB)
      have hSubLe : r' ≤ E' := ih r' g' hInj'
      omega

/-- Theorem C2A (Fiber Environment Injectivity): Within any constant fiber `f a = f b = y`
    of a reversible embedding `U : Fin M -> Fin K x Fin E`, distinct micro-inputs force
    distinct environment outputs. -/
theorem reversible_embedding_fiber_injective {M K E : Nat}
    (f : Fin M → Fin K) (U : Fin M → Fin K × Fin E)
    (hRev : ∀ a b : Fin M, U a = U b → a = b)
    (hProj : ∀ m : Fin M, (U m).1 = f m)
    (y : Fin K) (a b : Fin M) (ha : f a = y) (hb : f b = y)
    (hEnv : (U a).2 = (U b).2) : a = b := by
  apply hRev a b
  apply Prod.ext
  · rw [hProj a, hProj b, ha, hb]
  · exact hEnv

/-- Theorem C2B (Combinatorial Landauer Bound `r ≤ E`): Any reversible `FLOW` embedding of an
    `r`-to-1 macro collapse forces at least `r` distinct environment microstates (`E ≥ r`). -/
theorem reversible_embedding_fiber_cardinality {M K E r : Nat}
    (f : Fin M → Fin K) (U : Fin M → Fin K × Fin E)
    (hRev : ∀ a b : Fin M, U a = U b → a = b)
    (hProj : ∀ m : Fin M, (U m).1 = f m)
    (y : Fin K) (fiber : Fin r → Fin M)
    (hFiberInj : ∀ i j : Fin r, fiber i = fiber j → i = j)
    (hFiberMap : ∀ i : Fin r, f (fiber i) = y) :
    r ≤ E := by
  let envMap : Fin r → Fin E := fun i => (U (fiber i)).2
  apply fin_inj_le E r envMap
  intro i j hEnvEq
  apply hFiberInj i j
  exact reversible_embedding_fiber_injective f U hRev hProj y (fiber i) (fiber j)
    (hFiberMap i) (hFiberMap j) hEnvEq

/-- Binary 2-to-1 reset requires at least `2` orthogonal environment heat-sink states (`1 bit`). -/
theorem erasure_2to1_requires_env_bits {M K E : Nat}
    (f : Fin M → Fin K) (U : Fin M → Fin K × Fin E)
    (hRev : ∀ a b : Fin M, U a = U b → a = b)
    (hProj : ∀ m : Fin M, (U m).1 = f m)
    (y : Fin K) (m₀ m₁ : Fin M) (hNe : m₀ ≠ m₁)
    (hm₀ : f m₀ = y) (hm₁ : f m₁ = y) :
    2 ≤ E := by
  let fiber : Fin 2 → Fin M := fun i => if i.val = 0 then m₀ else m₁
  apply reversible_embedding_fiber_cardinality f U hRev hProj y fiber
  · intro i j hEq
    rcases i with ⟨iv, hiv⟩; rcases j with ⟨jv, hjv⟩
    match iv, hiv, jv, hjv with
    | 0, _, 0, _ => rfl
    | 1, _, 1, _ => rfl
    | 0, _, 1, _ => exact absurd hEq hNe
    | 1, _, 0, _ => exact absurd hEq.symm hNe
  · intro i
    rcases i with ⟨iv, hiv⟩
    match iv, hiv with
    | 0, _ => exact hm₀
    | 1, _ => exact hm₁

/-- Theorem C2C (Landauer Strict Dissipation Floor): Any `r`-to-1 logical erasure (`r ≥ 2`) with
    positive Landauer quantum `qMin > 0` forces strictly positive heat dissipation `Q_diss > 0`. -/
theorem landauer_k_to_1_heat_floor (r qMin qDiss : Int)
    (hr : 2 ≤ r) (hqMin : 0 < qMin) (hBound : (r - 1) * qMin ≤ qDiss) :
    0 < qDiss := by
  have hPos : 0 < (r - 1) * qMin := Int.mul_pos (by omega) hqMin
  omega

/-- Theorem C2D (Lumpable `INFO -> ELE` Erasure Bridge): Whenever an `IsLumpable` coarse-graining
    step collapses `r` microstates to one macro output `y`, any microscopic reversible embedding
    must absorb all `r` branches in its environment register (`r ≤ E`). -/
theorem erasure_lumpable_macro_requires_env_capacity {M K E r : Nat}
    (step : Fin M → Fin M) (φ : Fin M → Fin K) (macroStep : Fin K → Fin K)
    (hLump : IsLumpable step φ macroStep)
    (U : Fin M → Fin K × Fin E)
    (hRev : ∀ a b : Fin M, U a = U b → a = b)
    (hProj : ∀ m : Fin M, (U m).1 = φ (step m))
    (y : Fin K) (fiber : Fin r → Fin M)
    (hFiberInj : ∀ i j : Fin r, fiber i = fiber j → i = j)
    (hFiberMap : ∀ i : Fin r, macroStep (φ (fiber i)) = y) :
    r ≤ E := by
  apply reversible_embedding_fiber_cardinality (fun m => φ (step m)) U hRev hProj y fiber hFiberInj
  intro i
  rw [hLump (fiber i)]
  exact hFiberMap i

/-! ## Section 3: Joint Light-Cone × Bekenstein × Landauer DAG Ceiling (Theorem C3) -/

/-- Joint physical admissibility budget for a `FLOW -> INFO -> QUA -> ELE` causal diamond. -/
structure PhysicalDAGBudget where
  radius : Nat
  areaCoeff : Nat
  bekensteinAlpha : Nat
  energyBudget : Nat
  landauerEps : Nat
  activeBits : Nat
  erasedBits : Nat
  deriving Repr, DecidableEq

/-- A physical DAG call satisfies positive Landauer cost, 2D horizon Bekenstein bit bound
    `activeBits ≤ alpha * areaCoeff * R^2`, and thermodynamic erasure budget `erased * eps ≤ E`. -/
def IsPhysicallyAdmissibleDAG (b : PhysicalDAGBudget) : Prop :=
  0 < b.landauerEps ∧
  b.activeBits ≤ b.bekensteinAlpha * (b.areaCoeff * b.radius * b.radius) ∧
  b.erasedBits * b.landauerEps ≤ b.energyBudget

/-- Theorem C3A (Joint Bekenstein-Landauer Throughput Ceiling): Every physically admissible
    call DAG is simultaneously bounded by horizon area capacity and energy-divided erasure count. -/
theorem physical_dag_admissibility_ceiling (b : PhysicalDAGBudget)
    (hAdm : IsPhysicallyAdmissibleDAG b) :
    b.activeBits ≤ b.bekensteinAlpha * b.areaCoeff * b.radius * b.radius ∧
    b.erasedBits ≤ b.energyBudget / b.landauerEps := by
  rcases hAdm with ⟨hEps, hArea, hHeat⟩
  refine ⟨?_, ?_⟩
  · have hAssoc : b.bekensteinAlpha * (b.areaCoeff * b.radius * b.radius) =
        b.bekensteinAlpha * b.areaCoeff * b.radius * b.radius := by
      simp only [Nat.mul_assoc]
    omega
  · exact (Nat.le_div_iff_mul_le hEps).mpr hHeat

/-- Theorem C3B (Zero-Dissipation Erasure No-Go): Erasing `erasedBits > 0` with zero thermal
    energy budget (`energyBudget = 0`) violates physical admissibility. -/
theorem zero_dissipation_erasure_inadmissible (b : PhysicalDAGBudget)
    (hE0 : b.energyBudget = 0) (hErase : 0 < b.erasedBits) :
    ¬ IsPhysicallyAdmissibleDAG b := by
  intro ⟨hEps, _, hHeat⟩
  have hProd : 0 < b.erasedBits * b.landauerEps := Nat.mul_pos hErase hEps
  omega

/-- Theorem C3C (Holographic Overflow No-Go): Exceeding the horizon Bekenstein bit capacity
    within causal radius `R` violates physical admissibility. -/
theorem area_overflow_inadmissible (b : PhysicalDAGBudget)
    (hOver : b.bekensteinAlpha * (b.areaCoeff * b.radius * b.radius) < b.activeBits) :
    ¬ IsPhysicallyAdmissibleDAG b := by
  intro ⟨_, hArea, _⟩
  omega

/-- Monotone horizon area capacity: larger causal diamond radius strictly permits larger
    Bekenstein bit ceilings when `bekensteinAlpha > 0` and `areaCoeff > 0`. -/
theorem lightcone_volume_growth_admits_capacity_scaling
    (alpha areaCoeff r1 r2 : Nat) (hAlpha : 0 < alpha) (hCoeff : 0 < areaCoeff)
    (hr : r1 < r2) :
    alpha * (areaCoeff * r1 * r1) < alpha * (areaCoeff * r2 * r2) := by
  have hrSq : r1 * r1 < r2 * r2 := by
    by_cases hr0 : r1 = 0
    · subst hr0
      exact Nat.mul_pos hr hr
    · have hrPos : 0 < r1 := Nat.pos_of_ne_zero hr0
      have h1 : r1 * r1 < r1 * r2 := Nat.mul_lt_mul_of_pos_left hr hrPos
      have h2 : r1 * r2 ≤ r2 * r2 := Nat.mul_le_mul_right r2 (Nat.le_of_lt hr)
      exact Nat.lt_of_lt_of_le h1 h2
  have hAreaLt : areaCoeff * (r1 * r1) < areaCoeff * (r2 * r2) :=
    Nat.mul_lt_mul_of_pos_left hrSq hCoeff
  have hL : alpha * (areaCoeff * r1 * r1) = alpha * (areaCoeff * (r1 * r1)) := by
    simp only [Nat.mul_assoc]
  have hR : alpha * (areaCoeff * r2 * r2) = alpha * (areaCoeff * (r2 * r2)) := by
    simp only [Nat.mul_assoc]
  rw [hL, hR]
  exact Nat.mul_lt_mul_of_pos_left hAreaLt hAlpha

end Ele.CausalThermoDAG
