extends Node2D

enum STATE{
	BattleStart,
	PlayerTurn,
	EnemyTurn,
	BattleEnd
}

@onready var ShowState = $CurrentState
@onready var EnemyHB = $Enemy/HealthBar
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
	if EnemyHB.value > 50:
		ShowState.text = 'Why the fuck did u hit me man'
	if EnemyHB.value <= 50:
		ShowState.text = "I'm not even evil man wtf"

	await get_tree().create_timer(1.0).timeout
	EnemyHB.value = EnemyHB.value-50
	if EnemyHB.value <= 0:
		changestate(STATE.BattleEnd)
	else:
		changestate(STATE.PlayerTurn)
	


func BattleEnd():
	ShowState.text = 'Battle Ended'
	


func _on_button_pressed() -> void:
	if EnemyHB.value>0:
		changestate(STATE.EnemyTurn)
