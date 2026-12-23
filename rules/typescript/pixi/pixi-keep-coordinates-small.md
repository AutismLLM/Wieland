---
id: pixi-keep-coordinates-small
title: Keep what is on screen close to the origin
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 1
enforceability: judge
tags: [pixi]
applies_to:
  - "large worlds"
  - "ground plane"
  - "jitter"
  - "far away objects"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
In a large world move the content around the camera: small tiles or a ground piece that follows the camera, with positions relative to a nearby anchor.

## Why
The GPU calculates with 32-bit floats. Far from the origin, or across one huge plane, the rounding error grows to whole pixels: edges shimmer, and the ground slides against what stands on it.

## Do
```ts
import type { Mesh3D, View3D } from "@pixi/3d";

export function followCamera(ground: Mesh3D, view: View3D, tile: number): void {
  const { x, z } = view.camera.position;
  ground.position.set(Math.round(x / tile) * tile, 0, Math.round(z / tile) * tile);
}
```

## Don't
```ts
import { type Material3D, Mesh3D, PlaneGeometry, type View3D } from "@pixi/3d";

export function addGround(view: View3D, material: Material3D): void {
  const ground = new Mesh3D({ geometry: new PlaneGeometry({ width: 500_000, height: 500_000 }), material });
  ground.rotation.x = -Math.PI / 2;
  view.root.addChild(ground);
}
```
