INCLUDE_CJSON=1
INCLUDE_SHMVAR=1
# Lua 5.4 interpreter (vendored sources, used by the Flam story reader)
SOURCES := lua
include ../common/config.mk

TARGET = storyTeller
CFLAGS := $(CFLAGS) -DLUA_USE_POSIX
LDFLAGS := $(LDFLAGS) -lpthread -lm -lSDL2 -lSDL2_image -lSDL2_ttf -lSDL2_gfx -l:libmpg123.so.0

include ../common/commands.mk
include ../common/recipes.mk
