# RISC-V FPU vs Load/Store: Matrix Multiplication Performance Study

A comparative performance study on RISC-V (RV32IMFD), testing whether keeping values in FPU registers is faster than repeatedly loading/storing them from main memory, evaluated through detailed simulations using **gem5**.

---
## Objective

The project demonstrates that LOAD/STORE operations to main memory are slower than floating-point register operations executed internally in the FPU. We test this with matrix multiplication, comparing a baseline version (heavy load/store usage) against an optimised version (FPU registers used as temporary storage) across increasing matrix sizes.

---
## Simulator

We used **gem5** as our final simulation platform, since it doesn't just execute code, it simulates actual hardware behavior, including cache access time, pipeline stalls, and memory system delays. This let us measure real performance effects rather than relying on theoretical estimates.

**Other simulators considered and why we moved away from them:**
- **Ripes** — floating-point extensions not available in the chosen processor models.
- **Venus** — performance tracking wasn't accessible in the available UI version.
- **RARS** — doesn't support all RISC-V FPU instructions, and struggles with large nested loops.
- **CreatorSim** — used initially, but it lacks realistic timing for floating-point operations (no FP execution unit modeling, no FP pipeline stalls/latencies), making it unsuitable for larger workloads.

---
## Methodology

**Application program:** Matrix multiplication — given Matrix A (m × n) and Matrix B (n × p), compute result Matrix C (m × p):
C[i][j] = Σ (k=0 to n-1) A[i][k] × B[k][j]

C pseudocode used as the basis for the assembly implementations:
```c
for (i = 0; i < M; ++i) {
  for (j = 0; j < P; ++j) {
    C[i][j] = 0.0;
    for (k = 0; k < N; ++k) {
      C[i][j] += A[i][k] * B[k][j];
    }
  }
}
```

Two RISC-V assembly versions were written for each matrix size (16×16, 32×32, 64×64, 128×128):
- **Baseline** — uses repeated load/store instructions to access memory for each operation.
- **Optimised** — uses FPU registers to hold intermediate values, minimizing memory access.

Each version was run in gem5, and cycle/instruction statistics were collected from `stats.txt`.

---
## Results

**Initial test code (simple load/store vs FPU comparison):**

- Load/Store: 505 cycles
- FPU: 311 cycles

Empirical speedup: S = 505 / 311 = **1.63** → FPU is **38.6% faster** in this simplified test.

**Matrix multiplication results (gem5, RV32IMFD):**

- **16×16**   — Baseline: 64,350 cycles       | Optimised: 60,254 cycles     | Speedup: 1.067 | FPU improvement: 6.36%
- **32×32**   — Baseline: 502,958 cycles      | Optimised: 470,190 cycles    | Speedup: 1.069 | FPU improvement: 6.52%
- **64×64**   — Baseline: 3,977,550 cycles    | Optimised: 3,715,406 cycles  | Speedup: 1.070 | FPU improvement: 6.59%
- **128×128** — Baseline: 31,638,158 cycles   | Optimised: 29,541,006 cycles | Speedup: 1.071 | FPU improvement: 6.63%

**Key observation:** Both versions produce identical results, but the optimised version uses less memory, which is what drives the speed improvement. As matrix size increases, the FPU version's performance advantage grows slightly larger.

---
## Conclusion

We built and tested two versions of matrix multiplication — baseline and FPU-optimised, in RISC-V assembly, run through gem5. The optimised version consistently performed better: reducing memory accesses let the processor do more work with fewer delays. The FPU implementation becomes more efficient than the load/store approach as the matrix size increases.

---
## Applicability & Limitations

**Where this optimisation helps:**
- Large matrix multiplication (N ≥ 64, 128, ...) — reduces cache misses by reusing blocks fully before moving on.
- Systems with strong floating-point hardware (e.g. FMA support) — fusing multiply add into one instruction improves performance further.
- Programs with high value reuse — repeated calculations benefit from avoiding repeated memory loads.
- Systems with slow main memory — avoiding load/store gives a bigger relative improvement.

**Where this optimisation doesn't help:**
- Small matrices that already fit fully in cache — blocking adds overhead without real benefit.
- High loop/control overhead — integer instructions for indexing/looping don't get faster with FPU use, so they cap the overall gain.
- Non-FPU or software-FPU processors — without hardware pipelined floating point, this optimisation provides little to no benefit.
- Requires hardware-specific tuning — ideal block size depends on cache size, memory bandwidth, and vector width, so tuning isn't portable across systems.

---
## Repository Structure

\`\`\`
riscv-fpu-vs-loadstore/
├── README.md
├── Final_report.pdf          # Full project report with figures
├── baseline/                 # Load/store version — .s source + gem5 stats per matrix size
└── optimised/                # FPU-optimised version — .s source + gem5 stats per matrix size
\`\`\`               # FPU-optimised version — .s source + gem5 stats per matrix size

---
## Requirements

- gem5 (built for the RISCV ISA)
- RISC-V GNU toolchain (`riscv64-unknown-elf-gcc` / `as` / `ld`)

Verify tools:
```bash
riscv64-unknown-elf-as --version
riscv64-unknown-elf-ld --version
```

---
## How to Run

### Baseline (assemble, link, and run)
```bash
riscv64-unknown-elf-as baseline/baseline_128x128.s -o matrix_baseline.o
riscv64-unknown-elf-ld matrix_baseline.o -o matrix_baseline.elf
```

Then, from the gem5 directory:
```bash
build/RISCV/gem5.opt configs/deprecated/example/se.py \
  --cmd=/home/$USER/riscv-fpu-vs-loadstore/matrix_baseline.elf
```

Stats are saved to `m5out/stats.txt`:
```bash
cat ~/gem5/m5out/stats.txt
```

### Optimised (assemble, link, and run)
```bash
riscv64-unknown-elf-as optimised/optimised_128x128.s -o matrix_optimised.o
riscv64-unknown-elf-ld matrix_optimised.o -o matrix_optimised.elf
```

Then, from the gem5 directory:
```bash
./build/RISCV/gem5.opt \
  --outdir=/home/$USER/gem5_runs/run2 \
  configs/deprecated/example/se.py \
  --cmd=/home/$USER/riscv-fpu-vs-loadstore/matrix_optimised.elf
```

Stats are saved to a custom output directory:
```bash
cat ~/gem5_runs/run2/stats.txt
```

*(Substitute the matrix size in the filenames above — `16x16`, `32x32`, `64x64`, or `128x128` — to test other sizes.)*