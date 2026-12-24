class_name HistoryTextDef
extends Resource
## How one kind of history event is written (HistoryWriter): a plain chronicle, one used when the
## event has a cause (`#cause#` is the cause's gist), a carving in the winners' voice, and a short
## gist for when a later event names this one as its cause. Slots: HistoryWriter.SLOTS.

@export var key: String = ""
@export var chronicle: PackedStringArray = []
@export var chronicle_caused: PackedStringArray = []
@export var carving: PackedStringArray = []
@export var gist: PackedStringArray = []
