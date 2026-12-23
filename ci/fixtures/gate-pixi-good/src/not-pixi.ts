class Application {
  readonly width: number;

  constructor(options: { width: number }) {
    this.width = options.width;
  }
}

class Graphics {
  readonly fills: number[] = [];

  beginFill(color: number): this {
    this.fills.push(color);
    return this;
  }
}

export const app = new Application({ width: 800 });
export const filled = new Graphics().beginFill(0xff0000).fills;
export const settings = { resolution: window.devicePixelRatio };
