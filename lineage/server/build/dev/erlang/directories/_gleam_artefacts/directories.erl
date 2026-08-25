-module(directories).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([tmp_dir/0, home_dir/0, cache_dir/0, config_dir/0, config_local_dir/0, data_dir/0, data_local_dir/0, executable_dir/0, preference_dir/0, runtime_dir/0, state_dir/0]).

-file("src/directories.gleam", 16).
-spec check_dirs(list(binary())) -> {ok, binary()} | {error, nil}.
-doc(~" Return the first directory from the list that exists, or Nil").
check_dirs(Paths) ->
    _pipe = Paths,
    _pipe@1 = gleam@list:filter(_pipe, fun(A) ->
        not gleam@string:is_empty(A) andalso gleam@result:unwrap(simplifile:is_directory(A), false)
    end),
    gleam@list:first(_pipe@1).

-file("src/directories.gleam", 11).
-spec check_dir_from_env(list(binary())) -> {ok, binary()} | {error, nil}.
-doc(~" Return the first environment variable from the list
 that is set and is a valid directory").
check_dir_from_env(Vars) ->
    _pipe = Vars,
    _pipe@1 = gleam@list:filter_map(_pipe, fun envoy_ffi:get/1),
    check_dirs(_pipe@1).

-file("src/directories.gleam", 24).
-spec get_env(binary()) -> binary().
get_env(Var) ->
    gleam@result:unwrap(envoy_ffi:get(Var), ~"").

-file("src/directories.gleam", 28).
-spec home_dir_path(binary()) -> binary().
home_dir_path(Path) ->
    <<(get_env(~"HOME"))/binary, Path/binary>>.

-file("src/directories.gleam", 32).
-spec other_os_message(binary()) -> {ok, binary()} | {error, nil}.
other_os_message(Other_os) ->
    gleam_stdlib:print_error(<<<<"[WARN][directories] Operating system '"/utf8, Other_os/binary>>/binary, "' is not supported by this library"/utf8>>),
    {error, nil}.

-file("src/directories.gleam", 48).
-spec tmp_dir() -> {ok, binary()} | {error, nil}.
-doc(~" Returns the path to a temporary directory
 
 It'll first check `%TMPDIR%`, `%TEMP%`, `%TMP%`, and return the first one that is a valid directory
 
 If that fails, It'll check `C:\\TEMP`, `C:\\TMP`, `\\TEMP`, `\\TMP` on windows.
 
 On MacOS, Linux, and FreeBSD, it'll check `/tmp`, `/var/tmp`, `/usr/tmp`,").
tmp_dir() ->
    case check_dir_from_env([~"TMPDIR", ~"TEMP", ~"TMP"]) of
        {ok, Path} ->
            {ok, Path};

        {error, nil} ->
            case platform:os() of
                win32 ->
                    check_dirs([~"C:\\TEMP", ~"C:\\TMP", ~"\\TEMP", ~"\\TMP"]);

                darwin ->
                    check_dirs([~"/tmp", ~"/var/tmp", ~"/usr/tmp"]);

                linux ->
                    check_dirs([~"/tmp", ~"/var/tmp", ~"/usr/tmp"]);

                free_bsd ->
                    check_dirs([~"/tmp", ~"/var/tmp", ~"/usr/tmp"]);

                open_bsd ->
                    check_dirs([~"/tmp", ~"/var/tmp", ~"/usr/tmp"]);

                sun_os ->
                    check_dirs([~"/tmp", ~"/var/tmp", ~"/usr/tmp"]);

                aix ->
                    check_dirs([~"/tmp", ~"/var/tmp", ~"/usr/tmp"]);

                {other_os, Os} ->
                    other_os_message(Os)
            end
    end.

-file("src/directories.gleam", 74).
-spec home_dir() -> {ok, binary()} | {error, nil}.
-doc(~" Returns the path to the user's home directory
 
 It'll check `%UserProfile%` and `%Profile%` on windows, returning first one that is a valid directory
 
 On MacOS, Linux, and FreeBSD, it'll return the value of `$HOME` if it exists").
home_dir() ->
    case platform:os() of
        win32 ->
            check_dir_from_env([~"UserProfile", ~"Profile"]);

        darwin ->
            check_dir_from_env([~"HOME"]);

        linux ->
            check_dir_from_env([~"HOME"]);

        free_bsd ->
            check_dir_from_env([~"HOME"]);

        open_bsd ->
            check_dir_from_env([~"HOME"]);

        sun_os ->
            check_dir_from_env([~"HOME"]);

        aix ->
            check_dir_from_env([~"HOME"]);

        {other_os, Os} ->
            other_os_message(Os)
    end.

-file("src/directories.gleam", 94).
-spec cache_dir() -> {ok, binary()} | {error, nil}.
-doc(~" Returns the path to the user-specific cache directory
 
 On Windows, it'll return the value of `%APPDATA%` if it exists
 
 On MacOS, it'll return value of `$HOME/Library/Caches` if it exists
 
 On Linux and FreeBSD, it'll check `$XDG_CACHE_HOME` and `$HOME/.cache`, returning the first one that is a valid directory").
cache_dir() ->
    case platform:os() of
        win32 ->
            check_dir_from_env([~"APPDATA"]);

        darwin ->
            check_dirs([<<(get_env(~"HOME"))/binary, "/Library/Caches"/utf8>>]);

        linux ->
            check_dirs([get_env(~"XDG_CACHE_HOME"), home_dir_path(~"/.cache")]);

        free_bsd ->
            check_dirs([get_env(~"XDG_CACHE_HOME"), home_dir_path(~"/.cache")]);

        open_bsd ->
            check_dirs([get_env(~"XDG_CACHE_HOME"), home_dir_path(~"/.cache")]);

        sun_os ->
            check_dirs([get_env(~"XDG_CACHE_HOME"), home_dir_path(~"/.cache")]);

        aix ->
            check_dirs([get_env(~"XDG_CACHE_HOME"), home_dir_path(~"/.cache")]);

        {other_os, Os} ->
            other_os_message(Os)
    end.

-file("src/directories.gleam", 115).
-spec config_dir() -> {ok, binary()} | {error, nil}.
-doc(~" Returns the path to the user-specific config directory. This directory may be synced across computers
 
 On Windows, it'll return the value of `%APPDATA%` if it exists
 
 On MacOS, it'll return the value of `$HOME/Library/Application Support` if it exists
 
 On Linux and FreeBSD, it'll check `$XDG_CONFIG_HOME` and `$HOME/.config`, returning the first one that is a valid directory").
config_dir() ->
    case platform:os() of
        win32 ->
            check_dir_from_env([~"APPDATA"]);

        darwin ->
            check_dirs([<<(get_env(~"HOME"))/binary, "/Library/Application Support"/utf8>>]);

        linux ->
            check_dirs([get_env(~"XDG_CONFIG_HOME"), home_dir_path(~"/.config")]);

        free_bsd ->
            check_dirs([get_env(~"XDG_CONFIG_HOME"), home_dir_path(~"/.config")]);

        open_bsd ->
            check_dirs([get_env(~"XDG_CONFIG_HOME"), home_dir_path(~"/.config")]);

        sun_os ->
            check_dirs([get_env(~"XDG_CONFIG_HOME"), home_dir_path(~"/.config")]);

        aix ->
            check_dirs([get_env(~"XDG_CONFIG_HOME"), home_dir_path(~"/.config")]);

        {other_os, Os} ->
            other_os_message(Os)
    end.

-file("src/directories.gleam", 137).
-spec config_local_dir() -> {ok, binary()} | {error, nil}.
-doc(~" Returns the path to the user-specific local config directory. Similar to `config_dir`, except Windows won't sync it when connected to a domain with a roaming profile
 
 On Windows, it'll return the value of `%LOCALAPPDATA%` if it exists
 
 On MacOS, it'll return the value of `$HOME/Library/Application Support` if it exists
 
 On Linux and FreeBSD, it'll check `$XDG_CONFIG_HOME` and `$HOME/.config`, returning the first one that is a valid directory").
config_local_dir() ->
    case platform:os() of
        win32 ->
            check_dir_from_env([~"LOCALAPPDATA"]);

        _ ->
            config_dir()
    end.

-file("src/directories.gleam", 151).
-spec data_dir() -> {ok, binary()} | {error, nil}.
-doc(~" Returns the path to the user-specific data directory. This directory may be synced across computers
 
 On Windows, it'll return the value of `%APPDATA%` if it exists
 
 On MacOS, it'll return the value of `$HOME/Library/Application Support` if it exists
 
 On Linux and FreeBSD, it'll check `$XDG_DATA_HOME``and $HOME/.local/share, returning the first one that is a valid directory").
data_dir() ->
    case platform:os() of
        linux ->
            check_dirs([get_env(~"XDG_DATA_HOME"), home_dir_path(~"/.local/share")]);

        free_bsd ->
            check_dirs([get_env(~"XDG_DATA_HOME"), home_dir_path(~"/.local/share")]);

        _ ->
            config_dir()
    end.

-file("src/directories.gleam", 166).
-spec data_local_dir() -> {ok, binary()} | {error, nil}.
-doc(~" Returns the path to the user-specific data directory. Similar to `data_dir`, except Windows won't sync it when connected to a domain with a roaming profile
 
 On Windows, it'll return the value of `%LOCALAPPDATA%` if it exists
 
 On MacOS, it'll return the value of `$HOME/Library/Application Support` if it exists
 
 On Linux and FreeBSD, it'll check DG_DATA_HOME ```$H`````ocal/share, r```g``` the first one that is a valid directory").
data_local_dir() ->
    case platform:os() of
        win32 ->
            check_dir_from_env([~"LOCALAPPDATA"]);

        _ ->
            data_dir()
    end.

-file("src/directories.gleam", 178).
-spec executable_dir() -> {ok, binary()} | {error, nil}.
-doc(~" Returns the path to which user-specific executable files may be written. 
 
 On Linux and FreeBSD, it'll check $XDG_BIN_HOME, $HOME/.local/bin, $XDG_DATA_HOME/../bin and return the first one that is a valid directory
 
 On all other platforms, it'll always return `Error(Nil)`").
executable_dir() ->
    case platform:os() of
        win32 ->
            {error, nil};

        darwin ->
            {error, nil};

        linux ->
            check_dirs([get_env(~"XDG_BIN_HOME"), home_dir_path(~"/.local/bin"), <<(get_env(~"XDG_DATA_HOME"))/binary, "../bin"/utf8>>]);

        free_bsd ->
            check_dirs([get_env(~"XDG_BIN_HOME"), home_dir_path(~"/.local/bin"), <<(get_env(~"XDG_DATA_HOME"))/binary, "../bin"/utf8>>]);

        open_bsd ->
            check_dirs([get_env(~"XDG_BIN_HOME"), home_dir_path(~"/.local/bin"), <<(get_env(~"XDG_DATA_HOME"))/binary, "../bin"/utf8>>]);

        sun_os ->
            check_dirs([get_env(~"XDG_BIN_HOME"), home_dir_path(~"/.local/bin"), <<(get_env(~"XDG_DATA_HOME"))/binary, "../bin"/utf8>>]);

        aix ->
            check_dirs([get_env(~"XDG_BIN_HOME"), home_dir_path(~"/.local/bin"), <<(get_env(~"XDG_DATA_HOME"))/binary, "../bin"/utf8>>]);

        {other_os, Os} ->
            other_os_message(Os)
    end.

-file("src/directories.gleam", 202).
-spec preference_dir() -> {ok, binary()} | {error, nil}.
-doc(~" Returns the path to the user-specific preferences directory. This directory may be synced across computers
 
 On Windows, it'll return the value of `%APPDATA%` if it exists
 
 On MacOS, it'll return the value of `$HOME/Library/Preferences` if it exists
 
 On Linux and FreeBSD, it'll check $XDG_CONFIG_HOME and $HOME/.config, returning the first one that is a valid directory").
preference_dir() ->
    case platform:os() of
        darwin ->
            check_dirs([home_dir_path(~"/Library/Preferences")]);

        _ ->
            config_dir()
    end.

-file("src/directories.gleam", 214).
-spec runtime_dir() -> {ok, binary()} | {error, nil}.
-doc(~" Returns the path to which user-specific runtime files and other file objects may be placed. 
 
 On Linux and FreeBSD, it'll check $XDG_RUNTIME_DIR if it is a valid directory
 
 On all other platforms, it'll always return `Error(Nil)`").
runtime_dir() ->
    case platform:os() of
        win32 ->
            {error, nil};

        darwin ->
            {error, nil};

        linux ->
            check_dir_from_env([~"XDG_RUNTIME_DIR"]);

        free_bsd ->
            check_dir_from_env([~"XDG_RUNTIME_DIR"]);

        open_bsd ->
            check_dir_from_env([~"XDG_RUNTIME_DIR"]);

        sun_os ->
            check_dir_from_env([~"XDG_RUNTIME_DIR"]);

        aix ->
            check_dir_from_env([~"XDG_RUNTIME_DIR"]);

        {other_os, Os} ->
            other_os_message(Os)
    end.

-file("src/directories.gleam", 234).
-spec state_dir() -> {ok, binary()} | {error, nil}.
-doc(~" Returns the path to which user-specific state may be stored. 
 
 The state directory contains data that should be retained between sessions (unlike the runtime directory), 
 but may not be important/portable enough to be synchronized across machines (unlike the config/preferences/data directories).
 
 On Linux and FreeBSD, it'll check $XDG_STATE_HOME and $HOME/.local/state, returning the first one that is a valid directory
 
 On all other platforms, it'll always return `Error(Nil)`").
state_dir() ->
    case platform:os() of
        win32 ->
            {error, nil};

        darwin ->
            {error, nil};

        linux ->
            check_dirs([get_env(~"XDG_STATE_HOME"), home_dir_path(~"/.local/state")]);

        free_bsd ->
            check_dirs([get_env(~"XDG_STATE_HOME"), home_dir_path(~"/.local/state")]);

        open_bsd ->
            check_dirs([get_env(~"XDG_STATE_HOME"), home_dir_path(~"/.local/state")]);

        sun_os ->
            check_dirs([get_env(~"XDG_STATE_HOME"), home_dir_path(~"/.local/state")]);

        aix ->
            check_dirs([get_env(~"XDG_STATE_HOME"), home_dir_path(~"/.local/state")]);

        {other_os, Os} ->
            other_os_message(Os)
    end.

