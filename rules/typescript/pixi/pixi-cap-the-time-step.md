---
id: pixi-cap-the-time-step
title: Limit the time step after a pause
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 2
enforceability: check
tags: [pixi]
applies_to:
  - "ticker.elapsedMS"
  - "ticker.deltaMS"
  - "minFPS"
detect:
  oxlint: [wieland-pixi/cap-time-step]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Advance animation and movement with `ticker.deltaMS`, or limit `elapsedMS` yourself with `Math.min`; use the raw `elapsedMS` only to measure.

## Why
`elapsedMS` is the real time since the last frame. After the tab was in the background that is the whole pause, so everything jumps at once and fast objects pass through walls. `deltaMS` stops at 100 ms by default (`minFPS`).

## Do
```ts
import type { Container, Ticker } from "pixi.js";

export function slide(node: Container, ticker: Ticker, speed: number): void {
  ticker.add(() => {
    node.x += speed * (ticker.deltaMS / 1000);
  });
}
```

## Don't
```ts
import type { Container, Ticker } from "pixi.js";

export function slide(node: Container, ticker: Ticker, speed: number): void {
  ticker.add(() => {
    node.x += speed * (ticker.elapsedMS / 1000);
  });
}
```
