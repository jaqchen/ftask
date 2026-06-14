/*
 * Created by yejq.jiaqiang@gmail.com
 *
 * Simple Time Methods for Fighter Task
 *
 * 2026/06
 */

#include <errno.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <sys/types.h>
#include <fcntl.h>
#include <unistd.h>
#include <time.h>

#include <lua.h>
#include <lualib.h>
#include <lauxlib.h>

static int ftime_mdelay(lua_State * L)
{
	int ret;
	struct timespec ts;
	unsigned long luai;

	ret = lua_gettop(L);
	if (ret <= 0 || lua_type(L, 1) != LUA_TNUMBER) {
		lua_pushnil(L);
		lua_pushinteger(L, EINVAL);
		return 2;
	}

	luai = (unsigned long) lua_tonumber(L, 1);
	if (luai < 1 || luai >= 604800000) {
		lua_pushnil(L);
		lua_pushinteger(L, ERANGE);
		return 2;
	}

	ts.tv_sec = (time_t) (luai / 1000);
	ts.tv_nsec = (long) ((luai % 1000) * 1000000);
	ret = nanosleep(&ts, NULL);
	if (ret < 0) {
		ret = errno;
		lua_pushnil(L);
		lua_pushinteger(L, ret);
		return 2;
	}

	lua_pushinteger(L, ret);
	return 1;
}

static int ftime_uptime(lua_State * L)
{
	int ret;
	struct timespec ts;
	unsigned long long rval;

	ts.tv_sec = 0;
	ts.tv_nsec = 0;
	ret = clock_gettime(CLOCK_MONOTONIC, &ts);
	if (ret < 0) {
		ret = clock_gettime(CLOCK_BOOTTIME, &ts);
		if (ret < 0) {
			time(&ts.tv_sec);
			ts.tv_nsec = 0;
		}
	}

	ret = lua_gettop(L);
	if (ret >= 1 && lua_toboolean(L, 1)) {
		if (sizeof(lua_Integer) == 0x8)
			lua_pushinteger(L, (lua_Integer) ts.tv_sec);
		else if (ts.tv_sec >= 0 && ts.tv_sec <= 0x7FFFFFFF)
			lua_pushinteger(L, (lua_Integer) ts.tv_sec);
		else
			lua_pushnumber(L, (lua_Number) ts.tv_sec);
		lua_pushinteger(L, (lua_Integer) ts.tv_nsec);
		return 2;
	}

	rval = (unsigned long long) ts.tv_sec;
	rval = (rval * 1000) + (unsigned long long) (ts.tv_nsec / 1000000);
	if (sizeof(lua_Integer) == 0x8)
		lua_pushinteger(L, (lua_Integer) rval);
	else if (rval <= 0x7FFFFFFF)
		lua_pushinteger(L, (lua_Integer) rval);
	else
		lua_pushnumber(L, (lua_Number) rval);
	return 1;
}

static const struct luaL_Reg ftime_funcs[] = {
	{ "mdelay",              ftime_mdelay },
	{ "uptime",              ftime_uptime },
	{ NULL,                  NULL },
};

int luaopen_ftime(lua_State * L)
{
#if LUA_VERSION_NUM == 501
	luaL_register(L, "ftime", ftime_funcs);
#else
	luaL_checkversion(L);
	lua_createtable(L, 0, 2);
	luaL_setfuncs(L, ftime_funcs, 0);
#endif
	return 1;
}
