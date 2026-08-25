-module(engine).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([reason_label/1, work/6]).
-export_type([reason/0, work/0, kind/0, option/1]).

-type reason() :: {shared_tag, binary()} | shared_creator | {era_proximity, integer()} | direct_influence.

-type work() :: {work, binary(), binary(), kind(), binary(), option(integer()), list(binary())}.

-type kind() :: book | movie | album.

-type option(SY) :: {some, SY} | none.

-file("src/engine.gleam", 12).
-spec reason_label(reason()) -> binary().
-doc(~" Pure, target-agnostic core. Compiles to both Erlang and JavaScript.

 This module is the proof-of-concept that a single Gleam library can be
 shared between the Wisp server (Erlang target) and the Lustre client
 (JavaScript target). If this compiles for both, the full scoring engine
 lives here and is written exactly once.
 Returns a human-readable lineage label for a given relationship reason.").
reason_label(Reason) ->
    case Reason of
        {shared_tag, Tag} ->
            <<"shared tag: "/utf8, Tag/binary>>;

        shared_creator ->
            ~"same creator";

        {era_proximity, Years} ->
            <<<<"born "/utf8, (erlang:integer_to_binary(Years))/binary>>/binary, " years apart"/utf8>>;

        direct_influence ->
            ~"direct influence"
    end.

-file("src/engine.gleam", 58).
-spec work(binary(), binary(), kind(), binary(), option(integer()), list(binary())) -> work().
-doc(~" Create a Work. A small constructor so both targets build them the same.").
work(Id, Title, Kind, Creator, Year, Tags) ->
    {work, Id, Title, Kind, Creator, Year, Tags}.

