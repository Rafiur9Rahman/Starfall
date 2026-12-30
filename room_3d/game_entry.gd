extends RefCounted
## A one-use local scene handoff. Never a filesystem or network format.
const TITLE := "res://room_3d/opening.tscn"
const ROOM := "res://room_3d/room.tscn"
const CHOICE := &"starfall_game_entry"
const RETURN_MESSAGE := &"starfall_return_message"
enum { NEW, SAVED, HOST, JOIN, TOUR }
