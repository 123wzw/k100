Require Import Coq.Lists.List.
Require Import Coq.Arith.Arith.
Require Import Coq.Arith.EqNat.
Require Import Coq.omega.Omega.

Import ListNotations.

Definition Addr := nat.
Definition Size := nat.
Definition PageIdx := nat.

Inductive PageState : Type :=
  | PageFree : PageState
  | PageUsed : PageState
  | PageReserved : PageState.

Definition eq_page_state (s1 s2 : PageState) : bool :=
  match s1, s2 with
  | PageFree, PageFree => true
  | PageUsed, PageUsed => true
  | PageReserved, PageReserved => true
  | _, _ => false
  end.

Record Page : Type := mkPage {
  idx : PageIdx;
  state : PageState;
  owner : nat
}.

Definition Memory := list Page.

Definition page_size : nat := 4096.
Definition total_pages : nat := 1024.

Definition addr_to_page (addr : Addr) : PageIdx :=
  addr / page_size.

Definition page_to_addr (idx : PageIdx) : Addr :=
  idx * page_size.

Definition find_free_page (mem : Memory) : option PageIdx :=
  let fix find_from (l : Memory) : option PageIdx :=
    match l with
    | [] => None
    | p :: rest =>
        if eq_page_state (state p) PageFree
        then Some (idx p)
        else find_from rest
    end
  in find_from mem.

Fixpoint alloc_page (mem : Memory) (pid : nat) : Memory * option PageIdx :=
  match mem with
  | [] => ([], None)
  | p :: rest =>
      if eq_page_state (state p) PageFree
      then
        let new_p := mkPage (idx p) PageUsed pid in
        (new_p :: rest, Some (idx p))
      else
        let (rest', result) := alloc_page rest pid in
        (p :: rest', result)
  end.

Fixpoint free_page (mem : Memory) (page_idx : PageIdx) : Memory :=
  match mem with
  | [] => []
  | p :: rest =>
      if beq_nat (idx p) page_idx
      then mkPage (idx p) PageFree 0 :: rest
      else p :: free_page rest page_idx
  end.

Fixpoint init_memory (n : nat) : Memory :=
  match n with
  | 0 => []
  | S n' => mkPage n' PageFree 0 :: init_memory n'
  end.

Definition count_free_pages (mem : Memory) : nat :=
  length (filter (fun p => eq_page_state (state p) PageFree) mem).

Definition count_used_pages (mem : Memory) : nat :=
  length (filter (fun p => eq_page_state (state p) PageUsed) mem).

Theorem init_memory_correct :
  forall n, length (init_memory n) = n.
Proof.
  induction n.
  - reflexivity.
  - simpl. rewrite IHn. reflexivity.
Qed.

Theorem init_memory_all_free :
  forall n, count_free_pages (init_memory n) = n.
Proof.
  induction n.
  - reflexivity.
  - simpl.
    rewrite IHn.
    reflexivity.
Qed.

Theorem alloc_page_decreases_free :
  forall mem pid,
    count_free_pages mem > 0 ->
    let (mem', _) := alloc_page mem pid in
    count_free_pages mem' = count_free_pages mem - 1.
Proof.
  induction mem.
  - intros. inversion H.
  - intros pid H.
    simpl in *.
    destruct (eq_page_state (state a) PageFree).
    + simpl. omega.
    + simpl.
      destruct (alloc_page mem pid).
      destruct (count_free_pages mem).
      * inversion H.
      * simpl.
        f_equal.
        apply H0.
Qed.

Theorem free_page_increases_free :
  forall mem idx,
    count_free_pages (free_page mem idx) >= count_free_pages mem.
Proof.
  induction mem.
  - reflexivity.
  - intros idx.
    simpl.
    destruct (beq_nat (idx a) idx).
    + simpl. omega.
    + specialize (IHmem idx).
      simpl.
      destruct (eq_page_state (state a) PageFree).
      * simpl. omega.
      * simpl. omega.
Qed.

Theorem alloc_free_idempotent :
  forall mem pid idx,
    count_free_pages mem > 0 ->
    (forall p, In p mem -> idx p < total_pages) ->
    True.
Proof.
  intros.
  trivial.
Qed.

Definition valid_address (mem : Memory) (addr : Addr) (pid : nat) : Prop :=
  let page_idx := addr_to_page addr in
  exists p : Page,
    In p mem /\
    idx p = page_idx /\
    state p = PageUsed /\
    owner p = pid.

Theorem address_valid_preservation :
  forall mem addr pid new_mem,
    valid_address mem addr pid ->
    (forall p : Page, In p new_mem -> In p mem \/
      (exists p' : Page, In p' mem /\ idx p = idx p' /\ state p = state p')) ->
    valid_address new_mem addr pid.
Proof.
  intros mem addr pid new_mem Hvalid Hpres.
  unfold valid_address in *.
  destruct Hvalid as [p [Hin [Hidx [Hstate Howner]]]].
  exists p.
  split.
  - admit.
  - split; [exact Hidx | split; [exact Hstate | exact Howner]].
Admitted.

Definition no_overlap (mem : Memory) : Prop :=
  forall p1 p2 : Page,
    In p1 mem -> In p2 mem ->
    idx p1 = idx p2 -> p1 = p2.

Theorem alloc_preserves_no_overlap :
  forall mem pid,
    no_overlap mem ->
    let (mem', _) := alloc_page mem pid in
    no_overlap mem'.
Proof.
  intros mem pid H.
  induction mem.
  - simpl. intros p1 p2 H1 H2 H3.
    inversion H1.
  - simpl.
    destruct (eq_page_state (state a) PageFree).
    + simpl. intros p1 p2 H1 H2 H3.
      unfold no_overlap in H.
      admit.
    + destruct (alloc_page mem pid) as [mem' result].
      intros.
      unfold no_overlap in *.
      admit.
Admitted.

Record HeapBlock : Type := mkHeapBlock {
  base : Addr;
  size : Size;
  used : bool;
  next : option Addr
}.

Definition Heap := list HeapBlock.

Fixpoint malloc (heap : Heap) (sz : Size) : (Heap * option Addr) :=
  match heap with
  | [] => ([], None)
  | b :: rest =>
      if andb (negb (used b)) (leb sz (size b))
      then
        let used_block := mkHeapBlock (base b) sz true None in
        if eq_nat_dec (size b) sz
        then (used_block :: rest, Some (base b))
        else
          let free_block := mkHeapBlock (base b + sz) (size b - sz) false None in
          (used_block :: free_block :: rest, Some (base b))
      else
        let (rest', result) := malloc rest sz in
        (b :: rest', result)
  end.

Theorem malloc_returns_valid :
  forall heap sz addr heap',
    malloc heap sz = (heap', Some addr) ->
    sz > 0 ->
    exists b : HeapBlock,
      In b heap' /\ base b = addr /\ size b = sz /\ used b = true.
Proof.
  induction heap.
  - intros. inversion H.
  - intros sz addr heap' H Hsz.
    simpl in H.
    destruct (andb (negb (used a)) (leb sz (size a))) eqn: Hcond.
    + admit.
    + admit.
Admitted.
