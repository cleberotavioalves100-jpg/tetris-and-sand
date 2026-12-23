extends Node2D

const COLS := 10
const ROWS := 20
const SHAPES := [
	[[1,1,1,1]],
	[[1,1],[1,1]],
	[[0,1,0],[1,1,1]],
	[[1,0,0],[1,1,1]],
	[[0,0,1],[1,1,1]],
	[[0,1,1],[1,1,0]],
	[[1,1,0],[0,1,1]]
]
const COLORS := [Color("#36c9f0"), Color("#f5d547"), Color("#aa75ee"), Color("#4c83ed"), Color("#ed9945"), Color("#62d58a"), Color("#e76575")]
const CELL := 27.0

var boards: Array = []
var sands: Array = []
var current_piece: Array = []
var piece_color := 0
var piece_x := 3
var piece_y := 0
var mode := "menu"
var active_player := 0
var scores := [0, 0]
var game_over := false
var drop_timer := 0.0
var drop_interval := 0.55
var sand_tick := 0.0
var notice := ""
var notice_timer := 0.0
var touch_buttons: Array[Rect2] = []

func _ready() -> void:
	_reset_boards()
	set_process(true)
	queue_redraw()

func _reset_boards() -> void:
	boards.clear()
	sands.clear()
	for p in range(2):
		var b: Array = []
		var s: Array = []
		for y in range(ROWS):
			var row: Array = []
			var sr: Array = []
			for x in range(COLS):
				row.append(-1)
				sr.append(false)
			b.append(row)
			s.append(sr)
		boards.append(b)
		sands.append(s)

func _start_game(selected_mode: String) -> void:
	mode = selected_mode
	active_player = 0
	scores = [0, 0]
	game_over = false
	drop_timer = 0.0
	_reset_boards()
	_spawn_piece()
	queue_redraw()

func _spawn_piece() -> void:
	current_piece = SHAPES[randi() % SHAPES.size()].duplicate(true)
	piece_color = randi() % COLORS.size()
	piece_x = 3
	piece_y = 0
	if _collides(piece_x, piece_y, current_piece, boards[active_player]):
		game_over = true
		notice = "GAME OVER"
		notice_timer = 3.0

func _collides(px: int, py: int, shape: Array, board: Array) -> bool:
	for y in range(shape.size()):
		for x in range(shape[y].size()):
			if shape[y][x] == 0:
				continue
			var bx := px + x
			var by := py + y
			if bx < 0 or bx >= COLS or by >= ROWS:
				return true
			if by >= 0 and board[by][bx] != -1:
				return true
	return false

func _process(delta: float) -> void:
	if notice_timer > 0.0:
		notice_timer -= delta
	if mode != "menu" and not game_over:
		drop_timer += delta
		if drop_timer >= drop_interval:
			drop_timer = 0.0
			_step_down()
		if mode == "sand":
			sand_tick += delta
			if sand_tick >= 0.035:
				sand_tick = 0.0
				_simulate_sand()
	queue_redraw()

func _step_down() -> void:
	if not _collides(piece_x, piece_y + 1, current_piece, boards[active_player]):
		piece_y += 1
	else:
		_lock_piece()

func _lock_piece() -> void:
	var board: Array = boards[active_player]
	var sand_board: Array = sands[active_player]
	for y in range(current_piece.size()):
		for x in range(current_piece[y].size()):
			if current_piece[y][x] == 1:
				var bx := piece_x + x
				var by := piece_y + y
				if by >= 0 and by < ROWS:
					if mode == "sand":
						sand_board[by][bx] = true
					else:
						board[by][bx] = piece_color
	var cleared := _clear_lines(board, sand_board)
	scores[active_player] += 10 + cleared * 100
	if mode == "multiplayer":
		if cleared > 0:
			_send_attack(1 - active_player, cleared)
		active_player = 1 - active_player
		notice = "PLAYER " + str(active_player + 1) + "'S TURN"
		notice_timer = 1.0
	_spawn_piece()

func _clear_lines(board: Array, sand_board: Array) -> int:
	var cleared := 0
	for y in range(ROWS - 1, -1, -1):
		var full := true
		for x in range(COLS):
			if board[y][x] == -1 and not sand_board[y][x]:
				full = false
				break
		if full:
			board.remove_at(y)
			sand_board.remove_at(y)
			var empty: Array = []
			var empty_sand: Array = []
			for x in range(COLS):
				empty.append(-1)
				empty_sand.append(false)
			board.push_front(empty)
			sand_board.push_front(empty_sand)
			cleared += 1
			y += 1
	return cleared

func _send_attack(target: int, lines: int) -> void:
	var board: Array = boards[target]
	for n in range(min(lines, 3)):
		board.pop_front()
		var row: Array = []
		var hole := randi() % COLS
		for x in range(COLS):
			row.append(-1 if x == hole else 6)
		board.append(row)

func _simulate_sand() -> void:
	var s: Array = sands[active_player]
	var b: Array = boards[active_player]
	for y in range(ROWS - 2, -1, -1):
		for x in range(COLS):
			if s[y][x] and b[y][x] == -1:
				if not s[y + 1][x] and b[y + 1][x] == -1:
					s[y][x] = false
					s[y + 1][x] = true
				else:
					var dirs := [-1, 1]
					dirs.shuffle()
					for d in dirs:
						var nx := x + d
						if nx >= 0 and nx < COLS and not s[y + 1][nx] and b[y + 1][nx] == -1:
							s[y][x] = false
							s[y + 1][nx] = true
							break

func _move(dx: int) -> void:
	if mode == "menu" or game_over:
		return
	if not _collides(piece_x + dx, piece_y, current_piece, boards[active_player]):
		piece_x += dx

