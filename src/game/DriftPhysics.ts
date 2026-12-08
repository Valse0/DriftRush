import * as THREE from 'three';
import { InputState } from './InputManager';
import { TrackModel } from './TrackBuilder';
import { DriftScoring } from './DriftScoring';
import { sampleGripCurve, VehicleHandling } from './types';

export interface VehicleTelemetry {
  speedMs: number;
  slipAngle: number; // unsigned degrees
  signedSlipAngle: number; // signed degrees
  steerAngle: number; // degrees
  steerInput: number;
  handbrakeActive: boolean;
  isDrifting: boolean;
  bodyRoll: number; // radians
  bodyPitch: number; // radians
  wheelSpin: number; // accumulated wheel rotation radians
  rearLeftPos: THREE.Vector3;
  rearRightPos: THREE.Vector3;
  crashedRecently: boolean;
  lapCount: number;
  lapTime: number;
  bestLapTime: number | null;
  lastLapTime: number | null;
}

export class DriftPhysics {
  public position = new THREE.Vector3();
  public velocity = new THREE.Vector3();
  public yaw = -Math.PI / 2;
  public yawRate = 0;

  private _handling: VehicleHandling;
  private _currentSteerAngle = 0;
  private _slipAngle = 0;
  private _signedSlipAngle = 0;
  private _wasInDrift = false;
  private _driftAssistFactor = 0;
  private _bodyRoll = 0;
  private _bodyPitch = 0;
  private _wheelSpin = 0;
  private _crashFlashTimer = 0;
  private _collisionCooldown = 0;

  // Lap tracking
  private _lapCount = 0;
  private _lapTime = 0;
  private _bestLapTime: number | null = null;
  private _lastLapTime: number | null = null;
  private _passedHalfway = false;
  private _lastProgress = 0;

  private static readonly DRIFT_ENTER_ANGLE = 25.0;
  private static readonly DRIFT_EXIT_ANGLE = 15.0;
  private static readonly CAR_HALF_WIDTH = 1.05;

  constructor(handling: VehicleHandling, track: TrackModel) {
    this._handling = handling;
    this.reset(track);
  }

  public setHandling(handling: VehicleHandling): void {
    this._handling = handling;
  }

  public reset(track: TrackModel): void {
    const spawn = track.getSpawnTransform();
    this.position.copy(spawn.position);
    this.yaw = spawn.yaw;
    this.velocity.set(0, 0, 0);
    this.yawRate = 0;
    this._currentSteerAngle = 0;
    this._slipAngle = 0;
    this._signedSlipAngle = 0;
    this._wasInDrift = false;
    this._driftAssistFactor = 0;
    this._bodyRoll = 0;
    this._bodyPitch = 0;
    this._wheelSpin = 0;
    this._crashFlashTimer = 0;
    this._collisionCooldown = 0;
    this._lapCount = 0;
    this._lapTime = 0;
    this._passedHalfway = false;
    this._lastProgress = 0;
  }

