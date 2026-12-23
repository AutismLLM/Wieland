---
id: pixi-alpha-needs-alpha-mode
title: Set alphaMode when a 3D material has an alpha
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: deny
tier: 3
enforceability: gate
tags: [pixi]
applies_to:
  - "new Material3D({ alpha })"
  - "new FlatMaterial({ alpha })"
  - "alphaMode"
detect:
  oxlint: [wieland-pixi/alpha-mode]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
A 3D material with `alpha` also sets `alphaMode`: `"blend"` for see-through surfaces, `"mask"` for cut-outs.

## Why
`alphaMode` defaults to `"opaque"`, which ignores `alpha` and the transparency of the texture. The glass is drawn solid, and transparent pixels come out black, without any message.

## Do
```ts
import { Material3D } from "@pixi/3d";

export function createGlass(): Material3D {
  return new Material3D({ baseColor: 0x88ddff, alpha: 0.35, alphaMode: "blend" });
}
```

## Don't
```ts
import { Material3D } from "@pixi/3d";

export function createGlass(): Material3D {
  return new Material3D({ baseColor: 0x88ddff, alpha: 0.35 });
}
```
