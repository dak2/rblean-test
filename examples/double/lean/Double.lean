def double (n : Nat) : Nat := 2 * n

theorem double_even (n : Nat) : double n % 2 = 0 := by
  unfold double; omega