func _rotate() -> void:
	if mode == "menu" or game_over:
		return
	var rotated: Array = []
	for x in range(current_piece[0].size()):
		var row: Array = []
		for y in range(current_piece.size() - 1, -1, -1):
			row.append(current_piece[y][x])
		rotated.append(row)
	if not _collides(piece_x, piece_y, rotated, boards[active_player]):
		current_piece = rotated

func _hard_drop() -> void:
	if mode == "menu" or game_over:
		return
	while not _collides(piece_x, piece_y + 1, current_piece, boards[active_player]):
		piece_y += 1
	_lock_piece()

func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101522"))
	if mode == "menu":
		_draw_menu(size)
		return
	var board_left := (size.x - COLS * CELL) * 0.5
	var board_top := 105.0
	draw_string(ThemeDB.fallback_font, Vector2(18, 38), "TETRIS AND SAND", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color.WHITE)
	var mode_label := "SAND MODE" if mode == "sand" else ("TURN BATTLE" if mode == "multiplayer" else "CLASSIC MODE")
	draw_string(ThemeDB.fallback_font, Vector2(18, 68), mode_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#9fb5d8"))
	if mode == "multiplayer":
		draw_string(ThemeDB.fallback_font, Vector2(18, 91), "PLAYER " + str(active_player + 1) + "  |  P1 " + str(scores[0]) + "  P2 " + str(scores[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ffd66b"))
	else:
		draw_string(ThemeDB.fallback_font, Vector2(18, 91), "SCORE  " + str(scores[active_player]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ffd66b"))
	var board_rect := Rect2(board_left - 3, board_top - 3, COLS * CELL + 6, ROWS * CELL + 6)
	draw_rect(board_rect, Color("#34445e"), false, 3)
	var board: Array = boards[active_player]
	var sand_board: Array = sands[active_player]
	for y in range(ROWS):
		for x in range(COLS):
			var r := Rect2(board_left + x * CELL, board_top + y * CELL, CELL - 1, CELL - 1)
			if sand_board[y][x]:
				draw_rect(r, Color("#e8c16b"))
			elif board[y][x] >= 0:
				draw_rect(r, COLORS[board[y][x]])
			else:
				draw_rect(r, Color("#1b2638"), false, 1)
	if not game_over:
		for y in range(current_piece.size()):
			for x in range(current_piece[y].size()):
				if current_piece[y][x] == 1:
					var r := Rect2(board_left + (piece_x + x) * CELL, board_top + (piece_y + y) * CELL, CELL - 1, CELL - 1)
					draw_rect(r, Color("#f5f7ff"))
	_draw_controls(size)
	if notice_timer > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(0, size.y * 0.47), notice, HORIZONTAL_ALIGNMENT_CENTER, size.x, 25, Color("#ffffff"))

func _draw_menu(size: Vector2) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(0, 170), "TETRIS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 42, Color("#f5d547"))
	draw_string(ThemeDB.fallback_font, Vector2(0, 215), "AND SAND", HORIZONTAL_ALIGNMENT_CENTER, size.x, 35, Color("#e8c16b"))
	draw_string(ThemeDB.fallback_font, Vector2(0, 270), "Choose your game mode", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color("#b9c8df"))
	_draw_button(Rect2(65, 330, size.x - 130, 62), "CLASSIC")
	_draw_button(Rect2(65, 410, size.x - 130, 62), "SAND MODE")
	_draw_button(Rect2(65, 490, size.x - 130, 62), "2 PLAYER TURN BATTLE")
	draw_string(ThemeDB.fallback_font, Vector2(0, 610), "Move: arrows / A-D    Rotate: up / W", HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color("#8fa1bd"))
	draw_string(ThemeDB.fallback_font, Vector2(0, 632), "Drop: space    Touch controls included", HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color("#8fa1bd"))

func _draw_button(rect: Rect2, label: String) -> void:
	draw_rect(rect, Color("#263b59"))
	draw_rect(rect, Color("#6687b5"), false, 2)
	draw_string(ThemeDB.fallback_font, Vector2(rect.position.x, rect.position.y + 38), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 17, Color.WHITE)

func _draw_controls(size: Vector2) -> void:
	var y := size.y - 105
	_draw_button(Rect2(12, y, 76, 58), "LEFT")
	_draw_button(Rect2(98, y, 76, 58), "RIGHT")
	_draw_button(Rect2(size.x - 174, y, 76, 58), "ROTATE")
	_draw_button(Rect2(size.x - 88, y, 76, 58), "DROP")
	_draw_button(Rect2(12, size.y - 35, 110, 26), "MENU")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_LEFT, KEY_A: _move(-1)
			KEY_RIGHT, KEY_D: _move(1)
			KEY_DOWN, KEY_S: _step_down()
			KEY_UP, KEY_W: _rotate()
			KEY_SPACE: _hard_drop()
			KEY_ESCAPE:
				mode = "menu"
	if event is InputEventScreenTouch and event.pressed:
		_handle_touch(event.position)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_touch(event.position)

func _handle_touch(pos: Vector2) -> void:
	var size := get_viewport_rect().size
	if mode == "menu":
		if pos.y >= 330 and pos.y < 392:
			_start_game("classic")
		elif pos.y >= 410 and pos.y < 472:
			_start_game("sand")
		elif pos.y >= 490 and pos.y < 552:
			_start_game("multiplayer")
		return
	var y := size.y - 105
	if pos.y >= y and pos.y < y + 60:
		if pos.x < 92:
			_move(-1)
		elif pos.x < 180:
			_move(1)
		elif pos.x >= size.x - 180 and pos.x < size.x - 94:
			_rotate()
		elif pos.x >= size.x - 94:
			_hard_drop()
	elif pos.y >= size.y - 40 and pos.x < 130:
		mode = "menu"
