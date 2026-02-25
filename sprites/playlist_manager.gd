extends Control
class_name PlaylistManager

@export var plMenu : playlistMenu
@export var songMenu : songControl
@export var PlaylistName : TextEdit
@export var PlaylistDesc : TextEdit
@export var icon : TextureRect
@export var ChangeIcon : TextureButton
@export var NameError : RichTextLabel
@export var RemoveIcon : Button
@export var confirm : Button

var editing := false
var editId := 0
var defaultIcon : String = "res://assets/playlistIcon/playlist.png"
var currentPath : String = "res://assets/playlistIcon/playlist.png"

func makePlaylist():
	confirm.text = "Create Playlist"
	visible = true

func editPlaylist(playlist : Dictionary):
	PlaylistName.text = playlist.get("name")
	confirm.text = "Edit Playlist"
	PlaylistDesc.text = playlist.get("description", "")
	var i = Image.new()
	i.load(playlist.get("file_path"))
	icon.texture = ImageTexture.create_from_image(i)
	visible = true
	

func ChangePlaylistIcon() -> void:
	GlobalFileDialog.visible = true
	await GlobalFileDialog.file_selected
	var i = Image.new()
	var path = GlobalFileDialog.get_current_path()
	currentPath = path
	i.load(path)
	icon.texture = ImageTexture.create_from_image(i)
	RemoveIcon.visible = true


func removeIcon() -> void:
	var i = Image.new()
	i.load(defaultIcon)
	currentPath = "res://assets/playlistIcon/playlist.png"
	icon.texture = ImageTexture.create_from_image(i)
	RemoveIcon.visible = false

func confirmPlaylist() -> void:
	NameError.visible = false;
	if PlaylistName.text == "": NameError.visible = true; return;
	if !editing:
		DbManager.create_playlist(PlaylistName.text, PlaylistDesc.text, currentPath)
		plMenu.refresh()
		plMenu.select(DbManager.db.last_insert_rowid)
		songMenu.playlistId = DbManager.db.last_insert_rowid
	else:
		editing = false
		DbManager.db.query_with_bindings("UPDATE playlists SET name = ?, description = ?, file_path = ? WHERE id=?", [PlaylistName.text, PlaylistDesc.text, currentPath, editId])
		plMenu.refresh()
		plMenu.select(editId)
		songMenu.playlistId = editId
	PlaylistName.text = ""
	PlaylistDesc.text = ""
	removeIcon()
	visible = false
