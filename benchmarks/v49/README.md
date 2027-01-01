# V4.9 inputs and replay

[Offline replay](replay.py) checks the six proof inputs, reconstructs the image trace and all RC views, repeats selection and recomputes the CPU statistics. Pass `--prove` inside the graph image to rerun Lean and Yosys. See the [evidence](../reference/v49-linux-aarch64/README.md) and [Docker guide](../../docker/README.md).

## Image provenance

[camera.png](camera.png) is the 512 by 512 grayscale photograph by Lav Varshney distributed under CC0 by [scikit-image 0.22.0](https://github.com/scikit-image/scikit-image/blob/v0.22.0/skimage/data/camera.png). See the [dataset description and attribution](https://github.com/scikit-image/scikit-image/blob/v0.22.0/skimage/data/_fetchers.py). The loader checks the SHA-256 digest before decoding. The derived trace samples a 16 by 16 grid of Sobel X outputs, six nonzero taps per output.

## Training runtime

Compile [edges.c](edges.c) as C and link it once with a single instrumented translation unit. Set `VEYK_EDGE_OUT` to a new file before each training process. The exit hook writes a module hash followed by tab-separated caller, callee, site ordinal and execution count. Train with a normal exit and no running worker threads. Keep the same paths, native toolchain, optimization flags and instrumentation PGO file when consuming the counts. The [build driver](../v45/software.py) runs training twice and checks both output and exact counts.
