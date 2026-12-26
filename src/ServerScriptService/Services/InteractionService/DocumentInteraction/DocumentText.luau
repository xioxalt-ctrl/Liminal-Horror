--!strict
-- Path:     ServerScriptService.Services.InteractionService.DocumentInteraction.DocumentText (ModuleScript)
-- Purpose:  Every readable page. The key is the name of the Part tagged "Document".
-- Depends:  nothing. (Text cannot live in attributes: under Server Authority they hold 50 characters at most.)
return table.freeze({
	Document_Notice = {
		Title = "NIGHT SHIFT NOTICE",
		Body = "The stairwell locks when the power fails.\n\nRestore the breakers in the south-east room, then use a badge on the reader beside the stairwell door.\n\nOnly one badge still works. We are not sure whose.",
	},
	Document_StaffList = {
		Title = "STAFF LIST, THIS FLOOR",
		Body = "R. Okafor\nT. Lindqvist\nJ. Marsh\nA. Petrov\nD. Iwu\nS. Castellan\n\nSix people. Please stop asking.",
	},
	Document_SeatingPlan = {
		Title = "SEATING PLAN",
		Body = "1  Okafor\n2  Marsh\n3  Petrov\n4  Iwu\n5  Castellan\n6  Lindqvist\n7  Vale\n\nThe desk at the east end of the hall is always warm.",
	},
	Document_HiddenNote = {
		Title = "UNSIGNED NOTE",
		Body = "There is no meeting room on this side of the corridor.\n\nI have booked it for 3:07.\n\nThey said you would come.",
	},
}) :: { [string]: { Title: string, Body: string } }
