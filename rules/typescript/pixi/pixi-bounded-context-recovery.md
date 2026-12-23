---
id: pixi-bounded-context-recovery
title: Recover from a lost graphics context, with a limit
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 1
enforceability: judge
tags: [pixi]
applies_to:
  - "webglcontextlost"
  - "reload"
  - "context loss"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Handle `webglcontextlost` in one place, let the page restart at most a few times, and then show a message.

## Why
A phone takes the graphics context away when memory runs short. PixiJS restores its own resources, but textures you drew yourself are empty. A reload helps once; when the page itself needs too much memory, reloading without a limit never ends.

## Do
```ts
const KEY = "context-restarts";

export function restartOnContextLoss(canvas: HTMLCanvasElement, giveUp: () => void): void {
  canvas.addEventListener("webglcontextlost", () => {
    const restarts = Number(sessionStorage.getItem(KEY) ?? "0");
    if (restarts >= 2) {
      giveUp();
      return;
    }
    sessionStorage.setItem(KEY, String(restarts + 1));
    window.location.reload();
  }, { once: true });
}
```

## Don't
```ts
export function restartOnContextLoss(canvas: HTMLCanvasElement): void {
  canvas.addEventListener("webglcontextlost", () => window.location.reload());
}
```
