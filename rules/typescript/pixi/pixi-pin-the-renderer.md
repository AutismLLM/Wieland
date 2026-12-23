---
id: pixi-pin-the-renderer
title: Pin the renderer when a shader exists for WebGL only
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 2
enforceability: check
tags: [pixi]
applies_to:
  - "preference"
  - "Shader.from({ gl })"
  - "gpuProgram"
  - "WebGPU"
detect:
  oxlint: [wieland-pixi/pin-renderer]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
A shader or filter without a WebGPU part needs `preference: ["webgl"]`, as a list; otherwise write both parts.

## Why
PixiJS tries WebGL first and falls back to WebGPU. The string `preference: "webgl"` only sets the order and keeps the fallback; the list allows nothing else. On the fallback, a shader without a `gpu` part draws nothing.

## Do
```ts
import { type Application, Shader } from "pixi.js";

export async function start(app: Application, vertex: string, fragment: string): Promise<Shader> {
  await app.init({ preference: ["webgl"] });
  return Shader.from({ gl: { vertex, fragment } });
}
```

## Don't
```ts
import { type Application, Shader } from "pixi.js";

export async function start(app: Application, vertex: string, fragment: string): Promise<Shader> {
  await app.init({ preference: "webgl" });
  return Shader.from({ gl: { vertex, fragment } });
}
```

## Notes
The detector needs `init` and the shader in one file. A list also means: where WebGL is missing, `init` fails. Show a message then.
