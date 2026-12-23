---
id: pixi-public-api-only
title: Stay on the public API, above all inside shaders
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 1
enforceability: judge
tags: [pixi]
applies_to:
  - "underscore members"
  - "shader bits"
  - "extraBits"
  - "engine uniforms"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Use what the package exports and documents. When a shader has to use a name from inside the engine, keep it in one file, pin the exact package version and test it at every update.

## Why
Names inside the engine, such as members with an underscore or the engine's own texture and uniform names in shader code, change without notice. A beta like `@pixi/3d` renames them in small updates, and a shader that no longer compiles draws nothing.

## Do
```ts
import type { Texture } from "pixi.js";

export function useNearestFilter(texture: Texture): void {
  texture.source.scaleMode = "nearest";
}
```

## Don't
```ts
import type { Texture } from "pixi.js";

export function useNearestFilter(texture: Texture): void {
  const inner = texture as unknown as { _source: { _style: { _scaleMode: string } } };
  inner._source._style._scaleMode = "nearest";
}
```
