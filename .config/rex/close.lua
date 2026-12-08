-- Closing keys. Every key that closes a pane, tab or session asks in the command palette
-- first. Cancel is the first row, so Return alone closes nothing: move to Close, or type
-- "cl", then Return. Rex has no setting for this; its own check asks only when the target
-- has working, blocked, unread or just-finished programs, and it still asks after this one
-- in that case. Closing with the mouse or from a sidebar menu goes straight to Rex.

-- Asks the question and returns whether the person chose Close.
local function ask_to_close(question)
	local answer, why, detail = rex.ui.pick({
		title = question,
		items = {
			{ id = "cancel", title = "Cancel" },
			{ id = "close", title = "Close" },
		},
	})
	if answer == nil and why ~= "cancelled" then
		error("close prompt got no answer: " .. why .. (detail and (": " .. detail) or ""))
	end
	return answer == "close"
end

-- Defines an action that asks the question, then has the app run close_action.
local function define_close_action(name, title, question, close_action)
	rex.action({
		name = name,
		title = title,
		run = function()
			if ask_to_close(question) then
				rex.client.queue(close_action)
			end
		end,
	})
end

-- client.close closes the focused pane, and with it the tab when it was the tab's only pane.
define_close_action("close_active", "Close (Ask First)", "Close the active pane?", "client.close")
define_close_action(
	"close_session",
	"Close Session (Ask First)",
	"Close this session and every tab in it?",
	"session.close"
)

rex.bind("cmd+w", "close_active")
rex.bind("ctrl+q>x", "close_active")
rex.bind("shift+cmd+w", "close_session")

-- Rex closes the whole tab on alt+cmd+w without asking; cmd+w is enough, so the key does nothing.
rex.unbind("alt+cmd+w")
-- shift+cmd+w was Rex's key for closing the window; it gets no key. cmd+q quits instead,
-- which also leaves every session running on the server.
