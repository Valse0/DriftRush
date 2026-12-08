import * as THREE from 'three';
import { CameraSettings, DEFAULT_CAMERA_SETTINGS } from './types';

const _desiredPos = new THREE.Vector3();
const _offset = new THREE.Vector3();
const _forward = new THREE.Vector3();
const _lookTarget = new THREE.Vector3();
const _lookAhead = new THREE.Vector3();
const _velDir = new THREE.Vector3();
const _targetQuat = new THREE.Quaternion();
const _lookMat = new THREE.Matrix4();
const _up = new THREE.Vector3(0, 1, 0);
const _shakeVec = new THREE.Vector3();

export class CameraController {
  public readonly camera: THREE.PerspectiveCamera;
  public settings: CameraSettings;

  private _shakeIntensity = 0;
  private _shakeDecay = 15.0;
  private _currentHeight = 5.5;
  private _initialized = false;

  constructor(aspect: number, settings: CameraSettings = DEFAULT_CAMERA_SETTINGS) {
    this.settings = settings;
    this.camera = new THREE.PerspectiveCamera(settings.fov, aspect, 0.2, 1200);
    this._currentHeight = settings.followHeight;
  }

  public addShake(intensity = this.settings.shakeIntensity, decay = this.settings.shakeDecay): void {
    this._shakeIntensity = Math.max(this._shakeIntensity, intensity);
    this._shakeDecay = decay;
  }

  public snapTo(targetPos: THREE.Vector3, targetYaw: number): void {
    const s = this.settings;
    _offset.set(s.followOffsetSide, s.followHeight, s.followDistance);
    _offset.applyAxisAngle(_up, targetYaw);
    this.camera.position.copy(targetPos).add(_offset);
    this._currentHeight = s.followHeight;

    _forward.set(-Math.sin(targetYaw), 0, -Math.cos(targetYaw));
    _lookTarget.copy(targetPos).addScaledVector(_forward, s.lookAheadDistance);
    _lookTarget.y += 1.5;
    this.camera.lookAt(_lookTarget);
    this.camera.fov = s.fov;
    this.camera.updateProjectionMatrix();
    this._initialized = true;
  }

  public update(
    delta: number,
    targetPos: THREE.Vector3,
    targetYaw: number,
    targetVelocity: THREE.Vector3,
    speedMs: number
  ): void {
    if (!this._initialized) {
      this.snapTo(targetPos, targetYaw);
      return;
    }

    const dt = Math.min(delta, 0.05);
    const s = this.settings;

    // Shake decay
    if (this._shakeIntensity > 0.005) {
      _shakeVec.set(
        (Math.random() * 2 - 1) * this._shakeIntensity,
        (Math.random() * 2 - 1) * this._shakeIntensity * 0.6,
        (Math.random() * 2 - 1) * this._shakeIntensity
      );
      this._shakeIntensity = Math.max(0, this._shakeIntensity - this._shakeDecay * dt);
    } else {
      _shakeVec.set(0, 0, 0);
      this._shakeIntensity = 0;
    }

    // Offset rotated by car yaw (+Z is behind car)
    _offset.set(s.followOffsetSide, 0, s.followDistance);
    _offset.applyAxisAngle(_up, targetYaw);
    this._currentHeight = THREE.MathUtils.damp(this._currentHeight, s.followHeight, s.heightDamping, dt);

    _desiredPos.copy(targetPos).add(_offset);
    _desiredPos.y = targetPos.y + this._currentHeight;
    _desiredPos.add(_shakeVec);

    // Smooth position damping
    const posAlpha = 1 - Math.exp(-s.positionDamping * dt);
    this.camera.position.lerp(_desiredPos, posAlpha);

    // Look-at with drift velocity look-ahead
    _forward.set(-Math.sin(targetYaw), 0, -Math.cos(targetYaw));
    _lookAhead.copy(_forward).multiplyScalar(s.lookAheadDistance);

    if (speedMs > 1.0) {
      _velDir.copy(targetVelocity).divideScalar(speedMs);
      const crossY = _forward.z * _velDir.x - _forward.x * _velDir.z;
      const dot = THREE.MathUtils.clamp(_forward.dot(_velDir), -1, 1);
      const maxRad = THREE.MathUtils.degToRad(s.lookAheadMaxAngle);
      const signedAngle = THREE.MathUtils.clamp(Math.atan2(crossY, dot), -maxRad, maxRad);
      _lookAhead.applyAxisAngle(_up, -signedAngle * 0.35);
    }

    _lookTarget.copy(targetPos).add(_lookAhead);
    _lookTarget.y += 1.5;

    _lookMat.lookAt(this.camera.position, _lookTarget, _up);
    _targetQuat.setFromRotationMatrix(_lookMat);
    const rotAlpha = 1 - Math.exp(-s.rotationDamping * dt);
    this.camera.quaternion.slerp(_targetQuat, rotAlpha);

    // Speed-responsive FOV
    const targetFov = s.fov + (speedMs / 60.0) * s.fov * s.fovSpeedFactor;
    const nextFov = THREE.MathUtils.damp(this.camera.fov, targetFov, 5.0, dt);
    if (Math.abs(nextFov - this.camera.fov) > 0.02) {
      this.camera.fov = nextFov;
      this.camera.updateProjectionMatrix();
    }
  }

  public resize(aspect: number): void {
    this.camera.aspect = aspect;
    this.camera.updateProjectionMatrix();
  }
}
