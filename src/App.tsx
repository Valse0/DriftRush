import React, { useCallback, useEffect, useRef, useState } from 'react';
import { HUD } from './components/HUD';
import { DriftState, GameMode, TelemetrySnapshot } from './game/types';
import { WorldScene } from './game/WorldScene';

const INITIAL_TELEMETRY: TelemetrySnapshot = {
  speedMs: 0,
  speedKmh: 0,
  slipAngle: 0,
  signedSlipAngle: 0,
  steerAngle: 0,
  steerInput: 0,
  handbrakeActive: false,
  autoThrottle: true,
  driftState: DriftState.IDLE,
  score: 0,
  pendingScore: 0,
  bestScore: 0,
  combo: 0,
  comboMultiplier: 1.0,
  lapCount: 0,
  lapTime: 0,
  bestLapTime: null,
  lastLapTime: null,
  mode: GameMode.DRIFT_SCORE,
  vehicleId: 'sport',
  crashedRecently: false,
};

export function App() {
  const canvasMountRef = useRef<HTMLDivElement | null>(null);
  const worldRef = useRef<WorldScene | null>(null);
  const [telemetry, setTelemetry] = useState<TelemetrySnapshot>(INITIAL_TELEMETRY);
  const [muted, setMuted] = useState(true);
  const [dockCollapsed, setDockCollapsed] = useState(false);

  useEffect(() => {
    const mount = canvasMountRef.current;
    if (!mount) return;

    const world = new WorldScene(mount, (snap) => {
      setTelemetry(snap);
    });
    world.getInputManager().setToggleHudCallback(() => {
      setDockCollapsed((prev) => !prev);
    });
    worldRef.current = world;

    return () => {
      world.getInputManager().setToggleHudCallback(null);
      world.dispose();
      worldRef.current = null;
    };
  }, []);

  const handleToggleDock = useCallback(() => {
    setDockCollapsed((prev) => !prev);
  }, []);

  const handleToggleMute = useCallback(() => {
    setMuted((prev) => {
      const next = !prev;
      worldRef.current?.setMuted(next);
      return next;
    });
  }, []);

  const handleToggleAutoThrottle = useCallback(() => {
    const world = worldRef.current;
    if (!world) return;
    const next = !world.getInputManager().getAutoThrottle();
    world.setAutoThrottle(next);
  }, []);

  const handleSelectVehicle = useCallback((id: string) => {
    worldRef.current?.setVehiclePreset(id);
  }, []);

  const handleSelectMode = useCallback((mode: GameMode) => {
    worldRef.current?.setGameMode(mode);
  }, []);

  const handleRestart = useCallback(() => {
    worldRef.current?.restart();
  }, []);

  const handleHandbrakeChange = useCallback((active: boolean) => {
    worldRef.current?.getInputManager().setTouchHandbrake(active);
  }, []);

  return (
    <div className="relative h-screen w-screen overflow-hidden bg-slate-950">
      <div
        ref={canvasMountRef}
        className="absolute inset-0 h-full w-full touch-none"
        onPointerDown={(e) => {
          worldRef.current?.getInputManager().handlePointerDown(e.clientX, e.pointerId);
        }}
        onPointerMove={(e) => {
          worldRef.current?.getInputManager().handlePointerMove(e.clientX, e.pointerId);
        }}
        onPointerUp={(e) => {
          worldRef.current?.getInputManager().handlePointerUp(e.pointerId);
        }}
        onPointerCancel={(e) => {
          worldRef.current?.getInputManager().handlePointerUp(e.pointerId);
        }}
      />
      <HUD
        telemetry={telemetry}
        muted={muted}
        dockCollapsed={dockCollapsed}
        onToggleDock={handleToggleDock}
        onToggleMute={handleToggleMute}
        onToggleAutoThrottle={handleToggleAutoThrottle}
        onSelectVehicle={handleSelectVehicle}
        onSelectMode={handleSelectMode}
        onRestart={handleRestart}
        onHandbrakeChange={handleHandbrakeChange}
      />
    </div>
  );
}

export default App;
