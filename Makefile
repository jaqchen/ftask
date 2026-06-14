# Created by yejq.jiaqiang@gmail.com
# Simple Makefile for ftask/ftime
# 2026/06

MAKEFLAGS            += -r -R
CC                    = gcc
CFLAGS                = -Wall -fPIC -O2 -fno-omit-frame-pointer -D_GNU_SOURCE $(EXTRA_CFLAGS)
TARGETS               = ftime.so

.PHONY: all clean
all: $(TARGETS)

ftime.so: ftime.c
	$(CC) $(CFLAGS) -shared -Wl,-soname=$@ -o $@ $^

clean:
	rm -rf $(TARGETS)
