import React from 'react';
import {
  Car,
  ChevronDown,
  ChevronUp,
  Flame,
  Gauge,
  RotateCcw,
  Timer,
  Trophy,
  Volume2,
  VolumeX,
} from 'lucide-react';
import { DriftState, GameMode, TelemetrySnapshot, VEHICLE_PRESETS } from '../game/types';

interface HUDProps {
  telemetry: TelemetrySnapshot;
  muted: boolean;
  dockCollapsed: boolean;
  onToggleDock: () => void;
  onToggleMute: () => void;
  onToggleAutoThrottle: () => void;
  onSelectVehicle: (id: string) => void;
  onSelectMode: (mode: GameMode) => void;
  onRestart: () => void;
  onHandbrakeChange: (active: boolean) => void;
}

function formatLapTime(seconds: number): string {
  const mins = Math.floor(seconds / 60);
  const secs = Math.floor(seconds % 60);
  const ms = Math.floor((seconds % 1) * 100);
  return `${mins}:${String(secs).padStart(2, '0')}.${String(ms).padStart(2, '0')}`;
}

export const HUD: React.FC<HUDProps> = ({
  telemetry,
  muted,
  dockCollapsed,
  onToggleDock,
  onToggleMute,
  onToggleAutoThrottle,
  onSelectVehicle,
  onSelectMode,
  onRestart,
  onHandbrakeChange,
}) => {

  const driftLabel =
    telemetry.driftState === DriftState.INITIATING
      ? 'INITIATING...'
      : telemetry.driftState === DriftState.DRIFTING
      ? `DRIFTING! ${Math.round(telemetry.slipAngle)}°`
      : telemetry.driftState === DriftState.RECOVERING
      ? 'RECOVERING...'
      : '';

  const driftColorClass =
    telemetry.driftState === DriftState.DRIFTING
      ? 'text-orange-400 border-orange-500/50 bg-orange-950/75'
      : telemetry.driftState === DriftState.INITIATING
      ? 'text-amber-300 border-amber-500/40 bg-slate-900/85'
      : 'text-sky-300 border-sky-500/40 bg-slate-900/85';

  return (
    <div className="pointer-events-none fixed inset-0 z-10 flex flex-col justify-between p-4">
      {/* Top-Left Telemetry Cluster */}
      <div className="flex flex-col items-start gap-2">
        <div className="pointer-events-auto flex flex-wrap items-center gap-3 rounded-xl border border-slate-700/80 bg-slate-950/88 px-4 py-2.5 shadow-xl">
          <div className="flex items-center gap-2 pr-3 border-r border-slate-800">
            <Gauge className="h-5 w-5 text-sky-400" />
            <div>
              <div className="text-[10px] font-semibold uppercase tracking-wider text-slate-400">
                Speed
              </div>
              <div className="text-xl font-bold tabular-nums leading-tight text-white">
                {telemetry.speedKmh} <span className="text-xs font-medium text-slate-400">km/h</span>
              </div>
            </div>
          </div>

          <div className="flex items-center gap-2 pr-3 border-r border-slate-800">
            <Trophy className="h-5 w-5 text-yellow-400" />
            <div>
              <div className="text-[10px] font-semibold uppercase tracking-wider text-slate-400">
                Score {telemetry.bestScore > 0 ? `(Best ${telemetry.bestScore.toLocaleString()})` : ''}
              </div>
              <div className="flex items-baseline gap-2">
                <span className="text-xl font-bold tabular-nums leading-tight text-yellow-300">
                  {telemetry.score.toLocaleString()}
                </span>
                {telemetry.pendingScore > 0 && (
                  <span className="text-xs font-semibold tabular-nums text-emerald-400">
                    +{telemetry.pendingScore}
                  </span>
                )}
              </div>
            </div>
          </div>

          {(telemetry.mode === GameMode.TIME_TRIAL || telemetry.lapCount > 0) && (
            <div className="flex items-center gap-2">
              <Timer className="h-5 w-5 text-emerald-400" />
              <div>
                <div className="text-[10px] font-semibold uppercase tracking-wider text-slate-400">
                  Lap {telemetry.lapCount + 1}
                  {telemetry.bestLapTime !== null ? ` • Best ${formatLapTime(telemetry.bestLapTime)}` : ''}
                </div>
                <div className="text-xl font-bold tabular-nums leading-tight text-emerald-300">
                  {formatLapTime(telemetry.lapTime)}
                </div>
              </div>
            </div>
          )}
        </div>

        {/* Active Combo / Drift State Banner */}
        {(telemetry.combo > 0 || driftLabel !== '' || telemetry.crashedRecently) && (
          <div className="flex flex-wrap items-center gap-2">
            {telemetry.combo > 0 && (
              <div className="flex items-center gap-1.5 rounded-lg border border-emerald-500/50 bg-slate-950/90 px-3 py-1.5 shadow-lg">
                <Flame className="h-4 w-4 text-emerald-400" />
                <span className="text-sm font-bold tabular-nums text-emerald-300">
                  COMBO {telemetry.combo}
                </span>
                {telemetry.comboMultiplier > 1.0 && (
                  <span className="ml-1 rounded bg-amber-500/20 px-1.5 py-0.5 text-xs font-bold tabular-nums text-amber-300">
                    x{telemetry.comboMultiplier.toFixed(2)}
                  </span>
                )}
              </div>
            )}

            {driftLabel !== '' && (
              <div
                className={`rounded-lg border px-3 py-1.5 text-sm font-extrabold tracking-wide shadow-lg ${driftColorClass}`}
              >
                {driftLabel}
              </div>
            )}

            {telemetry.crashedRecently && (
              <div className="rounded-lg border border-red-500/60 bg-red-950/90 px-3 py-1.5 text-xs font-bold uppercase tracking-wider text-red-200 shadow-lg">
                Barrier Impact — Combo Reset
              </div>
            )}
          </div>
        )}
      </div>

      {/* Bottom Center Collapsible Control Dock */}
      <div className="flex flex-col items-center">
        <button
          type="button"
          onClick={onToggleDock}
          className="pointer-events-auto mb-1.5 flex items-center gap-1.5 rounded-t-lg border border-b-0 border-slate-700/80 bg-slate-950/90 px-3 py-1 text-xs font-semibold text-slate-300 hover:bg-slate-900 hover:text-white"
        >
          {dockCollapsed ? (
            <>
              <ChevronUp className="h-3.5 w-3.5" />
              Show Controls (H)
            </>
          ) : (
            <>
              <ChevronDown className="h-3.5 w-3.5" />
              Hide Controls (H)
            </>
          )}
        </button>

        {!dockCollapsed && (
          <div className="pointer-events-auto flex max-w-[min(940px,96vw)] flex-col gap-2.5 rounded-2xl border border-slate-700/80 bg-slate-950/92 px-4 py-3 shadow-2xl">
            <div className="flex flex-wrap items-center justify-between gap-3">
              {/* Mode Selector */}
              <div className="flex items-center gap-1 rounded-lg bg-slate-900 p-1">
                {[
                  { id: GameMode.DRIFT_SCORE, label: 'Drift Score' },
                  { id: GameMode.TIME_TRIAL, label: 'Time Trial' },
                  { id: GameMode.FREE_DRIVE, label: 'Free Drive' },
                ].map((m) => (
                  <button
                    key={m.id}
                    type="button"
                    onClick={() => onSelectMode(m.id)}
                    className={`rounded-md px-2.5 py-1 text-xs font-semibold transition-colors ${
                      telemetry.mode === m.id
                        ? 'bg-red-600 text-white'
                        : 'text-slate-300 hover:bg-slate-800 hover:text-white'
                    }`}
                  >
                    {m.label}
                  </button>
                ))}
              </div>

              {/* Car Selector */}
              <div className="flex items-center gap-1 rounded-lg bg-slate-900 p-1">
                <Car className="mx-1.5 h-4 w-4 text-slate-400" />
                {VEHICLE_PRESETS.map((car) => (
                  <button
                    key={car.id}
                    type="button"
                    onClick={() => onSelectVehicle(car.id)}
                    className={`rounded-md px-2.5 py-1 text-xs font-semibold transition-colors ${
                      telemetry.vehicleId === car.id
                        ? 'bg-slate-700 text-white ring-1 ring-slate-500'
                        : 'text-slate-400 hover:bg-slate-800 hover:text-white'
                    }`}
                  >
                    {car.name}
                  </button>
                ))}
              </div>

              {/* Utility Buttons & Touch Handbrake */}
              <div className="flex items-center gap-1.5">
                <button
                  type="button"
                  onPointerDown={(e) => {
                    e.stopPropagation();
                    onHandbrakeChange(true);
                  }}
                  onPointerUp={(e) => {
                    e.stopPropagation();
                    onHandbrakeChange(false);
                  }}
                  onPointerLeave={() => onHandbrakeChange(false)}
                  onPointerCancel={() => onHandbrakeChange(false)}
                  className={`rounded-lg border px-3 py-1.5 text-xs font-bold uppercase tracking-wide transition-colors ${
                    telemetry.handbrakeActive
                      ? 'border-orange-400 bg-orange-600 text-white'
                      : 'border-slate-700 bg-slate-800 text-slate-200 hover:bg-slate-700'
                  }`}
                >
                  Drift / Brake
                </button>

                <button
                  type="button"
                  onClick={onToggleAutoThrottle}
                  className={`rounded-lg border px-2.5 py-1.5 text-xs font-semibold transition-colors ${
                    telemetry.autoThrottle
                      ? 'border-emerald-600/60 bg-emerald-950/80 text-emerald-300'
                      : 'border-slate-700 bg-slate-800 text-slate-300 hover:bg-slate-700'
                  }`}
                  title="Toggle Automatic Acceleration"
                >
                  {telemetry.autoThrottle ? 'Auto Gas: ON' : 'Manual: W/S'}
                </button>

                <button
                  type="button"
                  onClick={onToggleMute}
                  className="rounded-lg border border-slate-700 bg-slate-800 p-1.5 text-slate-200 hover:bg-slate-700"
                  title={muted ? 'Enable Engine & Tire Audio' : 'Mute Audio'}
                >
                  {muted ? <VolumeX className="h-4 w-4" /> : <Volume2 className="h-4 w-4 text-sky-400" />}
                </button>

                <button
                  type="button"
                  onClick={onRestart}
                  className="flex items-center gap-1 rounded-lg border border-slate-700 bg-slate-800 px-2.5 py-1.5 text-xs font-semibold text-slate-200 hover:bg-slate-700"
                  title="Restart Run (R)"
                >
                  <RotateCcw className="h-3.5 w-3.5" />
                  Restart
                </button>
              </div>
            </div>

            <div className="flex flex-wrap items-center justify-between gap-2 border-t border-slate-800/80 pt-1.5 text-[11px] text-slate-400">
              <span>
                <strong className="text-slate-200">Steer:</strong> A / D, Arrows, or Drag Screen •{' '}
                <strong className="text-slate-200">Handbrake Drift:</strong> Space •{' '}
                <strong className="text-slate-200">Auto Gas:</strong> G •{' '}
                <strong className="text-slate-200">Restart:</strong> R
              </span>
              <span className="tabular-nums text-slate-500">
                Slip Angle: {Math.round(telemetry.slipAngle)}°
              </span>
            </div>
          </div>
        )}
      </div>
    </div>
  );
};
