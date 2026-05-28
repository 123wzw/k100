Require Import Coq.Lists.List.
Require Import Coq.Arith.Arith.
Require Import Coq.Arith.EqNat.
Require Import Coq.omega.Omega.

Import ListNotations.

Inductive ProcState : Type :=
  | Free : ProcState
  | Ready : ProcState
  | Running : ProcState
  | Waiting : ProcState
  | Zombie : ProcState.

Definition eq_state (s1 s2 : ProcState) : bool :=
  match s1, s2 with
  | Free, Free => true
  | Ready, Ready => true
  | Running, Running => true
  | Waiting, Waiting => true
  | Zombie, Zombie => true
  | _, _ => false
  end.

Record Process : Type := mkProcess {
  pid : nat;
  state : ProcState;
  time_slice : nat;
  remaining_time : nat;
  cpu_time : nat
}.

Definition eq_process (p1 p2 : Process) : bool :=
  beq_nat (pid p1) (pid p2).

Definition ProcessList := list Process.

Definition update_process_state (p : Process) (s : ProcState) : Process :=
  mkProcess (pid p) s (time_slice p) (remaining_time p) (cpu_time p).

Definition update_remaining_time (p : Process) (t : nat) : Process :=
  mkProcess (pid p) (state p) (time_slice p) t (cpu_time p).

Definition inc_cpu_time (p : Process) : Process :=
  mkProcess (pid p) (state p) (time_slice p) (remaining_time p) (S (cpu_time p)).

Definition find_by_pid (procs : ProcessList) (id : nat) : option Process :=
  find (fun p => beq_nat (pid p) id) procs.

Fixpoint replace_process (procs : ProcessList) (p : Process) : ProcessList :=
  match procs with
  | [] => []
  | h :: t =>
      if beq_nat (pid h) (pid p)
      then p :: t
      else h :: replace_process t p
  end.

Definition count_ready (procs : ProcessList) : nat :=
  length (filter (fun p => eq_state (state p) Ready) procs).

Definition is_schedulable (p : Process) : bool :=
  eq_state (state p) Ready.

Theorem eq_state_refl : forall s, eq_state s s = true.
Proof.
  destruct s; reflexivity.
Qed.

Theorem eq_state_sym : forall s1 s2, eq_state s1 s2 = eq_state s2 s1.
Proof.
  destruct s1, s2; reflexivity.
Qed.

Theorem replace_preserves_length :
  forall procs p, length (replace_process procs p) = length procs.
Proof.
  induction procs as [| h t IH].
  - reflexivity.
  - simpl.
    case_eq (beq_nat (pid h) (pid p)).
    + intros. rewrite IH. reflexivity.
    + intros. rewrite IH. reflexivity.
Qed.

Theorem find_in_replace :
  forall procs p id,
    find_by_pid procs id = Some p ->
    find_by_pid (replace_process procs p) id = Some p.
Proof.
  intros procs p id H.
  induction procs as [| h t IH].
  - inversion H.
  - simpl in *.
    case_eq (beq_nat (pid h) (pid p)).
    + intros H1.
      simpl. rewrite H1.
      case_eq (beq_nat (pid p) id).
      * intros. rewrite H1 in H. simpl in H.
        inversion H. reflexivity.
      * intros. simpl in H.
        case_eq (beq_nat (pid h) id).
        { intros. rewrite H1 in H0.
          simpl in H. rewrite H0 in H.
          inversion H. }
        { intros. apply IH. apply H. }
    + intros H1.
      simpl. rewrite H1.
      case_eq (beq_nat (pid h) id).
      * intros. rewrite H0 in H.
        simpl in H. inversion H.
        rewrite H1 in H2. discriminate.
      * intros. apply IH. apply H.
Qed.