  public step(
    delta: number,
    nowSec: number,
    input: InputState,
    track: TrackModel,
    scoring: DriftScoring
  ): { telemetry: VehicleTelemetry; crashIntensity: number } {
    const dt = Math.min(delta, 0.05);
    const h = this._handling;

    if (this._crashFlashTimer > 0) this._crashFlashTimer = Math.max(0, this._crashFlashTimer - dt);
    if (this._collisionCooldown > 0) this._collisionCooldown = Math.max(0, this._collisionCooldown - dt);

    this._lapTime += dt;

    // 1. Steering interpolation (matches DriftController.gd)
    const targetSteerAngle = input.steer * h.steeringLock;
    const steerWeight = Math.min((h.steeringSpeed / Math.max(h.steeringLock, 1)) * dt * 2.5, 1.0);
    this._currentSteerAngle = THREE.MathUtils.lerp(this._currentSteerAngle, targetSteerAngle, steerWeight);
    const steerNorm = this._currentSteerAngle / Math.max(h.steeringLock, 1);

    // 2. Local basis vectors (forward = -Z rotated by yaw, right = +X rotated by yaw)
    const sinY = Math.sin(this.yaw);
    const cosY = Math.cos(this.yaw);
    const forward = new THREE.Vector3(-sinY, 0, -cosY);
    const right = new THREE.Vector3(cosY, 0, -sinY);

    const speed = this.velocity.length();
    const forwardSpeed = this.velocity.dot(forward);
    const lateralSpeed = this.velocity.dot(right);

    // 3. Slip angle calculation (matches DriftController.gd)
    if (speed < 1.0) {
      this._slipAngle = 0;
      this._signedSlipAngle = 0;
    } else {
      const vNorm = this.velocity.clone().divideScalar(speed);
      const dot = THREE.MathUtils.clamp(forward.dot(vNorm), -1, 1);
      let angleDeg = THREE.MathUtils.radToDeg(Math.acos(dot));
      if (lateralSpeed > 0) angleDeg = -angleDeg;
      this._signedSlipAngle = angleDeg;
      this._slipAngle = Math.abs(angleDeg);
    }

    // 4. Grip & progressive drift hysteresis (matches DriftController.gd)
    const gripMult = sampleGripCurve(h.gripCurve, speed);
    let inDriftRange = false;
    let canInitiate = false;
    if (this._wasInDrift) {
      inDriftRange = this._slipAngle >= DriftPhysics.DRIFT_EXIT_ANGLE;
      canInitiate = true;
    } else {
      inDriftRange = this._slipAngle >= DriftPhysics.DRIFT_ENTER_ANGLE;
      canInitiate = this._slipAngle >= h.driftInitiationAngle;
    }
    this._wasInDrift = inDriftRange;

    let targetAssist = 0;
    if (input.handbrake) {
      targetAssist = 1.0;
    } else if (inDriftRange && speed >= 2.0) {
      targetAssist = 0.72;
    } else if (canInitiate && input.steer !== 0 && speed >= 2.0) {
      targetAssist = 0.36;
    }
    const assistStep = dt * 5.0;
    if (this._driftAssistFactor < targetAssist) {
      this._driftAssistFactor = Math.min(targetAssist, this._driftAssistFactor + assistStep);
    } else if (this._driftAssistFactor > targetAssist) {
      this._driftAssistFactor = Math.max(targetAssist, this._driftAssistFactor - assistStep);
    }

    let rearGrip = h.rearGripMultiplier;
    if (input.handbrake) {
      rearGrip *= 0.2;
    } else {
      rearGrip *= THREE.MathUtils.lerp(1.0, 0.45, this._driftAssistFactor);
    }

    // 5. Throttle & aerodynamic drag (acceleration curve)
    const speedRatio = speed / Math.max(h.maxSpeed, 1);
    const torqueMult = Math.max(0, 1.0 - speedRatio);
    const downforce = speed * speed * h.downforceCoefficient;
    const downforceMult = 1.0 + downforce * 0.001;

    let forwardAccel = 0;
    if (input.throttle > 0) {
      forwardAccel += (input.throttle * h.engineForce * torqueMult * downforceMult * 3.8) / h.mass;
    }
    if (input.brake > 0) {
      if (forwardSpeed > 1.0) {
        forwardAccel -= (input.brake * h.brakeForce * 2.2) / h.mass;
      } else {
        // Gentle reverse if stopped
        forwardAccel -= (input.brake * h.engineForce * 0.6) / h.mass;
      }
    }
    if (input.handbrake && speed > 4.0) {
      forwardAccel -= (h.brakeForce * 0.35) / h.mass;
    }

    // Rolling resistance + aero drag
    const dragAccel = (h.dragCoefficient * speed * speed * 0.015 + 0.6) * Math.sign(forwardSpeed);
    let nextForwardSpeed = forwardSpeed + (forwardAccel - (Math.abs(forwardSpeed) > 0.2 ? dragAccel : 0)) * dt;
    nextForwardSpeed = THREE.MathUtils.clamp(nextForwardSpeed, -12, h.maxSpeed);

    // 6. Angular yaw dynamics & arcade drift lateral slip
    // Turn rate increases with speed up to a sweet spot, and sharpens when drifting/handbraking
    const speedTurnFactor = THREE.MathUtils.clamp(speed / 10.0, 0.0, 1.0);
    const driftTurnBoost = input.handbrake ? 1.45 : inDriftRange ? 1.25 : 1.0;
    const baseTurnRate = 2.05 * driftTurnBoost;
    const targetYawRate = -steerNorm * baseTurnRate * speedTurnFactor * (nextForwardSpeed >= -0.5 ? 1 : -1);

    // Blend yawRate smoothly for controllable counter-steer
    const yawResponsiveness = input.handbrake ? 9.0 : inDriftRange ? 6.5 : 10.0;
    this.yawRate = THREE.MathUtils.lerp(this.yawRate, targetYawRate, Math.min(1, yawResponsiveness * dt));
    this.yaw += this.yawRate * dt;

    // Recompute new forward & right after yaw update
    const newSin = Math.sin(this.yaw);
    const newCos = Math.cos(this.yaw);
    const newForward = new THREE.Vector3(-newSin, 0, -newCos);
    const newRight = new THREE.Vector3(newCos, 0, -newSin);

    // Lateral velocity response:
    // Because the car rotated by yawRate * dt, the existing world velocity now has a lateral component!
    // Lateral tire grip damps lateralSpeed; low rearGrip / low gripMult lets the tail slide smoothly!
    const currentVelAfterYaw = this.velocity.clone();
    let newLateral = currentVelAfterYaw.dot(newRight);
    const lateralDamping =
      (input.handbrake ? 1.3 : inDriftRange ? 2.1 : h.driftRecoveryRate * 1.65) *
      (0.45 + 0.55 * gripMult) *
      rearGrip;

    newLateral *= Math.exp(-lateralDamping * dt);

    // Recombine velocity
    this.velocity.copy(newForward).multiplyScalar(nextForwardSpeed).addScaledVector(newRight, newLateral);

    // Integrate position
    this.position.addScaledVector(this.velocity, dt);
    this.position.y = 0;

    // 7. Track boundary containment & collision penalty
    let crashIntensity = 0;
    const closest = track.getClosestPoint(this.position);
    const maxOffset = track.config.trackWidth * 0.5 - DriftPhysics.CAR_HALF_WIDTH;

    if (Math.abs(closest.signedOffset) > maxOffset) {
      const sign = Math.sign(closest.signedOffset);
      // Push car smoothly back inside barrier
      this.position.copy(closest.point).addScaledVector(closest.normal, sign * maxOffset);

      // Compute impact speed into the wall
      const outwardVel = this.velocity.dot(closest.normal) * sign;
      if (outwardVel > 0) {
        // Reflect/damp outward velocity component
        this.velocity.addScaledVector(closest.normal, -sign * outwardVel * 1.25);
        this.velocity.multiplyScalar(0.82);

        if (outwardVel > 5.5 && this._collisionCooldown <= 0) {
          crashIntensity = THREE.MathUtils.clamp(outwardVel / 22.0, 0.18, 0.65);
          this._crashFlashTimer = 0.45;
          this._collisionCooldown = 0.6;
          scoring.onCollision(true, nowSec);
        }
      }
    }

    // 8. Lap progress tracking
    if (closest.progress > 0.4 && closest.progress < 0.65) {
      this._passedHalfway = true;
    }
    if (this._passedHalfway && this._lastProgress > 0.85 && closest.progress < 0.15) {
      this._passedHalfway = false;
      this._lapCount += 1;
      this._lastLapTime = this._lapTime;
      if (this._bestLapTime === null || this._lapTime < this._bestLapTime) {
        this._bestLapTime = this._lapTime;
      }
      this._lapTime = 0;
    }
    this._lastProgress = closest.progress;

    // 9. Update DriftScoring
    const finalSpeed = this.velocity.length();
    scoring.onVehicleSlipAngle(this._slipAngle, finalSpeed, dt, nowSec);

    // 10. Visual suspension roll, pitch, and wheel spin
    const targetRoll = -steerNorm * THREE.MathUtils.clamp(finalSpeed / h.maxSpeed, 0, 1) * 0.065;
    this._bodyRoll = THREE.MathUtils.lerp(this._bodyRoll, targetRoll, Math.min(1, dt * 8));
    const targetPitch = (forwardAccel / 25.0) * 0.035;
    this._bodyPitch = THREE.MathUtils.lerp(this._bodyPitch, targetPitch, Math.min(1, dt * 6));
    this._wheelSpin += (nextForwardSpeed / 0.35) * dt;

    // Rear wheel world positions for skidmarks & smoke
    const rearCenter = this.position.clone().addScaledVector(newForward, -1.3);
    const rearLeftPos = rearCenter.clone().addScaledVector(newRight, -0.82);
    const rearRightPos = rearCenter.clone().addScaledVector(newRight, 0.82);

    return {
      crashIntensity,
      telemetry: {
        speedMs: finalSpeed,
        slipAngle: this._slipAngle,
        signedSlipAngle: this._signedSlipAngle,
        steerAngle: this._currentSteerAngle,
        steerInput: input.steer,
        handbrakeActive: input.handbrake,
        isDrifting: inDriftRange || (input.handbrake && finalSpeed > 6),
        bodyRoll: this._bodyRoll,
        bodyPitch: this._bodyPitch,
        wheelSpin: this._wheelSpin,
        rearLeftPos,
        rearRightPos,
        crashedRecently: this._crashFlashTimer > 0,
        lapCount: this._lapCount,
        lapTime: this._lapTime,
        bestLapTime: this._bestLapTime,
        lastLapTime: this._lastLapTime,
        },
    };
  }
}
