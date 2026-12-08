# ifx `-O3 -ipo`: wrong code and an internal compiler error

Two failures of the Intel Fortran compiler `ifx` that need interprocedural optimization at `-O3`.
`./run.sh` builds and checks both; its exit status is the number of reproducers that still fail.

## Environment

- `ifx (IFX) 2025.3.0 20251010`
- Red Hat Enterprise Linux 8.4, kernel 4.18.0-305.57.1.el8_4.x86_64, GNU ld 2.30
- Compiled and run on an AMD EPYC 7502. The wrong code also reproduces on an Intel Xeon Gold 6248R (binaries
  compiled on the AMD host): `-O3 -ipo`, `-O3 -ipo -xCORE-AVX512` and the `-ax` flags of the table below print a
  wrong sum for `n = 4` and segfault for `n = 4096`; `-O3` alone is correct. The internal compiler error was not
  tried on an Intel host.

The version tables were also reproduced in Docker on an AMD Ryzen 5 5500, where ifx 2026.2.1 was added.
`docker/matrix.sh` reruns them; `docker/matrix.sh 2026.2.1` runs a single compiler.

## 1. Wrong code: a store lands at the transposed subscripts (`transposed_store.f90`)

```fortran
allocate (x(n, 2))
do i = 1, n
    x(i, :) = 1
end do
y = 1          ! integer :: y(2)
print *, sum(x(:, 1)), sum(x(:, 2)), n, y(1)
```

```sh
ifx -O3 -ipo transposed_store.f90 -o store
./store 4
./store 4096
```

Expected: both column sums equal `n`.

Actual:

- `./store 4` exits 0 and prints a wrong second sum, for example `4  959721318  4  1`. The value changes from build
  to build. `n = 8` and `n = 64` fail the same way.
- `./store 4096` ends with `forrtl: severe (174): SIGSEGV, segmentation fault occurred`. `n = 256` does too.

In the disassembly of the `-O3 -ipo` binary, the loop for `x(i, :) = 1` and the loops for both sums address
element `(i, j)` as `(i-1)*S + (j-1)*4` bytes, where `S = 4n` is the byte stride of the **second** dimension: the two
subscripts are used transposed. The allocation itself is unchanged, so for `i > 2` these accesses lie outside the
array. That explains the output for `n = 4`: the first sum reads back what was just written there, and the
`print` runtime, called between the two sums, overwrites that memory before the second one.

### Compiler versions (`-O3 -ipo`, `n = 4` and `n = 4096`, each run twice)

| compiler | result |
|---|---|
| ifx 2023.1.0 20230320 | correct |
| ifx 2024.0.2 20231213 | correct |
| ifx 2024.2.0 20240602 | **fails** |
| ifx 2025.2.1 20250806 | **fails** |
| ifx 2025.3.0 20251010 | **fails** |
| ifx 2026.2.1 20261118 | **fails** (`n = 4096`; `n = 4` prints correct sums, see below) |
| gfortran 10.2.0, 13.2.0, 15.2.0 with `-O3 -flto` | correct |

All of them are correct with `-O3` and no IPO.

With 2026.2.1, `./store 4` happens to print the right sums, but the code is still wrong: `n = 8` and `64` print a wrong
second sum, `n = 256` and `4096` segfault, and the disassembly still uses the transposed subscripts. The flag and
source-change results below are the same with 2026.2.1, apart from that `n = 4` case.

### Flags (ifx 2025.3.0)

| flags | result |
|---|---|
| `-O0`, `-O2`, `-O3`, `-O3 -xHost` | correct |
| `-O0 -ipo`, `-O1 -ipo`, `-O2 -ipo` | correct |
| `-O3 -ipo` | **fails** |
| `-O3 -flto` | **fails** |
| `-O3 -ipo` plus any one of `-g`, `-fp-model precise`, `-align array64byte`, `-march=core-avx2`, `-no-vec`, `-unroll0`, `-heap-arrays` | **fails** |
| `-O3 -ipo -march=core-avx2 -axICELAKE-SERVER,SAPPHIRERAPIDS,SKYLAKE-AVX512,cascadelake -qopt-zmm-usage=high` | **fails** |
| `-O3 -ipo -qopt-mem-layout-trans=0` | **fails** |
| `-O3 -ipo -qopt-mem-layout-trans=1` (also `=2`, `=3`, `=4`) | correct |
| `-O3 -ipo -check all` | correct |

### Source changes

Still fails: `real` instead of `integer` for `x`.

Each of these makes it correct:

- `do j = 1, 2; x(i, j) = 1; end do` in place of `x(i, :) = 1`
- the two loops swapped, `j` outside
- `x(i, 1) = 1; x(i, 2) = 1` in place of `x(i, :) = 1`
- `x = 1` in place of the loop
- removing `y = 1`, moving it before the loop, or declaring `y(1)`
- a non-allocatable `x(n, 2)`

## 2. Internal compiler error (`ipo_ice.f90`)

```sh
ifx -O3 -c ipo_ice.f90        # compiles
ifx -O3 -ipo -c ipo_ice.f90   # fails
```

```text
error #5633: **Internal compiler error: segmentation violation signal raised** Please report this error along with
the circumstances in which it occurred in a Software Problem Report.
```

| compiler | `-O3 -ipo -c` (each run twice) |
|---|---|
| ifx 2023.1.0, 2024.0.2, 2024.2.0 | compiles |
| ifx 2025.2.1, 2025.3.0, 2026.2.1 | **internal compiler error** |

With 2025.3.0 and 2026.2.1, `-O2 -ipo` compiles.

The file was reduced automatically from a larger program, and it is not meant to be run. The statement that
brings the error out is `write (*, *) shape(x), shape(k)`, ahead of a loop of the form `k(ii, :) = ...` like the one
in the first reproducer. We have not established that the two failures share a cause.
