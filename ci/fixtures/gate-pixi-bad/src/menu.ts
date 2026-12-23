import { Container, Graphics, Sprite, Texture } from "pixi.js";

export function addMenu(parent: Container): void {
  const first = new Sprite(Texture.WHITE);
  first.eventMode = "static";
  first.on("pointertap", () => undefined);
  const second = new Sprite(Texture.WHITE);
  second.on("pointertap", () => undefined);
  parent.addChild(first, second);
}

export class Gauge {
  private readonly bar = new Graphics();

  constructor(parent: Container) {
    parent.addChild(this.bar);
  }

  show(width: number): void {
    this.bar.clear();
    this.bar.drawRect(0, 0, width, 8);
  }
}
