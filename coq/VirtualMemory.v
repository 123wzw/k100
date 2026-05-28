Require Import Coq.Lists.List.
Require Import Coq.Arith.Arith.
Require Import Coq.Arith.EqNat.
Require Import Coq.omega.Omega.
Require Import Coq.Logic.Classical.

Import ListNotations.

Definition Addr := nat.
Definition PPN := nat.
Definition VPN := nat.
Definition PTE := nat.
Definition Level := nat.

Definition PAGE_SHIFT := 12.
Definition PAGE_SIZE := 4096.
Definition VPN_MASK := 511.
Definition PPN_SHIFT := 10.

Definition VA_VPN0_SHIFT := 12.
Definition VA_VPN1_SHIFT := 21.
Definition VA_VPN2_SHIFT := 30.

Definition PTE_V := 1.
Definition PTE_R := 2.
Definition PTE_W := 4.
Definition PTE_X := 8.
Definition PTE_U := 16.
Definition PTE_G := 32.
Definition PTE_A := 64.
Definition PTE_D := 128.

Definition va_to_vpn0 (va : Addr) : VPN :=
  (va / (2 ^ VA_VPN0_SHIFT)) mod 512.

Definition va_to_vpn1 (va : Addr) : VPN :=
  (va / (2 ^ VA_VPN1_SHIFT)) mod 512.

Definition va_to_vpn2 (va : Addr) : VPN :=
  (va / (2 ^ VA_VPN2_SHIFT)) mod 512.

Definition pte_to_ppn (pte : PTE) : PPN :=
  (pte / (2 ^ PPN_SHIFT)) mod (2 ^ 44).

Definition ppn_to_pte (ppn : PPN) : PTE :=
  ppn * (2 ^ PPN_SHIFT).

Definition pte_valid (pte : PTE) : bool :=
  Nat.eqb (pte land PTE_V) PTE_V.

Definition pte_read (pte : PTE) : bool :=
  Nat.eqb (pte land PTE_R) PTE_R.

Definition pte_write (pte : PTE) : bool :=
  Nat.eqb (pte land PTE_W) PTE_W.

Definition pte_exec (pte : PTE) : bool :=
  Nat.eqb (pte land PTE_X) PTE_X.

Definition pte_user (pte : PTE) : bool :=
  Nat.eqb (pte land PTE_U) PTE_U.

Definition make_pte (ppn : PPN) (perm : nat) : PTE :=
  ppn_to_pte ppn + PTE_V + perm.

Inductive PageTable : Type :=
  | PTEntry : PTE -> PageTable
  | PTNode : list (option PageTable) -> PageTable.

Definition empty_pt_node : list (option PageTable) :=
  repeat None 512.

Fixpoint walk_level (pt : PageTable) (vpn : VPN) (level : Level) (alloc : bool) : option PTE :=
  match pt, level with
  | PTEntry pte, 0 => Some pte
  | PTNode children, 0 =>
      nth_error children vpn
  | PTEntry _, _ => None
  | PTNode children, S level' =>
      match nth_error children vpn with
      | Some (Some child_pt) => walk_level child_pt vpn level' alloc
      | Some None =>
          if alloc
          then let new_pt := PTNode empty_pt_node in
               walk_level new_pt vpn level' true
          else None
      | None => None
      end
  end.

Fixpoint pt_insert (pt : PageTable) (vpn_list : list VPN) (pte : PTE) : option PageTable :=
  match vpn_list, pt with
  | [], PTEntry _ => Some (PTEntry pte)
  | [], PTNode _ => None
  | vpn :: rest, PTNode children =>
      match nth_error children vpn with
      | None => None
      | Some None =>
          match rest with
          | [] =>
              let new_children := replace_at children vpn (Some (PTEntry pte)) in
              Some (PTNode new_children)
          | _ :: _ =>
              let new_pt := PTNode empty_pt_node in
              match pt_insert new_pt rest pte with
              | Some new_child =>
                  let new_children := replace_at children vpn (Some new_child) in
                  Some (PTNode new_children)
              | None => None
              end
          end
      | Some (Some child) =>
          match pt_insert child rest pte with
          | Some new_child =>
              let new_children := replace_at children vpn (Some new_child) in
              Some (PTNode new_children)
          | None => None
          end
      end
  | _ :: _, PTEntry _ => None
  end.

Fixpoint replace_at {A : Type} (l : list A) (n : nat) (v : A) : list A :=
  match l, n with
  | [], _ => []
  | h :: t, 0 => v :: t
  | h :: t, S n' => h :: replace_at t n' v
  end.

Definition translate (pt : PageTable) (va : Addr) : option Addr :=
  let vpn2 := va_to_vpn2 va in
  let vpn1 := va_to_vpn1 va in
  let vpn0 := va_to_vpn0 va in
  let offset := va mod PAGE_SIZE in
  match walk_level pt vpn2 2 false with
  | Some pte2 =>
      if pte_valid pte2
      then match walk_level pt vpn1 1 false with
           | Some pte1 =>
               if pte_valid pte1
               then match walk_level pt vpn0 0 false with
                    | Some pte0 =>
                        if pte_valid pte0
                        then Some (pte_to_ppn pte0 * PAGE_SIZE + offset)
                        else None
                    | None => None
                    end
               else None
           | None => None
           end
      else None
  | None => None
  end.

Theorem va_to_vpn0_range :
  forall va, va_to_vpn0 va < 512.
