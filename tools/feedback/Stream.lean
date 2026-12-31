-- Relate a split pipeline to a transaction history of the same latency.
-- No assumptions about reset, bubbles or the duration of stalls.
structure Cycle (α : Type) where
  reset : Bool
  ready : Bool
  input : Option α

structure Slots (α β γ : Type) where
  first : Option α
  middle : Option β
  last : Option γ

variable {α β γ : Type}

def step (f : α → β) (g : β → γ) (s : Slots α β γ) (c : Cycle α) : Slots α β γ :=
  if c.reset then ⟨none, none, none⟩
  else if s.last.isSome && !c.ready then s
  else ⟨c.input, s.first.map f, s.middle.map g⟩

def model (f : α → β) (g : β → γ) (s : Slots α α α) : Slots α β γ :=
  ⟨s.first, s.middle.map f, s.last.map (g ∘ f)⟩

theorem commute (f : α → β) (g : β → γ) (s : Slots α α α) (c : Cycle α) :
    step f g (model f g s) c = model f g (step id id s c) := by
  rcases s with ⟨x, y, z⟩
  rcases c with ⟨r, a, i⟩
  cases r <;> cases a <;> cases z <;> cases y <;> cases x <;> rfl

theorem stream (f : α → β) (g : β → γ) (s : Slots α α α) (events : List (Cycle α)) :
    events.foldl (step f g) (model f g s) = model f g (events.foldl (step id id) s) := by
  induction events generalizing s with
  | nil => rfl
  | cons c rest ih =>
    rw [List.foldl_cons, List.foldl_cons, commute, ih]

#print axioms stream
