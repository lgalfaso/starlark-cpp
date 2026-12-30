def early(xs):
  for x in xs:
    if x == 2:
      return x
  return -1

def mutate_after(xs):
  a = [0]
  for _ in xs:
    pass
  a.append(1)
  return len(a)