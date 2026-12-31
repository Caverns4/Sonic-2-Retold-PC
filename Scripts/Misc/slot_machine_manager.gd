class_name SlotMachineManager
extends Node

enum SLOT{SONIC,TAILS,KNUCKLES,EGGMAN,RING,JACKPOT}
# Because Sonic is at offset 0, a dup entry must be present or else he would simply never be reachable.

var all_slot_machines: Array[Node2D] = []
## The target position of each reel.
var slot_targets: Array = [SLOT.SONIC,SLOT.TAILS,SLOT.KNUCKLES]
var slot_offsets: Array = [SLOT.SONIC,SLOT.TAILS,SLOT.KNUCKLES]

const SPIN_SPEED: float = 8.0
const SPIN_TIME_ARRAY: Array[float] = [1,2,3]
const IDLE_TIME: float = 5.0

## The time remaining when the reel is in an idle state, not triggered and not moving.
var idle_timer: float = 0.0
## The time the reels are forced into a spinning state before they are allowed to settle.
var remaining_time: Array[float] = [3,2,1]
## If this slot is in use by a Slot Cage.
var is_in_use: bool = false
## If the machine was activated by the player, a slot cage is saved to send the OK to.
var slot_cage: SlotMachineCage = null


enum STATE{IDLE,ROLLING,WAITING}
var state: STATE = STATE.IDLE


func _ready() -> void:
	Global.character_reels = self
	remaining_time = SPIN_TIME_ARRAY.duplicate(true)
	for child in get_children():
		if child.is_in_group("SlotMachine"):
			all_slot_machines.append(child)

func _process(delta: float) -> void:
	match state:
		STATE.IDLE:
			if idle_timer > 0.0:
				idle_timer -= delta
			else:
				print("Start rolling")
				state = STATE.ROLLING
				remaining_time = SPIN_TIME_ARRAY.duplicate()
				slot_targets = determine_each_slot()
				print(slot_targets)
		STATE.ROLLING:
			var step: float = delta * SPIN_SPEED
			for i in remaining_time.size():
				if remaining_time[i] >= 0.0:
					remaining_time[i] -= delta
			# Roll reels until force_spin_timmes and the offset is correct.
			for i in slot_offsets.size():
				if remaining_time[i] > 0.0:
					slot_offsets[i] += step
				elif slot_offsets[i] != slot_targets[i]:
					var prev_val: float = wrapf(slot_offsets[i],-1,SLOT.JACKPOT)
					slot_offsets[i] += step
					var next_val: float = prev_val + step
					#if prev_val <= slot_targets[i] and next_val > slot_targets[i]:
					if snappedf(prev_val,0.1):
						slot_offsets[i] = slot_targets[i]
					#slot_offsets[i] = fposmod(slot_offsets[i] + step, float(SLOT.size())) 
			if slot_offsets == slot_targets:
				if slot_cage:
					state = STATE.WAITING
					_on_spin_finished()
				else:
					idle_timer = 5.0
					state = STATE.IDLE
		STATE.WAITING:
			pass
	_setup_child_graphics()

func _on_prize_given() -> void:
	slot_cage.PrizeGiven.disconnect(_on_prize_given)
	slot_cage = null
	is_in_use = false
	idle_timer = IDLE_TIME
	state = STATE.IDLE

func _on_spin_finished() -> void:
	if slot_offsets == slot_targets:
		idle_timer = IDLE_TIME
		if slot_cage:
			if slot_cage.has_method("reward_player"):
				slot_cage.reward_player()

## Update the slot machine's graphics to match the needed frames.
func _setup_child_graphics() -> void:
	for this_machine in all_slot_machines:
		var slot_id: int = 0
		for pic: Sprite2D in this_machine.get_children(true):
			pic.region_rect = Rect2(0,slot_offsets[slot_id]*32,32,32)
			slot_id += 1


func roll_character_slots(result: Array, user: Node2D) -> void:
	idle_timer = 0.0
	state = STATE.ROLLING
	slot_cage = user
	slot_cage.PrizeGiven.connect(_on_prize_given)
	is_in_use = true
	remaining_time = SPIN_TIME_ARRAY.duplicate()
	slot_targets = result


func determine_each_slot() -> Array[int]:
	var a: int = randi_range(0,SLOT.size()-1)
	var b: int = randi_range(0,SLOT.size()-1)
	var c: int = randi_range(0,SLOT.size()-1)
	var d: Array[int] = [a,b,c]
	return d
