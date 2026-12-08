export interface InputState {
  steer: number; // -1 (left) .. +1 (right)
  throttle: number; // 0 .. 1
  brake: number; // 0 .. 1
  handbrake: boolean;
  isTouching: boolean;
}

export class InputManager {
  private static readonly DEAD_ZONE = 0.08;

  private _keys = new Set<string>();
  private _touchSteer = 0;
  private _isTouching = false;
  private _touchId: number | null = null;
  private _touchHandbrake = false;
  private _onRestart: (() => void) | null = null;
  private _onToggleHud: (() => void) | null = null;
  private _autoThrottle = true;

  private _boundKeyDown: (e: KeyboardEvent) => void;
  private _boundKeyUp: (e: KeyboardEvent) => void;

  constructor(onRestart?: () => void) {
    this._onRestart = onRestart ?? null;
    this._boundKeyDown = this.handleKeyDown.bind(this);
    this._boundKeyUp = this.handleKeyUp.bind(this);
    window.addEventListener('keydown', this._boundKeyDown);
    window.addEventListener('keyup', this._boundKeyUp);
  }

  public setAutoThrottle(enabled: boolean): void {
    this._autoThrottle = enabled;
  }

  public getAutoThrottle(): boolean {
    return this._autoThrottle;
  }

  public setRestartCallback(cb: () => void): void {
    this._onRestart = cb;
  }

  public setToggleHudCallback(cb: (() => void) | null): void {
    this._onToggleHud = cb;
  }

  public setTouchHandbrake(active: boolean): void {
    this._touchHandbrake = active;
  }

  public handlePointerDown(clientX: number, pointerId: number): void {
    if (this._touchId === null) {
      this._touchId = pointerId;
      this._isTouching = true;
      this.updateTouchSteer(clientX);
    }
  }

  public handlePointerMove(clientX: number, pointerId: number): void {
    if (!this._isTouching || this._touchId !== pointerId) return;
    this.updateTouchSteer(clientX);
  }

  public handlePointerUp(pointerId: number): void {
    if (this._touchId === pointerId) {
      this._touchId = null;
      this._isTouching = false;
      this._touchSteer = 0;
    }
  }

  private updateTouchSteer(clientX: number): void {
    const center = window.innerWidth * 0.5;
    if (center <= 0) return;
    let relX = (clientX - center) / center;
    relX = Math.max(-1, Math.min(1, relX));
    if (Math.abs(relX) < InputManager.DEAD_ZONE) {
      relX = 0;
    }
    this._touchSteer = relX;
  }

  private handleKeyDown(e: KeyboardEvent): void {
    if (e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement) {
      return;
    }
    const code = e.code;
    if (
      code === 'ArrowLeft' ||
      code === 'ArrowRight' ||
      code === 'ArrowUp' ||
      code === 'ArrowDown' ||
      code === 'Space'
    ) {
      e.preventDefault();
    }
    if (code === 'KeyR' && !e.repeat) {
      this._onRestart?.();
    } else if (code === 'KeyG' && !e.repeat) {
      this._autoThrottle = !this._autoThrottle;
    } else if (code === 'KeyH' && !e.repeat) {
      this._onToggleHud?.();
    }
    this._keys.add(code);
  }

  private handleKeyUp(e: KeyboardEvent): void {
    this._keys.delete(e.code);
  }

  public getState(): InputState {
    const left = this._keys.has('KeyA') || this._keys.has('ArrowLeft');
    const right = this._keys.has('KeyD') || this._keys.has('ArrowRight');
    const up = this._keys.has('KeyW') || this._keys.has('ArrowUp');
    const down = this._keys.has('KeyS') || this._keys.has('ArrowDown');
    const space = this._keys.has('Space');

    let steer = 0;
    if (left && !right) steer = -1;
    else if (right && !left) steer = 1;
    else if (this._isTouching) steer = this._touchSteer;

    const throttle = this._autoThrottle ? (down ? 0 : 1) : up ? 1 : 0;
    const brake = down ? 1 : 0;
    const handbrake = space || this._touchHandbrake;

    return {
      steer,
      throttle,
      brake,
      handbrake,
      isTouching: this._isTouching,
    };
  }

  public dispose(): void {
    window.removeEventListener('keydown', this._boundKeyDown);
    window.removeEventListener('keyup', this._boundKeyUp);
  }
}
