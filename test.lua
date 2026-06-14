#!/usr/bin/lua

local ftask = require "ftask"
local cfmt  = string.format

local task1 = ftask.newtasks()

local function task_1(arg1)
	io.stdout:write(cfmt("[%s] Task 1 started with argument: %s\n", os.date(), arg1))
	io.stdout:flush()
	local cnt = 6
	while cnt < 11 do
		cnt = cnt + 1
		task1:mdelay(1000)
		io.stdout:write(cfmt("[%s] Task 1 running happily! %d\n", os.date(), cnt))
		io.stdout:flush()
	end
	return nil
end

local function task_2(arg2)
	io.stdout:write(cfmt("[%s] Task 2 started with type: %s\n", os.date(), type(arg2)))
	io.stdout:flush()
	local cnt = 0
	while cnt < 5 do
		cnt = cnt + 1
		task1:mdelay(1500)
		io.stdout:write(cfmt("[%s] Task 2 running happily! %d\n", os.date(), cnt))
		io.stdout:flush()
	end
	return nil
end

task1:add(task_1, "Hello World", true)
task1:add(task_2, {[1] = 1, [2] = 2}, false)
while true do
	task1:loop(60000, nil, nil)
end
