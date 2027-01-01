-- Global stall pipeline. History counts only advancing edges after reset.
universe u
variable {α : Type u}

structure Pipe (α : Type u) where
  live : Nat → Bool
  data : Nat → α

structure Input (α : Type u) where
  reset : Bool
  ready : Bool
  valid : Bool
  data : α

def advance (last : Nat) (s : Pipe α) (i : Input α) : Bool :=
  !i.reset && (!s.live last || i.ready)

def step (last : Nat) (isolate : Bool) (s : Pipe α) (i : Input α) : Pipe α :=
  let en := advance last s i
  let load := if isolate then !s.live last || i.ready else en
  ⟨fun k => if i.reset then false else if en then
    match k with
    | 0 => i.valid
    | n+1 => s.live n
    else s.live k,
   fun k => if load then
    match k with
    | 0 => i.data
    | n+1 => s.data n
    else s.data k⟩

def slot (s : Pipe α) (k : Nat) : Option α :=
  if s.live k then some (s.data k) else none

def output (last : Nat) (s : Pipe α) (i : Input α) : Option α :=
  if i.reset then none else slot s last

-- Reference history is newest first. A bubble consumes a slot.
def record (last : Nat) (s : Pipe α) (i : Input α)
    (h : List (Option α)) : List (Option α) :=
  if i.reset then [] else if advance last s i then
    (if i.valid then some i.data else none) :: h
  else h

def aligned (last : Nat) (s : Pipe α) (h : List (Option α)) : Prop :=
  ∀ k, k ≤ last → slot s k = h[k]?.join

theorem keep (last : Nat) (iso : Bool) (s : Pipe α) (i : Input α)
    (h : List (Option α)) (a : aligned last s h) :
    aligned last (step last iso s i) (record last s i h) := by
  intro k hk
  cases hr : i.reset
  · cases hd : s.live last <;> cases hb : i.ready <;> cases k <;>
      simp [step, slot, record, advance, hr, hd, hb] <;>
      first | exact a _ (by omega) | simp_all [aligned, slot]
  · simp [step, slot, record, hr]

def run (last : Nat) (iso : Bool) (init : Pipe α) :
    List (Input α) → Pipe α × List (Option α)
  | [] => (init, [])
  | i :: is =>
    let (s, h) := run last iso init is
    (step last iso s i, record last s i h)

theorem timing (last : Nat) (iso : Bool) (init : Pipe α)
    (empty : ∀ k, init.live k = false) (events : List (Input α)) :
    aligned last (run last iso init events).1 (run last iso init events).2 := by
  induction events with
  | nil => simp [run, aligned, slot, empty]
  | cons i is ih => exact keep last iso _ i _ ih

theorem stall (last : Nat) (iso : Bool) (s : Pipe α) (i : Input α)
    (r : i.reset = false) (v : s.live last = true) (blocked : i.ready = false) :
    step last iso s i = s := by
  simp [step, advance, r, v, blocked]

theorem flush (last : Nat) (iso : Bool) (s : Pipe α) (i : Input α)
    (r : i.reset = true) :
    output last s i = none ∧ aligned last (step last iso s i) [] := by
  simp [output, aligned, slot, step, r]

#print axioms timing
#print axioms stall
#print axioms flush

-- Track a particular accepted transaction through advances and stalls.
inductive Flight (last : Nat) (iso : Bool) (x : α) : Pipe α → Nat → Prop where
  | accept {s : Pipe α} {i : Input α} :
      advance last s i = true → i.valid = true → i.data = x →
      Flight last iso x (step last iso s i) 0
  | shift {s : Pipe α} {i : Input α} {k : Nat} :
      Flight last iso x s k → k < last → advance last s i = true →
      Flight last iso x (step last iso s i) (k+1)
  | hold {s : Pipe α} {i : Input α} {k : Nat} :
      Flight last iso x s k → i.reset = false → advance last s i = false →
      Flight last iso x (step last iso s i) k

theorem latency {last : Nat} {iso : Bool} {s : Pipe α} {x : α} {k : Nat}
    (f : Flight last iso x s k) : slot s k = some x := by
  induction f with
  | @accept s i en valid data =>
    simp [advance] at en
    simp [slot, step, advance, en.1, en.2, valid, data]
  | @shift s i k _ _ en ih =>
    have hr : i.reset = false := by simp [advance] at en; exact en.1
    have load : (!s.live last || i.ready) = true := by simpa [advance, hr] using en
    simpa [slot, step, hr, en, load] using ih
  | @hold s i k _ hr en ih =>
    have hv : s.live last = true := by simp [advance, hr] at en; exact en.1
    have hb : i.ready = false := by simp [advance, hr] at en; exact en.2
    rw [stall last iso s i hr hv hb]
    exact ih

theorem delivery {last : Nat} {iso : Bool} {s : Pipe α} {x : α}
    (i : Input α) (f : Flight last iso x s last) (hr : i.reset = false) :
    output last s i = some x := by
  simp [output, hr, latency f]

#print axioms delivery
