-module(lineage).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([welcome/0]).

-file("src/lineage.gleam", 2).
-spec welcome() -> binary().
-doc(~" Lineage workspace root. The real packages live in members (engine, server, web).").
welcome() ->
    ~"Lineage — trace the creative DNA".

