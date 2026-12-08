export enum GameMode {
  DRIFT_SCORE = 'DRIFT_SCORE',
  TIME_TRIAL = 'TIME_TRIAL',
  FREE_DRIVE = 'FREE_DRIVE',
}

export enum DriftState {
  IDLE = 0,
  INITIATING = 1,
  DRIFTING = 2,
  RECOVERING = 3,
}

export interface GripPoint {
  speed: number;
  grip: number;
}

export interface VehicleHandling {
  mass: number;
  engineForce: number;
  brakeForce: number;
  maxSpeed: number;
  dragCoefficient: number;
  downforceCoefficient: number;
  gripCurve: GripPoint[];
  driftInitiationAngle: number;
  driftSustainMinAngle: number;
  driftSustainMaxAngle: number;
  driftRecoveryRate: number;
  frontGripMultiplier: number;
  rearGripMultiplier: number;
  steeringLock: number;
  steeringSpeed: number;
  suspensionTravel: number;
  suspensionStiffness: number;
}

export interface VehiclePreset {
  id: string;
  name: string;
  tagline: string;
  modelUrl: string;
  accentColor: string;
  handling: VehicleHandling;
}

export interface CameraSettings {
  followDistance: number;
  followHeight: number;
  followOffsetSide: number;
  positionDamping: number;
  rotationDamping: number;
  heightDamping: number;
  lookAheadDistance: number;
  lookAheadDamping: number;
  lookAheadMaxAngle: number;
  fov: number;
  fovSpeedFactor: number;
  shakeIntensity: number;
  shakeDecay: number;
}

export interface DriftScoringConfig {
  minDriftAngle: number;
  maxDriftAngle: number;
  minSpeedForDrift: number;
  idealSpeed: number;
  speedScoreWeight: number;
  angleScoreWeight: number;
  durationScoreWeight: number;
  comboWindow: number;
  comboMultiplierBase: number;
  comboMultiplierIncrement: number;
  maxComboMultiplier: number;
  collisionPenaltyCombo: boolean;
  trackExitPenaltyCombo: boolean;
}

export interface TelemetrySnapshot {
  speedMs: number;
  speedKmh: number;
  slipAngle: number;
  signedSlipAngle: number;
  steerAngle: number;
  steerInput: number;
  handbrakeActive: boolean;
  autoThrottle: boolean;
  driftState: DriftState;
  score: number;
  pendingScore: number;
  bestScore: number;
  combo: number;
  comboMultiplier: number;
  lapCount: number;
  lapTime: number;
  bestLapTime: number | null;
  lastLapTime: number | null;
  mode: GameMode;
  vehicleId: string;
  crashedRecently: boolean;
}

export const DEFAULT_GRIP_CURVE: GripPoint[] = [
  { speed: 0, grip: 1.0 },
  { speed: 10, grip: 1.0 },
  { speed: 20, grip: 0.85 },
  { speed: 30, grip: 0.65 },
  { speed: 40, grip: 0.45 },
  { speed: 50, grip: 0.3 },
  { speed: 60, grip: 0.2 },
];

