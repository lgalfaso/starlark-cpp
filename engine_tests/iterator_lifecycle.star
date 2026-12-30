# Iterators must be ended so list/dict/set are mutable again. Success is observed via
# mutating operations; during an active for-loop the same operations must fail.

def _mutate_after_return_in_list_loop():
  xs = [1, 2, 3]

  def early():
    for x in xs:
      if x == 2:
        return x
    return -1

  assert_eq(early(), 2)
  xs.append(4)
  assert_eq(xs, [1, 2, 3, 4])

def _mutate_after_normal_list_loop():
  xs = [10, 20]
  for _ in xs:
    pass
  xs.append(30)
  assert_eq(xs, [10, 20, 30])

def _mutate_after_break_in_list_loop():
  xs = [1, 2, 3]
  for x in xs:
    if x == 2:
      break
  xs.append(9)
  assert_eq(xs, [1, 2, 3, 9])

def _mutate_after_continue_in_list_loop():
  xs = [1, 2, 3]
  for x in xs:
    if x == 2:
      continue
  xs.append(4)
  assert_eq(xs, [1, 2, 3, 4])

def _mutate_after_return_in_nested_list_loops():
  def nested():
    for _ in [1]:
      for x in [2, 3]:
        if x == 3:
          return x
    return 0

  assert_eq(nested(), 3)
  tail = [0]
  tail.append(1)
  assert_eq(tail, [0, 1])

def _mutate_after_callee_return_while_caller_loop_finished():
  def callee():
    for x in [1]:
      return x

  outer = [7]
  for _ in [1]:
    callee()
  outer.append(8)
  assert_eq(outer, [7, 8])

def _mutate_dict_after_return_in_loop():
  d = {1: "a", 2: "b"}

  def pick():
    for k in d:
      if k == 2:
        return k
    return 0

  assert_eq(pick(), 2)
  d[3] = "c"
  assert_eq(len(d), 3)

def _mutate_dict_after_for_loop():
  d = {1: "x"}
  for k in d:
    pass
  d[2] = "y"
  assert_eq(len(d), 2)

def _mutate_set_after_return_in_loop():
  s = set([1, 2])

  def grab():
    for x in s:
      return x

  _ = grab()
  s.add(3)
  assert_eq(len(s), 3)

def _mutate_set_after_break():
  s = set([1, 2, 3])
  for x in s:
    if x == 2:
      break
  s.add(9)
  assert_eq(len(s), 4)

def _still_immutable_during_active_list_loop():
  assert_fail("""
def fail_append_in_loop():
  xs = [1, 2, 3]
  for x in xs:
    xs.append(0)
    break
fail_append_in_loop()
""")

def _still_immutable_during_active_dict_loop():
  assert_fail("""
def fail_assign_in_loop():
  d = {1: "a"}
  for k in d:
    d[2] = "b"
    break
fail_assign_in_loop()
""")

def _still_immutable_during_active_set_loop():
  assert_fail("""
def fail_add_in_loop():
  s = set([1, 2])
  for x in s:
    s.add(3)
    break
fail_add_in_loop()
""")

_mutate_after_return_in_list_loop()
_mutate_after_normal_list_loop()
_mutate_after_break_in_list_loop()
_mutate_after_continue_in_list_loop()
_mutate_after_return_in_nested_list_loops()
_mutate_after_callee_return_while_caller_loop_finished()
_mutate_dict_after_return_in_loop()
_mutate_dict_after_for_loop()
_mutate_set_after_return_in_loop()
_mutate_set_after_break()
_still_immutable_during_active_list_loop()
_still_immutable_during_active_dict_loop()
_still_immutable_during_active_set_loop()