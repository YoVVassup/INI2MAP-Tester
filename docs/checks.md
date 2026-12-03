# Checks catalog

Auto-generated list of the 125 check modules in `checks/`. Source: each check's header comment.

| File | Game modes | Description |
|---|---|---|
| `affects_allies.tcl` | YR | Validates that AffectsAllies=yes is not combined with Temporal=yes or IsLocomotor=yes on Warheads, which causes incorrect ally targeting or crashes |
| `ag_projectile.tcl` | RA2/YR/Ares/Phobos (AG=no building warning suppressed in Phobos where it is fixed) | Validates that Projectiles with AG=no are not used as the only weapons on units or buildings, preventing missing attack cursors and target scanning failures |
| `aggressive_transport_teams.tcl` | RA2/YR/Ares/Phobos | Validates that TeamTypes with Aggressive=yes do not contain armed transport units, which can trigger the Build Anywhere Bug |
| `airburst_split.tcl` | Ares/Phobos | Validates AirburstSpread and Splits projectile properties are not combined (incompatible) and flags their use outside Ares/Phobos where they are unsupported |
| `airport_bound.tcl` | RA2/YR/Ares/Phobos | Validates that buildable AircraftTypes do not use AirportBound=no, which causes selectability bugs and ignored Stop commands |
| `airstrike.tcl` | YR/Ares/Phobos | Validates AirstrikeTeam and AirstrikeTeamType properties are correctly configured on types using Airstrike logic, preventing laser guidance failures and crashes |
| `animlist_negative_damage.tcl` | RA2/YR | Validates that Warheads or Weapons with negative Damage do not have AnimList set, which causes EI crash when the animation plays |
| `areafire.tcl` | RA2/YR | Validates that AreaFire=yes weapons are not assigned to infantry Primary/ElitePrimary slots and are not combined with LimboLaunch=yes, preventing units from doing nothing or returning before detonation |
| `armor_types.tcl` | Ares/Phobos | Validates [ArmorTypes] section (Ares/Phobos) |
| `armory.tcl` | RA2/YR/Ares/Phobos | Validates Armory=yes building configurations for conflicts with ConstructionYard, Factory, Cloning, Ammo, and weapon settings that cause glitchy behavior |
| `attach_effects.tcl` | RA2/YR/Ares/Phobos (AttachEffect validation only applies to Ares/Phobos) | Validates AttachEffect.Animation and AttachEffect.Beacon references point to defined Animations or ParticleSystems, and flags their use outside Ares/Phobos where they are unsupported |
| `attacking_aircraft_sight_range.tcl` | RA2/YR | Validates that [General] AttackingAircraftSightRange is not set to 6 or higher, which causes spawned missiles to reveal the map |
| `auxbuilding_superweapons.tcl` | RA2/YR | Validates that SuperWeaponTypes AuxBuilding references a valid BuildingType and warns that upgrade buildings can bypass AuxBuilding requirements in RA2/YR |
| `balloon_hover.tcl` | RA2/YR/Ares/Phobos (all modes - no gamemode check) | Validates BalloonHover flag - warns about incompatible dock/repair/helipad interactions, aircraft crash scenarios, infantry transport issues, and Jumpjet factory ExitCoord conflicts |
| `bunker.tcl` | YR/Ares/Phobos (skips RA2) | Validates Bunker flag on BuildingTypes - warns about 1x1 foundation preventing vehicle entry, InfantryAbsorb/UnitAbsorb conflicts, and passenger count limitations |
| `carryall.tcl` | RA2/YR/Ares/Phobos (all modes - no gamemode early return) | Validates Carryall flag on AircraftTypes - warns about watercraft airlift danger (immediate explosion on land drop) and Ares/Phobos pickup restrictions for Organic/NonVehicle units |
| `cell_spread.tcl` | RA2/YR only (skips Ares/Phobos) | Validates CellSpread property on Warheads - checks for non-numeric values and values exceeding 11 that cause internal error on detonation |
| `cloak_stop.tcl` | RA2/YR/Ares (skips Phobos) | Validates CloakStop flag - warns when combined with BalloonHover, DeployToLand, or IsSimpleDeployer which cause CloakStop to be ignored |
| `cloning.tcl` | RA2/YR/Ares/Phobos (all modes - no gamemode check) | Validates Cloning flag - warns when combined with Refinery=yes which permanently blocks infantry production after BuildLimit units are produced |
| `cloning_facility.tcl` | RA2/YR/Ares (skips Phobos) | Validates CloningFacility flag - warns about WeaponsFactory conflict causing AI production spam and cloned vehicles getting stuck inside the building |
| `cluster.tcl` | RA2/YR only (skips Ares/Phobos) | Validates Cluster property on Projectiles - warns when Airburst=yes overrides Cluster value with hardcoded 9 in RA2/YR |
| `construction_yard.tcl` | RA2/YR only (skips Ares/Phobos) | Validates ConstructionYard buildings - warns about Prerequisite/PrerequisiteOverride/PrerequisiteLists causing IE when building is constructed and cancelled |
| `crashable.tcl` | RA2/YR/Ares/Phobos (all modes - no gamemode check) | Validates Crashable flag - warns about non-crashable Jumpjet units remaining on ground after destruction, and Hover units becoming invulnerable and deselecting on click |
| `crew_flags.tcl` | RA2/YR only (skips Ares/Phobos) | Validates crew flags for all sides - checks General section flags (Technician/Engineer/AlliedCrew/SovietCrew/ThirdCrew) and per-side Crew definitions against valid InfantryTypes |
| `culling.tcl` | RA2/YR/Ares/Phobos (all modes - no gamemode check) | Validates Culling warhead flag - warns that Culling=yes prevents the warhead from killing any InfantryType objects |
| `curley_shuffle.tcl` | RA2/YR/Ares/Phobos | Validates that CurleyShuffle=yes in [General] does not cause AirportBound=yes aircraft to stack at a single location |
| `damage_particle_systems_infantry.tcl` | RA2/YR/Ares/Phobos | Validates that Cyborg=yes InfantryTypes have DamageParticleSystems defined to avoid disabled spark particles |
| `deployed_crushable.tcl` | RA2/YR/Ares/Phobos | Validates that InfantryTypes with DeployedCrushable=yes do not have Crushable=no, which would make the flag ineffective |
| `dig.tcl` | RA2/YR/Ares/Phobos | Validates that [AudioVisual] Dig references a valid Animation to prevent IE on dig triggers |
| `direct_rocker.tcl` | YR/Ares/Phobos | Validates that DirectRocker=yes warheads do not conflict with ShrapnelWeapon or NukeMaker on weapons |
| `distributed_fire.tcl` | RA2/YR/Ares/Phobos | Validates that DistributedFire=yes and FireOnce=yes redundancy is flagged on BuildingTypes |
| `dont_score.tcl` | YR | Validates that VehicleTypes with DontScore=yes do not persist in memory after death, preventing house defeat |
| `fire_once_aircraft.tcl` | RA2/YR | Validates that AircraftTypes do not use FireOnce=yes, which causes an IE when the aircraft fires |
| `fraidycat.tcl` | RA2/YR/Ares/Phobos | Validates that InfantryTypes with Slaved=yes do not have conflicting Fraidycat=yes and Fearless=yes flags |
| `free_unit.tcl` | RA2/YR/Ares/Phobos | Validates FreeUnit references and cost relationships for BuildingTypes, including UnitsCostBonus impact |
| `gap_radius_in_cells.tcl` | RA2/YR | Validates that GapRadiusInCells values on BuildingTypes do not exceed 127, which disables shroud generation |
| `guard_range.tcl` | RA2/YR/Ares | Validates that GuardRange values do not exceed the hard upper limit of 16 cells on techno types |
| `gunner.tcl` | RA2/YR | Validates VehicleTypes with Gunner=yes for compatibility with OpenTopped; warns about Temporal weapon crash risk |
| `hospital.tcl` | RA2/YR/Ares/Phobos | Validates buildings with Hospital=yes combined with Factory=yes on the map; warns about AI unit spam for AI-owned houses |
| `ifv_weapon_system.tcl` | RA2/YR/Ares/Phobos | Validates IFV weapon system on Gunner=yes VehicleTypes: TurretCount limits, YTurretIndex duplicates, WeaponTurretIndex consistency, and infantry IFVMode support |
| `infantry_flags.tcl` | RA2/YR/Ares/Phobos | Validates InfantryTypes for conflicting flag combinations (Agent, Assaulter, Engineer, C4, IvanBomb) that cause crashes or broken logic |
| `infinite_mind_control.tcl` | YR/Ares/Phobos | Validates weapons with InfiniteMindControl=yes for Damage=0/1 bugs and missing MindControl on warhead |
| `insignificant.tcl` | RA2/YR/Ares/Phobos | Validates all object types with Insignificant=yes for side effects: ignored BuildLimit, broken Super Weapons, dock issues, and ignored trigger events |
| `invisible_in_game.tcl` | RA2/YR/Ares/Phobos | Validates all object types with InvisibleInGame=yes for reconnection errors on player-owned objects, unarmed buildings, and ignored tags (GuardRange, UndeploysInto, CanOccupyFire, Buildup, RevealToAll) |
| `inviso.tcl` | RA2/YR/Ares | Validates projectiles with Inviso=yes for inaccuracy bugs when combined with Airburst=yes or EMEffect=yes warheads |
| `is_animated.tcl` | RA2/YR/Ares/Phobos | Validates TerrainTypes with IsAnimated=yes for missing SpawnsTiberium=yes, which causes non-looping animation and invisible terrain |
| `is_gattling.tcl` | YR/Ares/Phobos | Validates InfantryTypes, VehicleTypes, and BuildingTypes with IsGattling=yes for platform support limits, deployer state bugs, targeting issues, and Bunker interaction bugs |
| `is_laser.tcl` | RA2/YR/Ares | Validates buildings with non-Primary laser weapons for the bug where laser parameters are always read from the Primary weapon |
| `is_locomotor.tcl` | YR/Ares/Phobos | Validates warheads with IsLocomotor=yes for ShrapnelWeapon incompatibility, DeathWeapon failures, harvester unloading issues, Bunker secondary weapon bugs, and BalloonHover crush bugs |
| `is_simple_deployer.tcl` | YR/Ares/Phobos | Validates IsSimpleDeployer flag usage on Jumpjet VehicleTypes and warns about |
| `is_sonic.tcl` | YR | Validates IsSonic weapon flag and warns about known YR bugs: Primary-only |
| `land_targeting.tcl` | RA2/YR/Ares/Phobos | Validates LandTargeting flag on all TechnoTypes and warns when it is set on |
| `laser_fence.tcl` | RA2/YR | Validates LaserFence flag on BuildingTypes and warns that it is broken in |
| `laser_fence_post.tcl` | RA2/YR/Ares/Phobos | Validates LaserFencePost flag on BuildingTypes and warns about AI base |
| `laser_parameters.tcl` | RA2/YR/Ares | Validates laser weapon parameters and warns when secondary/elite laser weapons |
| `laser_thickness.tcl` | Ares | Validates LaserThickness on laser weapons and warns about Ares limitations: |
| `light_size.tcl` | RA2/YR/Ares/Phobos | Validates LightSize on ParticleSystems and errors on non-numeric values or |
| `limbo_launch.tcl` | RA2/YR/Ares/Phobos | Validates LimboLaunch weapon flag and warns about building weapon misuse, |
| `load_all_checks.tcl` |  | proc ::Checks::_source_check {name} { |
| `locomotor_bugs.tcl` | RA2/YR/Ares/Phobos | Validates known Locomotor combination bugs |
| `map.tcl` | RA2/YR/Ares/Phobos | Validates map dimensions against editor limits (FA2, FA2sp, FinalSun, WAE) |
| `mind_control.tcl` | RA2/YR/Ares/Phobos | Validates MindControl warhead usage and warns about CellSpread incompatibility, |
| `minimum_range.tcl` | RA2/YR/Ares/Phobos | Validates MinimumRange on weapons and warns when combined with Range=-2 |
| `missile_spawn.tcl` | Phobos only | Validates MissileSpawn flag usage to prevent fatal errors in Phobos engine |
| `next_particle.tcl` | RA2/YR/Ares/Phobos (all) | Validates NextParticle flag to prevent EIP when combined with BehavesLike=Smoke |
| `no_spawn_alt.tcl` | YR/Ares/Phobos (excludes RA2) | Validates NoSpawnAlt flag to prevent EIP and display issues with Turret |
| `nuke_maker.tcl` | YR/Ares/Phobos (flag not present in RA2) | Validates NukeMaker warhead flag to prevent EIP and weapon triggering issues |
| `number_of_docks.tcl` | RA2/YR (flag not present in Ares/Phobos or limited) | Validates NumberOfDocks flag to prevent EIP and docking issues |
| `omni_crusher.tcl` | YR/Ares/Phobos (excludes RA2) | Validates OmniCrusher flag requires Crusher=yes to function correctly |
| `open_topped.tcl` | YR/Ares/Phobos (excludes RA2) | Validates OpenTopped flag on buildings to prevent infantry attacking their own building |
| `pad_aircraft.tcl` | RA2/YR/Ares/Phobos (all) | Validates PadAircraft entries in [General] section have valid Dock buildings |
| `powered_unit.tcl` | YR/Ares/Phobos (excludes RA2) | Validates PoweredUnit flag on vehicles with incompatible locomotors |
| `powers_unit.tcl` | YR/Ares/Phobos (excludes RA2) | Validates PowersUnit building flag to prevent power management issues |
| `prerequisite_override.tcl` | RA2/YR/Ares/Phobos | Validates that PrerequisiteOverride does not contain multiple values |
| `primary_none_secondary.tcl` | RA2/YR/Ares/Phobos (all modes) | Validates Primary/Secondary weapon consistency for all TechnoTypes |
| `range_weapon.tcl` | RA2/YR/Ares/Phobos (all) | Validates weapon Range flag to prevent EIP and performance issues |
| `repairable.tcl` | RA2/YR/Ares/Phobos (all) | Validates Repairable flag conflict with Capturable=yes |
| `requires_stolen_tech.tcl` | YR/Ares/Phobos (excludes RA2) | Validates stolen tech requirement flags that AI ignores |
| `rot_aircraft.tcl` | RA2/YR/Ares/Phobos (all modes; no early gamemode check) | Validates aircraft ROT to prevent Strafing mode issues with non-Inviso projectiles; warns when ROT < 2 and projectile is not Inviso. |
| `secret_lab_bonus_count.tcl` | RA2/YR (vanilla only — fixed in Ares 0.1) | Validates Secret Lab bonus count vs placed labs |
| `secret_lab_techlevel_m1.tcl` | RA2/YR/Ares/Phobos | Validates that TechnoTypes with TechLevel=-1 in SecretLab bonus pool won't freeze |
| `selfheal_frames.tcl` | YR/Ares/Phobos (not RA2) | Validates SelfHealInfantryFrames and SelfHealUnitFrames values in [General] |
| `sensors_sight.tcl` | RA2/YR (vanilla only — bug fixed in Ares 0.5) | Validates SensorsSight usage for all TechnoTypes |
| `shake_screen.tcl` | RA2/YR | Validates ShakeScreen value in [AudioVisual] |
| `share_source.tcl` | All (RA2/YR/Ares/Phobos) | Validates ShareSource usage in VoxelAnims |
| `sight_limit.tcl` | RA2/YR (vanilla only — limit raised in Ares 0.6) | Validates Sight value for all TechnoTypes |
| `size_limit.tcl` | RA2/YR | Validates SizeLimit usage for VehicleTypes and AircraftTypes |
| `slowdown_distance.tcl` | All (RA2/YR/Ares/Phobos) | Validates SlowdownDistance usage for InfantryTypes, VehicleTypes, AircraftTypes |
| `sonic_mindcontrol.tcl` | All (RA2/YR/Ares/Phobos) | Validates Sonic + MindControl conflict on Warheads |
| `spawner_spawns.tcl` | All (RA2/YR/Ares/Phobos) | Validates Spawner weapon + Spawns definition consistency |
| `speed_aircraft_mult.tcl` | All except Phobos | Validates SpeedAircraftMult in [Countries] |
| `speed_limit.tcl` | All (RA2/YR/Ares/Phobos) | Validates Speed value for InfantryTypes, VehicleTypes, AircraftTypes |
| `splits_limit.tcl` | RA2/YR (vanilla only — fixed in Ares) | Validates Splits usage in Projectiles |
| `spray_attack.tcl` | YR/Ares/Phobos (not RA2) | Validates SprayAttack usage for all TechnoTypes |
| `spysat_bugs.tcl` | All except Phobos (fixed in Phobos Build#49) | Validates SpySat usage in BuildingTypes |
| `state_ai_advance.tcl` | All (RA2/YR/Ares/Phobos) | Validates StateAIAdvance value in [Particles] |
| `strafing_burst.tcl` | RA2/YR/Ares (not Phobos — fixed in Build#12) | Validates Strafing burst behavior for AircraftTypes |
| `strength_zero.tcl` | All (RA2/YR/Ares/Phobos) | Validates Strength value for all TechnoTypes |
| `suicide_aircraft.tcl` | RA2/YR (vanilla only — fixed in Ares 3.0) | Validates Suicide flag in TeamTypes with AircraftTypes |
| `super_gap_radius.tcl` | RA2/YR (vanilla only — fixed in Ares 3.0) | Validates SuperGapRadiusInCells value in BuildingTypes |
| `taskforce_duplicates.tcl` | RA2/YR/Ares/Phobos | Validates that no TaskForce contains the same unit type more than once |
| `temporal_particle.tcl` | RA2/YR/Ares/Phobos | Validates that Warheads with Temporal=yes do not rely on Particle system |
| `terrain_foundation.tcl` | RA2/YR/Ares/Phobos (all modes; no gamemode check) | Validates TerrainTypes for Foundation=0x0 to prevent map loading crashes (IE). |
| `thief_guard_mode.tcl` | YR/Ares/Phobos (not RA2) | Validates that InfantryTypes with Thief=yes can still enter guard mode |
| `trainable_agent.tcl` | RA2/YR (fixed in Ares 0.2) | Validates that Agent=yes infantry do not bypass Trainable=no restrictions |
| `transports_return_bug.tcl` | RA2/YR/Ares/Phobos | Validates TransportsReturnOnUnload against passenger Size values in TeamTypes |
| `tubes_limit.tcl` | RA2/YR/Ares/Phobos | Validates that [Tubes] section does not exceed the 127-entry engine limit |
| `turret_count_weapon_count.tcl` | RA2/YR/Ares/Phobos | Validates that TurretCount > 0 types have WeaponCount set correctly |
| `turret_occupy.tcl` | RA2/YR/Ares/Phobos | Validates that BuildingTypes with CanBeOccupied=yes do not have Turret=yes |
| `turret_voxel_newtheater.tcl` | RA2/YR/Ares/Phobos | Validates that BuildingTypes with TurretAnimIsVoxel=yes have NewTheater=yes |
| `undeploys_into.tcl` | RA2/YR/Ares/Phobos | Validates UndeploysInto usage for potential bugs |
| `unit_absorb_dock_unload.tcl` | YR/Ares/Phobos (not RA2) | Validates that UnitAbsorb=yes buildings do not also have DockUnload=yes |
| `unit_crate_type_base_unit.tcl` | RA2/YR/Ares/Phobos | Validates UnitCrateType in [CrateRules] against [General]→BaseUnit |
| `unit_repair_building.tcl` | RA2/YR/Ares/Phobos | Validates UnitRepair=yes on BuildingTypes for known bugs |
| `use_charge_drain_superweapon.tcl` | RA2/YR/Ares/Phobos | Validates UseChargeDrain usage on SuperWeaponTypes |
| `vehicle_unloading_water.tcl` | RA2/YR/Ares/Phobos | Validates UnloadingClass and WaterImage usage on VehicleTypes |
| `verses_map_override.tcl` | RA2/YR/Ares/Phobos | Warns about Verses being overridden in map INI |
| `vertical_projectile.tcl` | RA2/YR/Ares/Phobos | Validates Vertical=yes on ProjectileTypes for conflicting properties |
| `veteran_level_reinforcement.tcl` | RA2/YR/Ares (fixed in Phobos DevBuild#49) | Validates VeteranLevel usage on TeamTypes for reinforcement override bug |
| `walk_rate_zero.tcl` | RA2/YR/Ares/Phobos | Validates that no TechnoType has WalkRate=0 |
| `warpable_temporal.tcl` | RA2/YR only (fixed in Ares 0.1) | Validates Warpable=no usage on TechnoTypes in RA2/YR |
| `weapons_factory_building.tcl` | RA2/YR/Ares/Phobos | Validates WeaponsFactory=yes combinations on BuildingTypes |
| `weapontype_superweapon.tcl` | RA2/YR (fixed in Ares 0.2) | Validates WeaponType usage across SuperWeaponTypes for first-use bug |
| `weaponx_ifv.tcl` | RA2/YR (fixed in Ares) | Validates WeaponX usage on VehicleTypes for IFV hardcoded limitation |
| `wind_effect_particles.tcl` | RA2/YR/Ares/Phobos | Validates WindEffect on ParticleTypes does not exceed 10 |
