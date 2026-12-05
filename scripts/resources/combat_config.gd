class_name CombatConfig
extends Resource

## CombatConfig.gd
## Centralized tuning configuration for Player combat feel, timing windows,
## combo scaling, heavy cleave, dash i-frames, stamina economy, hitstop, and screen shake.

@export_group("Basic 3-Hit Combo")
@export var stage_1_damage: int = 15
@export var stage_1_knockback: float = 120.0
@export var stage_1_reach: float = 18.0
@export var stage_1_startup: float = 0.08
@export var stage_1_active: float = 0.12
@export var stage_1_recovery: float = 0.10
@export var stage_1_lunge_speed: float = 75.0

@export var stage_2_damage: int = 25
@export var stage_2_knockback: float = 200.0
@export var stage_2_reach: float = 20.0
@export var stage_2_startup: float = 0.07
@export var stage_2_active: float = 0.12
@export var stage_2_recovery: float = 0.10
@export var stage_2_lunge_speed: float = 95.0

@export var stage_3_damage: int = 35
@export var stage_3_knockback: float = 270.0
@export var stage_3_reach: float = 22.0
@export var stage_3_startup: float = 0.09
@export var stage_3_active: float = 0.14
@export var stage_3_recovery: float = 0.15
@export var stage_3_lunge_speed: float = 135.0
@export var stage_3_is_critical: bool = true

@export_group("Heavy Cleave Skill (L / Right-Click)")
@export var heavy_damage: int = 38
@export var heavy_knockback: float = 310.0
@export var heavy_stamina_cost: float = 25.0
@export var heavy_cooldown: float = 0.85
@export var heavy_reach: float = 14.0
@export var heavy_hitbox_radius: float = 24.0
@export var heavy_startup: float = 0.18
@export var heavy_active: float = 0.14
@export var heavy_recovery: float = 0.16
@export var heavy_lunge_speed: float = 115.0

@export_group("Buffering & Cancel Windows")
@export var early_combo_buffer_delay: float = 0.03
@export var dash_cancel_from_attack_enabled: bool = true
@export var dash_end_attack_buffer_window: float = 0.10
@export var combo_counter_decay_seconds: float = 2.6

@export_group("Dash / Dodge & Stamina")
@export var dash_speed: float = 245.0
@export var dash_duration: float = 0.25
@export var dash_iframe_duration: float = 0.21
@export var dash_stamina_cost: float = 20.0
@export var dash_cooldown: float = 0.22
@export var stamina_regen_rate: float = 28.0
@export var stamina_regen_delay: float = 0.28

@export_group("Hurt & Post-Hit Protection")
@export var hurt_duration: float = 0.15
@export var hurt_iframe_duration: float = 0.65

@export_group("Game Feel (Hitstop, Shake & Flash)")
@export var hitstop_light_duration: float = 0.038
@export var hitstop_heavy_duration: float = 0.068
@export var shake_light_strength: float = 2.4
@export var shake_heavy_strength: float = 5.2
@export var shake_player_hurt_strength: float = 4.6
@export var shake_duration: float = 0.16
@export var hit_flash_duration: float = 0.11

@export_group("Sprint, Guard & Perfect Parry")
@export var sprint_speed_multiplier: float = 1.45
@export var sprint_stamina_cost_per_sec: float = 14.0
@export var sprint_min_stamina: float = 5.0
@export var guard_move_multiplier: float = 0.42
@export var guard_damage_reduction: float = 0.70
@export var guard_block_stamina_cost: float = 12.0
@export var guard_knockback_multiplier: float = 0.35
@export var parry_window_duration: float = 0.18
@export var parry_stamina_refund: float = 15.0
@export var parry_stun_duration: float = 0.95
@export var parry_hitstop_duration: float = 0.075
@export var parry_shake_strength: float = 4.2

@export_group("Ranged Active Skill (Arcane Bolt — R)")
@export var ranged_damage_multiplier: float = 1.2
@export var ranged_base_damage_fallback: int = 18
@export var ranged_stamina_cost: float = 18.0
@export var ranged_cooldown: float = 1.1
@export var ranged_projectile_speed: float = 240.0
@export var ranged_projectile_lifetime: float = 1.15
@export var ranged_knockback: float = 130.0

@export_group("AoE 360° Active Skill (Whirlwind Slash — V)")
@export var aoe_damage_multiplier: float = 1.45
@export var aoe_base_damage_fallback: int = 24
@export var aoe_stamina_cost: float = 28.0
@export var aoe_cooldown: float = 3.2
@export var aoe_radius: float = 54.0
@export var aoe_knockback: float = 240.0
