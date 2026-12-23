---
id: pixi-owner-frees-shared-assets
title: Whoever loads a texture frees it, and nobody else
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 0
enforceability: judge
tags: [pixi]
applies_to:
  - "destroy({ children: true })"
  - "destroy(true)"
  - "Assets.unload"
  - "geometry.destroy"
  - "material.destroy"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
`destroy({ children: true })` removes a subtree; the module that loaded files or built geometry and materials gives those back itself with `Assets.unload` and their own `destroy()`. Shared pictures are counted, and the last user unloads them.

## Why
`destroy({ children: true })` leaves textures, geometry and materials on the GPU, so memory grows with every scene. `destroy(true)` goes too far the other way: it also destroys shared textures, and everyone else who shows them breaks.

## Do
```ts
import { Assets, Sprite, type Texture } from "pixi.js";

const users = new Map<string, number>();

export async function borrowSprite(url: string): Promise<{ sprite: Sprite; release: () => Promise<void> }> {
  users.set(url, (users.get(url) ?? 0) + 1);
  const sprite = new Sprite(await Assets.load<Texture>(url));
  const release = async (): Promise<void> => {
    sprite.destroy();
    const left = (users.get(url) ?? 1) - 1;
    users.set(url, left);
    if (left === 0) {
      await Assets.unload(url);
    }
  };
  return { sprite, release };
}
```

## Don't
```ts
import { Assets, Sprite, type Texture } from "pixi.js";

export async function borrowSprite(url: string): Promise<{ sprite: Sprite; release: () => void }> {
  const sprite = new Sprite(await Assets.load<Texture>(url));
  return { sprite, release: () => sprite.destroy(true) };
}
```
