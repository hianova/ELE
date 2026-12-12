/-
  ELE Open-System Contractive Channels & Classical Emergence Theory (`Theorems D1–D5`)
  =====================================================================================
  Pure-`Init` Lean 4.36.0 (`zero Mathlib`, `zero sorry`, `zero axiom`,
  `zero native_decide`, `zero set_option`, `-DwarningAsError=true` clean).

  Upgrades `ELE` from classical-vs-quantum circuit duplication to an open-system
  contractive channel & classical emergence layer directly stacked on `FLOW → QUA → ELE`:
    - Theorem D1 (KYP Contractive Kraus Channels & Wigner-Nonneg Absorbing Basin):
      Exact Kraus trace preservation, KYP contraction energy balance `‖Sψ‖² + ‖Dψ‖² = s‖ψ‖²`
      with non-negative dissipated heat `‖Dψ‖² ≥ 0`, and convexity/invariance of
      `WignerNonneg` under depolarizing `D_p`, Pauli-`Z` dephasing `Z_λ` (via exact
      3-Kraus decomposition), and excited-state amplitude damping `A_g`.
    - Theorem D2 (Decoherence Separation of Equal-Mana Magic States `|S⟩` vs `|N⟩`):
      Both states carry identical closed-system Wigner L1 norm `5/3`, yet open-system
      thresholds separate sharply:
        • Depolarizing `D_p`: Strange `p* = 3/4` vs Norrell `p* = 3/5`.
        • Pure `Z`-dephasing `Z_λ`: Norrell dies at `γ* = 3/4` (`λ* = 1/4`), whereas
          Strange stays strictly negative (`-λ/3 < 0`) for ALL `0 < λ ≤ 1`.
        • KYP Amplitude Damping `A_g`: Strange dies at `g* = 1/2` (50% energy loss).
    - Theorem D3 (Cascaded `L`-Stage KYP Horizon — Unifying `ELE Q5` × `QUA W3`):
      Under `L` passive amplitude-damping stages (`τ < d`), magic collapses iff
      `2 τ^L ≤ d^L` (constructive finite death `∃ L`), whereas `L`-stage pure `Z`-dephasing
      preserves strict negativity `-(λ^L) / (3 d^L) < 0` for arbitrary finite depth `L`.
    - Theorem D4 (Holographic `AME(4,3)` Three-Scale Classical Emergence `p* = 0 → 1/2 → 3/4`):
      Under boundary depolarizing noise `D_p^{⊗ 3}` on encoded Strange `|Φ_S⟩`:
        • 1-shard marginal (`ρ_1`): `W = 1/9` everywhere (`p*_1 = 0`).
        • 2-shard marginal (`ρ_12`): dies globally over 81 points iff `d ≤ 2p` (`p*_2 = 1/2`).
        • 3-shard global (`ρ_123`): exact cubic `(4p - 3d)(3d - 2p)^2 / (729 d^3)`,
          dies globally over all 729 points iff `3d ≤ 4p` (`p*_3 = 3/4`).
        • Reveals the noise-induced 2-shard Dark Magic window `p/d ∈ [1/2, 3/4)`.
    - Theorem D5 (`AME(4,3)` Code-Protected Quadratic `Z`-Dephasing Law):
      Parity conservation `a + b + c ≡ 0 (mod 3)` pins one shard to `|0⟩`, protecting
      `W` at `-λ^2 / (27 d^2)` across both 3-shard and 2-shard channels (no `-λ^3` penalty).
-/
import Qua.WignerMagicTheory
import Qua.HolographicMagicTheory

namespace EleOpenSystem

open Qua.WignerMagicTheory
open Qua.HolographicMagicTheory

/-! ## Section 0: Pure-Init Arithmetic & Exact `EInt` / `ERat` Helpers -/

private theorem eint_ext {x y : EInt} (ha : x.a = y.a) (hb : x.b = y.b) : x = y := by
  rcases x with ⟨_, _⟩
  rcases y with ⟨_, _⟩
  simp only at ha hb
  subst ha; subst hb
  rfl

private theorem erat_ext {x y : ERat} (hn : x.num = y.num) (hd : x.den = y.den) : x = y := by
  rcases x with ⟨_, _, _⟩
  rcases y with ⟨_, _, _⟩
  simp only at hn hd
  subst hn; subst hd
  rfl

private theorem int_sq_nonneg (z : Int) : 0 ≤ z * z := by
  rcases Int.le_total 0 z with hz | hz
  · exact Int.mul_nonneg hz hz
  · have hn : 0 ≤ -z := Int.neg_nonneg_of_nonpos hz
    rw [← Int.neg_mul_neg z z]
    exact Int.mul_nonneg hn hn

private theorem int_pow_le_pow (a b : Int) (ha : 0 ≤ a) (hab : a ≤ b) :
    ∀ n : Nat, a ^ n ≤ b ^ n
  | 0 => by rw [Int.pow_zero, Int.pow_zero]; exact Int.le_refl 1
  | n + 1 => by
    have ih := int_pow_le_pow a b ha hab n
    have hb : 0 ≤ b := Int.le_trans ha hab
    rw [Int.pow_succ a n, Int.pow_succ b n]
    exact Int.le_trans
      (Int.mul_le_mul_of_nonneg_right ih ha)
      (Int.mul_le_mul_of_nonneg_left hab (Int.pow_nonneg hb))

private theorem int_nonneg_of_mul_pos_right {a b : Int} (hb : 0 < b) (hab : 0 ≤ a * b) : 0 ≤ a := by
  rcases Int.le_total 0 a with ha | ha
  · exact ha
  · rcases Int.lt_or_eq_of_le ha with hlt | heq
    · have hneg : a * b < 0 := Int.mul_neg_of_neg_of_pos hlt hb
      omega
    · omega

private theorem eint_ofInt_isNonneg {a : Int} (ha : 0 ≤ a) : (EInt.ofInt a).isNonneg = true := by
  simp [EInt.isNonneg, EInt.ofInt, ha]

private theorem eint_ofInt_isNeg {a : Int} (ha : a < 0) : (EInt.ofInt a).isNeg = true := by
  simp [EInt.isNeg, EInt.ofInt, ha]

private theorem le_zero_of_ofInt_isNonneg {a d : Int} {hd : 0 < d}
    (h : (⟨EInt.ofInt a, d, hd⟩ : ERat).isNonneg = true) : 0 ≤ a :=
  of_decide_eq_true h

private theorem eint_ofInt_exactReal (n n2 d1 d2 : Int) (hd : 0 < d1) (h : n * d2 = n2 * d1) :
    ERat.exactReal ⟨EInt.ofInt n, d1, hd⟩ n2 d2 :=
  ⟨rfl, h⟩

private theorem ite_bool_true {α : Type} {c : Bool} (hc : c = true) (a b : α) :
    (if c then a else b) = a := by
  subst hc; rfl

private theorem ite_bool_false {α : Type} {c : Bool} (hc : c = false) (a b : α) :
    (if c then a else b) = b := by
  subst hc; rfl

private theorem sum3_delta_collapse (v : Fin 3) (g : Fin 3 → EInt) :
    (sum3 fun i => if i == v then g i else EInt.zero) = g v := by
  have hv : v.val < 3 := v.isLt
  have hc : v.val = 0 ∨ v.val = 1 ∨ v.val = 2 := by omega
  rcases hc with h | h | h
  · have hv0 : v = 0 := Fin.ext h
    rw [hv0]; unfold sum3; dsimp only
    have b0 : ((0 : Fin 3) == 0) = true := by decide
    have b1 : ((1 : Fin 3) == 0) = false := by decide
    have b2 : ((2 : Fin 3) == 0) = false := by decide
    rw [ite_bool_true b0, ite_bool_false b1, ite_bool_false b2, EInt.add_zero, EInt.add_zero]
  · have hv1 : v = 1 := Fin.ext h
    rw [hv1]; unfold sum3; dsimp only
    have b0 : ((0 : Fin 3) == 1) = false := by decide
    have b1 : ((1 : Fin 3) == 1) = true := by decide
    have b2 : ((2 : Fin 3) == 1) = false := by decide
    rw [ite_bool_false b0, ite_bool_true b1, ite_bool_false b2, EInt.zero_add, EInt.add_zero]
  · have hv2 : v = 2 := Fin.ext h
    rw [hv2]; unfold sum3; dsimp only
    have b0 : ((0 : Fin 3) == 2) = false := by decide
    have b1 : ((1 : Fin 3) == 2) = false := by decide
    have b2 : ((2 : Fin 3) == 2) = true := by decide
    rw [ite_bool_false b0, ite_bool_false b1, ite_bool_true b2, EInt.zero_add, EInt.zero_add]

/-! ## Section 1 (`Theorem D1`): KYP Contractive Kraus Channels & Wigner-Nonneg Basin -/

private theorem eint_normSq_nonneg_self (x : EInt) :
    (EInt.mul (EInt.conj x) x).isReal = true ∧
    (EInt.mul (EInt.conj x) x).isNonneg = true := by
  rcases x with ⟨a, b⟩
  have hProd : EInt.mul (EInt.conj ⟨a, b⟩) ⟨a, b⟩ = ⟨a * a - a * b + b * b, 0⟩ := by
    apply eint_ext <;> simp only [EInt.mul, EInt.conj] <;> grind
  rw [hProd]
  have hnn : 0 ≤ a * a - a * b + b * b := by
    have h4 : (2 * a - b) * (2 * a - b) + 3 * (b * b) = 4 * (a * a - a * b + b * b) := by grind
    have hsq1 : 0 ≤ (2 * a - b) * (2 * a - b) := int_sq_nonneg _
    have hsq2 : 0 ≤ b * b := int_sq_nonneg _
    omega
  exact ⟨rfl, eint_ofInt_isNonneg hnn⟩

/-- Every unnormalized state `v : Vec3` has real, non-negative inner norm `⟨v|v⟩ ≥ 0`. -/
theorem vec3_inner_self_nonneg (v : Vec3) :
    (Vec3.inner v v).isReal = true ∧ (Vec3.inner v v).isNonneg = true := by
  unfold Vec3.inner
  have h0 := eint_normSq_nonneg_self v.v0
  have h1 := eint_normSq_nonneg_self v.v1
  have h2 := eint_normSq_nonneg_self v.v2
  exact ⟨EInt.isReal_add _ _ (EInt.isReal_add _ _ h0.1 h1.1) h2.1,
         EInt.isNonneg_add _ _ (EInt.isNonneg_add _ _ h0.2 h1.2) h2.2⟩

private theorem mat3_trace_eq_sum3 (M : Mat3) :
    Mat3.trace M = sum3 fun i => M.get i i := rfl

private theorem mat3_mul_get_eq_sum3 (A B : Mat3) (i j : Fin 3) :
    (Mat3.mul A B).get i j = sum3 fun k => EInt.mul (A.get i k) (B.get k j) := by
  simp only [Mat3.mul, Mat3.get_mkFn, sum3]

private theorem mat3_trace_mul_comm (A B : Mat3) :
    Mat3.trace (Mat3.mul A B) = Mat3.trace (Mat3.mul B A) := by
  simp only [mat3_trace_eq_sum3, mat3_mul_get_eq_sum3]
  rw [sum3_swap]
  apply sum3_ext; intro k
  apply sum3_ext; intro i
  rw [EInt.mul_comm]

private theorem mat3_mul_assoc (A B C : Mat3) :
    Mat3.mul (Mat3.mul A B) C = Mat3.mul A (Mat3.mul B C) := by
  apply Mat3.ext; intro i j
  rw [mat3_mul_get_eq_sum3, mat3_mul_get_eq_sum3]
  have hL : (sum3 fun k => EInt.mul ((Mat3.mul A B).get i k) (C.get k j)) =
      sum3 fun k => sum3 fun m => EInt.mul (EInt.mul (A.get i m) (B.get m k)) (C.get k j) := by
    apply sum3_ext; intro k
    rw [mat3_mul_get_eq_sum3, ← sum3_mul_right _ (C.get k j)]
  have hR : (sum3 fun m => EInt.mul (A.get i m) ((Mat3.mul B C).get m j)) =
      sum3 fun m => sum3 fun k => EInt.mul (EInt.mul (A.get i m) (B.get m k)) (C.get k j) := by
    apply sum3_ext; intro m
    rw [mat3_mul_get_eq_sum3, ← sum3_mul_left (A.get i m)]
    apply sum3_ext; intro k
    rw [EInt.mul_assoc]
  rw [hL, hR, sum3_swap]

private theorem mat3_mul_identity_left (M : Mat3) : Mat3.mul Mat3.identity M = M := by
  apply Mat3.ext; intro i j
  rw [mat3_mul_get_eq_sum3]
  have hid0 : Mat3.identity.get 0 0 = EInt.one := rfl
  have hid1 : Mat3.identity.get 1 1 = EInt.one := rfl
  have hid2 : Mat3.identity.get 2 2 = EInt.one := rfl
  rcases i with ⟨iv, hiv⟩
  match iv with
  | 0 =>
    change EInt.add (EInt.add (EInt.mul (Mat3.identity.get 0 0) (M.get 0 j))
                              (EInt.mul (Mat3.identity.get 0 1) (M.get 1 j)))
                    (EInt.mul (Mat3.identity.get 0 2) (M.get 2 j)) = M.get ⟨0, hiv⟩ j
    have h01 : Mat3.identity.get 0 1 = EInt.zero := rfl
    have h02 : Mat3.identity.get 0 2 = EInt.zero := rfl
    rw [hid0, h01, h02, eint_one_mul, eint_zero_mul, eint_zero_mul, EInt.add_zero, EInt.add_zero]
    rfl
  | 1 =>
    change EInt.add (EInt.add (EInt.mul (Mat3.identity.get 1 0) (M.get 0 j))
                              (EInt.mul (Mat3.identity.get 1 1) (M.get 1 j)))
                    (EInt.mul (Mat3.identity.get 1 2) (M.get 2 j)) = M.get ⟨1, hiv⟩ j
    have h10 : Mat3.identity.get 1 0 = EInt.zero := rfl
    have h12 : Mat3.identity.get 1 2 = EInt.zero := rfl
    rw [h10, hid1, h12, eint_one_mul, eint_zero_mul, eint_zero_mul, EInt.zero_add, EInt.add_zero]
    rfl
  | 2 =>
    change EInt.add (EInt.add (EInt.mul (Mat3.identity.get 2 0) (M.get 0 j))
                              (EInt.mul (Mat3.identity.get 2 1) (M.get 1 j)))
                    (EInt.mul (Mat3.identity.get 2 2) (M.get 2 j)) = M.get ⟨2, hiv⟩ j
    have h20 : Mat3.identity.get 2 0 = EInt.zero := rfl
    have h21 : Mat3.identity.get 2 1 = EInt.zero := rfl
    rw [h20, h21, hid2, eint_one_mul, eint_zero_mul, eint_zero_mul, EInt.zero_add, EInt.zero_add]
    rfl
  | _ + 3 => omega