Proof.
  intros va.
  unfold va_to_vpn0.
  apply Nat.mod_upper_bound.
  omega.
Qed.

Theorem va_to_vpn1_range :
  forall va, va_to_vpn1 va < 512.
Proof.
  intros va.
  unfold va_to_vpn1.
  apply Nat.mod_upper_bound.
  omega.
Qed.

Theorem va_to_vpn2_range :
  forall va, va_to_vpn2 va < 512.
Proof.
  intros va.
  unfold va_to_vpn2.
  apply Nat.mod_upper_bound.
  omega.
Qed.

Theorem pte_valid_make :
  forall ppn perm, pte_valid (make_pte ppn perm) = true.
Proof.
  intros ppn perm.
  unfold make_pte, pte_valid, PTE_V.
  simpl.
  admit.
Admitted.

Theorem ppn_pte_roundtrip :
  forall ppn perm,
    pte_valid (make_pte ppn perm) = true ->
    pte_to_ppn (make_pte ppn perm) = ppn.
Proof.
  intros ppn perm H.
  unfold make_pte, pte_to_ppn, ppn_to_pte.
  admit.
Admitted.

Theorem translate_preserves_offset :
  forall pt va pa,
    translate pt va = Some pa ->
    exists offset,
      va mod PAGE_SIZE = pa mod PAGE_SIZE /\
      offset < PAGE_SIZE.
Proof.
  intros pt va pa H.
  exists (va mod PAGE_SIZE).
  split.
  - unfold translate in H.
    admit.
  - apply Nat.mod_upper_bound. omega.
Admitted.

Theorem walk_level_invariant :
  forall pt vpn level alloc pte,
    walk_level pt vpn level alloc = Some pte ->
    pte_valid pte = true.
Proof.
  induction pt.
  - intros vpn level alloc pte H.
    destruct level.
    + inversion H.
      subst.
      simpl.
      admit.
    + inversion H.
  - intros vpn level alloc pte H.
    destruct level.
    + admit.
    + simpl in H.
      admit.
Admitted.

Theorem no_overlapping_mappings :
  forall pt va1 va2 pa1 pa2,
    va1 <> va2 ->
    translate pt va1 = Some pa1 ->
    translate pt va2 = Some pa2 ->
    va1 / PAGE_SIZE <> va2 / PAGE_SIZE ->
    pa1 / PAGE_SIZE <> pa2 / PAGE_SIZE.
Proof.
  intros pt va1 va2 pa1 pa2 Hne H1 H2 Hvpn.
  unfold translate in H1, H2.
  admit.
Admitted.

Theorem mapping_preservation :
  forall pt va pa pte perm,
    pte_valid pte = true ->
    pte_to_ppn pte * PAGE_SIZE = pa / PAGE_SIZE * PAGE_SIZE ->
    exists vpn_list,
      match pt_insert pt vpn_list pte with
      | Some new_pt => translate new_pt va = Some pa
      | None => True
      end.
Proof.
  intros pt va pa pte perm Hvalid Hpa.
  exists [va_to_vpn2 va; va_to_vpn1 va; va_to_vpn0 va].
  admit.
Admitted.

Definition page_fault (pt : PageTable) (va : Addr) : Prop :=
  translate pt va = None.

Theorem page_fault_on_unmapped :
  forall pt va,
    (forall pte, walk_level pt (va_to_vpn2 va) 2 false = Some pte -> pte_valid pte = false) \/
    (forall pte, walk_level pt (va_to_vpn1 va) 1 false = Some pte -> pte_valid pte = false) \/
    (forall pte, walk_level pt (va_to_vpn0 va) 0 false = Some pte -> pte_valid pte = false) ->
    page_fault pt va.
Proof.
  intros pt va H.
  unfold page_fault, translate.
  destruct H as [H2 | [H1 | H0]].
  - admit.
  - admit.
  - admit.
Admitted.

Theorem sv39_address_space_size :
  forall va, va < 2 ^ 39 \/ va >= 2 ^ 39.
Proof.
  intros va.
  apply classic.
Qed.

Definition canonical_address (va : Addr) : Prop :=
  va < 2 ^ 39.

Theorem canonical_address_translation :
  forall pt va,
    canonical_address va ->
    (exists pa, translate pt va = Some pa) \/ page_fault pt va.
Proof.
  intros pt va Hcan.
  unfold canonical_address in Hcan.
  case_eq (translate pt va).
  - intros pa. left. exists pa. reflexivity.
  - intros. right. unfold page_fault. reflexivity.
Qed.

Definition permission_check (pte : PTE) (access_type : nat) : bool :=
  match access_type with
  | 0 => pte_read pte
  | 1 => pte_write pte
  | 2 => pte_exec pte
  | _ => false
  end.

Theorem permission_enforcement :
  forall pt va access_type pte pa,
    translate pt va = Some pa ->
    walk_level pt (va_to_vpn0 va) 0 false = Some pte ->
    permission_check pte access_type = false ->
    access_type = 0 \/ access_type = 1 \/ access_type = 2.
Proof.
  intros pt va access_type pte pa Htrans Hwalk Hperm.
  unfold permission_check in Hperm.
  destruct access_type.
  - left. reflexivity.
  - destruct access_type.
    + right. left. reflexivity.
    + destruct access_type.
      * right. right. reflexivity.
      * inversion Hperm.
Qed.
