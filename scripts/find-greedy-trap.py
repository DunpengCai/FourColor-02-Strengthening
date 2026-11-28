from itertools import combinations, product

n=6
edges=list(combinations(range(n),2))
cases=0
for cardinal in range(10,16):
    for selected in combinations(edges, cardinal):
        adj=[set() for i in range(n)]
        for a,b in selected:
            adj[a].add(b)
            adj[b].add(a)
        assigned=[]
        for i in range(n):
            occupied={assigned[j] for j in adj[i] if j<i}
            assigned.append(next(k for k in range(n) if k not in occupied))
        cases+=1
        if max(assigned)<4:
            continue
        witness=next((c for c in product(range(4),repeat=n) if all(c[a]!=c[b] for a,b in selected)),None)
        if witness is not None:
            print('graphs examined',cases)
            print('edges',selected)
            print('first-fit',assigned)
            print('four-color witness',witness)
            raise SystemExit(0)
raise SystemExit('no example found')
