# ATS-inspired feature matrix for ALEXOR TRUCK SIMULATOR

This document records gameplay systems observed in the official American Truck Simulator feature description and manual. ALEXOR implements original code, original UI, original assets, and its own fictional brands and locations. It does not copy proprietary game assets, maps, names, or source code.

## Driver profile and career

| Feature | ALEXOR status |
|---|---|
| Multiple driver profiles | Implemented: local profile list and active profile |
| Driver name | Implemented |
| Character gender selection | Implemented: Hombre / Mujer / Sin especificar |
| Avatar selection | Implemented as six selectable portrait IDs; final portrait art pending |
| Company name and logo choice | Implemented as profile fields and logo choices |
| Preferred truck | Implemented as profile preference |
| Driver level and experience | Basic delivery XP and level-up implemented |
| Skill progression | XP points and skill categories implemented in CareerSystem; skill UI/benefits pending |
| Profile-specific save data | Implemented for career identity, money, fuel, odometer and progression |

## Company and fleet

| Feature | ALEXOR status |
|---|---|
| Company dashboard | Basic in-game panel |
| Hire drivers | Basic purchase and roster entry |
| Buy garages | Basic purchase and city entry |
| Buy additional trucks | Basic fleet purchase |
| Assign drivers to trucks | Pending |
| Driver AI income and experience simulation | Pending |
| Garage relocation and upgrade levels | Pending |

## Trucking and cargo

| Feature | ALEXOR status |
|---|---|
| Three camera views | Implemented prototype |
| Touch driving controls | Implemented prototype |
| Cargo contracts and visible cargo | Basic implementation |
| Multiple cargo categories and trailer types | Pending expansion |
| Cabin seat and mirror adjustment | Pending |
| Transmission, retarder and engine-brake simulation | Pending |
| Truck damage and repair | Pending |
| Cargo damage and delivery penalties | Pending |
| Weigh stations and overweight checks | Pending |

## Road simulation and map

| Feature | ALEXOR status |
|---|---|
| Regional US-themed corridor | Prototype: Washington, Oregon and California labels |
| Cities and service areas | Visual prototype |
| GPS route advisor and alternate routes | Basic GPS distance, instruction and ETA implemented; alternative routes pending |
| Speed limits, traffic signals and fines | Pending |
| Fuel station interaction | Basic refueling at service stops implemented |
| Rest and driver fatigue | Basic distance-based fatigue and rest reset implemented |
| Toll roads and weigh stations | Pending |
| Weather and road surface changes | Pending |
| Expanded road network and map streaming | Pending |

## Performance and Android

- The current world batches repeated trees, canopies, lane markings and city blocks with MultiMesh.
- The first mobile pass reduces traffic count and disables the sun's real-time shadow.
- The renderer remains Godot Compatibility for broad device support.
- No universal zero-lag guarantee is possible: performance depends on the Android device, thermal state, memory, resolution and scene complexity.
- Remaining work: profile low/mid/high devices, measure frame time and memory, add selectable graphics presets, distance-based LOD/HLOD, streamed map sectors, and real-device APK tests.

## References

- SCS Software official American Truck Simulator feature sheet: https://www.scssoft.com/press/sheet?p=american_truck_simulator
- American Truck Simulator digital manual, profile creation: https://cdn.akamai.steamstatic.com/steam/apps/270880/manuals/ATS_manual_digital.pdf
- SCS Software 1.56 profile and company UI update: https://blog.scssoft.com/2025/08/american-truck-simulator-156-update.html
- Godot 4 performance and visibility range documentation: https://docs.godotengine.org/en/4.3/tutorials/performance/gpu_optimization.html
