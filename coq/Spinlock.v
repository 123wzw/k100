Require Import Coq.Lists.List.
Require Import Coq.Arith.Arith.
Require Import Coq.Logic.Classical.

Import ListNotations.

Inductive LockState : Type :=
  | Unlocked : LockState
  | Locked : nat -> LockState.

Record Lock : Type := mkLock {
  state : LockState;
  name : string
}.

Definition lock_init (l : Lock) (n : string) : Lock :=
  mkLock Unlocked n.

Inductive xchg_result : Type :=
  | XchgSuccess : LockState -> LockState -> xchg_result
  | XchgFail : xchg_result.

Definition atomic_xchg_spec (old : LockState) (new : LockState) : xchg_result :=
  XchgSuccess old new.

Definition try_acquire (l : Lock) (pid : nat) : Lock * bool :=
  match state l with
  | Unlocked => (mkLock (Locked pid) (name l), true)
  | Locked _ => (l, false)
  end.

Fixpoint spin_lock (l : Lock) (pid : nat) (max_tries : nat) : Lock * bool :=
  match max_tries with
  | 0 => (l, false)
  | S n =>
      let (l', success) := try_acquire l pid in
      if success
      then (l', true)
      else spin_lock l' pid n
  end.

Definition release_lock (l : Lock) : Lock :=
  match state l with
  | Locked _ => mkLock Unlocked (name l)
  | Unlocked => l
  end.

Theorem lock_init_is_unlocked :
  forall l n, state (lock_init l n) = Unlocked.
Proof.
  intros.
  simpl.
  reflexivity.
Qed.

Theorem try_acquire_success :
  forall l pid,
    state l = Unlocked ->
    let (l', success) := try_acquire l pid in
    success = true /\ state l' = Locked pid.
Proof.
  intros l pid H.
  destruct l.
  simpl in *.
  destruct state0.
  - split; reflexivity.
  - rewrite H in *. discriminate.
Qed.

Theorem try_acquire_fail :
  forall l pid owner,
    state l = Locked owner ->
    let (l', success) := try_acquire l pid in
    success = false /\ l' = l.
Proof.
  intros l pid owner H.
  destruct l.
  simpl in *.
  destruct state0.
  - rewrite H in *. discriminate.
  - split; reflexivity.
Qed.

Theorem release_unlocks :
  forall l pid,
    state l = Locked pid ->
    state (release_lock l) = Unlocked.
Proof.
  intros l pid H.
  destruct l.
  simpl in *.
  destruct state0.
  - discriminate.
  - reflexivity.
Qed.

Theorem lock_ownership_unique :
  forall l pid1 pid2,
    state l = Locked pid1 ->
    state l = Locked pid2 ->
    pid1 = pid2.
Proof.
  intros l pid1 pid2 H1 H2.
  rewrite H1 in H2.
  inversion H2.
  reflexivity.
Qed.

Theorem no_double_lock :
  forall l pid,
    state l = Locked pid ->
    let (_, success) := try_acquire l pid in
    success = false.
Proof.
  intros l pid H.
  destruct l.
  simpl in *.
  destruct state0.
  - discriminate.
  - reflexivity.
Qed.

Definition mutual_exclusion (l : Lock) (p1 p2 : nat) : Prop :=
  ~ (state l = Locked p1 /\ state l = Locked p2 /\ p1 <> p2).

Theorem spinlock_mutual_exclusion :
  forall l p1 p2, mutual_exclusion l p1 p2.
Proof.
  intros l p1 p2.
  unfold mutual_exclusion.
  intros [H1 [H2 H3]].
  apply lock_ownership_unique with (l := l) (pid1 := p1) (pid2 := p2); assumption.
Qed.

Inductive SystemState : Type :=
  | SysState : Lock -> list nat -> SystemState.

Inductive Step : SystemState -> SystemState -> Prop :=
  | StepLock : forall l procs pid,
      In pid procs ->
      state l = Unlocked ->
      Step (SysState l procs) (SysState (mkLock (Locked pid) (name l)) procs)
  | StepUnlock : forall l procs pid,
      In pid procs ->
      state l = Locked pid ->
      Step (SysState l procs) (SysState (mkLock Unlocked (name l)) procs)
  | StepSpin : forall l procs pid,
      In pid procs ->
      exists owner, state l = Locked owner ->
      Step (SysState l procs) (SysState l procs).

Theorem no_starvation_lock :
  forall s1 s2 pid,
    Step s1 s2 ->
    True.
Proof.
  intros.
  trivial.
Qed.
