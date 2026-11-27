# allua

> **Status: unfinished and incomplete.** Meant to be the rework of [VectorAndMatrixSystemLua](https://github.com/pessoa736/VectorAndMatrixSystemLua) (VMSL). Neither project was finished. Only one file of this rework ever made it to GitHub, and it does not run on its own.

## Why it exists

Both libraries were my way of **studying the math I was taking at ECT/UFRN** by implementing it:

- **VMSL**: vector and matrix algebra (1st semester);
- **allua**: linear algebra (2nd semester). Here I went past what was covered in class and built everything on **N-dimensional tensors**, so that vectors and matrices would just be tensors of order 1 and 2.

## Why so little is here

I was writing this on my phone, in Termux with Neovim. The vector and matrix files, and the `utils` module, were never committed: around that time my phone was stolen, and they were lost with it. The only file that had been pushed is `tensors.lua`.

## What's in `tensors.lua`

A tensor is a flat Lua table plus `order`, `shape` and `n_items`. Elements are stored with the **first index varying fastest**, and `NDCurrentIndexs` / `CurrentIndex1D` convert between the flat index and the N-dimensional one.

| Function | What it does |
|---|---|
| `lib:createTensor(shape, value \| fn)` | creates a tensor of any order, filled with a value or `fn(i, self)` |
| `+`, `-`, unary `-` | element-wise, with shape checks |
| `*` | element-wise product |
| `A:contraction(B, axisA, axisB)` | contracts one axis of `A` with one axis of `B` (matrix product is `A:contraction(B, 2, 1)`) |
| `A:Extern(B)` | outer (tensor) product |
| `lib:eye(n, order)` | identity: 1 where all indices are equal (`order` defaults to 2) |
| `A:generalSum()` | sum of all elements |
| `A:transpose(d1, d2)` | declared, empty |

`CheckExec.lua` is a tiny helper that runs the built-in test when you call `lua tensors.lua test:tensor`.

## Running it

As committed, it stops immediately: `module 'utils' not found`. `utils` was one of the lost files; it provided `table.copy`, `table.cut` and `table.Repeat`. With a small stand-in for those three functions, I checked that:

- `A:contraction(B, 2, 1)` on a 2×3 and a 3×2 tensor gives the correct matrix product;
- `lib:eye(3)` gives the 3×3 identity;
- `Extern` of two 2-vectors has shape 2×2.

## Known bugs

- **`*` changes the left operand.** It is implemented with `map`, which writes into `A`, so `x * y` returns `x` itself, modified.
- `transpose` is empty and returns nothing.
- `generalSum` prints every step (leftover debug `print`).