private theorem mat3_mulVec_identity (ψ : Vec3) : Mat3.mulVec Mat3.identity ψ = ψ := by
  rcases ψ with ⟨⟨_, _⟩, ⟨_, _⟩, ⟨_, _⟩⟩
  apply Vec3.ext <;>
    (simp only [Mat3.mulVec, Mat3.identity, Mat3.get, Mat3.row, Vec3.mkFn, Vec3.get,
      EInt.one, EInt.zero, EInt.mul, EInt.add];
     apply eint_ext <;> simp <;> grind)

/-- General Kraus operator-sum map `Φ(ρ) = ∑ K_m ρ K_m†` on 3×3 Eisenstein operators. -/
def krausApply : List Mat3 → Mat3 → Mat3
  | [], _ => Mat3.zero
  | K :: Ks, ρ => Mat3.add (Mat3.mul K (Mat3.mul ρ (Mat3.conjTranspose K))) (krausApply Ks ρ)

/-- General Kraus completeness Gram matrix `∑ K_m† K_m`. -/
def krausSumGram : List Mat3 → Mat3
  | [] => Mat3.zero
  | K :: Ks => Mat3.add (Mat3.mul (Mat3.conjTranspose K) K) (krausSumGram Ks)

private theorem trace_kraus_eq_trace_gram :
    ∀ (Ks : List Mat3) (ρ : Mat3),
      Mat3.trace (krausApply Ks ρ) = Mat3.trace (Mat3.mul (krausSumGram Ks) ρ)
  | [], _ => by
    rw [krausApply, krausSumGram, Mat3.mul_zero_left]
  | K :: Ks, ρ => by
    simp only [krausApply, krausSumGram, Mat3.trace_add, Mat3.mul_add_left]
    have hTerm : Mat3.trace (Mat3.mul K (Mat3.mul ρ (Mat3.conjTranspose K))) =
        Mat3.trace (Mat3.mul (Mat3.mul (Mat3.conjTranspose K) K) ρ) := by
      rw [mat3_trace_mul_comm K (Mat3.mul ρ (Mat3.conjTranspose K)),
          mat3_mul_assoc ρ (Mat3.conjTranspose K) K,
          mat3_trace_mul_comm ρ (Mat3.mul (Mat3.conjTranspose K) K)]
    rw [hTerm, trace_kraus_eq_trace_gram Ks ρ]

/-- **Theorem D1a (General Kraus Trace Preservation)**:
    Whenever `∑ K_m† K_m = s I_3`, `Tr(∑ K_m ρ K_m†) = s Tr(ρ)` for all `ρ : Mat3`. -/
theorem kraus_trace_preserving (Ks : List Mat3) (ρ : Mat3) (s : Int)
    (hComplete : krausSumGram Ks = Mat3.scaleInt s Mat3.identity) :
    Mat3.trace (krausApply Ks ρ) = EInt.scale s (Mat3.trace ρ) := by
  rw [trace_kraus_eq_trace_gram, hComplete, Mat3.mul_scaleInt_left,
      mat3_mul_identity_left, Mat3.trace_scaleInt]

private theorem vec3_inner_mulVec_eq (M : Mat3) (ψ : Vec3) :
    Vec3.inner (Mat3.mulVec M ψ) (Mat3.mulVec M ψ) =
      Mat3.trace (Mat3.mul (Mat3.outer ψ ψ) (Mat3.mul (Mat3.conjTranspose M) M)) := by
  have hTr1 := inner_mulVec_eq_trace_outer ψ ψ (Mat3.mul (Mat3.conjTranspose M) M)
  have hVec : Vec3.inner (Mat3.mulVec M ψ) (Mat3.mulVec M ψ) =
      Vec3.inner ψ (Mat3.mulVec (Mat3.mul (Mat3.conjTranspose M) M) ψ) := by
    dsimp only [Vec3.inner, Mat3.mulVec, Mat3.mul, Mat3.conjTranspose, Mat3.get, Mat3.row,
      Vec3.get, Mat3.mkFn, Vec3.mkFn, Fin.val_zero, Fin.val_one, Fin.val_two]
    rcases ψ with ⟨⟨_, _⟩, ⟨_, _⟩, ⟨_, _⟩⟩
    rcases M with ⟨⟨⟨_, _⟩, ⟨_, _⟩, ⟨_, _⟩⟩, ⟨⟨_, _⟩, ⟨_, _⟩, ⟨_, _⟩⟩, ⟨⟨_, _⟩, ⟨_, _⟩, ⟨_, _⟩⟩⟩
    apply eint_ext <;> simp only [EInt.mul, EInt.add, EInt.conj] <;> grind
  rw [hVec, hTr1]

/-- **Theorem D1b (KYP Bounded-Real Contraction Energy Balance)**:
    Every KYP-passive scattering operator `S` (`S† S + D† D = s I_3`) obeys exact energy
    conservation `‖S ψ‖² + ‖D ψ‖² = s ‖ψ‖²` with non-negative dissipated energy `‖D ψ‖² ≥ 0`. -/
theorem kyp_contraction_energy_balance (S D : Mat3) (s : Int) (ψ : Vec3)
    (hKYP : Mat3.add (Mat3.mul (Mat3.conjTranspose S) S) (Mat3.mul (Mat3.conjTranspose D) D) =
      Mat3.scaleInt s Mat3.identity) :
    EInt.add (Vec3.inner (Mat3.mulVec S ψ) (Mat3.mulVec S ψ))
             (Vec3.inner (Mat3.mulVec D ψ) (Mat3.mulVec D ψ)) = EInt.scale s (Vec3.inner ψ ψ) ∧
    (Vec3.inner (Mat3.mulVec D ψ) (Mat3.mulVec D ψ)).isReal = true ∧
    (Vec3.inner (Mat3.mulVec D ψ) (Mat3.mulVec D ψ)).isNonneg = true := by
  have hId := inner_mulVec_eq_trace_outer ψ ψ Mat3.identity
  rw [mat3_mulVec_identity] at hId
  have hBal : EInt.add (Vec3.inner (Mat3.mulVec S ψ) (Mat3.mulVec S ψ))
                       (Vec3.inner (Mat3.mulVec D ψ) (Mat3.mulVec D ψ)) =
      EInt.scale s (Vec3.inner ψ ψ) := by
    rw [vec3_inner_mulVec_eq S ψ, vec3_inner_mulVec_eq D ψ, ← Mat3.trace_add, ← Mat3.mul_add_right,
        hKYP, Mat3.mul_scaleInt_right, Mat3.trace_scaleInt, ← hId]
  exact ⟨hBal, vec3_inner_self_nonneg (Mat3.mulVec D ψ)⟩

/-- Maximally mixed qutrit state `I_3 / 3`. -/
def maxMixedDensity : QutritDensity := ⟨Mat3.identity, 3, by omega⟩

theorem maxMixed_wigner_exact (q p : Fin 3) :
    ERat.exactReal (wignerDensity maxMixedDensity q p) 1 9 := by
  unfold ERat.exactReal wignerDensity maxMixedDensity
  rw [mat3_mul_identity_left, phasePoint_trace_one q p]
  exact ⟨rfl, rfl⟩

theorem maxMixed_wigner_nonneg : WignerNonneg maxMixedDensity := by
  intro q p
  unfold wignerDensity maxMixedDensity ERat.isReal ERat.isNonneg
  rw [mat3_mul_identity_left, phasePoint_trace_one q p]
  exact ⟨rfl, rfl⟩

/-- Qutrit depolarizing channel `D_{p/d}(ρ) = (1 - p/d) ρ + (p/d) (I_3 / 3)`. -/
def depolarizeDensity (p d : Int) (hd : 0 < d) (ρ : QutritDensity) : QutritDensity :=
  ⟨Mat3.add (Mat3.scaleInt (3 * (d - p)) ρ.mat) (Mat3.scaleInt (p * ρ.den) Mat3.identity),
   3 * d * ρ.den, Int.mul_pos (Int.mul_pos (by omega) hd) ρ.den_pos⟩

