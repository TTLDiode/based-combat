extends Node2D

enum STATE{
	BattleStart,
	PlayerTurn,
	EnemyTurn,
	BattleEnd
}

@onready var ShowState = $CurrentState
var current_state: STATE = STATE.BattleStart

func _ready() -> void:
	ShowState.text = 'Battle Start!'




func StateManager():
	match current_state:
		STATE.BattleStart: BattleStart()
		STATE.PlayerTurn: PlayerTurn()
		STATE.EnemyTurn: EnemyTurn()
		STATE.BattleEnd: BattleEnd()
	
	

func changestate(new_state: STATE) -> void:
	if new_state == current_state:
		return
	current_state = new_state
	StateManager()
	#entry actions 
func BattleStart():
	changestate(STATE.PlayerTurn)
	

func PlayerTurn():
	ShowState.text = 'Player Turn'

	
func EnemyTurn():
	ShowState.text = 'Enemy Turn'
	await get_tree().create_timer(1.0).timeout

	


func BattleEnd():
	ShowState.text = 'Battle Ended'
	
