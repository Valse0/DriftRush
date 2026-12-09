# DriftRush Development Plan

## Current State
- Basic drift physics working
- 3 car presets (Sport, Hatch, Police)
- Procedural track generation
- Basic drift scoring
- Lap timing
- Simple HUD
- Basic pause menu
- Vehicle selection in HUD
- Working APK build

## Priority 1: Core Game Loop (Critical)
1. **Main Menu Scene** - Entry point with play, garage, settings, daily reward
2. **Game State Management** - Save/load progress, currency, owned cars, upgrades
3. **Car Selection Screen** - Visual car selector with stats preview
4. **Garage/Upgrade System** - Engine, turbo, suspension, tires, brakes, weight reduction
5. **Daily Reward Wheel** - Daily login bonus with spin animation

## Priority 2: Gameplay Polish (High)
1. **Turbo System** - Turbo spool, blow-off valve sounds, boost gauge
2. **Nitrous System** - NOS bottles, purge, cooldown
3. **Better Car Physics** - Weight transfer, tire temp, aero
4. **Track Improvements** - Banking, elevation, curbs, guardrails
5. **Damage System** - Visual damage, performance impact

## Priority 3: Progression & Monetization (Medium)
1. **Currency System** - Coins, Premium Currency (Gold)
2. **Car Unlocks** - Progression tree
3. **Daily/Weekly Challenges**
4. **Leaderboards** (local + online)
4. **Premium Currency Shop** - Remove ads, premium cars, coin multipliers
5. **Daily Wheel Spin** - Animated wheel with rewards

## Priority 3: Visual & Audio Polish (Medium)
1. **Shaders** - Car paint, tire smoke, asphalt, neon lights
2. **Post-processing** - Bloom, motion blur, color grading
5. **Engine Sounds** - RPM-based pitch, turbo flutter, blow-off valve
6. **Particle Systems** - Tire smoke, sparks, rain, dust

## Priority 4: Game Modes (Medium)
1. **Career Mode** - Chapters, boss races, story
2. **Time Trial** - Ghost car, leaderboards
3. **Multiplayer** - Ghost racing, async multiplayer
6. **Drift Events** - Scored drift zones

## Technical Debt
- Fix Android export (keystore, export templates)
- Optimize for mobile (LOD, texture compression)
- Add analytics/events
- Crash reporting