/-- **Theorem D1c**: Depolarizing noise (`0 ≤ p ≤ d`) maps `WignerNonneg` into itself. -/
theorem depolarize_preserves_wigner_nonneg (p d : Int) (hd : 0 < d)
    (hp0 : 0 ≤ p) (hpd : p ≤ d) (ρ : QutritDensity) (hρ : WignerNonneg ρ) :
    WignerNonneg (depolarizeDensity p d hd ρ) := by
  intro q p'
  have hqp := hρ q p'
  simp only [wignerDensity, depolarizeDensity, ERat.isReal, ERat.isNonneg] at hqp ⊢
  rw [Mat3.mul_add_left, Mat3.mul_scaleInt_left, Mat3.mul_scaleInt_left,
      mat3_mul_identity_left, Mat3.trace_add, Mat3.trace_scaleInt, Mat3.trace_scaleInt,
      phasePoint_trace_one q p']
  have hc1 : 0 ≤ 3 * (d - p) := by omega
  have hc2 : 0 ≤ p * ρ.den := Int.mul_nonneg hp0 (Int.le_of_lt ρ.den_pos)
  exact ⟨EInt.isReal_add _ _ (EInt.isReal_scale _ _ hqp.1) (EInt.isReal_scale _ _ rfl),
         EInt.isNonneg_add _ _ (EInt.isNonneg_scale _ hc1 _ hqp.2) (EInt.isNonneg_scale _ hc2 _ rfl)⟩

/-- Qutrit `Z`-dephasing matrix operator: keeps diagonal `(* d)`, damps off-diagonal `(* λ)`. -/
def dephaseMat (lam d : Int) (M : Mat3) : Mat3 :=
  Mat3.mkFn fun i j => if i == j then EInt.scale d (M.get i j) else EInt.scale lam (M.get i j)

def dephaseZDensity (lam d : Int) (hd : 0 < d) (ρ : QutritDensity) : QutritDensity :=
  ⟨dephaseMat lam d ρ.mat, d * ρ.den, Int.mul_pos hd ρ.den_pos⟩

private theorem pauliZ3_get_all :
    allFin3 (fun i => allFin3 (fun j =>
      pauliZ3.get i j == if i == j then EInt.omegaPow i.val else EInt.zero)) = true := by decide

private theorem pauliZ3_get_entry (i j : Fin 3) :
    pauliZ3.get i j = if i == j then EInt.omegaPow i.val else EInt.zero :=
  eq_of_beq (allFin3_sound _ (allFin3_sound _ pauliZ3_get_all i) j)

private theorem pauliZ3_conj_get_entry (i j : Fin 3) :
    (Mat3.conjTranspose pauliZ3).get i j = if i == j then EInt.omegaPow (2 * i.val) else EInt.zero := by
  have h : allFin3 (fun i => allFin3 (fun j =>
      (Mat3.conjTranspose pauliZ3).get i j ==
        if i == j then EInt.omegaPow (2 * i.val) else EInt.zero)) = true := by decide
  exact eq_of_beq (allFin3_sound _ (allFin3_sound _ h i) j)

private theorem pauliZ2_get_entry (i j : Fin 3) :
    (Mat3.mul pauliZ3 pauliZ3).get i j = if i == j then EInt.omegaPow (2 * i.val) else EInt.zero := by
  have h : allFin3 (fun i => allFin3 (fun j =>
      (Mat3.mul pauliZ3 pauliZ3).get i j ==
        if i == j then EInt.omegaPow (2 * i.val) else EInt.zero)) = true := by decide
  exact eq_of_beq (allFin3_sound _ (allFin3_sound _ h i) j)

private theorem pauliZ2_conj_get_entry (i j : Fin 3) :
    (Mat3.conjTranspose (Mat3.mul pauliZ3 pauliZ3)).get i j =
      if i == j then EInt.omegaPow i.val else EInt.zero := by
  have h : allFin3 (fun i => allFin3 (fun j =>
      (Mat3.conjTranspose (Mat3.mul pauliZ3 pauliZ3)).get i j ==
        if i == j then EInt.omegaPow i.val else EInt.zero)) = true := by decide
  exact eq_of_beq (allFin3_sound _ (allFin3_sound _ h i) j)

private theorem pauliZ_twirl_sum_all :
    allFin3 (fun i => allFin3 (fun j =>
      EInt.add (EInt.omegaPow (i.val + 2 * j.val)) (EInt.omegaPow (2 * i.val + j.val)) ==
        (if i == j then EInt.ofInt 2 else EInt.ofInt (-1)))) = true := by decide

/-- Exact Pauli-`Z` Kraus decomposition of pure `Z`-dephasing:
    `3 Z_{λ/d}(M) = (2λ + d) M + (d - λ)(Z M Z† + Z² M (Z²)†)`. -/
theorem dephaseZ_eq_pauliZ_mixture (lam d : Int) (M : Mat3) :
    Mat3.scaleInt 3 (dephaseMat lam d M) =
      Mat3.add (Mat3.scaleInt (2 * lam + d) M)
        (Mat3.scaleInt (d - lam)
          (Mat3.add (Mat3.mul pauliZ3 (Mat3.mul M (Mat3.conjTranspose pauliZ3)))
                    (Mat3.mul (Mat3.mul pauliZ3 pauliZ3) (Mat3.mul M (Mat3.conjTranspose (Mat3.mul pauliZ3 pauliZ3)))))) := by
  apply Mat3.ext; intro i j
  have hZ1 : (Mat3.mul pauliZ3 (Mat3.mul M (Mat3.conjTranspose pauliZ3))).get i j =
      EInt.mul (EInt.omegaPow (i.val + 2 * j.val)) (M.get i j) := by
    rw [mat3_mul_get_eq_sum3]
    have hS : (sum3 fun k => EInt.mul (pauliZ3.get i k) ((Mat3.mul M (Mat3.conjTranspose pauliZ3)).get k j)) =
        sum3 fun k => if k == i then EInt.mul (EInt.omegaPow i.val) ((Mat3.mul M (Mat3.conjTranspose pauliZ3)).get k j)
                      else EInt.zero := by
      apply sum3_ext; intro k; rw [pauliZ3_get_entry]
      by_cases hk : k = i
      · have hi : (i == k) = true := beq_iff_eq.mpr hk.symm
        have hk' : (k == i) = true := beq_iff_eq.mpr hk
        simp only [hi, hk', ↓reduceIte]
      · have hi : (i == k) = false := by simp [Ne.symm hk]
        have hk' : (k == i) = false := by simp [hk]
        simp only [hi, hk', Bool.false_eq_true, ↓reduceIte, eint_zero_mul]
    rw [hS, sum3_delta_collapse, mat3_mul_get_eq_sum3]
    have hR : (sum3 fun k => EInt.mul (M.get i k) ((Mat3.conjTranspose pauliZ3).get k j)) =
        sum3 fun k => if k == j then EInt.mul (M.get i k) (EInt.omegaPow (2 * k.val)) else EInt.zero := by
      apply sum3_ext; intro k; rw [pauliZ3_conj_get_entry]
      by_cases hk : k = j
      · have hj : (k == j) = true := beq_iff_eq.mpr hk
        simp only [hj, ↓reduceIte]
      · have hj : (k == j) = false := by simp [hk]
        simp only [hj, Bool.false_eq_true, ↓reduceIte, eint_mul_zero]
    rw [hR, sum3_delta_collapse, EInt.mul_comm (M.get i j), ← EInt.mul_assoc, eint_omegaPow_add]
  have hZ2 : (Mat3.mul (Mat3.mul pauliZ3 pauliZ3)
      (Mat3.mul M (Mat3.conjTranspose (Mat3.mul pauliZ3 pauliZ3)))).get i j =
      EInt.mul (EInt.omegaPow (2 * i.val + j.val)) (M.get i j) := by
    rw [mat3_mul_get_eq_sum3]
    have hS : (sum3 fun k => EInt.mul ((Mat3.mul pauliZ3 pauliZ3).get i k)
        ((Mat3.mul M (Mat3.conjTranspose (Mat3.mul pauliZ3 pauliZ3))).get k j)) =
        sum3 fun k => if k == i then EInt.mul (EInt.omegaPow (2 * i.val))
          ((Mat3.mul M (Mat3.conjTranspose (Mat3.mul pauliZ3 pauliZ3))).get k j) else EInt.zero := by
      apply sum3_ext; intro k; rw [pauliZ2_get_entry]
      by_cases hk : k = i
      · have hi : (i == k) = true := beq_iff_eq.mpr hk.symm
        have hk' : (k == i) = true := beq_iff_eq.mpr hk
        simp only [hi, hk', ↓reduceIte]
      · have hi : (i == k) = false := by simp [Ne.symm hk]
        have hk' : (k == i) = false := by simp [hk]
        simp only [hi, hk', Bool.false_eq_true, ↓reduceIte, eint_zero_mul]
    rw [hS, sum3_delta_collapse, mat3_mul_get_eq_sum3]
    have hR : (sum3 fun k => EInt.mul (M.get i k)
        ((Mat3.conjTranspose (Mat3.mul pauliZ3 pauliZ3)).get k j)) =
        sum3 fun k => if k == j then EInt.mul (M.get i k) (EInt.omegaPow k.val) else EInt.zero := by
      apply sum3_ext; intro k; rw [pauliZ2_conj_get_entry]
      by_cases hk : k = j
      · have hj : (k == j) = true := beq_iff_eq.mpr hk
        simp only [hj, ↓reduceIte]
      · have hj : (k == j) = false := by simp [hk]
        simp only [hj, Bool.false_eq_true, ↓reduceIte, eint_mul_zero]
    rw [hR, sum3_delta_collapse, EInt.mul_comm (M.get i j), ← EInt.mul_assoc, eint_omegaPow_add]
  simp only [Mat3.scaleInt, dephaseMat, Mat3.add, Mat3.get_mkFn]
  rw [hZ1, hZ2, ← EInt.add_mul]
  have hTw := eq_of_beq (allFin3_sound _ (allFin3_sound _ pauliZ_twirl_sum_all i) j)
  rw [hTw]
  rcases M.get i j with ⟨ma, mb⟩
  by_cases hij : i = j
  · have hb : (i == j) = true := beq_iff_eq.mpr hij
    simp only [hb, ↓reduceIte]
    apply eint_ext <;> simp only [EInt.ofInt, EInt.scale, EInt.add, EInt.mul] <;> grind
  · have hb : (i == j) = false := by simp [hij]
    simp only [hb, Bool.false_eq_true, ↓reduceIte]
    apply eint_ext <;> simp only [EInt.ofInt, EInt.scale, EInt.add, EInt.mul] <;> grind

private theorem pauliZ1_phasePoint_shift_all :
    allFin3 (fun q => allFin3 (fun p =>
      Mat3.mul (Mat3.conjTranspose pauliZ3) (Mat3.mul (phasePoint q p) pauliZ3) ==
        phasePoint q ⟨(p.val + 2) % 3, Nat.mod_lt _ (by omega)⟩)) = true := by decide

private theorem pauliZ2_phasePoint_shift_all :
    allFin3 (fun q => allFin3 (fun p =>
      Mat3.mul (Mat3.conjTranspose (Mat3.mul pauliZ3 pauliZ3))
        (Mat3.mul (phasePoint q p) (Mat3.mul pauliZ3 pauliZ3)) ==
        phasePoint q ⟨(p.val + 1) % 3, Nat.mod_lt _ (by omega)⟩)) = true := by decide

private theorem trace_conj_eq (U M A : Mat3) :
    Mat3.trace (Mat3.mul (Mat3.mul U (Mat3.mul M (Mat3.conjTranspose U))) A) =
      Mat3.trace (Mat3.mul M (Mat3.mul (Mat3.conjTranspose U) (Mat3.mul A U))) := by
  calc Mat3.trace (Mat3.mul (Mat3.mul U (Mat3.mul M (Mat3.conjTranspose U))) A)
      = Mat3.trace (Mat3.mul A (Mat3.mul U (Mat3.mul M (Mat3.conjTranspose U)))) :=
          mat3_trace_mul_comm _ _
    _ = Mat3.trace (Mat3.mul (Mat3.mul A U) (Mat3.mul M (Mat3.conjTranspose U))) := by
          rw [← mat3_mul_assoc A U (Mat3.mul M (Mat3.conjTranspose U))]
    _ = Mat3.trace (Mat3.mul (Mat3.mul M (Mat3.conjTranspose U)) (Mat3.mul A U)) :=
          mat3_trace_mul_comm _ _
    _ = Mat3.trace (Mat3.mul M (Mat3.mul (Mat3.conjTranspose U) (Mat3.mul A U))) := by
          rw [mat3_mul_assoc M (Mat3.conjTranspose U) (Mat3.mul A U)]

/-- **Theorem D1d**: Pure `Z`-dephasing (`0 ≤ λ ≤ d`) maps `WignerNonneg` into itself. -/
theorem dephaseZ_preserves_wigner_nonneg (lam d : Int) (hd : 0 < d)
    (h0 : 0 ≤ lam) (hld : lam ≤ d) (ρ : QutritDensity) (hρ : WignerNonneg ρ) :
    WignerNonneg (dephaseZDensity lam d hd ρ) := by
  intro q p
  have h00 := hρ q p
  have h11 := hρ q ⟨(p.val + 2) % 3, Nat.mod_lt _ (by omega)⟩
  have h22 := hρ q ⟨(p.val + 1) % 3, Nat.mod_lt _ (by omega)⟩
  have hS : Mat3.trace (Mat3.mul (Mat3.scaleInt 3 (dephaseMat lam d ρ.mat)) (phasePoint q p)) =
      EInt.add (EInt.scale (2 * lam + d) (Mat3.trace (Mat3.mul ρ.mat (phasePoint q p))))
        (EInt.scale (d - lam)
          (EInt.add
            (Mat3.trace (Mat3.mul ρ.mat (phasePoint q ⟨(p.val + 2) % 3, Nat.mod_lt _ (by omega)⟩)))
            (Mat3.trace (Mat3.mul ρ.mat (phasePoint q ⟨(p.val + 1) % 3, Nat.mod_lt _ (by omega)⟩))))) := by
    rw [dephaseZ_eq_pauliZ_mixture lam d ρ.mat,
        Mat3.mul_add_left, Mat3.mul_scaleInt_left, Mat3.mul_scaleInt_left,
        Mat3.mul_add_left, Mat3.trace_add, Mat3.trace_scaleInt, Mat3.trace_scaleInt, Mat3.trace_add]
    have hT1 : Mat3.trace (Mat3.mul (Mat3.mul pauliZ3 (Mat3.mul ρ.mat (Mat3.conjTranspose pauliZ3))) (phasePoint q p)) =
        Mat3.trace (Mat3.mul ρ.mat (phasePoint q ⟨(p.val + 2) % 3, Nat.mod_lt _ (by omega)⟩)) := by
      rw [trace_conj_eq pauliZ3 ρ.mat (phasePoint q p),
          eq_of_beq (allFin3_sound _ (allFin3_sound _ pauliZ1_phasePoint_shift_all q) p)]
    have hT2 : Mat3.trace (Mat3.mul (Mat3.mul (Mat3.mul pauliZ3 pauliZ3)
        (Mat3.mul ρ.mat (Mat3.conjTranspose (Mat3.mul pauliZ3 pauliZ3)))) (phasePoint q p)) =
        Mat3.trace (Mat3.mul ρ.mat (phasePoint q ⟨(p.val + 1) % 3, Nat.mod_lt _ (by omega)⟩)) := by
      rw [trace_conj_eq (Mat3.mul pauliZ3 pauliZ3) ρ.mat (phasePoint q p),
          eq_of_beq (allFin3_sound _ (allFin3_sound _ pauliZ2_phasePoint_shift_all q) p)]
    rw [hT1, hT2]
  rw [Mat3.mul_scaleInt_left, Mat3.trace_scaleInt] at hS
  have hRHSReal : (EInt.scale 3 (Mat3.trace (Mat3.mul (dephaseMat lam d ρ.mat) (phasePoint q p)))).isReal = true := by
    rw [hS]
    exact EInt.isReal_add _ _ (EInt.isReal_scale _ _ h00.1)
      (EInt.isReal_scale _ _ (EInt.isReal_add _ _ h11.1 h22.1))
  have hRHSNonneg : (EInt.scale 3 (Mat3.trace (Mat3.mul (dephaseMat lam d ρ.mat) (phasePoint q p)))).isNonneg = true := by
    rw [hS]
    have hc1 : 0 ≤ 2 * lam + d := by omega
    have hc2 : 0 ≤ d - lam := by omega
    exact EInt.isNonneg_add _ _ (EInt.isNonneg_scale _ hc1 _ h00.2)
      (EInt.isNonneg_scale _ hc2 _ (EInt.isNonneg_add _ _ h11.2 h22.2))
  simp only [wignerDensity, dephaseZDensity, ERat.isReal, ERat.isNonneg]
  rcases hTr : Mat3.trace (Mat3.mul (dephaseMat lam d ρ.mat) (phasePoint q p)) with ⟨a, b⟩
  simp only [hTr, EInt.scale, EInt.isReal, EInt.isNonneg, Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at hRHSReal hRHSNonneg
  simp only [EInt.isReal, EInt.isNonneg, Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq]
  exact ⟨by omega, by omega, by omega⟩

/-- Qutrit ground-state relaxation (KYP amplitude damping on excited-subspace states such as `|S⟩`):
    `A_{g/d}(ρ) = (1 - g/d) ρ + (g/d) |0⟩⟨0|`. -/
def ampDampExcitedDensity (g d : Int) (hd : 0 < d) (ρ : QutritDensity) : QutritDensity :=
  ⟨Mat3.add (Mat3.scaleInt (d - g) ρ.mat) (Mat3.scaleInt (g * ρ.den) (stabilizerDensity 0).mat),
   d * ρ.den, Int.mul_pos hd ρ.den_pos⟩

/-- **Theorem D1e**: Excited-subspace amplitude damping (`0 ≤ g ≤ d`) maps `WignerNonneg` into itself. -/
theorem ampDampExcited_preserves_wigner_nonneg (g d : Int) (hd : 0 < d)
    (hg0 : 0 ≤ g) (hgd : g ≤ d) (ρ : QutritDensity) (hρ : WignerNonneg ρ) :
    WignerNonneg (ampDampExcitedDensity g d hd ρ) := by
  intro q p
  have hqp := hρ q p
  have h0qp := stabilizer_wigner_nonneg 0 q p
  simp only [wignerDensity, ampDampExcitedDensity, ERat.isReal, ERat.isNonneg] at hqp h0qp ⊢
  rw [Mat3.mul_add_left, Mat3.mul_scaleInt_left, Mat3.mul_scaleInt_left,
      Mat3.trace_add, Mat3.trace_scaleInt, Mat3.trace_scaleInt]
  have hc1 : 0 ≤ d - g := by omega
  have hc2 : 0 ≤ g * ρ.den := Int.mul_nonneg hg0 (Int.le_of_lt ρ.den_pos)
  exact ⟨EInt.isReal_add _ _ (EInt.isReal_scale _ _ hqp.1) (EInt.isReal_scale _ _ h0qp.1),
         EInt.isNonneg_add _ _ (EInt.isNonneg_scale _ hc1 _ hqp.2) (EInt.isNonneg_scale _ hc2 _ h0qp.2)⟩

/-! ## Section 2 (`Theorem D2`): Decoherence Separation of Equal-Mana Magic States (`|S⟩` vs `|N⟩`) -/

/-- Exact unreduced Wigner `L1` numerator sum over `Z_3 × Z_3` (`(3 * ρ.den) * ∑ |W_ρ(q,p)|`). -/
def scaledWignerL1NumSum (ρ : QutritDensity) : Int :=
  let sumRow (q : Fin 3) :=
    Int.natAbs (wignerDensity ρ q 0).num.a +
    Int.natAbs (wignerDensity ρ q 1).num.a +
    Int.natAbs (wignerDensity ρ q 2).num.a
  sumRow 0 + sumRow 1 + sumRow 2

/-- **Theorem D2a (Equal Closed-System Mana)**:
    Both `|S⟩` (`10 / 6`) and `|N⟩` (`30 / 18`) carry identical Wigner `L1` norm `5/3`
    (`10 * 18 = 30 * 6`), yet suffer different open-system decoherence thresholds in `D2b–D2g`. -/
theorem equal_mana_strange_norrell :
    scaledWignerL1NumSum strangeDensity = 10 ∧
    (wignerDensity strangeDensity 0 0).den = 6 ∧
    scaledWignerL1NumSum norrellDensity = 30 ∧
    (wignerDensity norrellDensity 0 0).den = 18 ∧
    (10 : Int) * 18 = 30 * 6 ∧
    ERat.exactReal (wignerDensity strangeDensity 0 0) (-1) 3 ∧
    ERat.exactReal (wignerDensity norrellDensity 0 0) (-1) 6 :=
  ⟨by decide, rfl, by decide, rfl, rfl,
   strange_state_strict_wigner_negativity.1,
   norrell_state_strict_wigner_negativity.1⟩

private theorem strange_wigner_00_num :
    (wignerDensity strangeDensity 0 0).num = EInt.ofInt (-2) := by decide

private theorem norrell_wigner_00_num :
    (wignerDensity norrellDensity 0 0).num = EInt.ofInt (-3) := by decide

private theorem z0_wigner_00_num :
    (wignerDensity (stabilizerDensity 0) 0 0).num = EInt.one := by decide

private theorem strange_wigner_non00_nonneg_all :
    allFin3 (fun q => allFin3 (fun p =>
      if (q == 0) && (p == 0) then true
      else ((wignerDensity strangeDensity q p).num == EInt.one) &&
           ((wignerDensity strangeDensity q p).den == 6))) = true := by decide

private theorem norrell_wigner_exact_all :
    allFin3 (fun q => allFin3 (fun p =>
      if ((q == 0) || (q == 2)) && (p == 0) then
        ((wignerDensity norrellDensity q p).num == EInt.ofInt (-3)) &&
        ((wignerDensity norrellDensity q p).den == 18)
      else
        EInt.isReal (wignerDensity norrellDensity q p).num &&
        EInt.isNonneg (wignerDensity norrellDensity q p).num)) = true := by decide

/-- **Theorem D2b (Strange Depolarizing Sudden-Death Threshold `p* = 3/4`)**:
    `D_{p/d}(|S⟩⟨S|)` enters `WignerNonneg` if and only if `3 d ≤ 4 p`. -/
theorem strange_depolarize_exact_threshold (p d : Int) (hd : 0 < d) (hp0 : 0 ≤ p) (hpd : p ≤ d) :
    ERat.exactReal (wignerDensity (depolarizeDensity p d hd strangeDensity) 0 0) (4 * p - 3 * d) (9 * d) ∧
    (WignerNonneg (depolarizeDensity p d hd strangeDensity) ↔ 3 * d ≤ 4 * p) := by
  have hSden : strangeDensity.den = 2 := rfl
  have hNum : ∀ q p' : Fin 3,
      (wignerDensity (depolarizeDensity p d hd strangeDensity) q p').num =
        EInt.add (EInt.scale (3 * (d - p)) (wignerDensity strangeDensity q p').num)
                 (EInt.ofInt (p * 2)) := by
    intro q p'
    simp only [wignerDensity, depolarizeDensity]
    rw [Mat3.mul_add_left, Mat3.mul_scaleInt_left, Mat3.mul_scaleInt_left,
        mat3_mul_identity_left, Mat3.trace_add, Mat3.trace_scaleInt, Mat3.trace_scaleInt,
        phasePoint_trace_one q p', hSden]
    have h1 : EInt.scale (p * 2) EInt.one = EInt.ofInt (p * 2) := by
      apply eint_ext <;> simp [EInt.scale, EInt.one, EInt.ofInt]
    rw [h1]
  have hDen : ∀ q p' : Fin 3,
      (wignerDensity (depolarizeDensity p d hd strangeDensity) q p').den = 18 * d := by
    intro q p'
    simp only [wignerDensity, depolarizeDensity, hSden]
    omega
  have h00_num : (wignerDensity (depolarizeDensity p d hd strangeDensity) 0 0).num =
      EInt.ofInt (8 * p - 6 * d) := by
    rw [hNum 0 0, strange_wigner_00_num]
    apply eint_ext <;> simp only [EInt.scale, EInt.ofInt, EInt.add] <;> grind
  have h00_eq : wignerDensity (depolarizeDensity p d hd strangeDensity) 0 0 =
      ⟨EInt.ofInt (8 * p - 6 * d), 18 * d, by omega⟩ :=
    erat_ext h00_num (hDen 0 0)
  have hEx : ERat.exactReal (wignerDensity (depolarizeDensity p d hd strangeDensity) 0 0) (4 * p - 3 * d) (9 * d) := by
    rw [h00_eq]
    exact eint_ofInt_exactReal (8 * p - 6 * d) (4 * p - 3 * d) (18 * d) (9 * d) (by omega) (by grind)
  refine ⟨hEx, ⟨?_, ?_⟩⟩
  · intro hnn
    have h0nn := (hnn 0 0).2
    rw [h00_eq] at h0nn
    have hLe := le_zero_of_ofInt_isNonneg h0nn
    omega
  · intro hge q p'
    by_cases h00 : q = 0 ∧ p' = 0
    · rcases h00 with ⟨rfl, rfl⟩
      rw [h00_eq]
      exact ⟨rfl, eint_ofInt_isNonneg (by omega)⟩
    · have hnf : ((q == 0) && (p' == 0)) = false := by
        by_cases hq : q = 0
        · subst hq; have hp' : p' ≠ 0 := fun h => h00 ⟨rfl, h⟩; simp [hp']
        · simp [hq]
      have hC := allFin3_sound _ (allFin3_sound _ strange_wigner_non00_nonneg_all q) p'
      simp only [hnf, Bool.false_eq_true, ↓reduceIte, Bool.and_eq_true, beq_iff_eq] at hC
      have hval_num : (wignerDensity (depolarizeDensity p d hd strangeDensity) q p').num =
          EInt.ofInt (3 * d - p) := by
        rw [hNum q p', hC.1]
        apply eint_ext <;> simp only [EInt.one, EInt.scale, EInt.ofInt, EInt.add] <;> grind
      have hval : wignerDensity (depolarizeDensity p d hd strangeDensity) q p' =
          ⟨EInt.ofInt (3 * d - p), 18 * d, by omega⟩ :=
        erat_ext hval_num (hDen q p')
      rw [hval]
      exact ⟨rfl, eint_ofInt_isNonneg (by omega)⟩

/-- **Theorem D2c (Norrell Depolarizing Sudden-Death Threshold `p* = 3/5`)**:
    `D_{p/d}(|N⟩⟨N|)` enters `WignerNonneg` if and only if `3 d ≤ 5 p`. -/
theorem norrell_depolarize_exact_threshold (p d : Int) (hd : 0 < d) (hp0 : 0 ≤ p) (hpd : p ≤ d) :
    ERat.exactReal (wignerDensity (depolarizeDensity p d hd norrellDensity) 0 0) (5 * p - 3 * d) (18 * d) ∧
    (WignerNonneg (depolarizeDensity p d hd norrellDensity) ↔ 3 * d ≤ 5 * p) := by
  have hNden : norrellDensity.den = 6 := rfl
  have hNum : ∀ q p' : Fin 3,
      (wignerDensity (depolarizeDensity p d hd norrellDensity) q p').num =
        EInt.add (EInt.scale (3 * (d - p)) (wignerDensity norrellDensity q p').num)
                 (EInt.ofInt (p * 6)) := by
    intro q p'
    simp only [wignerDensity, depolarizeDensity]
    rw [Mat3.mul_add_left, Mat3.mul_scaleInt_left, Mat3.mul_scaleInt_left,
        mat3_mul_identity_left, Mat3.trace_add, Mat3.trace_scaleInt, Mat3.trace_scaleInt,
        phasePoint_trace_one q p', hNden]
    have h1 : EInt.scale (p * 6) EInt.one = EInt.ofInt (p * 6) := by
      apply eint_ext <;> simp [EInt.scale, EInt.one, EInt.ofInt]
    rw [h1]
  have hDen : ∀ q p' : Fin 3,
      (wignerDensity (depolarizeDensity p d hd norrellDensity) q p').den = 54 * d := by
    intro q p'
    simp only [wignerDensity, depolarizeDensity, hNden]
    omega
  have h00_num : (wignerDensity (depolarizeDensity p d hd norrellDensity) 0 0).num =
      EInt.ofInt (15 * p - 9 * d) := by
    rw [hNum 0 0, norrell_wigner_00_num]
    apply eint_ext <;> simp only [EInt.scale, EInt.ofInt, EInt.add] <;> grind
  have h00_eq : wignerDensity (depolarizeDensity p d hd norrellDensity) 0 0 =
      ⟨EInt.ofInt (15 * p - 9 * d), 54 * d, by omega⟩ :=
    erat_ext h00_num (hDen 0 0)
  have hEx : ERat.exactReal (wignerDensity (depolarizeDensity p d hd norrellDensity) 0 0) (5 * p - 3 * d) (18 * d) := by
    rw [h00_eq]
    exact eint_ofInt_exactReal (15 * p - 9 * d) (5 * p - 3 * d) (54 * d) (18 * d) (by omega) (by grind)
  refine ⟨hEx, ⟨?_, ?_⟩⟩
  · intro hnn
    have h0nn := (hnn 0 0).2
    rw [h00_eq] at h0nn
    have hLe := le_zero_of_ofInt_isNonneg h0nn
    omega
  · intro hge q p'
    have hC := allFin3_sound _ (allFin3_sound _ norrell_wigner_exact_all q) p'
    by_cases hneg : ((q == 0) || (q == 2)) && (p' == 0)
    · simp only [hneg, ↓reduceIte, Bool.and_eq_true, beq_iff_eq] at hC
      have hval_num : (wignerDensity (depolarizeDensity p d hd norrellDensity) q p').num =
          EInt.ofInt (15 * p - 9 * d) := by
        rw [hNum q p', hC.1]
        apply eint_ext <;> simp only [EInt.scale, EInt.ofInt, EInt.add] <;> grind
      have hval : wignerDensity (depolarizeDensity p d hd norrellDensity) q p' =
          ⟨EInt.ofInt (15 * p - 9 * d), 54 * d, by omega⟩ :=
        erat_ext hval_num (hDen q p')
      rw [hval]
      exact ⟨rfl, eint_ofInt_isNonneg (by omega)⟩
    · have hnf : (((q == 0) || (q == 2)) && (p' == 0)) = false := Bool.eq_false_iff.mpr hneg
      simp only [hnf, Bool.false_eq_true, ↓reduceIte, Bool.and_eq_true] at hC
      simp only [ERat.isReal, ERat.isNonneg]
      rw [hNum q p']
      have hc1 : 0 ≤ 3 * (d - p) := by omega
      have hScR := EInt.isReal_scale (3 * (d - p)) _ hC.1
      have hScN := EInt.isNonneg_scale (3 * (d - p)) hc1 _ hC.2
      exact ⟨EInt.isReal_add _ _ hScR rfl, EInt.isNonneg_add _ _ hScN (eint_ofInt_isNonneg (by omega))⟩

/-- **Theorem D2d (Strict Gap Window `[3/5, 3/4)` Separating Strange from Norrell)**:
    For any depolarizing noise `p/d ∈ [3/5, 3/4)` (e.g. `p/d = 2/3`), Norrell is strictly
    classical (`WignerNonneg`) while Strange retains strict Wigner magic. -/
theorem depolarize_separates_strange_norrell (p d : Int) (hd : 0 < d)
    (hp0 : 0 ≤ p) (hpd : p ≤ d) (hLo : 3 * d ≤ 5 * p) (hHi : 4 * p < 3 * d) :
    WignerNonneg (depolarizeDensity p d hd norrellDensity) ∧
    ¬ WignerNonneg (depolarizeDensity p d hd strangeDensity) :=
  ⟨(norrell_depolarize_exact_threshold p d hd hp0 hpd).2.mpr hLo,
   fun h => by have := (strange_depolarize_exact_threshold p d hd hp0 hpd).2.mp h; omega⟩

private theorem dephaseZ_strange_all (lam d : Int) (q p' : Fin 3) :
    Mat3.trace (Mat3.mul (dephaseMat lam d strangeDensity.mat) (phasePoint q p')) =
      if q == 0 && p' == 0 then EInt.ofInt (-2 * lam)
      else if q == 0 then EInt.ofInt lam
      else EInt.ofInt d := by
  rcases q with ⟨qv, hqv⟩; rcases p' with ⟨pv, hpv⟩
  match qv, hqv, pv, hpv with
  | 0, _, 0, _ | 0, _, 1, _ | 0, _, 2, _
  | 1, _, 0, _ | 1, _, 1, _ | 1, _, 2, _
  | 2, _, 0, _ | 2, _, 1, _ | 2, _, 2, _ =>
    apply eint_ext <;>
      (simp only [Mat3.trace, Mat3.mul, dephaseMat, strangeDensity, pureToDensity, Mat3.outer,
        strangeState, phasePoint, Mat3.get_mkFn, Vec3.get, EInt.zero, EInt.one, EInt.ofInt,
        EInt.omegaPow, EInt.omega, EInt.omega2, EInt.scale, EInt.mul, EInt.conj, EInt.add];
       simp <;> grind)
  | _ + 3, _, _, _ | _, _, _ + 3, _ => omega

/-- **Theorem D2e (Strange Immortality Under Partial `Z`-Dephasing)**:
    Under `Z_λ`, `W_{Z_λ(S)}(0,0) = -λ / (3d)`. Thus Strange retains strict Wigner
    magic for ALL nonzero coherence `0 < λ ≤ d` (only full CMOS rail-clamp `λ = 0` kills it). -/
theorem strange_dephaseZ_immortal (lam d : Int) (hd : 0 < d) (h0 : 0 ≤ lam) (hld : lam ≤ d) :
    ERat.exactReal (wignerDensity (dephaseZDensity lam d hd strangeDensity) 0 0) (-lam) (3 * d) ∧
    (WignerNonneg (dephaseZDensity lam d hd strangeDensity) ↔ lam = 0) := by
  have hSden : strangeDensity.den = 2 := rfl
  have h00_eq : wignerDensity (dephaseZDensity lam d hd strangeDensity) 0 0 =
      ⟨EInt.ofInt (-2 * lam), 6 * d, by omega⟩ := by
    apply erat_ext
    · simp only [wignerDensity, dephaseZDensity, dephaseZ_strange_all lam d 0 0]; rfl
    · simp only [wignerDensity, dephaseZDensity, hSden]; omega
  have hEx : ERat.exactReal (wignerDensity (dephaseZDensity lam d hd strangeDensity) 0 0) (-lam) (3 * d) := by
    rw [h00_eq]
    exact eint_ofInt_exactReal (-2 * lam) (-lam) (6 * d) (3 * d) (by omega) (by grind)
  refine ⟨hEx, ⟨?_, ?_⟩⟩
  · intro hnn
    have h00 := (hnn 0 0).2
    rw [h00_eq] at h00
    have hLe := le_zero_of_ofInt_isNonneg h00
    omega
  · intro hlam q p'
    subst hlam
    simp only [wignerDensity, dephaseZDensity, dephaseZ_strange_all 0 d q p',
      ERat.isReal, ERat.isNonneg]
    split
    · exact ⟨rfl, eint_ofInt_isNonneg (by omega)⟩
    · split
      · exact ⟨rfl, eint_ofInt_isNonneg (by omega)⟩
      · exact ⟨rfl, eint_ofInt_isNonneg (by omega)⟩

private theorem dephaseZ_norrell_all (lam d : Int) (q p' : Fin 3) :
    Mat3.trace (Mat3.mul (dephaseMat lam d norrellDensity.mat) (phasePoint q p')) =
      if q == 1 then
        if p' == 0 then EInt.ofInt (4 * d + 2 * lam) else EInt.ofInt (4 * d - lam)
      else
        if p' == 0 then EInt.ofInt (d - 4 * lam) else EInt.ofInt (d + 2 * lam) := by
  rcases q with ⟨qv, hqv⟩; rcases p' with ⟨pv, hpv⟩
  match qv, hqv, pv, hpv with
  | 0, _, 0, _ | 0, _, 1, _ | 0, _, 2, _
  | 1, _, 0, _ | 1, _, 1, _ | 1, _, 2, _
  | 2, _, 0, _ | 2, _, 1, _ | 2, _, 2, _ =>
    apply eint_ext <;>
      (simp only [Mat3.trace, Mat3.mul, dephaseMat, norrellDensity, pureToDensity, Mat3.outer,
        norrellState, phasePoint, Mat3.get_mkFn, Vec3.get, EInt.zero, EInt.one, EInt.ofInt,
        EInt.omegaPow, EInt.omega, EInt.omega2, EInt.scale, EInt.mul, EInt.conj, EInt.add];
       simp <;> grind)
  | _ + 3, _, _, _ | _, _, _ + 3, _ => omega

/-- **Theorem D2f (Norrell Finite-Dephasing Death at `γ* = 3/4`, `λ* = 1/4`)**:
    Unlike immortal Strange, `|N⟩` suffers sudden death under `Z`-dephasing iff `4 λ ≤ d`. -/
theorem norrell_dephaseZ_exact_threshold (lam d : Int) (hd : 0 < d) (h0 : 0 ≤ lam) (hld : lam ≤ d) :
    ERat.exactReal (wignerDensity (dephaseZDensity lam d hd norrellDensity) 0 0) (d - 4 * lam) (18 * d) ∧
    (WignerNonneg (dephaseZDensity lam d hd norrellDensity) ↔ 4 * lam ≤ d) := by
  have hNden : norrellDensity.den = 6 := rfl
  have h00_eq : wignerDensity (dephaseZDensity lam d hd norrellDensity) 0 0 =
      ⟨EInt.ofInt (d - 4 * lam), 18 * d, by omega⟩ := by
    apply erat_ext
    · simp only [wignerDensity, dephaseZDensity, dephaseZ_norrell_all lam d 0 0]; rfl
    · simp only [wignerDensity, dephaseZDensity, hNden]; omega
  have hEx : ERat.exactReal (wignerDensity (dephaseZDensity lam d hd norrellDensity) 0 0) (d - 4 * lam) (18 * d) := by
    rw [h00_eq]
    exact ⟨rfl, rfl⟩
  refine ⟨hEx, ⟨?_, ?_⟩⟩
  · intro hnn
    have h00 := (hnn 0 0).2
    rw [h00_eq] at h00
    have hLe := le_zero_of_ofInt_isNonneg h00
    omega
  · intro hle q p'
    simp only [wignerDensity, dephaseZDensity, dephaseZ_norrell_all lam d q p',
      ERat.isReal, ERat.isNonneg]
    split
    · split
      · exact ⟨rfl, eint_ofInt_isNonneg (by omega)⟩
      · exact ⟨rfl, eint_ofInt_isNonneg (by omega)⟩
    · split
      · exact ⟨rfl, eint_ofInt_isNonneg (by omega)⟩
      · exact ⟨rfl, eint_ofInt_isNonneg (by omega)⟩

/-- **Theorem D2g (KYP Passive Amplitude-Damping Sudden Death on `|S⟩` at `g* = 1/2`)**:
    Energy loss `g/d` kills Strange magic iff `d ≤ 2 g` (50% attenuation horizon). -/
theorem strange_ampDamp_exact_threshold (g d : Int) (hd : 0 < d) (hg0 : 0 ≤ g) (hgd : g ≤ d) :
    ERat.exactReal (wignerDensity (ampDampExcitedDensity g d hd strangeDensity) 0 0) (2 * g - d) (3 * d) ∧
    (WignerNonneg (ampDampExcitedDensity g d hd strangeDensity) ↔ d ≤ 2 * g) := by
  have hSden : strangeDensity.den = 2 := rfl
  have hNum : ∀ q p' : Fin 3,
      (wignerDensity (ampDampExcitedDensity g d hd strangeDensity) q p').num =
        EInt.add (EInt.scale (d - g) (wignerDensity strangeDensity q p').num)
                 (EInt.scale (2 * g) (wignerDensity (stabilizerDensity 0) q p').num) := by
    intro q p'
    simp only [wignerDensity, ampDampExcitedDensity, hSden]
    rw [Mat3.mul_add_left, Mat3.mul_scaleInt_left, Mat3.mul_scaleInt_left,
        Mat3.trace_add, Mat3.trace_scaleInt, Mat3.trace_scaleInt, Int.mul_comm g 2]
  have hDen : ∀ q p' : Fin 3,
      (wignerDensity (ampDampExcitedDensity g d hd strangeDensity) q p').den = 6 * d := by
    intro q p'
    simp only [wignerDensity, ampDampExcitedDensity, hSden]
    omega
  have h00_num : (wignerDensity (ampDampExcitedDensity g d hd strangeDensity) 0 0).num =
      EInt.ofInt (4 * g - 2 * d) := by
    rw [hNum 0 0, strange_wigner_00_num, z0_wigner_00_num]
    apply eint_ext <;> simp only [EInt.scale, EInt.ofInt, EInt.one, EInt.add] <;> grind
  have h00_eq : wignerDensity (ampDampExcitedDensity g d hd strangeDensity) 0 0 =
      ⟨EInt.ofInt (4 * g - 2 * d), 6 * d, by omega⟩ :=
    erat_ext h00_num (hDen 0 0)
  have hEx : ERat.exactReal (wignerDensity (ampDampExcitedDensity g d hd strangeDensity) 0 0) (2 * g - d) (3 * d) := by
    rw [h00_eq]
    exact eint_ofInt_exactReal (4 * g - 2 * d) (2 * g - d) (6 * d) (3 * d) (by omega) (by grind)
  refine ⟨hEx, ⟨?_, ?_⟩⟩
  · intro hnn
    have h0nn := (hnn 0 0).2
    rw [h00_eq] at h0nn
    have hLe := le_zero_of_ofInt_isNonneg h0nn
    omega
  · intro hge q p'
    by_cases h00 : q = 0 ∧ p' = 0
    · rcases h00 with ⟨rfl, rfl⟩
      rw [h00_eq]
      exact ⟨rfl, eint_ofInt_isNonneg (by omega)⟩
    · have hnf : ((q == 0) && (p' == 0)) = false := by
        by_cases hq : q = 0
        · subst hq; have hp' : p' ≠ 0 := fun h => h00 ⟨rfl, h⟩; simp [hp']
        · simp [hq]
      have hC := allFin3_sound _ (allFin3_sound _ strange_wigner_non00_nonneg_all q) p'
      simp only [hnf, Bool.false_eq_true, ↓reduceIte, Bool.and_eq_true, beq_iff_eq] at hC
      have hZnn := stabilizer_wigner_nonneg 0 q p'
      simp only [ERat.isReal, ERat.isNonneg]
      rw [hNum q p', hC.1]
      have hc1 : 0 ≤ d - g := by omega
      have hc2 : 0 ≤ 2 * g := by omega
      exact ⟨EInt.isReal_add _ _ (EInt.isReal_scale _ _ rfl) (EInt.isReal_scale _ _ hZnn.1),
             EInt.isNonneg_add _ _ (EInt.isNonneg_scale _ hc1 _ rfl) (EInt.isNonneg_scale _ hc2 _ hZnn.2)⟩

/-! ## Section 3 (`Theorem D3`): Cascaded `L`-Stage KYP Horizon (`ELE Q5` × `QUA W3`) -/

/-- **Theorem D3a**: After `L` cascaded KYP passive waveguide stages of per-stage transmittance
    `τ / d`, Strange stays non-classical iff `2 τ^L > d^L`. -/
theorem cascaded_ampDamp_horizon (τ d : Int) (hd : 0 < d) (hτ0 : 0 ≤ τ) (hτd : τ ≤ d) (L : Nat) :
    WignerNonneg (ampDampExcitedDensity (d ^ L - τ ^ L) (d ^ L) (Int.pow_pos hd) strangeDensity) ↔
      2 * τ ^ L ≤ d ^ L := by
  have hdL : 0 < d ^ L := Int.pow_pos hd
  have hτL0 : 0 ≤ τ ^ L := Int.pow_nonneg hτ0
  have hτLd : τ ^ L ≤ d ^ L := int_pow_le_pow τ d hτ0 hτd L
  have hg0 : 0 ≤ d ^ L - τ ^ L := by omega
  have hgd : d ^ L - τ ^ L ≤ d ^ L := by omega
  have hTh := (strange_ampDamp_exact_threshold (d ^ L - τ ^ L) (d ^ L) hdL hg0 hgd).2
  constructor
  · intro h; have := hTh.mp h; omega
  · intro h; exact hTh.mpr (by omega)

private theorem nat_bernoulli_ineq (a : Nat) : ∀ k : Nat, 1 ≤ k → a ^ k + k * a ^ (k - 1) ≤ (a + 1) ^ k
  | 0, hk => by omega
  | 1, _ => by simp
  | m + 2, _ => by
    have ih := nat_bernoulli_ineq a (m + 1) (by omega)
    have h1 : a ^ (m + 2) + (m + 2) * a ^ (m + 1) ≤ (a ^ (m + 1) + (m + 1) * a ^ m) * (a + 1) := by
      have hp1 : a ^ (m + 1) = a ^ m * a := Nat.pow_succ a m
      have hp2 : a ^ (m + 2) = a ^ (m + 1) * a := Nat.pow_succ a (m + 1)
      have hMul : (a ^ (m + 1) + (m + 1) * a ^ m) * (a + 1) =
          a ^ (m + 1) * a + a ^ (m + 1) + ((m + 1) * a ^ m * a + (m + 1) * a ^ m) := by
        rw [Nat.add_mul, Nat.mul_add, Nat.mul_add, Nat.mul_one, Nat.mul_one]
      have hComm : (m + 1) * a ^ m * a = (m + 1) * a ^ (m + 1) := by
        rw [Nat.mul_assoc, ← hp1]
      have hSucc : (m + 2) * a ^ (m + 1) = (m + 1) * a ^ (m + 1) + a ^ (m + 1) :=
        Nat.succ_mul (m + 1) (a ^ (m + 1))
      rw [hMul, hComm, ← hp2, hSucc]
      omega
    exact Nat.le_trans h1 (Nat.le_trans (Nat.mul_le_mul_right (a + 1) ih)
      (Nat.le_of_eq (Nat.pow_succ (a + 1) (m + 1)).symm))

/-- **Theorem D3b (Constructive Finite-Depth Classical Emergence Horizon)**:
    For ANY strict passive waveguide loss `0 ≤ τ < d`, there exists a finite depth `L`
    beyond which Strange magic is irreversibly extinguished into `WignerNonneg`. -/
theorem cascaded_ampDamp_finite_death (τ d : Int) (hd : 0 < d) (hτ0 : 0 ≤ τ) (hτd : τ < d) :
    ∃ L : Nat,
      WignerNonneg (ampDampExcitedDensity (d ^ L - τ ^ L) (d ^ L) (Int.pow_pos hd) strangeDensity) := by
  by_cases htz : τ = 0
  · refine ⟨1, ?_⟩
    rw [cascaded_ampDamp_horizon τ d hd hτ0 (Int.le_of_lt hτd) 1, htz]
    simp only [Int.pow_succ, Int.pow_zero, Int.mul_zero, Int.one_mul]
    omega
  · obtain ⟨a, ha_eq⟩ : ∃ a : Nat, (a : Int) = τ := ⟨τ.toNat, Int.toNat_of_nonneg hτ0⟩
    subst ha_eq
    have ha_pos : 1 ≤ a := by omega
    have hBern := nat_bernoulli_ineq a a ha_pos
    have hPowEq : a * a ^ (a - 1) = a ^ a := by
      cases a with
      | zero => omega
      | succ m => rw [Nat.pow_succ, Nat.mul_comm]; rfl
    have hDouble : 2 * a ^ a ≤ (a + 1) ^ a := by omega
    have hInt1 : (2 : Int) * (a : Int) ^ a ≤ ((a : Int) + 1) ^ a := by
      have hc : ((2 * a ^ a : Nat) : Int) ≤ (((a + 1) ^ a : Nat) : Int) := Int.ofNat_le.mpr hDouble
      simpa [Int.natCast_mul, Int.natCast_pow, Int.natCast_add] using hc
    have hInt2 : ((a : Int) + 1) ^ a ≤ d ^ a :=
      int_pow_le_pow ((a : Int) + 1) d (by omega) (by omega) a
    refine ⟨a, ?_⟩
    rw [cascaded_ampDamp_horizon (a : Int) d hd hτ0 (Int.le_of_lt hτd) a]
    exact Int.le_trans hInt1 hInt2

/-- **Theorem D3c (Arbitrary-Depth Survival Under Pure `Z`-Dephasing)**:
    For every finite cascade depth `L`, pure `Z`-dephasing with `0 < λ ≤ d` preserves strict
    Wigner negativity `-(λ^L) / (3 d^L) < 0` (`¬ WignerNonneg`). -/
theorem cascaded_dephaseZ_arbitrary_depth_survival
    (lam d : Int) (hd : 0 < d) (h0 : 0 < lam) (hld : lam ≤ d) (L : Nat) :
    ERat.exactReal (wignerDensity (dephaseZDensity (lam ^ L) (d ^ L) (Int.pow_pos hd) strangeDensity) 0 0)
      (-(lam ^ L)) (3 * d ^ L) ∧
    ¬ WignerNonneg (dephaseZDensity (lam ^ L) (d ^ L) (Int.pow_pos hd) strangeDensity) := by
  have hdL : 0 < d ^ L := Int.pow_pos hd
  have hlLpos : 0 < lam ^ L := Int.pow_pos h0
  have hlLd : lam ^ L ≤ d ^ L := int_pow_le_pow lam d (Int.le_of_lt h0) hld L
  have hTh := strange_dephaseZ_immortal (lam ^ L) (d ^ L) hdL (Int.le_of_lt hlLpos) hlLd
  refine ⟨hTh.1, ?_⟩
  intro hnn
  have hZero := hTh.2.mp hnn
  omega

/-! ## Section 4 (`Theorem D4`): Holographic `AME(4,3)` Three-Scale Classical Emergence -/

/-- Encoded Strange boundary state `|Φ_S⟩ = holo3Encode |S⟩` (`‖Φ_S‖² = 6`). -/
def holoStrange : Qutrit3 := holo3Encode strangeState.vec

theorem holoStrange_inner3 : inner3 holoStrange holoStrange = EInt.ofInt 6 := by decide

/-- Exact 1-shard marginal expectation `⟨Φ | A_{q1,p1} ⊗ I ⊗ I | Φ⟩`. -/
def wigner1Of3_s1 (Φ : Qutrit3) (q1 p1 : Fin 3) : EInt :=
  sum3 fun a => sum3 fun b => sum3 fun c =>
    let a' := reflect3 q1 a
    EInt.mul (EInt.conj (Φ a b c)) (EInt.mul (EInt.omegaPow (p1.val * (a.val + 2 * a'.val))) (Φ a' b c))

def wigner1Of3_s2 (Φ : Qutrit3) (q2 p2 : Fin 3) : EInt :=
  sum3 fun a => sum3 fun b => sum3 fun c =>
    let b' := reflect3 q2 b
    EInt.mul (EInt.conj (Φ a b c)) (EInt.mul (EInt.omegaPow (p2.val * (b.val + 2 * b'.val))) (Φ a b' c))

def wigner1Of3_s3 (Φ : Qutrit3) (q3 p3 : Fin 3) : EInt :=
  sum3 fun a => sum3 fun b => sum3 fun c =>
    let c' := reflect3 q3 c
    EInt.mul (EInt.conj (Φ a b c)) (EInt.mul (EInt.omegaPow (p3.val * (c.val + 2 * c'.val))) (Φ a b c'))

/-- Exact 2-shard marginal expectations `⟨Φ | A_{q1,p1} ⊗ A_{q2,p2} ⊗ I | Φ⟩` etc. -/
def wigner2Of3_12 (Φ : Qutrit3) (q1 p1 q2 p2 : Fin 3) : EInt :=
  sum3 fun a => sum3 fun b => sum3 fun c =>
    let a' := reflect3 q1 a
    let b' := reflect3 q2 b
    let exp := p1.val * (a.val + 2 * a'.val) + p2.val * (b.val + 2 * b'.val)
    EInt.mul (EInt.conj (Φ a b c)) (EInt.mul (EInt.omegaPow exp) (Φ a' b' c))

def wigner2Of3_13 (Φ : Qutrit3) (q1 p1 q3 p3 : Fin 3) : EInt :=
  sum3 fun a => sum3 fun b => sum3 fun c =>
    let a' := reflect3 q1 a
    let c' := reflect3 q3 c
    let exp := p1.val * (a.val + 2 * a'.val) + p3.val * (c.val + 2 * c'.val)
    EInt.mul (EInt.conj (Φ a b c)) (EInt.mul (EInt.omegaPow exp) (Φ a' b c'))

def wigner2Of3_23 (Φ : Qutrit3) (q2 p2 q3 p3 : Fin 3) : EInt :=
  sum3 fun a => sum3 fun b => sum3 fun c =>
    let b' := reflect3 q2 b
    let c' := reflect3 q3 c
    let exp := p2.val * (b.val + 2 * b'.val) + p3.val * (c.val + 2 * c'.val)
    EInt.mul (EInt.conj (Φ a b c)) (EInt.mul (EInt.omegaPow exp) (Φ a b' c'))

/-- Scale-1 (single-shard) noisy Wigner under boundary depolarizing noise `D_{p/d}`. -/
def holo3Depol1Wigner (p d : Int) (hd : 0 < d) (Φ : Qutrit3) (normSq : Int) (hn : 0 < normSq)
    (q1 p1 : Fin 3) : ERat :=
  let num := EInt.add
    (EInt.scale (3 * (d - p)) (wigner1Of3_s1 Φ q1 p1))
    (EInt.scale p (inner3 Φ Φ))
  ⟨num, 9 * d * normSq, Int.mul_pos (Int.mul_pos (by omega) hd) hn⟩

/-- Scale-2 (two-shard reduced) noisy Wigner under `D_{p/d}^{⊗ 2}`. -/
def holo3Depol2Wigner (p d : Int) (hd : 0 < d) (Φ : Qutrit3) (normSq : Int) (hn : 0 < normSq)
    (q1 p1 q2 p2 : Fin 3) : ERat :=
  let x := d - p
  let s1 := EInt.add (wigner1Of3_s1 Φ q1 p1) (wigner1Of3_s2 Φ q2 p2)
  let num := EInt.add
    (EInt.add (EInt.scale (9 * x * x) (wigner2Of3_12 Φ q1 p1 q2 p2))
              (EInt.scale (3 * x * p) s1))
    (EInt.scale (p * p) (inner3 Φ Φ))
  ⟨num, 81 * d * d * normSq, Int.mul_pos (Int.mul_pos (Int.mul_pos (by omega) hd) hd) hn⟩

/-- Scale-3 (full 3-shard) noisy Wigner under `D_{p/d}^{⊗ 3}`. -/
def holo3Depol3Wigner (p d : Int) (hd : 0 < d) (Φ : Qutrit3) (normSq : Int) (hn : 0 < normSq)
    (q1 p1 q2 p2 q3 p3 : Fin 3) : ERat :=
  let x := d - p
  let s2 := EInt.add (EInt.add (wigner2Of3_12 Φ q1 p1 q2 p2) (wigner2Of3_13 Φ q1 p1 q3 p3))
                     (wigner2Of3_23 Φ q2 p2 q3 p3)
  let s1 := EInt.add (EInt.add (wigner1Of3_s1 Φ q1 p1) (wigner1Of3_s2 Φ q2 p2))
                     (wigner1Of3_s3 Φ q3 p3)
  let num := EInt.add
    (EInt.add
      (EInt.add (EInt.scale (27 * x * x * x) (wigner3BilinFast Φ Φ q1 p1 q2 p2 q3 p3))
                (EInt.scale (9 * x * x * p) s2))
      (EInt.scale (3 * x * p * p) s1))
    (EInt.scale (p * p * p) (inner3 Φ Φ))
  ⟨num, 729 * d * d * d * normSq,
   Int.mul_pos (Int.mul_pos (Int.mul_pos (Int.mul_pos (by omega) hd) hd) hd) hn⟩

theorem holo3Depol3Wigner_zero_equiv (d : Int) (hd : 0 < d) (Φ : Qutrit3) (normSq : Int)
    (hn : 0 < normSq) (q1 p1 q2 p2 q3 p3 : Fin 3) :
    ERat.equiv (holo3Depol3Wigner 0 d hd Φ normSq hn q1 p1 q2 p2 q3 p3)
               (wigner3ERat Φ normSq hn q1 p1 q2 p2 q3 p3) := by
  simp only [holo3Depol3Wigner, wigner3ERat, ERat.equiv]
  have hz0 : d - 0 = d := by omega
  rw [hz0]
  have hs0 : ∀ y : EInt, EInt.scale (9 * d * d * 0) y = EInt.zero := by
    intro y; rcases y with ⟨_, _⟩; simp [EInt.scale, EInt.zero]
  have hs1 : ∀ y : EInt, EInt.scale (3 * d * 0 * 0) y = EInt.zero := by
    intro y; rcases y with ⟨_, _⟩; simp [EInt.scale, EInt.zero]
  have hs2 : ∀ y : EInt, EInt.scale (0 * 0 * 0) y = EInt.zero := by
    intro y; rcases y with ⟨_, _⟩; simp [EInt.scale, EInt.zero]
  rw [hs0, hs1, hs2, EInt.add_zero, EInt.add_zero, EInt.add_zero]
  rcases wigner3BilinFast Φ Φ q1 p1 q2 p2 q3 p3 with ⟨wa, wb⟩
  apply eint_ext <;> simp only [EInt.scale] <;> grind

private theorem holoStrange_w1_all :
    allFin3 (fun q => allFin3 (fun p =>
      (wigner1Of3_s1 holoStrange q p == EInt.ofInt 2) &&
      (wigner1Of3_s2 holoStrange q p == EInt.ofInt 2) &&
      (wigner1Of3_s3 holoStrange q p == EInt.ofInt 2))) = true := by decide

private theorem holoStrange_w1_eq (q p : Fin 3) :
    wigner1Of3_s1 holoStrange q p = EInt.ofInt 2 ∧
    wigner1Of3_s2 holoStrange q p = EInt.ofInt 2 ∧
    wigner1Of3_s3 holoStrange q p = EInt.ofInt 2 := by
  have h := allFin3_sound _ (allFin3_sound _ holoStrange_w1_all q) p
  simp only [Bool.and_eq_true, beq_iff_eq] at h
  exact ⟨h.1.1, h.1.2, h.2⟩

private theorem holoStrange_w2_12_all :
    allFin3 (fun q1 => allFin3 (fun p1 => allFin3 (fun q2 => allFin3 (fun p2 =>
      wigner2Of3_12 holoStrange q1 p1 q2 p2 ==
        if q1 == q2 && p1 == p2 then EInt.ofInt (-2) else EInt.one)))) = true := by decide

private theorem holoStrange_w2_13_all :
    allFin3 (fun q1 => allFin3 (fun p1 => allFin3 (fun q3 => allFin3 (fun p3 =>
      wigner2Of3_13 holoStrange q1 p1 q3 p3 ==
        if q1 == q3 && p1 == p3 then EInt.ofInt (-2) else EInt.one)))) = true := by decide

private theorem holoStrange_w2_23_all :
    allFin3 (fun q2 => allFin3 (fun p2 => allFin3 (fun q3 => allFin3 (fun p3 =>
      wigner2Of3_23 holoStrange q2 p2 q3 p3 ==
        if q2 == q3 && p2 == p3 then EInt.ofInt (-2) else EInt.one)))) = true := by decide

private theorem strange_1q_inner_all :
    allFin3 (fun q => allFin3 (fun p =>
      Vec3.inner strangeState.vec (Mat3.mulVec (phasePoint q p) strangeState.vec) ==
        if q == 0 && p == 0 then EInt.ofInt (-2) else EInt.one)) = true := by decide

private theorem coarse_diag_iff_all :
    allFin3 (fun q1 => allFin3 (fun q2 => allFin3 (fun q3 =>
      ((((q1.val + q2.val + q3.val) % 3 == 0) && (coarseQ q1 q2 == 0)) ==
        ((q1 == q2) && (q2 == q3))) &&
      ((((q1.val + q2.val + q3.val) % 3 == 0) && (coarseP q2 q3 == 0)) ==
        ((q1 == q2) && (q2 == q3)))))) = true := by decide

private theorem holo3_pullback_strange (q1 p1 q2 p2 q3 p3 : Fin 3) :
    wigner3BilinFast holoStrange holoStrange q1 p1 q2 p2 q3 p3 =
      if (q1.val + q2.val + q3.val) % 3 == 0 && (p1.val + p2.val + p3.val) % 3 == 0 then
        EInt.scale 3
          (Vec3.inner strangeState.vec
            (Mat3.mulVec (phasePoint (coarseQ q1 q2) (coarseP p2 p3)) strangeState.vec))
      else EInt.zero := by
  have h : holoStrange = holo3Encode strangeState.vec := rfl
  rw [← wigner3Bilin_eq_fast, h]
  exact holo3_phasePoint_pullback strangeState.vec strangeState.vec q1 p1 q2 p2 q3 p3

private theorem holoStrange_w3_exact (q1 p1 q2 p2 q3 p3 : Fin 3) :
    (q1 = q2 ∧ q2 = q3 ∧ p1 = p2 ∧ p2 = p3 →
      wigner3BilinFast holoStrange holoStrange q1 p1 q2 p2 q3 p3 = EInt.ofInt (-6)) ∧
    (¬ (q1 = q2 ∧ q2 = q3 ∧ p1 = p2 ∧ p2 = p3) →
      ∃ n : Int, 0 ≤ n ∧ wigner3BilinFast holoStrange holoStrange q1 p1 q2 p2 q3 p3 = EInt.ofInt n) := by
  have hPb := holo3_pullback_strange q1 p1 q2 p2 q3 p3
  have h1q := eq_of_beq (allFin3_sound _ (allFin3_sound _ strange_1q_inner_all (coarseQ q1 q2)) (coarseP p2 p3))
  have hcQ := allFin3_sound _ (allFin3_sound _ (allFin3_sound _ coarse_diag_iff_all q1) q2) q3
  have hcP := allFin3_sound _ (allFin3_sound _ (allFin3_sound _ coarse_diag_iff_all p1) p2) p3
  have hQ_iff : ((q1.val + q2.val + q3.val) % 3 = 0 ∧ coarseQ q1 q2 = 0) ↔ (q1 = q2 ∧ q2 = q3) := by
    simp only [Bool.and_eq_true, beq_iff_eq] at hcQ
    have hT : (((q1.val + q2.val + q3.val) % 3 == 0 && coarseQ q1 q2 == 0) = true) ↔
        ((q1 == q2 && q2 == q3) = true) := by rw [hcQ.1]
    simpa only [Bool.and_eq_true, beq_iff_eq] using hT
  have hP_iff : ((p1.val + p2.val + p3.val) % 3 = 0 ∧ coarseP p2 p3 = 0) ↔ (p1 = p2 ∧ p2 = p3) := by
    simp only [Bool.and_eq_true, beq_iff_eq] at hcP
    have hT : (((p1.val + p2.val + p3.val) % 3 == 0 && coarseP p2 p3 == 0) = true) ↔
        ((p1 == p2 && p2 == p3) = true) := by rw [hcP.2]
    simpa only [Bool.and_eq_true, beq_iff_eq] using hT
  rw [h1q] at hPb
  constructor
  · rintro ⟨hq12, hq23, hp12, hp23⟩
    have hL := hQ_iff.mpr ⟨hq12, hq23⟩
    have hP := hP_iff.mpr ⟨hp12, hp23⟩
    have hCond : (((q1.val + q2.val + q3.val) % 3 == 0) && ((p1.val + p2.val + p3.val) % 3 == 0)) = true := by
      simp [hL.1, hP.1]
    have hC0 : ((coarseQ q1 q2 == 0) && (coarseP p2 p3 == 0)) = true := by
      simp [hL.2, hP.2]
    rw [hCond, hC0] at hPb
    have hSc : EInt.scale 3 (EInt.ofInt (-2)) = EInt.ofInt (-6) := rfl
    simp only [↓reduceIte, hSc] at hPb
    exact hPb
  · intro hNe
    by_cases hCond : (((q1.val + q2.val + q3.val) % 3 == 0) && ((p1.val + p2.val + p3.val) % 3 == 0)) = true
    · rw [hCond] at hPb
      simp only [↓reduceIte] at hPb
      simp only [Bool.and_eq_true, beq_iff_eq] at hCond
      have hC0F : ((coarseQ q1 q2 == 0) && (coarseP p2 p3 == 0)) = false := by
        by_cases hC0 : (coarseQ q1 q2 == 0 && coarseP p2 p3 == 0) = true
        · simp only [Bool.and_eq_true, beq_iff_eq] at hC0
          have hqq := hQ_iff.mp ⟨hCond.1, hC0.1⟩
          have hpp := hP_iff.mp ⟨hCond.2, hC0.2⟩
          exact False.elim (hNe ⟨hqq.1, hqq.2, hpp.1, hpp.2⟩)
        · exact Bool.eq_false_iff.mpr hC0
      rw [hC0F] at hPb
      simp only [Bool.false_eq_true, ↓reduceIte] at hPb
      have hSc : EInt.scale 3 EInt.one = EInt.ofInt 3 := rfl
      rw [hSc] at hPb
      exact ⟨3, by omega, hPb⟩
    · have hCF := Bool.eq_false_iff.mpr hCond
      rw [hCF] at hPb
      simp only [Bool.false_eq_true, ↓reduceIte] at hPb
      exact ⟨0, by omega, hPb⟩

private theorem holoStrange_s2_offdiag_nonneg (q1 p1 q2 p2 q3 p3 : Fin 3)
    (hNe : ¬ (q1 = q2 ∧ q2 = q3 ∧ p1 = p2 ∧ p2 = p3)) :
    ∃ s : Int, 0 ≤ s ∧
      EInt.add (EInt.add (wigner2Of3_12 holoStrange q1 p1 q2 p2) (wigner2Of3_13 holoStrange q1 p1 q3 p3))
               (wigner2Of3_23 holoStrange q2 p2 q3 p3) = EInt.ofInt s := by
  have hw12 := eq_of_beq (allFin3_sound _ (allFin3_sound _ (allFin3_sound _ (allFin3_sound _
    holoStrange_w2_12_all q1) p1) q2) p2)
  have hw13 := eq_of_beq (allFin3_sound _ (allFin3_sound _ (allFin3_sound _ (allFin3_sound _
    holoStrange_w2_13_all q1) p1) q3) p3)
  have hw23 := eq_of_beq (allFin3_sound _ (allFin3_sound _ (allFin3_sound _ (allFin3_sound _
    holoStrange_w2_23_all q2) p2) q3) p3)
  rw [hw12, hw13, hw23]
  by_cases h12 : (q1 == q2 && p1 == p2) = true
  · simp only [Bool.and_eq_true, beq_iff_eq] at h12
    have h13 : (q1 == q3 && p1 == p3) = false := by
      by_cases hc : (q1 == q3 && p1 == p3) = true
      · simp only [Bool.and_eq_true, beq_iff_eq] at hc
        exact False.elim (hNe ⟨h12.1, h12.1.symm.trans hc.1, h12.2, h12.2.symm.trans hc.2⟩)
      · exact Bool.eq_false_iff.mpr hc
    have h23 : (q2 == q3 && p2 == p3) = false := by
      by_cases hc : (q2 == q3 && p2 == p3) = true
      · simp only [Bool.and_eq_true, beq_iff_eq] at hc
        exact False.elim (hNe ⟨h12.1, hc.1, h12.2, hc.2⟩)
      · exact Bool.eq_false_iff.mpr hc
    have h12b : (q1 == q2 && p1 == p2) = true := by simp [h12]
    rw [h12b, h13, h23]
    exact ⟨0, by omega, by decide⟩
  · have h12f : (q1 == q2 && p1 == p2) = false := Bool.eq_false_iff.mpr h12
    rw [h12f]
    by_cases h13 : (q1 == q3 && p1 == p3) = true
    · simp only [Bool.and_eq_true, beq_iff_eq] at h13
      have h23 : (q2 == q3 && p2 == p3) = false := by
        by_cases hc : (q2 == q3 && p2 == p3) = true
        · simp only [Bool.and_eq_true, beq_iff_eq] at hc
          exact False.elim (hNe ⟨h13.1.trans hc.1.symm, hc.1, h13.2.trans hc.2.symm, hc.2⟩)
        · exact Bool.eq_false_iff.mpr hc
      have h13b : (q1 == q3 && p1 == p3) = true := by simp [h13]
      rw [h13b, h23]
      exact ⟨0, by omega, by decide⟩
    · have h13f : (q1 == q3 && p1 == p3) = false := Bool.eq_false_iff.mpr h13
      rw [h13f]
      by_cases h23 : (q2 == q3 && p2 == p3) = true
      · rw [h23]; exact ⟨0, by omega, by decide⟩
      · have h23f : (q2 == q3 && p2 == p3) = false := Bool.eq_false_iff.mpr h23
        rw [h23f]; exact ⟨3, by omega, by decide⟩

/-- **Theorem D4a (Scale-1 Immediate Classicality `p*_1 = 0`)**:
    Every single-shard marginal of `holoStrange` equals `1/9` identically for all `0 ≤ p ≤ d`. -/
theorem holo3_depol_scale1_always_classical (p d : Int) (hd : 0 < d) (q1 p1 : Fin 3) :
    ERat.exactReal (holo3Depol1Wigner p d hd holoStrange 6 (by omega) q1 p1) 1 9 ∧
    (holo3Depol1Wigner p d hd holoStrange 6 (by omega) q1 p1).isNonneg = true := by
  have hw1 := (holoStrange_w1_eq q1 p1).1
  have hNumEq : EInt.add (EInt.scale (3 * (d - p)) (EInt.ofInt 2)) (EInt.scale p (EInt.ofInt 6)) =
      EInt.ofInt (6 * d) := by
    apply eint_ext <;> simp only [EInt.scale, EInt.ofInt, EInt.add] <;> grind
  have hVal : holo3Depol1Wigner p d hd holoStrange 6 (by omega) q1 p1 =
      ⟨EInt.ofInt (6 * d), 9 * d * 6, Int.mul_pos (Int.mul_pos (by omega) hd) (by omega)⟩ := by
    unfold holo3Depol1Wigner
    rw [hw1, holoStrange_inner3, hNumEq]
  rw [hVal]
  exact ⟨eint_ofInt_exactReal (6 * d) 1 (9 * d * 6) 9 _ (by grind),
         eint_ofInt_isNonneg (by omega)⟩

/-- **Theorem D4b (Scale-2 Exact Threshold `p*_2 = 1/2`)**:
    On all 2-shard marginals (`81` points), `D_{p/d}^{⊗ 2}(ρ_12)` crosses into global
    `WignerNonneg` if and only if `d ≤ 2 p`. -/
theorem holo3_depol_scale2_exact_threshold (p d : Int) (hd : 0 < d) (hp0 : 0 ≤ p) (hpd : p ≤ d) :
    ERat.exactReal (holo3Depol2Wigner p d hd holoStrange 6 (by omega) 0 0 0 0)
      ((2 * p - d) * (3 * d - 2 * p)) (81 * d * d) ∧
    ((∀ q1 p1 q2 p2 : Fin 3,
      (holo3Depol2Wigner p d hd holoStrange 6 (by omega) q1 p1 q2 p2).isNonneg = true) ↔
      d ≤ 2 * p) := by
  have hDenPos : 0 < 81 * d * d * 6 := Int.mul_pos (Int.mul_pos (Int.mul_pos (by omega) hd) hd) (by omega)
  have h00_val : holo3Depol2Wigner p d hd holoStrange 6 (by omega) 0 0 0 0 =
      ⟨EInt.ofInt (6 * ((2 * p - d) * (3 * d - 2 * p))), 81 * d * d * 6, hDenPos⟩ := by
    have h2 := eq_of_beq (allFin3_sound _ (allFin3_sound _ (allFin3_sound _ (allFin3_sound _
      holoStrange_w2_12_all 0) 0) 0) 0)
    have h1 := holoStrange_w1_eq 0 0
    apply erat_ext
    · simp only [holo3Depol2Wigner]
      rw [h2, h1.1, h1.2.1, holoStrange_inner3]
      apply eint_ext <;> simp only [EInt.scale, EInt.ofInt, EInt.add] <;> grind
    · rfl
  have hEx : ERat.exactReal (holo3Depol2Wigner p d hd holoStrange 6 (by omega) 0 0 0 0)
      ((2 * p - d) * (3 * d - 2 * p)) (81 * d * d) := by
    rw [h00_val]
    exact eint_ofInt_exactReal _ _ _ _ hDenPos (by grind)
  refine ⟨hEx, ⟨?_, ?_⟩⟩
  · intro hall
    have h00 := hall 0 0 0 0
    rw [h00_val] at h00
    have hLe := le_zero_of_ofInt_isNonneg h00
    have hProd : 0 ≤ (2 * p - d) * (3 * d - 2 * p) := by omega
    have hPos : 0 < 3 * d - 2 * p := by omega
    have hGe := int_nonneg_of_mul_pos_right hPos hProd
    omega
  · intro hge q1 p1 q2 p2
    have h2 := eq_of_beq (allFin3_sound _ (allFin3_sound _ (allFin3_sound _ (allFin3_sound _
      holoStrange_w2_12_all q1) p1) q2) p2)
    have h1a := (holoStrange_w1_eq q1 p1).1
    have h1b := (holoStrange_w1_eq q2 p2).2.1
    by_cases heq : q1 = q2 ∧ p1 = p2
    · have hb : (q1 == q2 && p1 == p2) = true := by simp [heq]
      have hNum : EInt.add (EInt.add (EInt.scale (9 * (d - p) * (d - p)) (wigner2Of3_12 holoStrange q1 p1 q2 p2))
                    (EInt.scale (3 * (d - p) * p) (EInt.add (wigner1Of3_s1 holoStrange q1 p1) (wigner1Of3_s2 holoStrange q2 p2))))
                    (EInt.scale (p * p) (inner3 holoStrange holoStrange)) =
          EInt.ofInt (6 * (2 * p - d) * (3 * d - 2 * p)) := by
        rw [h2, hb, h1a, h1b, holoStrange_inner3]
        simp only [↓reduceIte]
        apply eint_ext <;> simp only [EInt.scale, EInt.ofInt, EInt.add] <;> grind
      have hNonneg : 0 ≤ 6 * (2 * p - d) * (3 * d - 2 * p) :=
        Int.mul_nonneg (Int.mul_nonneg (by omega) (by omega)) (by omega)
      change ((holo3Depol2Wigner p d hd holoStrange 6 _ q1 p1 q2 p2).num).isNonneg = true
      simp only [holo3Depol2Wigner]
      rw [hNum]
      exact eint_ofInt_isNonneg hNonneg
    · have hbf : (q1 == q2 && p1 == p2) = false := by
        by_cases hq : q1 = q2
        · subst hq; have hp' : p1 ≠ p2 := fun h => heq ⟨rfl, h⟩; simp [hp']
        · simp [hq]
      have hNum : EInt.add (EInt.add (EInt.scale (9 * (d - p) * (d - p)) (wigner2Of3_12 holoStrange q1 p1 q2 p2))
                    (EInt.scale (3 * (d - p) * p) (EInt.add (wigner1Of3_s1 holoStrange q1 p1) (wigner1Of3_s2 holoStrange q2 p2))))
                    (EInt.scale (p * p) (inner3 holoStrange holoStrange)) =
          EInt.ofInt (9 * ((d - p) * (d - p)) + 12 * ((d - p) * p) + 6 * (p * p)) := by
        rw [h2, hbf, h1a, h1b, holoStrange_inner3]
        simp only [Bool.false_eq_true, ↓reduceIte]
        apply eint_ext <;> simp only [EInt.one, EInt.scale, EInt.ofInt, EInt.add] <;> grind
      have hx : 0 ≤ d - p := by omega
      have hA : 0 ≤ 9 * ((d - p) * (d - p)) := Int.mul_nonneg (by omega) (Int.mul_nonneg hx hx)
      have hB : 0 ≤ 12 * ((d - p) * p) := Int.mul_nonneg (by omega) (Int.mul_nonneg hx hp0)
      have hC : 0 ≤ 6 * (p * p) := Int.mul_nonneg (by omega) (Int.mul_nonneg hp0 hp0)
      change ((holo3Depol2Wigner p d hd holoStrange 6 _ q1 p1 q2 p2).num).isNonneg = true
      simp only [holo3Depol2Wigner]
      rw [hNum]
      exact eint_ofInt_isNonneg (by omega)

/-- **Theorem D4c (Scale-3 Exact Global Cubic Threshold `p*_3 = 3/4`)**:
    On the full 3-shard state (`729` points), `W_{D_{p/d}^{⊗ 3}(Φ_S)}(0,…,0)` equals the
    exact cubic `(4p - 3d)(3d - 2p)^2 / (729 d^3)`, and ALL 729 points are `≥ 0` iff `3 d ≤ 4 p`. -/
theorem holo3_depol_scale3_exact_threshold (p d : Int) (hd : 0 < d) (hp0 : 0 ≤ p) (hpd : p ≤ d) :
    ERat.exactReal (holo3Depol3Wigner p d hd holoStrange 6 (by omega) 0 0 0 0 0 0)
      ((4 * p - 3 * d) * (3 * d - 2 * p) * (3 * d - 2 * p)) (729 * d * d * d) ∧
    ((∀ q1 p1 q2 p2 q3 p3 : Fin 3,
      (holo3Depol3Wigner p d hd holoStrange 6 (by omega) q1 p1 q2 p2 q3 p3).isNonneg = true) ↔
      3 * d ≤ 4 * p) := by
  have hDenPos : 0 < 729 * d * d * d * 6 :=
    Int.mul_pos (Int.mul_pos (Int.mul_pos (Int.mul_pos (by omega) hd) hd) hd) (by omega)
  have h00_val : holo3Depol3Wigner p d hd holoStrange 6 (by omega) 0 0 0 0 0 0 =
      ⟨EInt.ofInt (6 * ((4 * p - 3 * d) * (3 * d - 2 * p) * (3 * d - 2 * p))),
       729 * d * d * d * 6, hDenPos⟩ := by
    have hw3_0 := (holoStrange_w3_exact 0 0 0 0 0 0).1 ⟨rfl, rfl, rfl, rfl⟩
    have h1 := holoStrange_w1_eq 0 0
    have h2a := eq_of_beq (allFin3_sound _ (allFin3_sound _ (allFin3_sound _ (allFin3_sound _
      holoStrange_w2_12_all 0) 0) 0) 0)
    have h2b := eq_of_beq (allFin3_sound _ (allFin3_sound _ (allFin3_sound _ (allFin3_sound _
      holoStrange_w2_13_all 0) 0) 0) 0)
    have h2c := eq_of_beq (allFin3_sound _ (allFin3_sound _ (allFin3_sound _ (allFin3_sound _
      holoStrange_w2_23_all 0) 0) 0) 0)
    apply erat_ext
    · simp only [holo3Depol3Wigner]
      rw [hw3_0, h1.1, h1.2.1, h1.2.2, h2a, h2b, h2c, holoStrange_inner3]
      apply eint_ext <;> simp only [EInt.scale, EInt.ofInt, EInt.add] <;> grind
    · rfl
  have hEx : ERat.exactReal (holo3Depol3Wigner p d hd holoStrange 6 (by omega) 0 0 0 0 0 0)
      ((4 * p - 3 * d) * (3 * d - 2 * p) * (3 * d - 2 * p)) (729 * d * d * d) := by
    rw [h00_val]
    exact eint_ofInt_exactReal _ _ _ _ hDenPos (by grind)
  refine ⟨hEx, ⟨?_, ?_⟩⟩
  · intro hall
    have h00 := hall 0 0 0 0 0 0
    rw [h00_val] at h00
    have hLe := le_zero_of_ofInt_isNonneg h00
    have hProd : 0 ≤ ((4 * p - 3 * d) * (3 * d - 2 * p)) * (3 * d - 2 * p) := by omega
    have hPos : 0 < 3 * d - 2 * p := by omega
    have h1 := int_nonneg_of_mul_pos_right hPos hProd
    have h2 := int_nonneg_of_mul_pos_right hPos h1
    omega
  · intro hge q1 p1 q2 p2 q3 p3
    have hw1a := (holoStrange_w1_eq q1 p1).1
    have hw1b := (holoStrange_w1_eq q2 p2).2.1
    have hw1c := (holoStrange_w1_eq q3 p3).2.2
    by_cases hEq : q1 = q2 ∧ q2 = q3 ∧ p1 = p2 ∧ p2 = p3
    · have hw3 := (holoStrange_w3_exact q1 p1 q2 p2 q3 p3).1 hEq
      rcases hEq with ⟨hq12, hq23, hp12, hp23⟩
      subst hq12; subst hq23; subst hp12; subst hp23
      have hw2a := eq_of_beq (allFin3_sound _ (allFin3_sound _ (allFin3_sound _ (allFin3_sound _
        holoStrange_w2_12_all q1) p1) q1) p1)
      have hw2b := eq_of_beq (allFin3_sound _ (allFin3_sound _ (allFin3_sound _ (allFin3_sound _
        holoStrange_w2_13_all q1) p1) q1) p1)
      have hw2c := eq_of_beq (allFin3_sound _ (allFin3_sound _ (allFin3_sound _ (allFin3_sound _
        holoStrange_w2_23_all q1) p1) q1) p1)
      change ((holo3Depol3Wigner p d hd holoStrange 6 _ q1 p1 q1 p1 q1 p1).num).isNonneg = true
      have hNum : (holo3Depol3Wigner p d hd holoStrange 6 (by omega) q1 p1 q1 p1 q1 p1).num =
          EInt.ofInt (6 * (4 * p - 3 * d) * ((3 * d - 2 * p) * (3 * d - 2 * p))) := by
        simp only [holo3Depol3Wigner]
        rw [hw3, hw1a, hw1b, hw1c, hw2a, hw2b, hw2c, holoStrange_inner3]
        simp only [beq_self_eq_true, Bool.and_self, ↓reduceIte]
        apply eint_ext <;> simp only [EInt.scale, EInt.ofInt, EInt.add] <;> grind
      rw [hNum]
      exact eint_ofInt_isNonneg
        (Int.mul_nonneg (Int.mul_nonneg (by omega) (by omega)) (int_sq_nonneg _))
    · obtain ⟨n3, hn3, hw3⟩ := (holoStrange_w3_exact q1 p1 q2 p2 q3 p3).2 hEq
      obtain ⟨s2, hs2, hw2⟩ := holoStrange_s2_offdiag_nonneg q1 p1 q2 p2 q3 p3 hEq
      change ((holo3Depol3Wigner p d hd holoStrange 6 _ q1 p1 q2 p2 q3 p3).num).isNonneg = true
      have hNum : (holo3Depol3Wigner p d hd holoStrange 6 (by omega) q1 p1 q2 p2 q3 p3).num =
          EInt.ofInt (27 * ((d - p) * (d - p) * (d - p)) * n3 +
                      9 * ((d - p) * (d - p)) * (p * s2) +
                      18 * ((d - p) * (p * p)) +
                      6 * (p * (p * p))) := by
        simp only [holo3Depol3Wigner]
        rw [hw3, hw1a, hw1b, hw1c, hw2, holoStrange_inner3]
        apply eint_ext <;> simp only [EInt.scale, EInt.ofInt, EInt.add] <;> grind
      rw [hNum]
      have hx : 0 ≤ d - p := by omega
      have hx2 : 0 ≤ (d - p) * (d - p) := Int.mul_nonneg hx hx
      have hx3 : 0 ≤ (d - p) * (d - p) * (d - p) := Int.mul_nonneg hx2 hx
      have hp2 : 0 ≤ p * p := Int.mul_nonneg hp0 hp0
      have hp3 : 0 ≤ p * (p * p) := Int.mul_nonneg hp0 hp2
      have hT1 : 0 ≤ 27 * ((d - p) * (d - p) * (d - p)) * n3 :=
        Int.mul_nonneg (Int.mul_nonneg (by omega) hx3) hn3
      have hT2 : 0 ≤ 9 * ((d - p) * (d - p)) * (p * s2) :=
        Int.mul_nonneg (Int.mul_nonneg (by omega) hx2) (Int.mul_nonneg hp0 hs2)
      have hT3 : 0 ≤ 18 * ((d - p) * (p * p)) := Int.mul_nonneg (by omega) (Int.mul_nonneg hx hp2)
      have hT4 : 0 ≤ 6 * (p * (p * p)) := Int.mul_nonneg (by omega) hp3
      exact eint_ofInt_isNonneg (by omega)

/-- **Theorem D4d (Noise-Induced 2-Shard Dark Magic Window `p/d ∈ [1/2, 3/4)`)**:
    In `[1/2, 3/4)`, EVERY 1-shard marginal AND EVERY 2-shard marginal (all `81` points)
    collapse into classical `WignerNonneg`, yet the global 3-shard boundary state still
    preserves strict Wigner magic. -/
theorem holo3_noise_induced_2shard_dark_magic_window (p d : Int) (hd : 0 < d)
    (hp0 : 0 ≤ p) (hpd : p ≤ d) (hLo : d ≤ 2 * p) (hHi : 4 * p < 3 * d) :
    (∀ q1 p1 : Fin 3, (holo3Depol1Wigner p d hd holoStrange 6 (by omega) q1 p1).isNonneg = true) ∧
    (∀ q1 p1 q2 p2 : Fin 3,
      (holo3Depol2Wigner p d hd holoStrange 6 (by omega) q1 p1 q2 p2).isNonneg = true) ∧
    (holo3Depol3Wigner p d hd holoStrange 6 (by omega) 0 0 0 0 0 0).isNeg = true ∧
    (holo3Depol3Wigner p d hd holoStrange 6 (by omega) 0 0 0 0 0 0).isNonneg = false := by
  have hEx := (holo3_depol_scale3_exact_threshold p d hd hp0 hpd).1
  have hDenPos : (0 : Int) < 729 * d * d * d :=
    Int.mul_pos (Int.mul_pos (Int.mul_pos (by omega) hd) hd) hd
  have hSqPos : 0 < (3 * d - 2 * p) * (3 * d - 2 * p) := Int.mul_pos (by omega) (by omega)
  have hNumNeg : (4 * p - 3 * d) * (3 * d - 2 * p) * (3 * d - 2 * p) < 0 := by
    have hNeg1 : ((4 * p - 3 * d) * ((3 * d - 2 * p) * (3 * d - 2 * p))) < 0 :=
      Int.mul_neg_of_neg_of_pos (by omega) hSqPos
    rw [Int.mul_assoc]
    exact hNeg1
  refine ⟨fun q1 p1 => (holo3_depol_scale1_always_classical p d hd q1 p1).2,
          (holo3_depol_scale2_exact_threshold p d hd hp0 hpd).2.mpr hLo, ?_,
          ERat.exactReal_not_isNonneg hDenPos hNumNeg hEx⟩
  rcases hEx with ⟨hb, ha⟩
  have hWDenPos : 0 < (holo3Depol3Wigner p d hd holoStrange 6 (by omega) 0 0 0 0 0 0).den :=
    (holo3Depol3Wigner p d hd holoStrange 6 (by omega) 0 0 0 0 0 0).den_pos
  have haNeg : (holo3Depol3Wigner p d hd holoStrange 6 (by omega) 0 0 0 0 0 0).num.a < 0 := by
    have hProdNeg : (holo3Depol3Wigner p d hd holoStrange 6 (by omega) 0 0 0 0 0 0).num.a *
        (729 * d * d * d) < 0 := by
      rw [ha]
      exact Int.mul_neg_of_neg_of_pos hNumNeg hWDenPos
    rcases Int.lt_trichotomy (holo3Depol3Wigner p d hd holoStrange 6 (by omega) 0 0 0 0 0 0).num.a 0 with hlt | heq | hgt
    · exact hlt
    · rw [heq, Int.zero_mul] at hProdNeg; omega
    · have := Int.mul_pos hgt hDenPos; omega
  simp only [ERat.isNeg, EInt.isNeg, Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq]
  exact ⟨hb, haNeg⟩

/-! ## Section 5 (`Theorem D5`): `AME(4,3)` Code-Protected Quadratic `Z`-Dephasing Law -/

def zDephaseWeight (lam d : Int) (i j : Fin 3) : Int :=
  if i == j then d else lam

/-- 3-shard `Z`-dephased holographic Wigner quasi-probability under `Z_{λ/d}^{⊗ 3}`. -/
def holo3DephaseZ3Wigner (lam d : Int) (hd : 0 < d) (Φ : Qutrit3) (normSq : Int) (hn : 0 < normSq)
    (q1 p1 q2 p2 q3 p3 : Fin 3) : ERat :=
  let sum27 := sum3 fun a => sum3 fun b => sum3 fun c =>
    let a' := reflect3 q1 a
    let b' := reflect3 q2 b
    let c' := reflect3 q3 c
    let wgt := zDephaseWeight lam d a a' * zDephaseWeight lam d b b' * zDephaseWeight lam d c c'
    let exp := p1.val * (a.val + 2 * a'.val) + p2.val * (b.val + 2 * b'.val) +
               p3.val * (c.val + 2 * c'.val)
    EInt.scale wgt (EInt.mul (EInt.conj (Φ a b c)) (EInt.mul (EInt.omegaPow exp) (Φ a' b' c')))
  ⟨sum27, 27 * d * d * d * normSq,
   Int.mul_pos (Int.mul_pos (Int.mul_pos (Int.mul_pos (by omega) hd) hd) hd) hn⟩

/-- 2-shard `Z`-dephased holographic Wigner quasi-probability under `Z_{λ/d}^{⊗ 2}` on `ρ_12`. -/
def holo3DephaseZ2Wigner (lam d : Int) (hd : 0 < d) (Φ : Qutrit3) (normSq : Int) (hn : 0 < normSq)
    (q1 p1 q2 p2 : Fin 3) : ERat :=
  let sum27 := sum3 fun a => sum3 fun b => sum3 fun c =>
    let a' := reflect3 q1 a
    let b' := reflect3 q2 b
    let wgt := zDephaseWeight lam d a a' * zDephaseWeight lam d b b'
    let exp := p1.val * (a.val + 2 * a'.val) + p2.val * (b.val + 2 * b'.val)
    EInt.scale wgt (EInt.mul (EInt.conj (Φ a b c)) (EInt.mul (EInt.omegaPow exp) (Φ a' b' c)))
  ⟨sum27, 9 * d * d * normSq, Int.mul_pos (Int.mul_pos (Int.mul_pos (by omega) hd) hd) hn⟩

private theorem holoStrange_z3_sum (lam d : Int) :
    (sum3 fun a => sum3 fun b => sum3 fun c =>
      let a' := reflect3 0 a
      let b' := reflect3 0 b
      let c' := reflect3 0 c
      let wgt := zDephaseWeight lam d a a' * zDephaseWeight lam d b b' * zDephaseWeight lam d c c'
      EInt.scale wgt (EInt.mul (EInt.conj (holoStrange a b c))
        (EInt.mul (EInt.omegaPow 0) (holoStrange a' b' c')))) =
      EInt.ofInt (-6 * d * lam * lam) := by
  apply eint_ext <;>
    (simp only [sum3, holoStrange, holo3Encode, strangeState, zDephaseWeight, reflect3,
      Vec3.get, EInt.zero, EInt.one, EInt.ofInt, EInt.omegaPow, EInt.scale, EInt.mul, EInt.conj, EInt.add];
     simp <;> grind)

private theorem holoStrange_z2_sum (lam d : Int) :
    (sum3 fun a => sum3 fun b => sum3 fun c =>
      let a' := reflect3 0 a
      let b' := reflect3 0 b
      let wgt := zDephaseWeight lam d a a' * zDephaseWeight lam d b b'
      EInt.scale wgt (EInt.mul (EInt.conj (holoStrange a b c))
        (EInt.mul (EInt.omegaPow 0) (holoStrange a' b' c)))) =
      EInt.ofInt (-2 * lam * lam) := by
  apply eint_ext <;>
    (simp only [sum3, holoStrange, holo3Encode, strangeState, zDephaseWeight, reflect3,
      Vec3.get, EInt.zero, EInt.one, EInt.ofInt, EInt.omegaPow, EInt.scale, EInt.mul, EInt.conj, EInt.add];
     simp <;> grind)

/-- **Theorem D5 (`AME(4,3)` Code-Protected Quadratic `Z`-Dephasing Law)**:
    Parity `a + b + c ≡ 0 (mod 3)` pins exactly one shard of every codeword to `|0⟩`, so under
    independent boundary `Z`-dephasing `Z_{λ/d}^{⊗ 3}`, BOTH the 3-shard global and 2-shard
    marginal Wigner functions evaluate identically to `-λ^2 / (27 d^2)` (escaping the cubic
    `-λ^3` product decay and staying strictly negative for all `λ > 0`). -/
theorem holo3_dephaseZ_quadratic_protection (lam d : Int) (hd : 0 < d) :
    ERat.exactReal (holo3DephaseZ3Wigner lam d hd holoStrange 6 (by omega) 0 0 0 0 0 0)
      (-(lam * lam)) (27 * d * d) ∧
    ERat.exactReal (holo3DephaseZ2Wigner lam d hd holoStrange 6 (by omega) 0 0 0 0)
      (-(lam * lam)) (27 * d * d) ∧
    (0 < lam →
      (holo3DephaseZ3Wigner lam d hd holoStrange 6 (by omega) 0 0 0 0 0 0).isNeg = true ∧
      (holo3DephaseZ3Wigner lam d hd holoStrange 6 (by omega) 0 0 0 0 0 0).isNonneg = false ∧
      (holo3DephaseZ2Wigner lam d hd holoStrange 6 (by omega) 0 0 0 0).isNeg = true ∧
      (holo3DephaseZ2Wigner lam d hd holoStrange 6 (by omega) 0 0 0 0).isNonneg = false) := by
  have h3sum := holoStrange_z3_sum lam d
  have h2sum := holoStrange_z2_sum lam d
  have h3Val : holo3DephaseZ3Wigner lam d hd holoStrange 6 (by omega) 0 0 0 0 0 0 =
      ⟨EInt.ofInt (-6 * d * lam * lam), 27 * d * d * d * 6,
       Int.mul_pos (Int.mul_pos (Int.mul_pos (Int.mul_pos (by omega) hd) hd) hd) (by omega)⟩ := by
    unfold holo3DephaseZ3Wigner
    simp only [Fin.val_zero, Nat.zero_mul, Nat.add_zero]
    rw [h3sum]
  have h2Val : holo3DephaseZ2Wigner lam d hd holoStrange 6 (by omega) 0 0 0 0 =
      ⟨EInt.ofInt (-2 * lam * lam), 9 * d * d * 6,
       Int.mul_pos (Int.mul_pos (Int.mul_pos (by omega) hd) hd) (by omega)⟩ := by
    unfold holo3DephaseZ2Wigner
    simp only [Fin.val_zero, Nat.zero_mul, Nat.add_zero]
    rw [h2sum]
  have hEx3 : ERat.exactReal (holo3DephaseZ3Wigner lam d hd holoStrange 6 (by omega) 0 0 0 0 0 0)
      (-(lam * lam)) (27 * d * d) := by
    rw [h3Val]
    exact eint_ofInt_exactReal (-6 * d * lam * lam) (-(lam * lam)) _ _ _ (by grind)
  have hEx2 : ERat.exactReal (holo3DephaseZ2Wigner lam d hd holoStrange 6 (by omega) 0 0 0 0)
      (-(lam * lam)) (27 * d * d) := by
    rw [h2Val]
    exact eint_ofInt_exactReal (-2 * lam * lam) (-(lam * lam)) _ _ _ (by grind)
  refine ⟨hEx3, hEx2, fun hlam => ?_⟩
  have hSqPos : 0 < lam * lam := Int.mul_pos hlam hlam
  have hDenPos : (0 : Int) < 27 * d * d := Int.mul_pos (Int.mul_pos (by omega) hd) hd
  have hNum3Neg : -6 * d * lam * lam < 0 := by
    have h6d : -6 * d < 0 := by omega
    have hL1 : (-6 * d) * (lam * lam) < 0 := Int.mul_neg_of_neg_of_pos h6d hSqPos
    rw [← Int.mul_assoc] at hL1
    exact hL1
  have hNum2Neg : -2 * lam * lam < 0 := by
    have hL2 : (-2 : Int) * (lam * lam) < 0 := Int.mul_neg_of_neg_of_pos (by omega) hSqPos
    rw [← Int.mul_assoc] at hL2
    exact hL2
  refine ⟨?_, ERat.exactReal_not_isNonneg hDenPos (by omega) hEx3,
          ?_, ERat.exactReal_not_isNonneg hDenPos (by omega) hEx2⟩
  · rw [h3Val]; exact eint_ofInt_isNeg hNum3Neg
  · rw [h2Val]; exact eint_ofInt_isNeg hNum2Neg

end EleOpenSystem
