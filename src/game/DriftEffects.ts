import * as THREE from 'three';

const SKID_POOL_SIZE = 420;
const SMOKE_POOL_SIZE = 90;

interface SmokeParticle {
  active: boolean;
  pos: THREE.Vector3;
  vel: THREE.Vector3;
  age: number;
  maxAge: number;
  baseScale: number;
}

const _dummy = new THREE.Object3D();
const _dir = new THREE.Vector3();

export class DriftEffects {
  public readonly group = new THREE.Group();

  private _skidMesh: THREE.InstancedMesh;
  private _skidIndex = 0;
  private _prevLeftPos = new THREE.Vector3();
  private _prevRightPos = new THREE.Vector3();
  private _hasPrevSkid = false;

  private _smokeMesh: THREE.InstancedMesh;
  private _smokeParticles: SmokeParticle[] = [];
  private _smokeIndex = 0;
  private _smokeAccum = 0;

  // Procedural Web Audio engine + tire screech
  private _audioCtx: AudioContext | null = null;
  private _engineOsc: OscillatorNode | null = null;
  private _engineGain: GainNode | null = null;
  private _screechGain: GainNode | null = null;
  private _screechFilter: BiquadFilterNode | null = null;
  private _audioMuted = true;

  constructor() {
    // Skidmarks instanced quads
    const skidGeo = new THREE.PlaneGeometry(0.32, 1.0);
    skidGeo.rotateX(-Math.PI / 2);
    const skidMat = new THREE.MeshBasicMaterial({
      color: 0x09090b,
      transparent: true,
      opacity: 0.55,
      depthWrite: false,
      polygonOffset: true,
      polygonOffsetFactor: -2,
      polygonOffsetUnits: -2,
    });
    this._skidMesh = new THREE.InstancedMesh(skidGeo, skidMat, SKID_POOL_SIZE);
    this._skidMesh.frustumCulled = false;
    _dummy.scale.set(0, 0, 0);
    _dummy.updateMatrix();
    for (let i = 0; i < SKID_POOL_SIZE; i++) {
      this._skidMesh.setMatrixAt(i, _dummy.matrix);
    }
    this._skidMesh.instanceMatrix.needsUpdate = true;
    this.group.add(this._skidMesh);

    // Tire smoke instanced spheres
    const smokeGeo = new THREE.IcosahedronGeometry(0.38, 1);
    const smokeMat = new THREE.MeshStandardMaterial({
      color: 0xe2e8f0,
      roughness: 1.0,
      metalness: 0.0,
      transparent: true,
      opacity: 0.42,
      depthWrite: false,
    });
    this._smokeMesh = new THREE.InstancedMesh(smokeGeo, smokeMat, SMOKE_POOL_SIZE);
    this._smokeMesh.frustumCulled = false;
    for (let i = 0; i < SMOKE_POOL_SIZE; i++) {
      this._smokeMesh.setMatrixAt(i, _dummy.matrix);
      this._smokeParticles.push({
        active: false,
        pos: new THREE.Vector3(),
        vel: new THREE.Vector3(),
        age: 0,
        maxAge: 0.7,
        baseScale: 1,
      });
    }
    this._smokeMesh.instanceMatrix.needsUpdate = true;
    this.group.add(this._smokeMesh);
  }

  public setMuted(muted: boolean): void {
    this._audioMuted = muted;
    if (!muted) {
      this.ensureAudio();
    } else if (this._engineGain && this._screechGain && this._audioCtx) {
      this._engineGain.gain.setTargetAtTime(0, this._audioCtx.currentTime, 0.05);
      this._screechGain.gain.setTargetAtTime(0, this._audioCtx.currentTime, 0.05);
    }
  }

  public isMuted(): boolean {
    return this._audioMuted;
  }

  private ensureAudio(): void {
    if (this._audioCtx) {
      if (this._audioCtx.state === 'suspended') {
        void this._audioCtx.resume();
      }
      return;
    }
    try {
      const Ctx = window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
      if (!Ctx) return;
      const ctx = new Ctx();
      this._audioCtx = ctx;

      // Engine sawtooth + lowpass
      const engineOsc = ctx.createOscillator();
      engineOsc.type = 'sawtooth';
      engineOsc.frequency.value = 65;
      const engineFilter = ctx.createBiquadFilter();
      engineFilter.type = 'lowpass';
      engineFilter.frequency.value = 260;
      const engineGain = ctx.createGain();
      engineGain.gain.value = 0;
      engineOsc.connect(engineFilter).connect(engineGain).connect(ctx.destination);
      engineOsc.start();
      this._engineOsc = engineOsc;
      this._engineGain = engineGain;

      // Tire screech filtered white noise
      const bufferSize = ctx.sampleRate * 1.5;
      const noiseBuffer = ctx.createBuffer(1, bufferSize, ctx.sampleRate);
      const output = noiseBuffer.getChannelData(0);
      for (let i = 0; i < bufferSize; i++) {
        output[i] = Math.random() * 2 - 1;
      }
      const whiteNoise = ctx.createBufferSource();
      whiteNoise.buffer = noiseBuffer;
      whiteNoise.loop = true;

      const screechFilter = ctx.createBiquadFilter();
      screechFilter.type = 'bandpass';
      screechFilter.frequency.value = 1350;
      screechFilter.Q.value = 4.5;

      const screechGain = ctx.createGain();
      screechGain.gain.value = 0;
      whiteNoise.connect(screechFilter).connect(screechGain).connect(ctx.destination);
      whiteNoise.start();
      this._screechFilter = screechFilter;
      this._screechGain = screechGain;
    } catch {
      // Audio unavailable
    }
  }

