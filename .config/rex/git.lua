-- Questions to git about a directory.
local M = {}

-- The top level of the repository that holds dir, or nil when no repository holds it. Only
-- git's "not a git repository" counts as the latter; any other git failure stops the action.
-- name is the program that asks, for the error message.
function M.root(name, dir)
	local result, err = rex.exec({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { timeout = 10 })
	if result == nil then
		error(name .. ": cannot run git: " .. err, 0)
	end
	if result.ok then
		return (result.stdout:gsub("%s+$", ""))
	end
	if result.stderr:find("not a git repository", 1, true) then
		return nil
	end
	error(name .. ": git rev-parse failed in " .. dir .. ": " .. result.stderr, 0)
end

return M
