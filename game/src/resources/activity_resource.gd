class_name ActivityResource
extends Resource
## Pluggable real-life activity / hustle definition for Neon Bosphorus.
## Drop a new .tres under data/activities/ to add photography, coding, networking, or future gigs.

enum Category {
	PHOTOGRAPHY,
	CODING,
	NETWORKING,
	COZY_ERRAND,
}

@export var id: StringName = &"activity_unnamed"
@export var display_name: String = "Side Hustle"
@export var category: Category = Category.COZY_ERRAND
@export_multiline var description: String = ""
@export var energy_cost: int = 10
@export var duration_minutes: int = 30
@export var base_payout: int = 120
@export var reputation_reward: int = 5
