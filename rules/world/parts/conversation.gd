class_name Conversation
extends Part
## Gives a person their own conversation (a ConversationDef id). People without one
## still have the shared choices.

var conversation := ""
var secret_id := ""  # a secret they can sell in the salt rite, or ""
var secret_text := ""
var teaches := ""  # a skill id they can train, or ""
var teaches_recipe := ""  # a RecipeDef id they can show you in the salt rite, or ""
var lore := false  # they know stories of the old world that came with the System (Lore)
