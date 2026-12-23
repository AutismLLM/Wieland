---
id: pixi-reuse-objects-in-the-loop
title: Create vectors and matrices once and reuse them every frame
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 2
enforceability: check
tags: [pixi]
applies_to:
  - "new Point"
  - "new Matrix"
  - "new Vector3"
  - "ticker.add"
  - "onRender"
detect:
  oxlint: [wieland-pixi/frame-allocation]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Allocate points, matrices, vectors, colours and display objects outside the frame loop and write into them with `set` or `copyFrom`.

## Why
At 60 frames a second every `new` in the loop becomes garbage. The collector then pauses in the middle of a frame, which shows as stutter, first on phones.

## Do
```ts
import { type Mesh3D, Vector3 } from "@pixi/3d";
import type { Ticker } from "pixi.js";

export function drift(mesh: Mesh3D, ticker: Ticker): void {
  const next = new Vector3();
  ticker.add(() => {
    next.set(Math.sin(ticker.lastTime / 1000), 0, 0);
    mesh.position.copyFrom(next);
  });
}
```

## Don't
```ts
import { type Mesh3D, Vector3 } from "@pixi/3d";
import type { Ticker } from "pixi.js";

export function drift(mesh: Mesh3D, ticker: Ticker): void {
  ticker.add(() => {
    const next = new Vector3(Math.sin(ticker.lastTime / 1000), 0, 0);
    mesh.position.copyFrom(next);
  });
}
```

## Notes
The detector looks at functions passed to `ticker.add` or `onRender` in the same file, and only at what runs on every frame: code behind an `if` is left out. An `update()` method called from another file is not seen.
