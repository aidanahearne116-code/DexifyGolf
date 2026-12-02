extends Node
## Root node: swaps between the menu screens and the game.

const MenuScreen = preload("res://scripts/screens/menu_screen.gd")
const ProfilesScreen = preload("res://scripts/screens/profiles_screen.gd")
const SetupScreen = preload("res://scripts/screens/setup_screen.gd")
const GameScreen = preload("res://scripts/screens/game_screen.gd")

var current = null


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    get_tree().auto_accept_quit = false
    go("menu")


func go(screen: String) -> void:
    get_tree().paused = false
    if current != null:
        current.queue_free()
        current = null
    match screen:
        "menu":
            current = MenuScreen.new()
        "profiles":
            current = ProfilesScreen.new()
        "setup":
            current = SetupScreen.new()
        "game":
            current = GameScreen.new()
    current.main = self
    add_child(current)


func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        if current != null and current.has_method("on_back"):
            current.on_back()
        else:
            get_tree().quit()
    elif what == NOTIFICATION_WM_CLOSE_REQUEST:
        get_tree().quit()
