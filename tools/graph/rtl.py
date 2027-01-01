"""Generate a global-stall pipeline and an independent inductive monitor."""


def emit(g, top, plan, isolate):
    stage, last, n = plan["stage"], plan["last"], plan["stages"]
    inputs = [f"input wire [{w-1}:0] {k}" for k, w in g.inputs.items()]
    rtl = ["module veyk_pipe(", "  input wire clk, rst, in_valid, out_ready,",
           *["  " + p + "," for p in inputs], "  output wire in_ready, out_valid,",
           f"  output wire [{len(g.output)-1}:0] out", ");",
           f"  reg [{n}:0] valid;",
           f"  assign out_valid = !rst && valid[{n}];",
           "  assign in_ready = !rst && (!out_valid || out_ready);",
           "  wire advance = " + (f"!valid[{n}] || out_ready;" if isolate else "in_ready;"),
           "  always @(posedge clk) begin", "    if (rst) valid <= 0;",
           "    else if (in_ready) valid <= (valid << 1) | in_valid;", "  end"]
    loads, taps = [], []
    for k in [*g.inputs, *g.order]:
        w = g.width[k]
        if k not in g.inputs:
            expr = g.expression(k, lambda d: f"{d}_s{stage[k]}")
            rtl.append(f"  wire [{w-1}:0] {k}_s{stage[k]} = {expr};")
        for s in range(0 if k in g.inputs else stage[k] + 1, last[k] + 1):
            name = f"{k}_s{s}"
            rhs = k if s == 0 else f"{k}_s{s-1}"
            rtl.append(f"  reg [{w-1}:0] {name};")
            loads.append(f"    {name} <= {rhs};")
            taps.append((k, s))
    rtl += [f"  reg [{len(g.output)-1}:0] result;",
            "  always @(posedge clk) if (advance) begin", *loads,
            "    result <= " + g.bundle(g.output, lambda k: f"{k}_s{n-1}") + ";",
            "  end", "  assign out = result;", "endmodule"]
    plan.update(isolate=isolate, register_bits=sum(g.width[k] for k, _ in taps) + len(g.output) + n + 1)

    # The reference stores raw operands, never a value calculated by the DUT.
    # Compare the last slot directly to the original XLS module.
    monitor = [f"  reg [{n}:0] occupied;",
               f"  wire accept = !rst && (out_ready || !occupied[{n}]);",
               "  always @(posedge clk) begin", "    if (rst) occupied <= 0;",
               f"    else if (accept) occupied <= {{occupied[{n-1}:0], in_valid}};", "  end"]
    for s in range(n + 1):
        for k, w in g.inputs.items():
            src = k if s == 0 else f"ref{s-1}_{k}"
            monitor += [f"  reg [{w-1}:0] ref{s}_{k};",
                        f"  always @(posedge clk) if (accept) ref{s}_{k} <= {src};"]
        if s < n:
            for k in g.order:
                expr = g.expression(k, lambda d: f"ref{s}_{d}")
                monitor.append(f"  wire [{g.width[k]-1}:0] ref{s}_{k} = {expr};")
    conns = [f".{k}(ref{n}_{k})" for k in g.inputs] + [".out(expected)"]
    monitor += [f"  wire [{len(g.output)-1}:0] expected;",
                f"  {top} gold(" + ", ".join(conns) + ");"]
    state = ["(valid == occupied)", f"(!occupied[{n}] || out == expected)"]
    state += [f"(!occupied[{s}] || {k}_s{s} == ref{s}_{k})" for k, s in taps]
    monitor += ["  (* keep *) wire invariant = " + " &&\n      ".join(state) + ";",
                "  (* keep *) wire good = invariant && (in_ready == accept) &&",
                f"      (out_valid == (!rst && occupied[{n}]));"]
    return "\n".join(rtl) + "\n", "\n".join(monitor) + "\n"
