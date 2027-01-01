cmake_minimum_required(VERSION 3.25)
project(reeot_beyond LANGUAGES C CXX)

set(REEOT_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../reeot-ssse" CACHE PATH "The source of the game")
set(REEOT_GAME_DATA "" CACHE PATH "Your game, to build the suits from its files")

add_subdirectory("${REEOT_DIR}/modding" modding)

# A release has no files of the game, so without them PBP is made from our own ones
set(pbp suits/pbp.toml)
set(assets "")
if(REEOT_GAME_DATA)
  set(pbp suits/pbp_game.toml)
  set(assets assets)
endif()

# The mod.toml of the finished mod has no comments
set(manifest "${CMAKE_BINARY_DIR}/mod.toml")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS content/mod.toml ${pbp})
file(READ content/mod.toml text)
file(READ ${pbp} suit)
string(APPEND text "\n${suit}")
string(REGEX REPLACE "\n[ \t]*#[^\n]*" "" text "\n${text}")
string(STRIP "${text}" text)
file(CONFIGURE OUTPUT "${manifest}" CONTENT "@text@\n" @ONLY)

# Game -> assets/
find_file(
  game_package BaseGameplay.pkz
  PATHS "${REEOT_GAME_DATA}" PATH_SUFFIXES Data game/Data
  NO_CACHE NO_DEFAULT_PATH
)
add_executable(beyond_extract EXCLUDE_FROM_ALL extract/main.cpp)
target_link_libraries(beyond_extract PRIVATE pkzlib)
add_custom_target(
  extract
  COMMAND beyond_extract "${game_package}" assets
  WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
  VERBATIM
)

# The files of the mod, and assets/ -> reeot_beyond.pkz
add_executable(beyond src/main.cpp)
target_link_libraries(beyond PRIVATE pkzlib)

reeot_add_mod(reeot_beyond EXTRA "${manifest}" . PACK beyond ${assets})
