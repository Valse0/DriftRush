import { DEFAULT_SCORING_CONFIG, DriftScoringConfig, DriftState } from './types';

const BEST_SCORE_STORAGE_KEY = 'driftrush_best_score';

export class DriftScoring {
  public config: DriftScoringConfig;

  private _state: DriftState = DriftState.IDLE;
  private _currentScore = 0;
  private _comboCount = 0;
  private _driftAccumulator = 0;
  private _lastDriftEndTime = 0;
  private _maxAngleThisDrift = 0;
  private _bestScore = 0;

  constructor(config: DriftScoringConfig = DEFAULT_SCORING_CONFIG) {
    this.config = config;
    try {
      const saved = localStorage.getItem(BEST_SCORE_STORAGE_KEY);
      if (saved) {
        const parsed = parseInt(saved, 10);
        if (!Number.isNaN(parsed)) this._bestScore = parsed;
      }
    } catch {
      // Ignore storage access failures
    }
  }

  public getState(): DriftState {
    return this._state;
  }

  public getScore(): number {
    return this._currentScore;
  }

  public getPendingScore(): number {
    return Math.floor(this._driftAccumulator);
  }

  public getBestScore(): number {
    return this._bestScore;
  }

  public getCombo(): number {
    return this._comboCount;
  }

  public getComboMultiplier(): number {
    const mult =
      this.config.comboMultiplierBase +
      this._comboCount * this.config.comboMultiplierIncrement;
    return Math.min(mult, this.config.maxComboMultiplier);
  }

  public onVehicleSlipAngle(angleDeg: number, speedMs: number, delta: number, nowSec: number): void {
    const absAngle = Math.abs(angleDeg);

    // Expire combo if combo_window elapsed while idle
    if (
      this._state === DriftState.IDLE &&
      this._comboCount > 0 &&
      this._lastDriftEndTime > 0 &&
      nowSec - this._lastDriftEndTime > this.config.comboWindow
    ) {
      this._resetCombo();
    }

    switch (this._state) {
      case DriftState.IDLE:
        if (this.canStartDrift(absAngle, speedMs)) {
          this.transitionToInitiating(absAngle);
        }
        break;

      case DriftState.INITIATING:
        if (this.canSustainDrift(absAngle, speedMs)) {
          this.transitionToDrifting(absAngle);
        } else if (!this.canStartDrift(absAngle, speedMs)) {
          this.transitionToIdle(nowSec);
        }
        break;

      case DriftState.DRIFTING:
        if (this.canSustainDrift(absAngle, speedMs)) {
          this.updateDriftScoring(absAngle, speedMs, delta);
        } else {
          this.transitionToRecovering();
        }
        break;

      case DriftState.RECOVERING:
        if (this.canSustainDrift(absAngle, speedMs)) {
          this.transitionToDrifting(absAngle);
        } else {
          this.transitionToIdle(nowSec);
        }
        break;
    }
  }

  private canStartDrift(angle: number, speed: number): boolean {
    return angle >= this.config.minDriftAngle && speed >= this.config.minSpeedForDrift;
  }

  private canSustainDrift(angle: number, speed: number): boolean {
    return (
      angle >= this.config.minDriftAngle &&
      angle <= this.config.maxDriftAngle &&
      speed >= this.config.minSpeedForDrift * 0.5
    );
  }

  private transitionToInitiating(angle: number): void {
    this._state = DriftState.INITIATING;
    this._maxAngleThisDrift = angle;
    this._driftAccumulator = 0;
  }

  private transitionToDrifting(angle: number): void {
    if (this._state !== DriftState.DRIFTING) {
      this._state = DriftState.DRIFTING;
      this._comboCount += 1;
    }
    this._maxAngleThisDrift = Math.max(this._maxAngleThisDrift, angle);
  }

  private transitionToRecovering(): void {
    this._state = DriftState.RECOVERING;
  }

  private transitionToIdle(nowSec: number): void {
    if (this._state === DriftState.DRIFTING || this._state === DriftState.RECOVERING) {
      this.finalizeDriftScore();
      this._lastDriftEndTime = nowSec;
    }
    this._state = DriftState.IDLE;
    this._maxAngleThisDrift = 0;
  }

  private updateDriftScoring(angle: number, speed: number, delta: number): void {
    // Angle score: 35 deg ideal
    const angleRatio = Math.max(0, Math.min(1, 1.0 - Math.abs(angle - 35.0) / 35.0));
    const angleScore = angleRatio * this.config.angleScoreWeight;

    // Speed score: idealSpeed = 20 m/s
    const speedRatio = Math.max(
      0,
      Math.min(1, 1.0 - Math.abs(speed - this.config.idealSpeed) / this.config.idealSpeed)
    );
    const speedScore = speedRatio * this.config.speedScoreWeight;

    // Duration score normalized to 60Hz equivalent per second
    const durationScore = this.config.durationScoreWeight * (1.0 / 60.0);

    const baseScore = angleScore + speedScore + durationScore;
    const multiplier = this.getComboMultiplier();
    const frameScale = delta * 60.0;
    const framePoints = baseScore * 100.0 * multiplier * frameScale;

    this._driftAccumulator += framePoints;

    if (this._driftAccumulator >= 100) {
      const points = Math.floor(this._driftAccumulator);
      this._currentScore += points;
      this._driftAccumulator -= points;
      this.persistBestScore();
    }
  }

  private finalizeDriftScore(): void {
    if (this._driftAccumulator >= 1.0) {
      const points = Math.floor(this._driftAccumulator);
      this._currentScore += points;
      this._driftAccumulator = 0;
      this.persistBestScore();
    }
  }

  private persistBestScore(): void {
    if (this._currentScore > this._bestScore) {
      this._bestScore = this._currentScore;
      try {
        localStorage.setItem(BEST_SCORE_STORAGE_KEY, String(this._bestScore));
      } catch {
        // Ignore storage access failures
      }
    }
  }

  public onCollision(major: boolean, nowSec: number): void {
    if (major && this.config.collisionPenaltyCombo) {
      this._resetCombo();
      this._driftAccumulator = 0;
      this.transitionToIdle(nowSec);
    } else if (major) {
      this.transitionToIdle(nowSec);
    }
  }

  public onTrackExit(nowSec: number): void {
    if (this.config.trackExitPenaltyCombo) {
      this._resetCombo();
      this._driftAccumulator = 0;
    }
    this.transitionToIdle(nowSec);
  }

  private _resetCombo(): void {
    this._comboCount = 0;
  }

  public resetAll(): void {
    this._currentScore = 0;
    this._comboCount = 0;
    this._driftAccumulator = 0;
    this._state = DriftState.IDLE;
    this._maxAngleThisDrift = 0;
    this._lastDriftEndTime = 0;
  }
}
