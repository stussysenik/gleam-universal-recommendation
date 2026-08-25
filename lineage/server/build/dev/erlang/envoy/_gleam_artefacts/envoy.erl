-module(envoy).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([get/1, set/2, unset/1, all/0]).

-file("src/envoy.gleam", 17).
-spec get(binary()) -> {ok, binary()} | {error, nil}.
-doc(~" Get an environment variable by name.

 ```gleam
 get(\"HOME\")
 // -> Ok(\"/home/lucy\")
 ```

 ```gleam
 get(\"WORLD_PEACE\")
 // -> Error(Nil)
 ```
").
get(Name) ->
    envoy_ffi:get(Name).

-file("src/envoy.gleam", 33).
-spec set(binary(), binary()) -> nil.
-doc(~" Set an environment variable.

 ```gleam
 get(\"FAVOURITE_COLOUR\")
 // -> Error(Nil)
 set(\"FAVOURITE_COLOUR\", \"Pink\")

 get(\"FAVOURITE_COLOUR\")
 // -> Ok(\"Pink\")
 ```
").
set(Name, Value) ->
    envoy_ffi:set(Name, Value).

-file("src/envoy.gleam", 51).
-spec unset(binary()) -> nil.
-doc(~" Unset an environment variable.

 ```gleam
 set(\"FAVOURITE_COLOUR\", \"Pink\")

 get(\"FAVOURITE_COLOUR\")
 // -> Ok(\"Pink\")

 unset(\"FAVOURITE_COLOUR\")

 get(\"FAVOURITE_COLOUR\")
 // -> Error(Nil)
 ```
").
unset(Name) ->
    envoy_ffi:unset(Name).

-file("src/envoy.gleam", 57).
-spec all() -> gleam@dict:dict(binary(), binary()).
-doc(~" Get all the environment variables.
").
all() ->
    envoy_ffi:all().

