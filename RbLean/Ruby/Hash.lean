import Lean.Data.Json

namespace RbLean.Ruby

/-- Ruby's `[]=` on an association list: replace the value in place, else append. -/
def upsert {α β} [DecidableEq α] (f : β → β → β) : List (α × β) → α → β → List (α × β)
  | [], k, v => [(k, v)]
  | (k', old) :: rest, k, v => if k' = k then (k', f old v) :: rest else (k', old) :: upsert f rest k v

theorem keys_upsert {α β} [DecidableEq α] (f : β → β → β) (l : List (α × β)) (k : α) (v : β) :
    (upsert f l k v).map (·.1) = if k ∈ l.map (·.1) then l.map (·.1) else l.map (·.1) ++ [k] := by
  induction l with
  | nil => simp [upsert]
  | cons p rest ih =>
    obtain ⟨k', old⟩ := p
    by_cases h : k' = k
    · subst h; simp [upsert]
    · simp only [upsert, h, ite_false, List.map_cons, ih, List.mem_cons, Ne.symm h, false_or]
      split <;> simp

theorem nodup_upsert {α β} [DecidableEq α] (f : β → β → β) (l : List (α × β)) (k : α) (v : β)
    (h : (l.map (·.1)).Nodup) : ((upsert f l k v).map (·.1)).Nodup := by
  rw [keys_upsert]
  split
  · exact h
  · rename_i hk
    simp only [List.nodup_append, h, List.nodup_cons, List.not_mem_nil, not_false_eq_true,
      List.nodup_nil, and_self, List.mem_singleton, true_and]
    intro a ha b hb hab
    subst hb hab
    exact hk ha

/-- `Hash#merge` with a block on association lists: each pair of `other` in turn, as `[]=`. -/
def mergeEntries {α β} [DecidableEq α] (f : α → β → β → β) : List (α × β) → List (α × β) → List (α × β)
  | acc, [] => acc
  | acc, (k, v) :: rest => mergeEntries f (upsert (f k) acc k v) rest

theorem nodup_mergeEntries {α β} [DecidableEq α] (f : α → β → β → β) (acc other : List (α × β))
    (h : (acc.map (·.1)).Nodup) : ((mergeEntries f acc other).map (·.1)).Nodup := by
  induction other generalizing acc with
  | nil => exact h
  | cons p rest ih => exact ih _ (nodup_upsert _ _ _ _ h)

/--
Ruby's `Hash`: entries in insertion order, each key once.
Keys are unique by type, so a value with duplicate keys cannot be written down.
-/
structure Hash (α : Type u) (β : Type v) where
  entries : List (α × β)
  nodup : (entries.map (·.1)).Nodup

namespace Hash

variable {α : Type u} {β : Type v} [DecidableEq α]

/-- `{}` -/
def empty : Hash α β := ⟨[], List.nodup_nil⟩

instance : EmptyCollection (Hash α β) := ⟨empty⟩

/-- `hash[key]`, with `nil` as `none`. -/
def get? (h : Hash α β) (k : α) : Option β := h.entries.lookup k

/-- `hash.key?(key)` -/
def key? (h : Hash α β) (k : α) : Bool := (h.get? k).isSome

/-- `hash.keys` -/
def keys (h : Hash α β) : List α := h.entries.map (·.1)

/-- `hash.size` -/
def size (h : Hash α β) : Nat := h.entries.length

/-- `hash[key] = value`: a new key goes last, an existing key keeps its place. -/
def insert (h : Hash α β) (k : α) (v : β) : Hash α β :=
  ⟨upsert (fun _ v => v) h.entries k v, nodup_upsert _ _ _ _ h.nodup⟩

/-- `pairs.to_h`: a later pair wins, at the place of the first. -/
def ofList (l : List (α × β)) : Hash α β := l.foldl (fun h (k, v) => h.insert k v) empty

/-- `hash.merge(other) { |key, old, new| f key old new }` -/
def mergeWith (f : α → β → β → β) (h other : Hash α β) : Hash α β :=
  ⟨mergeEntries f h.entries other.entries, nodup_mergeEntries f _ _ h.nodup⟩

/-- `hash.merge(other)` -/
def merge (h other : Hash α β) : Hash α β := mergeWith (fun _ _ v => v) h other

instance : Membership α (Hash α β) := ⟨fun h k => (h.get? k).isSome⟩

instance (k : α) (h : Hash α β) : Decidable (k ∈ h) := inferInstanceAs (Decidable ((h.get? k).isSome))

instance : GetElem? (Hash α β) α β (fun h k => k ∈ h) where
  getElem h k p := (h.get? k).get p
  getElem? h k := h.get? k

/-- Ruby's `==`: the same keys with equal values, in any order. -/
instance [BEq β] : BEq (Hash α β) where
  beq h other := h.size == other.size && h.entries.all fun (k, v) => other.get? k == some v

/-- A Ruby `Hash` with String keys reaches Lean as a JSON object. -/
instance {γ : Type} [Lean.ToJson γ] : Lean.ToJson (Hash String γ) where
  -- Not in insertion order: Lean's JSON objects sort their keys.
  toJson h := Lean.Json.mkObj (h.entries.map fun (k, v) => (k, Lean.toJson v))

instance {γ : Type} [Lean.FromJson γ] : Lean.FromJson (Hash String γ) where
  fromJson? j := do
    let pairs ← (← j.getObj?).foldlM (init := []) fun acc k v => return (k, ← Lean.fromJson? v) :: acc
    return ofList pairs.reverse

/-! ### Lemmas -/

theorem mem_iff (h : Hash α β) (k : α) : k ∈ h ↔ (h.get? k).isSome := Iff.rfl

@[simp] theorem key?_eq (h : Hash α β) (k : α) : h.key? k = decide (k ∈ h) := by
  simp [key?, mem_iff]

@[simp] theorem getElem?_eq (h : Hash α β) (k : α) : h[k]? = h.get? k := rfl

@[simp] theorem get?_empty (k : α) : (empty : Hash α β).get? k = none := rfl

theorem lookup_cons (k j : α) (v : β) (rest : List (α × β)) :
    ((k, v) :: rest).lookup j = if k = j then some v else rest.lookup j := by
  by_cases h : k = j
  · subst h; simp
  · have : (j == k) = false := by simpa using Ne.symm h
    simp [List.lookup, this, h]

theorem lookup_upsert (f : β → β → β) (l : List (α × β)) (k j : α) (v : β) :
    (upsert f l k v).lookup j = if k = j then some ((l.lookup k).elim v (f · v)) else l.lookup j := by
  induction l with
  | nil => simp [upsert, lookup_cons]
  | cons p rest ih =>
    obtain ⟨k', old⟩ := p
    by_cases hk : k' = k
    · subst hk; by_cases hj : k' = j <;> simp [upsert, lookup_cons, hj]
    · simp only [upsert, hk, ite_false, lookup_cons, ih]
      by_cases hj : k' = j <;> by_cases hkj : k = j <;> simp_all

@[simp] theorem get?_insert (h : Hash α β) (k j : α) (v : β) :
    (h.insert k v).get? j = if k = j then some v else h.get? j := by
  simp only [get?, insert, lookup_upsert]
  split
  · cases List.lookup k h.entries <;> rfl
  · rfl

/-- The value at a key after `merge` with a block, from the values on each side. -/
def combine (f : α → β → β → β) (k : α) : Option β → Option β → Option β
  | some a, some b => some (f k a b)
  | none, b => b
  | a, none => a

theorem lookup_none (l : List (α × β)) (k : α) (h : k ∉ l.map (·.1)) : l.lookup k = none := by
  induction l with
  | nil => rfl
  | cons p rest ih =>
    obtain ⟨k', v⟩ := p
    simp only [List.map_cons, List.mem_cons, not_or] at h
    simp [lookup_cons, Ne.symm h.1, ih h.2]

theorem lookup_mergeEntries (f : α → β → β → β) (acc other : List (α × β))
    (h : (other.map (·.1)).Nodup) (j : α) :
    (mergeEntries f acc other).lookup j = combine f j (acc.lookup j) (other.lookup j) := by
  induction other generalizing acc with
  | nil => simp only [mergeEntries, List.lookup]; cases acc.lookup j <;> rfl
  | cons p rest ih =>
    obtain ⟨k, v⟩ := p
    simp only [List.map_cons, List.nodup_cons] at h
    simp only [mergeEntries, ih _ h.2, lookup_upsert, lookup_cons]
    by_cases hj : k = j
    · subst hj
      rw [lookup_none rest k h.1]
      cases acc.lookup k <;> simp [combine]
    · simp [hj]

@[simp] theorem get?_mergeWith (f : α → β → β → β) (h other : Hash α β) (k : α) :
    (mergeWith f h other).get? k = combine f k (h.get? k) (other.get? k) :=
  lookup_mergeEntries f _ _ other.nodup k

@[simp] theorem get?_merge (h other : Hash α β) (k : α) :
    (h.merge other).get? k = (other.get? k).or (h.get? k) := by
  simp only [merge, get?_mergeWith]
  cases h.get? k <;> cases other.get? k <;> rfl

end Hash

end RbLean.Ruby
