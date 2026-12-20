class_name ConversationDef
extends Resource
## A conversation as data, like Caves of Qud's conversation XML. Talk runs it and adds the
## shared choices (give, ask to follow, goodbye; trade in Bones 2's trade step) to its start.
##
## nodes: node id -> {
##   "text": String,
##   "variants": [{"if": [condition...], "text": String}]  (first that holds replaces text),
##   "choices": [{"id", "text", "if": [condition...], "do": [action...], "goto": node id or "end"}]
## }
## A choice with no goto returns to "start". A node with no choices gets a way back.
## Conditions and actions are one-key dictionaries; see Talk.CONDITIONS and Talk.ACTIONS.

@export var id := ""
@export var nodes: Dictionary = {}
