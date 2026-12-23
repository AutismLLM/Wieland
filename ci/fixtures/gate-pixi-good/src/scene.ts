import { Material3D, Mesh3D, View3D, Container3D } from "@pixi/3d";
import { Application, BitmapText, Container, Graphics, Point, Shader, Sprite, Text, Texture } from "pixi.js";

export async function start(): Promise<void> {
  const app = new Application();
  await app.init({ resolution: Math.min(window.devicePixelRatio, 2), preference: ["webgl"] });
  app.ticker.remove(app.render, app);
  document.body.appendChild(app.canvas);

  const panel = new Graphics().rect(0, 0, 40, 20).fill(0xff0000);
  const button = new Container();
  button.addChild(new Sprite(Texture.WHITE), new Text({ text: "Play" }));
  button.eventMode = "static";
  button.on("pointertap", () => undefined);
  app.stage.addChild(panel, button);

  const view = new View3D();
  const level = new Container3D();
  view.root.addChild(level);
  level.addChild(new Mesh3D({ material: new Material3D({ alpha: 0.4, alphaMode: "blend" }) }));
  level.removeChildren();

  const next = new Point();
  const label = new BitmapText({ text: "" });
  app.ticker.add((ticker) => {
    next.set(1, 2);
    panel.x += Math.min(ticker.elapsedMS, 100) * next.x;
    label.text = String(ticker.deltaMS);
    app.render();
  });
}

export function createWave(vertex: string, fragment: string): Shader {
  return Shader.from({ gl: { vertex, fragment } });
}
