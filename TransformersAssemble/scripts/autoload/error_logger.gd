extends Node

## Sistema de logs para depuración: guarda errores y mensajes en una carpeta de logs.
## Se registra como autoload para estar disponible desde cualquier script.

const LOG_DIR := "user://logs/"
var log_file: FileAccess = null

func _ready() -> void:
	_dir_make_logs()
	_open_log_file()

func _dir_make_logs() -> void:
	var dir := DirAccess.open(LOG_DIR)
	if dir == null:
		var parent := DirAccess.open("user://")
		if parent:
			parent.make_dir("logs")

func _open_log_file() -> void:
	var timestamp := Time.get_datetime_dict_from_system()
	var timestamp_str := "%04d-%02d-%02d_%02d-%02d-%02d" % [
		timestamp.year, timestamp.month, timestamp.day,
		timestamp.hour, timestamp.minute, timestamp.second
	]
	log_file = FileAccess.open(LOG_DIR + "debug_" + timestamp_str + ".log", FileAccess.WRITE)
	if log_file:
		log_file.store_line("=== Log iniciado: " + timestamp_str + " ===")

func log(message: String) -> void:
	if log_file == null:
		_open_log_file()
	if log_file:
		var timestamp := Time.get_time_dict_from_system()
		var ts := "%02d:%02d:%02d" % [timestamp.hour, timestamp.minute, timestamp.second]
		log_file.store_line("[" + ts + "] " + message)
		log_file.flush()
	print("[ErrorLogger] " + message)

func log_error(message: String) -> void:
	if log_file == null:
		_open_log_file()
	if log_file:
		var timestamp := Time.get_time_dict_from_system()
		var ts := "%02d:%02d:%02d" % [timestamp.hour, timestamp.minute, timestamp.second]
		log_file.store_line("[ERROR] [" + ts + "] " + message)
		log_file.flush()
	print("[ErrorLogger][ERROR] " + message)

func close() -> void:
	if log_file:
		log_file.store_line("=== Log cerrado ===")
		log_file.close()
		log_file = null

func _exit_tree() -> void:
	close()
