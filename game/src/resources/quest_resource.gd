class_name QuestResource
extends Resource
## Data-driven random side quest unlocked through networking or exploration.

@export var id: StringName = &"quest_unnamed"
@export var title: String = "Untitled Side Quest"
@export var giver_name: String = "Deniz"
@export_multiline var description: String = ""
@export var required_subject_tag: StringName = &"istanbul_cat"
@export var reward_money: int = 250
@export var reward_reputation: int = 10
