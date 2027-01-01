"""Schedule live unsigned Yosys cells, including arbitrary slice/concat edges."""
import re

OPS = {"$add": "+", "$sub": "-", "$mul": "*", "$and": "&", "$or": "|",
       "$xor": "^", "$not": "~", "$shl": "<<", "$shr": ">>"}


def require(value, message):
    if not value:
        raise ValueError(message)


class Graph:
    def __init__(self, mod, signed_mul=False):
        self.signed = set()
        self.inputs, self.source, self.cells, self.width = {}, {}, {}, {}
        self.parents, self.order, self.cost = {}, [], {}

        def bind(key, bits):
            require(1 <= len(bits) <= 64, "expected 1..64 bits")
            self.width[key] = len(bits)
            for i, bit in enumerate(bits):
                require(type(bit) is int and bit not in self.source, "invalid driver")
                self.source[bit] = key, i

        for name, port in mod["ports"].items():
            if name == "out":
                require(port["direction"] == "output", "bad result")
                self.output = port["bits"]
            else:
                require(re.fullmatch(r"v[0-7]", name) and port["direction"] == "input", "bad input")
                self.inputs[name] = len(port["bits"])
                bind(name, port["bits"])
        require(self.inputs and "out" in mod["ports"] and 1 <= len(self.output) <= 64, "bad interface")
        for i, cell in enumerate(mod["cells"].values()):
            key = f"n{i}"
            op, wires = cell["type"], cell["connections"]
            require(op in OPS, "unsupported cell " + op)
            signs = {k for k, v in cell["parameters"].items() if k.endswith("_SIGNED") and int(v, 2)}
            if signs:
                require(signed_mul and op == "$mul" and signs == {"A_SIGNED", "B_SIGNED"},
                        "signed operand")
                self.signed.add(key)
            bind(key, wires["Y"])
            self.cells[key] = op, [wires[p] for p in ("A", "B") if p in wires]
            # Relative logic depth, not an estimate in ns.
            level = self.width[key].bit_length()
            self.cost[key] = (level * 2 + 2 if op == "$mul" else
                              level if op in ("$add", "$sub", "$shl", "$shr") else 1)

        def drivers(bits):
            for b in bits:
                if b not in ("0", "1"):
                    require(b in self.source, "unknown bit")
                    yield self.source[b][0]

        active = set()

        def visit(key):
            if key in self.inputs or key in self.parents:
                return
            require(key not in active, "cycle")
            active.add(key)
            deps = sorted({d for operand in self.cells[key][1] for d in drivers(operand)})
            for dep in deps:
                visit(dep)
            active.remove(key)
            self.parents[key] = deps
            self.order.append(key)

        self.sinks = sorted(set(drivers(self.output)))
        for k in self.sinks:
            visit(k)

    def schedule(self, limit, weighted=True, late=False):
        """Minimize worst stage cost for an upper bound on arithmetic stages."""
        require(1 <= limit <= 16, "expected 1..16 stages")
        cost = {k: self.cost[k] if weighted else 1 for k in self.order}

        def place(cap):
            stage, depth = dict.fromkeys(self.inputs, 0), dict.fromkeys(self.inputs, 0)
            for k in self.order:
                deps = self.parents[k]
                s = max((stage[d] for d in deps), default=0)
                path = max((depth[d] for d in deps if stage[d] == s), default=0)
                if path + cost[k] > cap:
                    s, path = s + 1, 0
                stage[k], depth[k] = s, path + cost[k]
            return stage

        lo, hi = max(cost.values(), default=0), sum(cost.values())
        while lo < hi:
            mid = (lo + hi) // 2
            if max(place(mid).values()) < limit:
                hi = mid
            else:
                lo = mid + 1
        stage = place(lo)
        count = max(stage.values()) + 1
        if late:
            # Repack from the sink. Inputs stay in the first register bank.
            end, depth = {}, {}
            for k in reversed(self.order):
                s, path = end.get(k, count - 1), depth.get(k, 0)
                if path + cost[k] > lo:
                    s, path = s - 1, 0
                require(s >= 0, "invalid reverse schedule")
                stage[k] = s
                for d in self.parents[k]:
                    if s < end.get(d, count):
                        end[d], depth[d] = s, 0
                    if s == end[d]:
                        depth[d] = max(depth[d], path + cost[k])
        last = dict(stage)
        for d in self.sinks:
            last[d] = count - 1
        for k in self.order:
            for d in self.parents[k]:
                require(stage[d] <= stage[k], "negative delay")
                last[d] = max(last[d], stage[k])
        return dict(limit=limit, weighted=weighted, late=late, stages=count, latency=count + 1,
                    ii=1, cost=cost, peak=lo, stage=stage, last=last)

    def expression(self, key, lookup):
        op, args = self.cells[key]
        terms = [self.bundle(a, lookup) for a in args]
        if key in self.signed:
            terms = [f"$signed({a})" for a in terms]
        return (OPS[op] + terms[0] if len(terms) == 1 else f"{terms[0]} {OPS[op]} {terms[1]}")

    def bundle(self, bits, lookup):
        # A Yosys bus is LSB first. Fold adjacent wires into part selects.
        parts, i = [], 0
        while i < len(bits):
            b = bits[i]
            i += 1
            if b in ("0", "1"):
                parts.append("1'b" + b)
                continue
            k, first = self.source[b]
            end = first
            while i < len(bits) and self.source.get(bits[i]) == (k, end + 1):
                i += 1
                end += 1
            parts.append(f"{lookup(k)}[{end}:{first}]")
        return "{" + ", ".join(reversed(parts)) + "}"