  public update(
    delta: number,
    isDrifting: boolean,
    slipAngle: number,
    speedMs: number,
    rearLeftPos: THREE.Vector3,
    rearRightPos: THREE.Vector3
  ): void {
    const dt = Math.min(delta, 0.05);

    // 1. Skidmarks
    if (isDrifting && speedMs > 5.0) {
      if (this._hasPrevSkid) {
        this.emitSkidSegment(this._prevLeftPos, rearLeftPos);
        this.emitSkidSegment(this._prevRightPos, rearRightPos);
      }
      this._prevLeftPos.copy(rearLeftPos);
      this._prevRightPos.copy(rearRightPos);
      this._hasPrevSkid = true;
    } else {
      this._hasPrevSkid = false;
    }

    // 2. Tire smoke emission
    if (isDrifting && speedMs > 6.0) {
      this._smokeAccum += dt * (22 + Math.min(slipAngle, 45) * 0.6);
      while (this._smokeAccum >= 1) {
        this._smokeAccum -= 1;
        this.spawnSmoke(rearLeftPos, speedMs);
        this.spawnSmoke(rearRightPos, speedMs);
      }
    } else {
      this._smokeAccum = 0;
    }

    // 3. Update smoke particles
    let smokeDirty = false;
    for (let i = 0; i < SMOKE_POOL_SIZE; i++) {
      const p = this._smokeParticles[i];
      if (!p.active) continue;
      smokeDirty = true;
      p.age += dt;
      if (p.age >= p.maxAge) {
        p.active = false;
        _dummy.scale.set(0, 0, 0);
        _dummy.updateMatrix();
        this._smokeMesh.setMatrixAt(i, _dummy.matrix);
        continue;
      }
      const t = p.age / p.maxAge;
      p.pos.addScaledVector(p.vel, dt);
      const scale = p.baseScale * (0.6 + t * 2.2) * (1.0 - t * 0.35);
      _dummy.position.copy(p.pos);
      _dummy.rotation.set(t * 2.0, t * 3.0, 0);
      _dummy.scale.setScalar(Math.max(0.01, scale));
      _dummy.updateMatrix();
      this._smokeMesh.setMatrixAt(i, _dummy.matrix);
    }
    if (smokeDirty) {
      this._smokeMesh.instanceMatrix.needsUpdate = true;
    }

    // 4. Update procedural Web Audio
    if (!this._audioMuted && this._audioCtx && this._engineOsc && this._engineGain && this._screechGain) {
      const now = this._audioCtx.currentTime;
      const speedNorm = THREE.MathUtils.clamp(speedMs / 60.0, 0, 1);
      this._engineOsc.frequency.setTargetAtTime(52 + speedNorm * 130, now, 0.06);
      this._engineGain.gain.setTargetAtTime(0.03 + speedNorm * 0.04, now, 0.08);

      const slipFactor = isDrifting && speedMs > 6.0 ? THREE.MathUtils.clamp((slipAngle - 10) / 35, 0.15, 1.0) : 0;
      this._screechGain.gain.setTargetAtTime(slipFactor * 0.045, now, 0.05);
      if (this._screechFilter) {
        this._screechFilter.frequency.setTargetAtTime(1150 + slipFactor * 500, now, 0.06);
      }
    }
  }

  private emitSkidSegment(from: THREE.Vector3, to: THREE.Vector3): void {
    _dir.subVectors(to, from);
    const dist = _dir.length();
    if (dist < 0.08 || dist > 6.0) return;

    const angle = Math.atan2(_dir.x, _dir.z);
    _dummy.position.set((from.x + to.x) * 0.5, 0.018, (from.z + to.z) * 0.5);
    _dummy.rotation.set(0, angle, 0);
    _dummy.scale.set(1, 1, dist + 0.08);
    _dummy.updateMatrix();

    this._skidMesh.setMatrixAt(this._skidIndex, _dummy.matrix);
    this._skidMesh.instanceMatrix.needsUpdate = true;
    this._skidIndex = (this._skidIndex + 1) % SKID_POOL_SIZE;
  }

  private spawnSmoke(origin: THREE.Vector3, speedMs: number): void {
    const p = this._smokeParticles[this._smokeIndex];
    this._smokeIndex = (this._smokeIndex + 1) % SMOKE_POOL_SIZE;

    p.active = true;
    p.age = 0;
    p.maxAge = 0.55 + Math.random() * 0.3;
    p.baseScale = 0.45 + Math.min(speedMs / 60, 1) * 0.45;
    p.pos.set(
      origin.x + (Math.random() - 0.5) * 0.35,
      0.22 + Math.random() * 0.15,
      origin.z + (Math.random() - 0.5) * 0.35
    );
    p.vel.set(
      (Math.random() - 0.5) * 1.4,
      1.1 + Math.random() * 1.2,
      (Math.random() - 0.5) * 1.4
    );
  }

  public clearMarks(): void {
    this._hasPrevSkid = false;
    _dummy.scale.set(0, 0, 0);
    _dummy.updateMatrix();
    for (let i = 0; i < SKID_POOL_SIZE; i++) {
      this._skidMesh.setMatrixAt(i, _dummy.matrix);
    }
    this._skidMesh.instanceMatrix.needsUpdate = true;
    for (let i = 0; i < SMOKE_POOL_SIZE; i++) {
      this._smokeParticles[i].active = false;
      this._smokeMesh.setMatrixAt(i, _dummy.matrix);
    }
    this._smokeMesh.instanceMatrix.needsUpdate = true;
  }

  public dispose(): void {
    this._skidMesh.geometry.dispose();
    (this._skidMesh.material as THREE.Material).dispose();
    this._smokeMesh.geometry.dispose();
    (this._smokeMesh.material as THREE.Material).dispose();
    if (this._audioCtx) {
      void this._audioCtx.close();
      this._audioCtx = null;
    }
  }
}