export const VEHICLE_PRESETS: VehiclePreset[] = [
  {
    id: 'sport',
    name: 'Sport GT',
    tagline: 'Balanced Drift Spec',
    modelUrl: '/models/vehicles/Sport Car_39.glb',
    accentColor: '#ef4444',
    handling: {
      mass: 1200,
      engineForce: 4500,
      brakeForce: 6000,
      maxSpeed: 60,
      dragCoefficient: 0.32,
      downforceCoefficient: 0.15,
      gripCurve: DEFAULT_GRIP_CURVE,
      driftInitiationAngle: 12,
      driftSustainMinAngle: 15,
      driftSustainMaxAngle: 55,
      driftRecoveryRate: 3.5,
      frontGripMultiplier: 1.0,
      rearGripMultiplier: 0.85,
      steeringLock: 40,
      steeringSpeed: 180,
      suspensionTravel: 0.15,
      suspensionStiffness: 35,
    },
  },
  {
    id: 'hatch',
    name: 'Street Hatch',
    tagline: 'Nimble Grip & Quick Snap',
    modelUrl: '/models/vehicles/Hatchback Car_15.glb',
    accentColor: '#38bdf8',
    handling: {
      mass: 1050,
      engineForce: 4100,
      brakeForce: 5800,
      maxSpeed: 54,
      dragCoefficient: 0.34,
      downforceCoefficient: 0.18,
      gripCurve: [
        { speed: 0, grip: 1.0 },
        { speed: 10, grip: 1.0 },
        { speed: 20, grip: 0.9 },
        { speed: 30, grip: 0.72 },
        { speed: 40, grip: 0.54 },
        { speed: 50, grip: 0.38 },
        { speed: 60, grip: 0.28 },
      ],
      driftInitiationAngle: 11,
      driftSustainMinAngle: 14,
      driftSustainMaxAngle: 52,
      driftRecoveryRate: 4.2,
      frontGripMultiplier: 1.08,
      rearGripMultiplier: 0.9,
      steeringLock: 44,
      steeringSpeed: 210,
      suspensionTravel: 0.14,
      suspensionStiffness: 38,
    },
  },
  {
    id: 'police',
    name: 'Interceptor',
    tagline: 'Heavy Torque & Wide Slides',
    modelUrl: '/models/vehicles/Police Car N_4.glb',
    accentColor: '#f59e0b',
    handling: {
      mass: 1420,
      engineForce: 5200,
      brakeForce: 6400,
      maxSpeed: 65,
      dragCoefficient: 0.3,
      downforceCoefficient: 0.13,
      gripCurve: [
        { speed: 0, grip: 1.0 },
        { speed: 10, grip: 0.95 },
        { speed: 20, grip: 0.78 },
        { speed: 30, grip: 0.58 },
        { speed: 40, grip: 0.4 },
        { speed: 50, grip: 0.26 },
        { speed: 60, grip: 0.18 },
      ],
      driftInitiationAngle: 10,
      driftSustainMinAngle: 15,
      driftSustainMaxAngle: 60,
      driftRecoveryRate: 3.0,
      frontGripMultiplier: 0.98,
      rearGripMultiplier: 0.78,
      steeringLock: 38,
      steeringSpeed: 165,
      suspensionTravel: 0.16,
      suspensionStiffness: 32,
    },
  },
];

export const DEFAULT_CAMERA_SETTINGS: CameraSettings = {
  followDistance: 12.0,
  followHeight: 5.5,
  followOffsetSide: 0.0,
  positionDamping: 8.0,
  rotationDamping: 6.0,
  heightDamping: 10.0,
  lookAheadDistance: 8.0,
  lookAheadDamping: 4.0,
  lookAheadMaxAngle: 25.0,
  fov: 70.0,
  fovSpeedFactor: 0.15,
  shakeIntensity: 0.3,
  shakeDecay: 15.0,
};

export const DEFAULT_SCORING_CONFIG: DriftScoringConfig = {
  minDriftAngle: 15.0,
  maxDriftAngle: 60.0,
  minSpeedForDrift: 8.0,
  idealSpeed: 20.0,
  speedScoreWeight: 0.4,
  angleScoreWeight: 0.4,
  durationScoreWeight: 0.2,
  comboWindow: 2.0,
  comboMultiplierBase: 1.0,
  comboMultiplierIncrement: 0.25,
  maxComboMultiplier: 3.0,
  collisionPenaltyCombo: true,
  trackExitPenaltyCombo: true,
};

export function sampleGripCurve(curve: GripPoint[], speed: number): number {
  if (curve.length === 0) return 1.0;
  if (speed <= curve[0].speed) return curve[0].grip;
  for (let i = 0; i < curve.length - 1; i++) {
    const a = curve[i];
    const b = curve[i + 1];
    if (speed <= b.speed) {
      const t = (speed - a.speed) / Math.max(0.0001, b.speed - a.speed);
      return a.grip + (b.grip - a.grip) * t;
    }
  }
  return curve[curve.length - 1].grip;
}
