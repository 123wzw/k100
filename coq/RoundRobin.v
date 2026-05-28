Require Import Coq.Lists.List.
Require Import Coq.Arith.Arith.
Require Import Coq.Arith.EqNat.
Require Import Coq.omega.Omega.
Require Import Coq.Logic.Classical.

Require Import ProcessModel.

Import ListNotations.

Record SchedulerState : Type := mkSchedState {
  procs : ProcessList;
  current : nat;
  max_procs : nat
}.

Definition get_next_ready_idx (procs : ProcessList) (start : nat) : option nat :=
  let len := length procs in
  let fix find_from (n : nat) : option nat :=
    match n with
    | 0 => None
    | S n' =>
        let idx := (start + len - n) mod len in
        match nth_error procs idx with
        | Some p =>
            if is_schedulable p
            then Some idx
            else find_from n'
        | None => find_from n'
        end
    end
  in find_from len.

Fixpoint nth_mod {A : Type} (l : list A) (n : nat) (default : A) : A :=
  match l with
  | [] => default
  | h :: t =>
      match n with
      | 0 => h
      | S n' => nth_mod t n' default
      end
  end.

Definition round_robin_step (s : SchedulerState) : SchedulerState :=
  let procs_list := procs s in
  let curr_idx := current s in
  match nth_error procs_list curr_idx with
  | Some curr_p =>
      let new_p :=
        match remaining_time curr_p with
        | 0 =>
            let reset_p := update_remaining_time curr_p (time_slice curr_p) in
            update_process_state reset_p Ready
        | S t' =>
            let dec_p := update_remaining_time curr_p t' in
            inc_cpu_time dec_p
        end
      in
      let new_procs := replace_process procs_list new_p in
      match remaining_time new_p with
      | 0 =>
          match get_next_ready_idx new_procs (curr_idx + 1) with
          | Some next_idx =>
              match nth_error new_procs next_idx with
              | Some next_p =>
                  let run_p := update_process_state next_p Running in
                  let final_procs := replace_process new_procs run_p in
                  mkSchedState final_procs next_idx (max_procs s)
              | None => mkSchedState new_procs curr_idx (max_procs s)
              end
          | None => mkSchedState new_procs curr_idx (max_procs s)
          end
      | _ => mkSchedState new_procs curr_idx (max_procs s)
      end
  | None => s
  end.

Fixpoint run_scheduler (n : nat) (s : SchedulerState) : SchedulerState :=
  match n with
  | 0 => s
  | S n' => run_scheduler n' (round_robin_step s)
  end.

Definition no_starvation (s : SchedulerState) (pid : nat) (k : nat) : Prop :=
  exists n : nat, n <= k * length (procs s) /\
  match find_by_pid (procs (run_scheduler n s)) pid with
  | Some p => eq_state (state p) Running = true
  | None => False
  end.

Definition fair_scheduling (s : SchedulerState) : Prop :=
  forall p, In p (procs s) ->
  is_schedulable p = true ->
  exists k : nat, no_starvation s (pid p) k.

Theorem get_next_ready_correct :
  forall procs start idx,
    nth_error procs idx = Some (mkProcess 1 Ready 5 5 0) ->
    get_next_ready_idx procs start = Some idx \/
    exists idx', idx' < length procs /\
    match nth_error procs idx' with
    | Some p => is_schedulable p = true
    | None => False
    end.
Proof.
  intros procs start idx H.
  destruct (length procs) eqn: Hlen.
  - inversion H.
  - left.
    admit.
Admitted.

Theorem round_robin_preserves_count :
  forall s, count_ready (procs s) = count_ready (procs (round_robin_step s)).
Proof.
  intros s.
  unfold round_robin_step.
  destruct (nth_error (procs s) (current s)) eqn: Hcurr.
  - destruct p.
    destruct remaining_time0.
    + admit.
    + admit.
  - reflexivity.
Admitted.

Theorem no_starvation_theorem :
  forall s p,
    In p (procs s) ->
    is_schedulable p = true ->
    count_ready (procs s) > 0 ->
    exists n : nat, n <= length (procs s) * time_slice p /\
    match find_by_pid (procs (run_scheduler n s)) (pid p) with
    | Some p' => eq_state (state p') Running = true
    | None => False
    end.
Proof.
  intros s p Hin Hsched Hready.
  induction (length (procs s)).
  - inversion Hin.
  - exists ((S n) * time_slice p).
    split.
    + omega.
    + admit.
Admitted.

Definition fairness_property (s : SchedulerState) : Prop :=
  forall p1 p2,
    In p1 (procs s) ->
    In p2 (procs s) ->
    is_schedulable p1 = true ->
    is_schedulable p2 = true ->
    forall n : nat,
      let s' := run_scheduler n s in
      match find_by_pid (procs s') (pid p1), find_by_pid (procs s') (pid p2) with
      | Some p1', Some p2' =>
          cpu_time p1' <= cpu_time p2' + time_slice p1 \/
          cpu_time p2' <= cpu_time p1' + time_slice p2
      | _, _ => True
      end.

Theorem round_robin_is_fair :
  forall s, fairness_property s.
Proof.
  intros s p1 p2 H1 H2 HS1 HS2 n.
  induction n.
  - simpl.
    destruct (find_by_pid (procs s) (pid p1)).
    + destruct (find_by_pid (procs s) (pid p2)).
      * left. omega.
      * trivial.
    + trivial.
  - simpl in *.
    admit.
Admitted.

Theorem time_slice_bounded :
  forall s n p,
    In p (procs s) ->
    let s' := run_scheduler n s in
    match find_by_pid (procs s') (pid p) with
    | Some p' => remaining_time p' <= time_slice p
    | None => True
    end.
Proof.
  intros s n p H.
  induction n.
  - simpl.
    destruct (find_by_pid (procs s) (pid p)).
    + simpl. omega.
    + trivial.
  - simpl in *.
    admit.
Admitted.

Theorem cpu_time_monotonic :
  forall s n p,
    In p (procs s) ->
    let s1 := run_scheduler n s in
    let s2 := run_scheduler (S n) s in
    match find_by_pid (procs s1) (pid p), find_by_pid (procs s2) (pid p) with
    | Some p1, Some p2 => cpu_time p2 >= cpu_time p1
    | _, _ => True
    end.
Proof.
  intros s n p H.
  induction n.
  - simpl.
    destruct (find_by_pid (procs s) (pid p)).
    + destruct (find_by_pid (procs (round_robin_step s)) (pid p)).
      * admit.
      * trivial.
    + trivial.
  - simpl in *.
    admit.
Admitted.

Theorem context_switch_correctness :
  forall s,
    let s' := round_robin_step s in
    current s' <> current s ->
    match nth_error (procs s) (current s),
          nth_error (procs s') (current s') with
    | Some old_p, Some new_p =>
        eq_state (state old_p) Ready = true /\
        eq_state (state new_p) Running = true
    | _, _ => True
    end.
Proof.
  intros s.
  unfold round_robin_step.
  destruct (nth_error (procs s) (current s)) eqn: Hcurr.
  - destruct p.
    destruct remaining_time0.
    + admit.
    + simpl. intros. discriminate.
  - intros. discriminate.
Admitted.
