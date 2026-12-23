---
id: pixi-keep-view-root
title: Clear a level container, never view.root
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: deny
tier: 3
enforceability: gate
tags: [pixi]
applies_to:
  - "view.root.removeChildren()"
  - "view.root.visible = false"
detect:
  oxlint: [wieland-pixi/view-root]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Put level content under its own `Container3D` and clear or hide that one; `view.root` stays filled and visible.

## Why
The camera of a `View3D` is a child of `view.root`. Emptying or hiding the root takes the camera out of the scene, and the next frame with a mesh in it throws.

## Do
```ts
import { Container3D, type View3D } from "@pixi/3d";

export function createLevel(view: View3D): { clear: () => void; level: Container3D } {
  const level = new Container3D();
  view.root.addChild(level);
  return { level, clear: () => level.removeChildren() };
}
```

## Don't
```ts
import type { View3D } from "@pixi/3d";

export function clearLevel(view: View3D): void {
  view.root.removeChildren();
}
```
