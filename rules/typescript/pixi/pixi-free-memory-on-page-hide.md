---
id: pixi-free-memory-on-page-hide
title: Give GPU memory back when the page is left
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 1
enforceability: judge
tags: [pixi]
applies_to:
  - "pagehide"
  - "pageshow"
  - "app.destroy"
  - "iPhone"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
On `pagehide` stop the ticker, destroy the application with its resources and shrink the canvas to nothing; on a `pageshow` with `persisted`, reload.

## Why
Safari on phones can keep the memory of a page that was left. The next page then runs out and is closed without a message. A page that comes back from the back button has lost its picture, so it has to start again.

## Do
```ts
import type { Application } from "pixi.js";

export function releaseOnLeave(app: Application): void {
  window.addEventListener("pagehide", () => {
    const canvas = app.canvas;
    app.destroy({ removeView: true, releaseGlobalResources: true }, { children: true, texture: true });
    canvas.width = 0;
    canvas.height = 0;
  }, { once: true });
  window.addEventListener("pageshow", (event) => {
    if (event.persisted) {
      window.location.reload();
    }
  });
}
```

## Don't
```ts
import type { Application } from "pixi.js";

export function releaseOnLeave(app: Application): void {
  window.addEventListener("pagehide", () => app.stop());
}
```
