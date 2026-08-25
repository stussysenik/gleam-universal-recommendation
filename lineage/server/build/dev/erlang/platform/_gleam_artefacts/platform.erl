-module(platform).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([runtime/0, os/0, arch/0]).
-export_type([runtime/0, os/0, arch/0]).

-type runtime() :: erlang | node | bun | deno | browser | {other_runtime, binary()}.

-type os() :: aix | darwin | free_bsd | linux | open_bsd | sun_os | win32 | {other_os, binary()}.

-type arch() :: arm | arm64 | x86 | x64 | loong64 | mips | mips_little_endian | p_p_c | p_p_c64 | risc_v64 | s390 | s390_x | {other_arch, binary()}.

-file("src/platform.gleam", 54).
-spec runtime() -> runtime().
-doc(~" Returns the runtime this application is running on
 
 On the erlang target, it'll always return `Erlang`
 
 On the js target, it'll try to detect the js runtime").
runtime() ->
    case platform_ffi:runtime() of
        ~"erlang" ->
            erlang;

        ~"node" ->
            node;

        ~"bun" ->
            bun;

        ~"deno" ->
            deno;

        ~"browser" ->
            browser;

        Runtime ->
            {other_runtime, Runtime}
    end.

-file("src/platform.gleam", 68).
-spec os() -> os().
-doc(~" Returns the host operating system this appication is running on
 
 In web browsers, this will always return OtherOs(\"unknown\")").
os() ->
    case platform_ffi:os() of
        ~"aix" ->
            aix;

        ~"darwin" ->
            darwin;

        ~"freebsd" ->
            free_bsd;

        ~"linux" ->
            linux;

        ~"openbsd" ->
            open_bsd;

        ~"sunos" ->
            sun_os;

        ~"win32" ->
            win32;

        <<"win"/utf8, _/binary>> ->
            win32;

        Os ->
            {other_os, Os}
    end.

-file("src/platform.gleam", 90).
-spec arch() -> arch().
-doc(~" Returns the CPU architecture of the host system
 
 In web browsers, this will always return OtherArch(\"unknown\")
 
 On erlang for windows, it'll always return either X86 or X64, even under a beam vm compiled for arm.
 This is because there is no simple way to get the cpu archictecture on windows, and it currently uses 
 the bitness of the cpu to guess it instead. 
 
 As of 22nd August 2024, there are no prebuilt binaries for windows for arm, so this shouldn't matter").
arch() ->
    case platform_ffi:arch() of
        ~"arm" ->
            arm;

        ~"arm64" ->
            arm64;

        ~"aarch64" ->
            arm64;

        ~"x86" ->
            x86;

        ~"ia32" ->
            x86;

        ~"x64" ->
            x64;

        ~"x86_64" ->
            x64;

        ~"amd64" ->
            x64;

        ~"loong64" ->
            loong64;

        ~"mips" ->
            mips;

        ~"mipsel" ->
            mips_little_endian;

        ~"ppc" ->
            p_p_c;

        ~"ppc64" ->
            p_p_c64;

        ~"riscv64" ->
            risc_v64;

        ~"s390" ->
            s390;

        ~"s390x" ->
            s390_x;

        Arch ->
            {other_arch, Arch}
    end.

