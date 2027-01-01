-- The rule used to lift the two RTL obligations to every post-reset trace.
universe u
variable {S : Type u}

inductive AfterReset (edge : S → S → Prop) (reset : S → Prop) : S → Prop where
  | first {s t} : reset s → edge s t → AfterReset edge reset t
  | next {s t} : AfterReset edge reset s → edge s t → AfterReset edge reset t

theorem pipeline {edge : S → S → Prop} {reset inv good : S → Prop}
    (base : ∀ s t, reset s → edge s t → good t)
    (step : ∀ s t, inv s → edge s t → good s ∧ good t)
    (inc : ∀ s, good s → inv s) (s : S) (trace : AfterReset edge reset s) :
    good s := by
  induction trace with
  | first rst tick => exact base _ _ rst tick
  | next _ tick ih => exact (step _ _ (inc _ ih) tick).2

#print axioms pipeline
