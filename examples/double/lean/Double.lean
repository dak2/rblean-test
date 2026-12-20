def double (n : Nat) : Nat := 2 * n

theorem double_even (n : Nat) : double n % 2 = 0 := by
  unfold double; omega

/-- The property a Ruby implementation must satisfy: `m` is the double of `n`. -/
def isDouble (n m : Nat) : Bool := m == double n
