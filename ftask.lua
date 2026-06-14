#!/usr/bin/lua

-- Created by yejq.jiaqiang@gmail.com
-- Simple Multi-Task module for Lua
-- 2026/06/14

local ftime = require "ftime"

local ftable = {} -- fighter task table

local function ft_add(self, ftentry, ftarg, autorun)
	if type(ftentry) ~= "function" then
		io.stderr:write("Error, ftask entry function expected.\n")
		io.stderr:flush()
		return false
	end

	local ctsk = coroutine.create(ftentry)
	if not ctsk then
		io.stderr:write("Error, failed to create lua thread\n")
		io.stderr:flush()
		return false
	end

	local ftsk, upmsec = self.tasks, ftime.uptime()
	local ntask = #ftsk + 1
	ftsk[ntask] = { ['func'] = ftentry, ['thread'] = ctsk,
		['ftarg0'] = ftarg, ['ftarg1'] = ftarg,
		['nextrun'] = upmsec, ["autorun"] = autorun }
	self.taskn = ntask
	return ntask
end

local c_close = function(cor)
	return coroutine.close(cor)
end

local function ft_del(self, ftidx)
	local errmsg = "Error, invalid task index for deletion.\n"
	if type(ftidx) ~= "number" or ftidx ~= math.floor(ftidx) then
		io.stderr:write(errmsg)
		io.stderr:flush()
		return false
	end

	local ntsk = self.taskn
	if ftidx <= 0 or ftidx > ntsk then
		io.stderr:write(errmsg)
		io.stderr:flush()
		return false
	end

	local tsk = table.remove(self.tasks, ftidx)
	if tsk then
		self.taskn = ntsk - 1

		if type(tsk.thread) == "thread" then
			c_close(tsk.thread)
			io.stderr:write(string.format("Warning, destory Lua thread: %d\n", ftidx))
			io.stderr:flush()
		end

		tsk.func, tsk.ftarg0 = nil, nil
		tsk.autorun, tsk.ftarg1 = nil, nil
		tsk.thread, tsk.nextrun = nil, nil
		return true
	end
	return false
end

local function ft_mdelay(_, msec)
	if type(msec) ~= "number" or msec <= 0 then
		io.stderr:write("Error, invalid task mdelay argument.\n")
		io.stderr:flush()
		return false
	end
	return coroutine.yield(msec)
end

local function ft_loop(self, msec, dfunc, darg)
	if type(msec) ~= "number" then msec = -1 end
	if type(dfunc) ~= "function" then dfunc = nil end

	local loop_e = nil
	if msec >= 0 then loop_e = ftime.uptime() + msec end
	msec = nil -- remove local variable
	local gfmt = string.format

	while true do
		local ltn = ftime.uptime()
		if loop_e and ltn >= loop_e then
			break -- loop has timed-out
		end

		local ntsk = self.taskn
		if ntsk <= 0 then
			io.stderr:write("Error, no task to schedule.\n")
			io.stderr:flush()
			ftime.mdelay(500)
			break
		end

		-- determine which task to run
		local fidx, delta = nil, 0x7FFFFFFF
		for lti = 1, ntsk do
			local tsk = self.tasks[lti]
			local diff = tsk.nextrun - ltn
			if delta > diff then
				fidx, delta = lti, diff
			end
		end

		if not fidx then
			io.stderr:write("Error, no task to schedule!\n")
			io.stderr:flush()
			ftime.mdelay(500)
			break
		end

		if loop_e and delta > 0 and (loop_e - ltn) < delta then
			-- we cannot linger any longer :)
			delta = loop_e - ltn
		end

		if delta > 0 then
			local ltm, lte = ltn + delta, ftime.uptime()
			while lte < ltm do
				if dfunc then dfunc(darg, math.floor(ltm - lte))
				else ftime.mdelay(ltm - lte) end
				lte = ftime.uptime()
			end
			ltm, lte = nil, nil -- free local variables
		end

		local ftsk = self.tasks[fidx]
		local okay, ndelay = coroutine.resume(ftsk.thread, ftsk.ftarg0 or fidx)
		ftsk.ftarg0, ltn = nil, ftime.uptime()
		if not okay then
			ndelay = 60000
			io.stderr:write(gfmt("Error, failed to resume Lua thread: %d\n", fidx))
			io.stderr:flush()
		end

		local isdead = coroutine.status(ftsk.thread) == "dead"
		if type(ndelay) ~= "number" or ndelay < 0 then
			ndelay = 180000
			if not isdead then
				io.stderr:write(gfmt("Warning, punish Lua thread: %d\n", fidx))
				io.stderr:flush()
			end
		end

		ftsk.nextrun = ltn + ndelay
		if isdead then
			if ftsk.autorun then
				c_close(ftsk.thread)
				io.stdout:write(gfmt("INFO: restarting Lua thread at %d\n", fidx))
				io.stdout:flush()
				ftsk.thread = coroutine.create(ftsk.func)
				if ftsk.thread then
					ftsk.ftarg0 = ftsk.ftarg1
					ftsk.nextrun = ftime.uptime() + 1000
				else
					self:del(fidx)
				end
			else
				self:del(fidx)
			end
		end
		okay, ndelay = nil, nil
		ftsk, ltn, delta = nil, nil, nil
	end
	return true
end

local function ft_gc(self)
	local ntsk = self.taskn
	if ntsk and ntsk >= 1 then
		for nt = ntsk, 1, -1 do
			self:del(nt)
		end
	end
	self.tasks, self.taskn = nil, nil
end

local ft_mt = { __index = { ["add"] = ft_add, ["del"] = ft_del,
	["mdelay"] = ft_mdelay, ["loop"] = ft_loop }, __gc = ft_gc, }

ftable.newtasks = function ()
	local ftasks = { ['tasks'] = {}, ['taskn'] = 0 }
	setmetatable(ftasks, ft_mt)
	return ftasks
end

local lvstr = _VERSION
if type(lvstr) ~= "string" then lvstr = "Lua 5.4" end
if not string.find(lvstr, "5.4", 1, true) then
	c_close = function(cor)
		cor = nil
		return true
	end
	-- io.stdout:write("Warning, using dummy coroutine close method.\n")
	-- io.stdout:flush()
end
lvstr = nil
return ftable
