-module(gleam@yielder).
-compile([no_auto_import, nowarn_ignored, nowarn_unused_vars, nowarn_unused_function, nowarn_nomatch, inline]).
-export([unfold/2, repeatedly/1, repeat/1, from_list/1, transform/3, fold/3, run/1, to_list/1, step/1, take/2, drop/2, map/2, map2/3, append/2, flatten/1, concat/1, flat_map/2, filter/2, filter_map/2, cycle/1, once/1, range/2, find/2, find_map/2, index/1, iterate/2, take_while/2, drop_while/2, scan/3, zip/2, chunk/2, sized_chunk/2, intersperse/2, any/2, all/2, group/2, reduce/2, last/1, empty/0, single/1, interleave/2, fold_until/3, try_fold/3, first/1, at/2, length/1, each/2, yield/2, prepend/2]).
-export_type([action/1, yielder/1, step/2, chunk/2, sized_chunk/1]).

-type action(CVV) :: stop | {continue, CVV, fun(() -> action(CVV))}.

-opaque yielder(CVW) :: {yielder, fun(() -> action(CVW))}.

-type step(CVX, CVY) :: {next, CVX, CVY} | done.

-type chunk(CVZ, CWA) :: {another_by, list(CVZ), CWA, CVZ, fun(() -> action(CVZ))} | {last_by, list(CVZ)}.

-type sized_chunk(CWB) :: {another, list(CWB), fun(() -> action(CWB))} | {last, list(CWB)} | no_more.

-file("src/gleam/yielder.gleam", 37).
-spec stop() -> action(any()).
stop() ->
    stop.

-file("src/gleam/yielder.gleam", 72).
-spec unfold_loop(CWJ, fun((CWJ) -> step(CWK, CWJ))) -> fun(() -> action(CWK)).
unfold_loop(Initial, F) ->
    fun() ->
        case F(Initial) of
            {next, X, Acc} ->
                {continue, X, unfold_loop(Acc, F)};

            done ->
                stop
        end
    end.

-file("src/gleam/yielder.gleam", 62).
-spec unfold(CWE, fun((CWE) -> step(CWF, CWE))) -> yielder(CWF).
-doc(~" Creates an yielder from a given function and accumulator.

 The function is called on the accumulator and returns either `Done`,
 indicating the yielder has no more elements, or `Next` which contains a
 new element and accumulator. The element is yielded by the yielder and the
 new accumulator is used with the function to compute the next element in
 the sequence.

 ## Examples

 ```gleam
 unfold(from: 5, with: fn(n) {
  case n {
    0 -> Done
    n -> Next(element: n, accumulator: n - 1)
  }
 })
 |> to_list
 // -> [5, 4, 3, 2, 1]
 ```
").
unfold(Initial, F) ->
    _pipe = Initial,
    _pipe@1 = unfold_loop(_pipe, F),
    {yielder, _pipe@1}.

-file("src/gleam/yielder.gleam", 94).
-spec repeatedly(fun(() -> CWO)) -> yielder(CWO).
-doc(~" Creates an yielder that yields values created by calling a given function
 repeatedly.

 ```gleam
 repeatedly(fn() { 7 })
 |> take(3)
 |> to_list
 // -> [7, 7, 7]
 ```
").
repeatedly(F) ->
    unfold(nil, fun(_) ->
        {next, F(), nil}
    end).

-file("src/gleam/yielder.gleam", 109).
-spec repeat(CWQ) -> yielder(CWQ).
-doc(~" Creates an yielder that returns the same value infinitely.

 ## Examples

 ```gleam
 repeat(10)
 |> take(4)
 |> to_list
 // -> [10, 10, 10, 10]
 ```
").
repeat(X) ->
    repeatedly(fun() ->
        X
    end).

-file("src/gleam/yielder.gleam", 123).
-spec from_list(list(CWS)) -> yielder(CWS).
-doc(~" Creates an yielder that yields each element from the given list.

 ## Examples

 ```gleam
 from_list([1, 2, 3, 4])
 |> to_list
 // -> [1, 2, 3, 4]
 ```
").
from_list(List) ->
    Yield = fun(Acc) ->
        case Acc of
            [] ->
                done;

            [Head | Tail] ->
                {next, Head, Tail}
        end
    end,
    unfold(List, Yield).

-file("src/gleam/yielder.gleam", 134).
-spec transform_loop(fun(() -> action(CWV)), CWX, fun((CWX, CWV) -> step(CWY, CWX))) -> fun(() -> action(CWY)).
transform_loop(Continuation, State, F) ->
    fun() ->
        case Continuation() of
            stop ->
                stop;

            {continue, El, Next} ->
                case F(State, El) of
                    done ->
                        stop;

                    {next, Yield, Next_state} ->
                        {continue, Yield, transform_loop(Next, Next_state, F)}
                end
        end
    end.

-file("src/gleam/yielder.gleam", 169).
-spec transform(yielder(CXC), CXE, fun((CXE, CXC) -> step(CXF, CXE))) -> yielder(CXF).
-doc(~" Creates an yielder from an existing yielder
 and a stateful function that may short-circuit.

 `f` takes arguments `acc` for current state and `el` for current element from underlying yielder,
 and returns either `Next` with yielded element and new state value, or `Done` to halt the yielder.

 ## Examples

 Approximate implementation of `index` in terms of `transform`:

 ```gleam
 from_list([\"a\", \"b\", \"c\"])
 |> transform(0, fn(i, el) { Next(#(i, el), i + 1) })
 |> to_list
 // -> [#(0, \"a\"), #(1, \"b\"), #(2, \"c\")]
 ```
").
transform(Yielder, Initial, F) ->
    _pipe = transform_loop(erlang:element(2, Yielder), Initial, F),
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 204).
-spec fold_loop(fun(() -> action(CXM)), fun((CXO, CXM) -> CXO), CXO) -> CXO.
fold_loop(Continuation, F, Accumulator) ->
    case Continuation() of
        {continue, Elem, Next} ->
            fold_loop(Next, F, F(Accumulator, Elem));

        stop ->
            Accumulator
    end.

-file("src/gleam/yielder.gleam", 195).
-spec fold(yielder(CXJ), CXL, fun((CXL, CXJ) -> CXL)) -> CXL.
-doc(~" Reduces an yielder of elements into a single value by calling a given
 function on each element in turn.

 If called on an yielder of infinite length then this function will never
 return.

 If you do not care about the end value and only wish to evaluate the
 yielder for side effects consider using the `run` function instead.

 ## Examples

 ```gleam
 from_list([1, 2, 3, 4])
 |> fold(from: 0, with: fn(acc, element) { element + acc })
 // -> 10
 ```
").
fold(Yielder, Initial, F) ->
    _pipe = erlang:element(2, Yielder),
    fold_loop(_pipe, F, Initial).

-file("src/gleam/yielder.gleam", 220).
-spec run(yielder(any())) -> nil.
-doc(~" Evaluates all elements emitted by the given yielder. This function is useful for when
 you wish to trigger any side effects that would occur when evaluating
 the yielder.
").
run(Yielder) ->
    fold(Yielder, nil, fun(_, _) ->
        nil
    end).

-file("src/gleam/yielder.gleam", 238).
-spec to_list(yielder(CXR)) -> list(CXR).
-doc(~" Evaluates an yielder and returns all the elements as a list.

 If called on an yielder of infinite length then this function will never
 return.

 ## Examples

 ```gleam
 from_list([1, 2, 3])
 |> map(fn(x) { x * 2 })
 |> to_list
 // -> [2, 4, 6]
 ```
").
to_list(Yielder) ->
    _pipe = Yielder,
    _pipe@1 = fold(_pipe, [], fun(Acc, E) ->
        [E | Acc]
    end),
    lists:reverse(_pipe@1).

-file("src/gleam/yielder.gleam", 266).
-spec step(yielder(CXU)) -> step(CXU, yielder(CXU)).
-doc(~" Eagerly accesses the first value of an yielder, returning a `Next`
 that contains the first value and the rest of the yielder.

 If called on an empty yielder, `Done` is returned.

 ## Examples

 ```gleam
 let assert Next(first, rest) = from_list([1, 2, 3, 4]) |> step

 first
 // -> 1

 rest |> to_list
 // -> [2, 3, 4]
 ```

 ```gleam
 empty() |> step
 // -> Done
 ```
").
step(Yielder) ->
    case (erlang:element(2, Yielder))() of
        stop ->
            done;

        {continue, E, A} ->
            {next, E, {yielder, A}}
    end.

-file("src/gleam/yielder.gleam", 299).
-spec take_loop(fun(() -> action(CYC)), integer()) -> fun(() -> action(CYC)).
take_loop(Continuation, Desired) ->
    fun() ->
        case Desired > 0 of
            false ->
                stop;

            true ->
                case Continuation() of
                    stop ->
                        stop;

                    {continue, E, Next} ->
                        {continue, E, take_loop(Next, Desired - 1)}
                end
        end
    end.

-file("src/gleam/yielder.gleam", 293).
-spec take(yielder(CXZ), integer()) -> yielder(CXZ).
-doc(~" Creates an yielder that only yields the first `desired` elements.

 If the yielder does not have enough elements all of them are yielded.

 ## Examples

 ```gleam
 from_list([1, 2, 3, 4, 5])
 |> take(up_to: 3)
 |> to_list
 // -> [1, 2, 3]
 ```

 ```gleam
 from_list([1, 2])
 |> take(up_to: 3)
 |> to_list
 // -> [1, 2]
 ```
").
take(Yielder, Desired) ->
    _pipe = erlang:element(2, Yielder),
    _pipe@1 = take_loop(_pipe, Desired),
    {yielder, _pipe@1}.

-file("src/gleam/yielder.gleam", 342).
-spec drop_loop(fun(() -> action(CYI)), integer()) -> action(CYI).
drop_loop(Continuation, Desired) ->
    case Continuation() of
        stop ->
            stop;

        {continue, E, Next} ->
            case Desired > 0 of
                true ->
                    drop_loop(Next, Desired - 1);

                false ->
                    {continue, E, Next}
            end
    end.

-file("src/gleam/yielder.gleam", 337).
-spec drop(yielder(CYF), integer()) -> yielder(CYF).
-doc(~" Evaluates and discards the first N elements in an yielder, returning a new
 yielder.

 If the yielder does not have enough elements an empty yielder is
 returned.

 This function does not evaluate the elements of the yielder, the
 computation is performed when the yielder is later run.

 ## Examples

 ```gleam
 from_list([1, 2, 3, 4, 5])
 |> drop(up_to: 3)
 |> to_list
 // -> [4, 5]
 ```

 ```gleam
 from_list([1, 2])
 |> drop(up_to: 3)
 |> to_list
 // -> []
 ```
").
drop(Yielder, Desired) ->
    _pipe = fun() ->
        drop_loop(erlang:element(2, Yielder), Desired)
    end,
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 376).
-spec map_loop(fun(() -> action(CYP)), fun((CYP) -> CYR)) -> fun(() -> action(CYR)).
map_loop(Continuation, F) ->
    fun() ->
        case Continuation() of
            stop ->
                stop;

            {continue, E, Continuation@1} ->
                {continue, F(E), map_loop(Continuation@1, F)}
        end
    end.

-file("src/gleam/yielder.gleam", 370).
-spec map(yielder(CYL), fun((CYL) -> CYN)) -> yielder(CYN).
-doc(~" Creates an yielder from an existing yielder and a transformation function.

 Each element in the new yielder will be the result of calling the given
 function on the elements in the given yielder.

 This function does not evaluate the elements of the yielder, the
 computation is performed when the yielder is later run.

 ## Examples

 ```gleam
 from_list([1, 2, 3])
 |> map(fn(x) { x * 2 })
 |> to_list
 // -> [2, 4, 6]
 ```
").
map(Yielder, F) ->
    _pipe = erlang:element(2, Yielder),
    _pipe@1 = map_loop(_pipe, F),
    {yielder, _pipe@1}.

-file("src/gleam/yielder.gleam", 417).
-spec map2_loop(fun(() -> action(CYZ)), fun(() -> action(CZB)), fun((CYZ, CZB) -> CZD)) -> fun(() -> action(CZD)).
map2_loop(Continuation1, Continuation2, Fun) ->
    fun() ->
        case Continuation1() of
            stop ->
                stop;

            {continue, A, Next_a} ->
                case Continuation2() of
                    stop ->
                        stop;

                    {continue, B, Next_b} ->
                        {continue, Fun(A, B), map2_loop(Next_a, Next_b, Fun)}
                end
        end
    end.

-file("src/gleam/yielder.gleam", 408).
-spec map2(yielder(CYT), yielder(CYV), fun((CYT, CYV) -> CYX)) -> yielder(CYX).
-doc(~" Combines two yielders into a single one using the given function.

 If an yielder is longer than the other the extra elements are dropped.

 This function does not evaluate the elements of the two yielders, the
 computation is performed when the resulting yielder is later run.

 ## Examples

 ```gleam
 let first = from_list([1, 2, 3])
 let second = from_list([4, 5, 6])
 map2(first, second, fn(x, y) { x + y }) |> to_list
 // -> [5, 7, 9]
 ```

 ```gleam
 let first = from_list([1, 2])
 let second = from_list([\"a\", \"b\", \"c\"])
 map2(first, second, fn(i, x) { #(i, x) }) |> to_list
 // -> [#(1, \"a\"), #(2, \"b\")]
 ```
").
map2(Yielder1, Yielder2, Fun) ->
    _pipe = map2_loop(erlang:element(2, Yielder1), erlang:element(2, Yielder2), Fun),
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 454).
-spec append_loop(fun(() -> action(CZJ)), fun(() -> action(CZJ))) -> action(CZJ).
append_loop(First, Second) ->
    case First() of
        {continue, E, First@1} ->
            {continue, E, fun() ->
                append_loop(First@1, Second)
            end};

        stop ->
            Second()
    end.

-file("src/gleam/yielder.gleam", 449).
-spec append(yielder(CZF), yielder(CZF)) -> yielder(CZF).
-doc(~" Appends two yielders, producing a new yielder.

 This function does not evaluate the elements of the yielders, the
 computation is performed when the resulting yielder is later run.

 ## Examples

 ```gleam
 from_list([1, 2])
 |> append(from_list([3, 4]))
 |> to_list
 // -> [1, 2, 3, 4]
 ```
").
append(First, Second) ->
    _pipe = fun() ->
        append_loop(erlang:element(2, First), erlang:element(2, Second))
    end,
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 481).
-spec flatten_loop(fun(() -> action(yielder(CZR)))) -> action(CZR).
flatten_loop(Flattened) ->
    case Flattened() of
        stop ->
            stop;

        {continue, It, Next_yielder} ->
            append_loop(erlang:element(2, It), fun() ->
                flatten_loop(Next_yielder)
            end)
    end.

-file("src/gleam/yielder.gleam", 476).
-spec flatten(yielder(yielder(CZN))) -> yielder(CZN).
-doc(~" Flattens an yielder of yielders, creating a new yielder.

 This function does not evaluate the elements of the yielder, the
 computation is performed when the yielder is later run.

 ## Examples

 ```gleam
 from_list([[1, 2], [3, 4]])
 |> map(from_list)
 |> flatten
 |> to_list
 // -> [1, 2, 3, 4]
 ```
").
flatten(Yielder) ->
    _pipe = fun() ->
        flatten_loop(erlang:element(2, Yielder))
    end,
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 504).
-spec concat(list(yielder(CZV))) -> yielder(CZV).
-doc(~" Joins a list of yielders into a single yielder.

 This function does not evaluate the elements of the yielder, the
 computation is performed when the yielder is later run.

 ## Examples

 ```gleam
 [[1, 2], [3, 4]]
 |> map(from_list)
 |> concat
 |> to_list
 // -> [1, 2, 3, 4]
 ```
").
concat(Yielders) ->
    flatten(from_list(Yielders)).

-file("src/gleam/yielder.gleam", 526).
-spec flat_map(yielder(CZZ), fun((CZZ) -> yielder(DAB))) -> yielder(DAB).
-doc(~" Creates an yielder from an existing yielder and a transformation function.

 Each element in the new yielder will be the result of calling the given
 function on the elements in the given yielder and then flattening the
 results.

 This function does not evaluate the elements of the yielder, the
 computation is performed when the yielder is later run.

 ## Examples

 ```gleam
 from_list([1, 2])
 |> flat_map(fn(x) { from_list([x, x + 1]) })
 |> to_list
 // -> [1, 2, 2, 3]
 ```
").
flat_map(Yielder, F) ->
    _pipe = Yielder,
    _pipe@1 = map(_pipe, F),
    flatten(_pipe@1).

-file("src/gleam/yielder.gleam", 562).
-spec filter_loop(fun(() -> action(DAH)), fun((DAH) -> boolean())) -> action(DAH).
filter_loop(Continuation, Predicate) ->
    case Continuation() of
        stop ->
            stop;

        {continue, E, Yielder} ->
            case Predicate(E) of
                true ->
                    {continue, E, fun() ->
                        filter_loop(Yielder, Predicate)
                    end};

                false ->
                    filter_loop(Yielder, Predicate)
            end
    end.

-file("src/gleam/yielder.gleam", 554).
-spec filter(yielder(DAE), fun((DAE) -> boolean())) -> yielder(DAE).
-doc(~" Creates an yielder from an existing yielder and a predicate function.

 The new yielder will contain elements from the first yielder for which
 the given function returns `True`.

 This function does not evaluate the elements of the yielder, the
 computation is performed when the yielder is later run.

 ## Examples

 ```gleam
 import gleam/int

 from_list([1, 2, 3, 4])
 |> filter(int.is_even)
 |> to_list
 // -> [2, 4]
 ```
").
filter(Yielder, Predicate) ->
    _pipe = fun() ->
        filter_loop(erlang:element(2, Yielder), Predicate)
    end,
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 606).
-spec filter_map_loop(fun(() -> action(DAR)), fun((DAR) -> {ok, DAT} | {error, any()})) -> action(DAT).
filter_map_loop(Continuation, F) ->
    case Continuation() of
        stop ->
            stop;

        {continue, E, Next} ->
            case F(E) of
                {ok, E@1} ->
                    {continue, E@1, fun() ->
                        filter_map_loop(Next, F)
                    end};

                {error, _} ->
                    filter_map_loop(Next, F)
            end
    end.

-file("src/gleam/yielder.gleam", 598).
-spec filter_map(yielder(DAK), fun((DAK) -> {ok, DAM} | {error, any()})) -> yielder(DAM).
-doc(~" Creates an yielder from an existing yielder and a transforming predicate function.

 The new yielder will contain elements from the first yielder for which
 the given function returns `Ok`, transformed to the value inside the `Ok`.

 This function does not evaluate the elements of the yielder, the
 computation is performed when the yielder is later run.

 ## Examples

 ```gleam
 import gleam/string
 import gleam/int

 \"a1b2c3d4e5f\"
 |> string.to_graphemes
 |> from_list
 |> filter_map(int.parse)
 |> to_list
 // -> [1, 2, 3, 4, 5]
 ```
").
filter_map(Yielder, F) ->
    _pipe = fun() ->
        filter_map_loop(erlang:element(2, Yielder), F)
    end,
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 632).
-spec cycle(yielder(DAY)) -> yielder(DAY).
-doc(~" Creates an yielder that repeats a given yielder infinitely.

 ## Examples

 ```gleam
 from_list([1, 2])
 |> cycle
 |> take(6)
 |> to_list
 // -> [1, 2, 1, 2, 1, 2]
 ```
").
cycle(Yielder) ->
    _pipe = repeat(Yielder),
    flatten(_pipe).

-file("src/gleam/yielder.gleam", 1357).
-spec once(fun(() -> DGE)) -> yielder(DGE).
-doc(~" Creates an yielder that yields exactly one element provided by calling the given function.

 ## Examples

 ```gleam
 once(fn() { 1 }) |> to_list
 // -> [1]
 ```
").
once(F) ->
    _pipe = fun() ->
        {continue, F(), fun stop/0}
    end,
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 657).
-spec range(integer(), integer()) -> yielder(integer()).
-doc(~" Creates an yielder of ints, starting at a given start int and stepping by
 one to a given end int.

 ## Examples

 ```gleam
 range(from: 1, to: 5) |> to_list
 // -> [1, 2, 3, 4, 5]
 ```

 ```gleam
 range(from: 1, to: -2) |> to_list
 // -> [1, 0, -1, -2]
 ```

 ```gleam
 range(from: 0, to: 0) |> to_list
 // -> [0]
 ```
").
range(Start, Stop) ->
    case gleam@int:compare(Start, Stop) of
        eq ->
            once(fun() ->
                Start
            end);

        gt ->
            unfold(Start, fun(Current) ->
                case Current < Stop of
                    false ->
                        {next, Current, Current - 1};

                    true ->
                        done
                end
            end);

        lt ->
            unfold(Start, fun(Current) ->
                case Current > Stop of
                    false ->
                        {next, Current, Current + 1};

                    true ->
                        done
                end
            end)
    end.

-file("src/gleam/yielder.gleam", 709).
-spec find_loop(fun(() -> action(DBG)), fun((DBG) -> boolean())) -> {ok, DBG} | {error, nil}.
find_loop(Continuation, F) ->
    case Continuation() of
        stop ->
            {error, nil};

        {continue, E, Next} ->
            case F(E) of
                true ->
                    {ok, E};

                false ->
                    find_loop(Next, F)
            end
    end.

-file("src/gleam/yielder.gleam", 701).
-spec find(yielder(DBC), fun((DBC) -> boolean())) -> {ok, DBC} | {error, nil}.
-doc(~" Finds the first element in a given yielder for which the given function returns
 `True`.

 Returns `Error(Nil)` if the function does not return `True` for any of the
 elements.

 ## Examples

 ```gleam
 find(from_list([1, 2, 3]), fn(x) { x > 2 })
 // -> Ok(3)
 ```

 ```gleam
 find(from_list([1, 2, 3]), fn(x) { x > 4 })
 // -> Error(Nil)
 ```

 ```gleam
 find(empty(), fn(_) { True })
 // -> Error(Nil)
 ```
").
find(Haystack, Is_desired) ->
    _pipe = erlang:element(2, Haystack),
    find_loop(_pipe, Is_desired).

-file("src/gleam/yielder.gleam", 754).
-spec find_map_loop(fun(() -> action(DBS)), fun((DBS) -> {ok, DBU} | {error, any()})) -> {ok, DBU} | {error, nil}.
find_map_loop(Continuation, F) ->
    case Continuation() of
        stop ->
            {error, nil};

        {continue, E, Next} ->
            case F(E) of
                {ok, E@1} ->
                    {ok, E@1};

                {error, _} ->
                    find_map_loop(Next, F)
            end
    end.

-file("src/gleam/yielder.gleam", 746).
-spec find_map(yielder(DBK), fun((DBK) -> {ok, DBM} | {error, any()})) -> {ok, DBM} | {error, nil}.
-doc(~" Finds the first element in a given yielder
 for which the given function returns `Ok(new_value)`,
 then returns the wrapped `new_value`.

 Returns `Error(Nil)` if no such element is found.

 ## Examples

 ```gleam
 find_map(from_list([\"a\", \"1\", \"2\"]), int.parse)
 // -> Ok(1)
 ```

 ```gleam
 find_map(from_list([\"a\", \"b\", \"c\"]), int.parse)
 // -> Error(Nil)
 ```

 ```gleam
 find_map(from_list([]), int.parse)
 // -> Error(Nil)
 ```
").
find_map(Haystack, Is_desired) ->
    _pipe = erlang:element(2, Haystack),
    find_map_loop(_pipe, Is_desired).

-file("src/gleam/yielder.gleam", 783).
-spec index_loop(fun(() -> action(DCD)), integer()) -> fun(() -> action({DCD, integer()})).
index_loop(Continuation, Next) ->
    fun() ->
        case Continuation() of
            stop ->
                stop;

            {continue, E, Continuation@1} ->
                {continue, {E, Next}, index_loop(Continuation@1, Next + 1)}
        end
    end.

-file("src/gleam/yielder.gleam", 777).
-spec index(yielder(DCA)) -> yielder({DCA, integer()}).
-doc(~" Wraps values yielded from an yielder with indices, starting from 0.

 ## Examples

 ```gleam
 from_list([\"a\", \"b\", \"c\"]) |> index |> to_list
 // -> [#(\"a\", 0), #(\"b\", 1), #(\"c\", 2)]
 ```
").
index(Yielder) ->
    _pipe = erlang:element(2, Yielder),
    _pipe@1 = index_loop(_pipe, 0),
    {yielder, _pipe@1}.

-file("src/gleam/yielder.gleam", 805).
-spec iterate(DCG, fun((DCG) -> DCG)) -> yielder(DCG).
-doc(~" Creates an yielder that infinitely applies a function to a value.

 ## Examples

 ```gleam
 iterate(1, fn(n) { n * 3 }) |> take(5) |> to_list
 // -> [1, 3, 9, 27, 81]
 ```
").
iterate(Initial, F) ->
    unfold(Initial, fun(Element) ->
        {next, Element, F(Element)}
    end).

-file("src/gleam/yielder.gleam", 832).
-spec take_while_loop(fun(() -> action(DCL)), fun((DCL) -> boolean())) -> fun(() -> action(DCL)).
take_while_loop(Continuation, Predicate) ->
    fun() ->
        case Continuation() of
            stop ->
                stop;

            {continue, E, Next} ->
                case Predicate(E) of
                    false ->
                        stop;

                    true ->
                        {continue, E, take_while_loop(Next, Predicate)}
                end
        end
    end.

-file("src/gleam/yielder.gleam", 823).
-spec take_while(yielder(DCI), fun((DCI) -> boolean())) -> yielder(DCI).
-doc(~" Creates an yielder that yields elements while the predicate returns `True`.

 ## Examples

 ```gleam
 from_list([1, 2, 3, 2, 4])
 |> take_while(satisfying: fn(x) { x < 3 })
 |> to_list
 // -> [1, 2]
 ```
").
take_while(Yielder, Predicate) ->
    _pipe = erlang:element(2, Yielder),
    _pipe@1 = take_while_loop(_pipe, Predicate),
    {yielder, _pipe@1}.

-file("src/gleam/yielder.gleam", 868).
-spec drop_while_loop(fun(() -> action(DCR)), fun((DCR) -> boolean())) -> action(DCR).
drop_while_loop(Continuation, Predicate) ->
    case Continuation() of
        stop ->
            stop;

        {continue, E, Next} ->
            case Predicate(E) of
                false ->
                    {continue, E, Next};

                true ->
                    drop_while_loop(Next, Predicate)
            end
    end.

-file("src/gleam/yielder.gleam", 860).
-spec drop_while(yielder(DCO), fun((DCO) -> boolean())) -> yielder(DCO).
-doc(~" Creates an yielder that drops elements while the predicate returns `True`,
 and then yields the remaining elements.

 ## Examples

 ```gleam
 from_list([1, 2, 3, 4, 2, 5])
 |> drop_while(satisfying: fn(x) { x < 4 })
 |> to_list
 // -> [4, 2, 5]
 ```
").
drop_while(Yielder, Predicate) ->
    _pipe = fun() ->
        drop_while_loop(erlang:element(2, Yielder), Predicate)
    end,
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 906).
-spec scan_loop(fun(() -> action(DCY)), fun((DDA, DCY) -> DDA), DDA) -> fun(() -> action(DDA)).
scan_loop(Continuation, F, Accumulator) ->
    fun() ->
        case Continuation() of
            stop ->
                stop;

            {continue, El, Next} ->
                Accumulated = F(Accumulator, El),
                {continue, Accumulated, scan_loop(Next, F, Accumulated)}
        end
    end.

-file("src/gleam/yielder.gleam", 896).
-spec scan(yielder(DCU), DCW, fun((DCW, DCU) -> DCW)) -> yielder(DCW).
-doc(~" Creates an yielder from an existing yielder and a stateful function.

 Specifically, this behaves like `fold`, but yields intermediate results.

 ## Examples

 ```gleam
 // Generate a sequence of partial sums
 from_list([1, 2, 3, 4, 5])
 |> scan(from: 0, with: fn(acc, el) { acc + el })
 |> to_list
 // -> [1, 3, 6, 10, 15]
 ```
").
scan(Yielder, Initial, F) ->
    _pipe = erlang:element(2, Yielder),
    _pipe@1 = scan_loop(_pipe, F, Initial),
    {yielder, _pipe@1}.

-file("src/gleam/yielder.gleam", 939).
-spec zip_loop(fun(() -> action(DDH)), fun(() -> action(DDJ))) -> fun(() -> action({DDH, DDJ})).
zip_loop(Left, Right) ->
    fun() ->
        case Left() of
            stop ->
                stop;

            {continue, El_left, Next_left} ->
                case Right() of
                    stop ->
                        stop;

                    {continue, El_right, Next_right} ->
                        {continue, {El_left, El_right}, zip_loop(Next_left, Next_right)}
                end
        end
    end.

-file("src/gleam/yielder.gleam", 934).
-spec zip(yielder(DDC), yielder(DDE)) -> yielder({DDC, DDE}).
-doc(~" Zips two yielders together, emitting values from both
 until the shorter one runs out.

 ## Examples

 ```gleam
 from_list([\"a\", \"b\", \"c\"])
 |> zip(range(20, 30))
 |> to_list
 // -> [#(\"a\", 20), #(\"b\", 21), #(\"c\", 22)]
 ```
").
zip(Left, Right) ->
    _pipe = zip_loop(erlang:element(2, Left), erlang:element(2, Right)),
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 1000).
-spec next_chunk(fun(() -> action(DDW)), fun((DDW) -> DDY), DDY, list(DDW)) -> chunk(DDW, DDY).
next_chunk(Continuation, F, Previous_key, Current_chunk) ->
    case Continuation() of
        stop ->
            {last_by, lists:reverse(Current_chunk)};

        {continue, E, Next} ->
            Key = F(E),
            case Key =:= Previous_key of
                true ->
                    next_chunk(Next, F, Key, [E | Current_chunk]);

                false ->
                    {another_by, lists:reverse(Current_chunk), Key, E, Next}
            end
    end.

-file("src/gleam/yielder.gleam", 987).
-spec chunk_loop(fun(() -> action(DDR)), fun((DDR) -> DDT), DDT, DDR) -> action(list(DDR)).
chunk_loop(Continuation, F, Previous_key, Previous_element) ->
    case next_chunk(Continuation, F, Previous_key, [Previous_element]) of
        {last_by, Chunk} ->
            {continue, Chunk, fun stop/0};

        {another_by, Chunk@1, Key, El, Next} ->
            {continue, Chunk@1, fun() ->
                chunk_loop(Next, F, Key, El)
            end}
    end.

-file("src/gleam/yielder.gleam", 974).
-spec chunk(yielder(DDM), fun((DDM) -> any())) -> yielder(list(DDM)).
-doc(~" Creates an yielder that emits chunks of elements
 for which `f` returns the same value.

 ## Examples

 ```gleam
 from_list([1, 2, 2, 3, 4, 4, 6, 7, 7])
 |> chunk(by: fn(n) { n % 2 })
 |> to_list
 // -> [[1], [2, 2], [3], [4, 4, 6], [7, 7]]
 ```
").
chunk(Yielder, F) ->
    _pipe = fun() ->
        case (erlang:element(2, Yielder))() of
            stop ->
                stop;

            {continue, E, Next} ->
                chunk_loop(Next, F, F(E), E)
        end
    end,
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 1071).
-spec next_sized_chunk(fun(() -> action(DEK)), integer(), list(DEK)) -> sized_chunk(DEK).
next_sized_chunk(Continuation, Left, Current_chunk) ->
    case Continuation() of
        stop ->
            case Current_chunk of
                [] ->
                    no_more;

                Remaining ->
                    {last, lists:reverse(Remaining)}
            end;

        {continue, E, Next} ->
            Chunk = [E | Current_chunk],
            case Left > 1 of
                false ->
                    {another, lists:reverse(Chunk), Next};

                true ->
                    next_sized_chunk(Next, Left - 1, Chunk)
            end
    end.

-file("src/gleam/yielder.gleam", 1050).
-spec sized_chunk_loop(fun(() -> action(DEG)), integer()) -> fun(() -> action(list(DEG))).
sized_chunk_loop(Continuation, Count) ->
    fun() ->
        case next_sized_chunk(Continuation, Count, []) of
            no_more ->
                stop;

            {last, Chunk} ->
                {continue, Chunk, fun stop/0};

            {another, Chunk@1, Next_element} ->
                {continue, Chunk@1, sized_chunk_loop(Next_element, Count)}
        end
    end.

-file("src/gleam/yielder.gleam", 1041).
-spec sized_chunk(yielder(DEC), integer()) -> yielder(list(DEC)).
-doc(~" Creates an yielder that emits chunks of given size.

 If the last chunk does not have `count` elements, it is yielded
 as a partial chunk, with less than `count` elements.

 For any `count` less than 1 this function behaves as if it was set to 1.

 ## Examples

 ```gleam
 from_list([1, 2, 3, 4, 5, 6])
 |> sized_chunk(into: 2)
 |> to_list
 // -> [[1, 2], [3, 4], [5, 6]]
 ```

 ```gleam
 from_list([1, 2, 3, 4, 5, 6, 7, 8])
 |> sized_chunk(into: 3)
 |> to_list
 // -> [[1, 2, 3], [4, 5, 6], [7, 8]]
 ```
").
sized_chunk(Yielder, Count) ->
    _pipe = erlang:element(2, Yielder),
    _pipe@1 = sized_chunk_loop(_pipe, Count),
    {yielder, _pipe@1}.

-file("src/gleam/yielder.gleam", 1131).
-spec intersperse_loop(fun(() -> action(DER)), DER) -> action(DER).
intersperse_loop(Continuation, Separator) ->
    case Continuation() of
        stop ->
            stop;

        {continue, E, Next} ->
            Next_interspersed = fun() ->
                intersperse_loop(Next, Separator)
            end,
            {continue, Separator, fun() ->
                {continue, E, Next_interspersed}
            end}
    end.

-file("src/gleam/yielder.gleam", 1118).
-spec intersperse(yielder(DEO), DEO) -> yielder(DEO).
-doc(~" Creates an yielder that yields the given `elem` element
 between elements emitted by the underlying yielder.

 ## Examples

 ```gleam
 empty()
 |> intersperse(with: 0)
 |> to_list
 // -> []
 ```

 ```gleam
 from_list([1])
 |> intersperse(with: 0)
 |> to_list
 // -> [1]
 ```

 ```gleam
 from_list([1, 2, 3, 4, 5])
 |> intersperse(with: 0)
 |> to_list
 // -> [1, 0, 2, 0, 3, 0, 4, 0, 5]
 ```
").
intersperse(Yielder, Elem) ->
    _pipe = fun() ->
        case (erlang:element(2, Yielder))() of
            stop ->
                stop;

            {continue, E, Next} ->
                {continue, E, fun() ->
                    intersperse_loop(Next, Elem)
                end}
        end
    end,
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 1179).
-spec any_loop(fun(() -> action(DEW)), fun((DEW) -> boolean())) -> boolean().
any_loop(Continuation, Predicate) ->
    case Continuation() of
        stop ->
            false;

        {continue, E, Next} ->
            case Predicate(E) of
                true ->
                    true;

                false ->
                    any_loop(Next, Predicate)
            end
    end.

-file("src/gleam/yielder.gleam", 1171).
-spec any(yielder(DEU), fun((DEU) -> boolean())) -> boolean().
-doc(~" Returns `True` if any element emitted by the yielder satisfies the given predicate,
 `False` otherwise.

 This function short-circuits once it finds a satisfying element.

 An empty yielder results in `False`.

 ## Examples

 ```gleam
 empty()
 |> any(fn(n) { n % 2 == 0 })
 // -> False
 ```

 ```gleam
 from_list([1, 2, 5, 7, 9])
 |> any(fn(n) { n % 2 == 0 })
 // -> True
 ```

 ```gleam
 from_list([1, 3, 5, 7, 9])
 |> any(fn(n) { n % 2 == 0 })
 // -> False
 ```
").
any(Yielder, Predicate) ->
    _pipe = erlang:element(2, Yielder),
    any_loop(_pipe, Predicate).

-file("src/gleam/yielder.gleam", 1228).
-spec all_loop(fun(() -> action(DFA)), fun((DFA) -> boolean())) -> boolean().
all_loop(Continuation, Predicate) ->
    case Continuation() of
        stop ->
            true;

        {continue, E, Next} ->
            case Predicate(E) of
                true ->
                    all_loop(Next, Predicate);

                false ->
                    false
            end
    end.

-file("src/gleam/yielder.gleam", 1220).
-spec all(yielder(DEY), fun((DEY) -> boolean())) -> boolean().
-doc(~" Returns `True` if all elements emitted by the yielder satisfy the given predicate,
 `False` otherwise.

 This function short-circuits once it finds a non-satisfying element.

 An empty yielder results in `True`.

 ## Examples

 ```gleam
 empty()
 |> all(fn(n) { n % 2 == 0 })
 // -> True
 ```

 ```gleam
 from_list([2, 4, 6, 8])
 |> all(fn(n) { n % 2 == 0 })
 // -> True
 ```

 ```gleam
 from_list([2, 4, 5, 8])
 |> all(fn(n) { n % 2 == 0 })
 // -> False
 ```
").
all(Yielder, Predicate) ->
    _pipe = erlang:element(2, Yielder),
    all_loop(_pipe, Predicate).

-file("src/gleam/yielder.gleam", 1273).
-spec update_group_with(DFQ) -> fun((gleam@option:option(list(DFQ))) -> list(DFQ)).
update_group_with(El) ->
    fun(Maybe_group) ->
        case Maybe_group of
            {some, Group} ->
                [El | Group];

            none ->
                [El]
        end
    end.

-file("src/gleam/yielder.gleam", 1264).
-spec group_updater(fun((DFI) -> DFJ)) -> fun((gleam@dict:dict(DFJ, list(DFI)), DFI) -> gleam@dict:dict(DFJ, list(DFI))).
group_updater(F) ->
    fun(Groups, Elem) ->
        _pipe = Groups,
        gleam@dict:upsert(_pipe, F(Elem), update_group_with(Elem))
    end.

-file("src/gleam/yielder.gleam", 1255).
-spec group(yielder(DFC), fun((DFC) -> DFE)) -> gleam@dict:dict(DFE, list(DFC)).
-doc(~" Returns a `Dict(k, List(element))` of elements from the given yielder
 grouped with the given key function.

 The order within each group is preserved from the yielder.

 ## Examples

 ```gleam
 from_list([1, 2, 3, 4, 5, 6])
 |> group(by: fn(n) { n % 3 })
 // -> dict.from_list([#(0, [3, 6]), #(1, [1, 4]), #(2, [2, 5])])
 ```
").
group(Yielder, Key) ->
    _pipe = Yielder,
    _pipe@1 = fold(_pipe, maps:new(), group_updater(Key)),
    gleam@dict:map_values(_pipe@1, fun(_, Group) ->
        lists:reverse(Group)
    end).

-file("src/gleam/yielder.gleam", 1303).
-spec reduce(yielder(DFU), fun((DFU, DFU) -> DFU)) -> {ok, DFU} | {error, nil}.
-doc(~" This function acts similar to fold, but does not take an initial state.
 Instead, it starts from the first yielded element
 and combines it with each subsequent element in turn using the given function.
 The function is called as `f(accumulator, current_element)`.

 Returns `Ok` to indicate a successful run, and `Error` if called on an empty yielder.

 ## Examples

 ```gleam
 from_list([])
 |> reduce(fn(acc, x) { acc + x })
 // -> Error(Nil)
 ```

 ```gleam
 from_list([1, 2, 3, 4, 5])
 |> reduce(fn(acc, x) { acc + x })
 // -> Ok(15)
 ```
").
reduce(Yielder, F) ->
    case (erlang:element(2, Yielder))() of
        stop ->
            {error, nil};

        {continue, E, Next} ->
            _pipe = fold_loop(Next, F, E),
            {ok, _pipe}
    end.

-file("src/gleam/yielder.gleam", 1330).
-spec last(yielder(DFY)) -> {ok, DFY} | {error, nil}.
-doc(~" Returns the last element in the given yielder.

 Returns `Error(Nil)` if the yielder is empty.

 This function runs in linear time.

 ## Examples

 ```gleam
 empty() |> last
 // -> Error(Nil)
 ```

 ```gleam
 range(1, 10) |> last
 // -> Ok(10)
 ```
").
last(Yielder) ->
    _pipe = Yielder,
    reduce(_pipe, fun(_, Elem) ->
        Elem
    end).

-file("src/gleam/yielder.gleam", 1344).
-spec empty() -> yielder(any()).
-doc(~" Creates an yielder that yields no elements.

 ## Examples

 ```gleam
 empty() |> to_list
 // -> []
 ```
").
empty() ->
    {yielder, fun stop/0}.

-file("src/gleam/yielder.gleam", 1371).
-spec single(DGG) -> yielder(DGG).
-doc(~" Creates an yielder that yields the given element exactly once.

 ## Examples

 ```gleam
 single(1) |> to_list
 // -> [1]
 ```
").
single(Elem) ->
    once(fun() ->
        Elem
    end).

-file("src/gleam/yielder.gleam", 1402).
-spec interleave_loop(fun(() -> action(DGM)), fun(() -> action(DGM))) -> action(DGM).
interleave_loop(Current, Next) ->
    case Current() of
        stop ->
            Next();

        {continue, E, Next_other} ->
            {continue, E, fun() ->
                interleave_loop(Next, Next_other)
            end}
    end.

-file("src/gleam/yielder.gleam", 1394).
-spec interleave(yielder(DGI), yielder(DGI)) -> yielder(DGI).
-doc(~" Creates an yielder that alternates between the two given yielders
 until both have run out.

 ## Examples

 ```gleam
 from_list([1, 2, 3, 4])
 |> interleave(from_list([11, 12, 13, 14]))
 |> to_list
 // -> [1, 11, 2, 12, 3, 13, 4, 14]
 ```

 ```gleam
 from_list([1, 2, 3, 4])
 |> interleave(from_list([100]))
 |> to_list
 // -> [1, 100, 2, 3, 4]
 ```
").
interleave(Left, Right) ->
    _pipe = fun() ->
        interleave_loop(erlang:element(2, Left), erlang:element(2, Right))
    end,
    {yielder, _pipe}.

-file("src/gleam/yielder.gleam", 1446).
-spec fold_until_loop(fun(() -> action(DGU)), fun((DGW, DGU) -> gleam@list:continue_or_stop(DGW)), DGW) -> DGW.
fold_until_loop(Continuation, F, Accumulator) ->
    case Continuation() of
        stop ->
            Accumulator;

        {continue, Elem, Next} ->
            case F(Accumulator, Elem) of
                {continue, Accumulator@1} ->
                    fold_until_loop(Next, F, Accumulator@1);

                {stop, Accumulator@2} ->
                    Accumulator@2
            end
    end.

-file("src/gleam/yielder.gleam", 1437).
-spec fold_until(yielder(DGQ), DGS, fun((DGS, DGQ) -> gleam@list:continue_or_stop(DGS))) -> DGS.
-doc(~" Like `fold`, `fold_until` reduces an yielder of elements into a single value by calling a given
 function on each element in turn, but uses `list.ContinueOrStop` to determine
 whether or not to keep iterating.

 If called on an yielder of infinite length then this function will only ever
 return if the function returns `list.Stop`.

 ## Examples

 ```gleam
 import gleam/list

 let f = fn(acc, e) {
   case e {
     _ if e < 4 -> list.Continue(e + acc)
     _ -> list.Stop(acc)
   }
 }

 from_list([1, 2, 3, 4])
 |> fold_until(from: 0, with: f)
 // -> 6
 ```
").
fold_until(Yielder, Initial, F) ->
    _pipe = erlang:element(2, Yielder),
    fold_until_loop(_pipe, F, Initial).

-file("src/gleam/yielder.gleam", 1489).
-spec try_fold_loop(fun(() -> action(DHG)), fun((DHI, DHG) -> {ok, DHI} | {error, DHJ}), DHI) -> {ok, DHI} | {error, DHJ}.
try_fold_loop(Continuation, F, Accumulator) ->
    case Continuation() of
        stop ->
            {ok, Accumulator};

        {continue, Elem, Next} ->
            case F(Accumulator, Elem) of
                {ok, Result} ->
                    try_fold_loop(Next, F, Result);

                {error, _} = Error ->
                    Error
            end
    end.

-file("src/gleam/yielder.gleam", 1480).
-spec try_fold(yielder(DGY), DHA, fun((DHA, DGY) -> {ok, DHA} | {error, DHB})) -> {ok, DHA} | {error, DHB}.
-doc(~" A variant of fold that might fail.

 The folding function should return `Result(accumulator, error)`.
 If the returned value is `Ok(accumulator)` try_fold will try the next value in the yielder.
 If the returned value is `Error(error)` try_fold will stop and return that error.

 ## Examples

 ```gleam
 from_list([1, 2, 3, 4])
 |> try_fold(0, fn(acc, i) {
   case i < 3 {
     True -> Ok(acc + i)
     False -> Error(Nil)
   }
 })
 // -> Error(Nil)
 ```
").
try_fold(Yielder, Initial, F) ->
    _pipe = erlang:element(2, Yielder),
    try_fold_loop(_pipe, F, Initial).

-file("src/gleam/yielder.gleam", 1519).
-spec first(yielder(DHO)) -> {ok, DHO} | {error, nil}.
-doc(~" Returns the first element yielded by the given yielder, if it exists,
 or `Error(Nil)` otherwise.

 ## Examples

 ```gleam
 from_list([1, 2, 3]) |> first
 // -> Ok(1)
 ```

 ```gleam
 empty() |> first
 // -> Error(Nil)
 ```").
first(Yielder) ->
    case (erlang:element(2, Yielder))() of
        stop ->
            {error, nil};

        {continue, E, _} ->
            {ok, E}
    end.

-file("src/gleam/yielder.gleam", 1549).
-spec at(yielder(DHS), integer()) -> {ok, DHS} | {error, nil}.
-doc(~" Returns nth element yielded by the given yielder, where `0` means the first element.

 If there are not enough elements in the yielder, `Error(Nil)` is returned.

 For any `index` less than `0` this function behaves as if it was set to `0`.

 ## Examples

 ```gleam
 from_list([1, 2, 3, 4]) |> at(2)
 // -> Ok(3)
 ```

 ```gleam
 from_list([1, 2, 3, 4]) |> at(4)
 // -> Error(Nil)
 ```

 ```gleam
 empty() |> at(0)
 // -> Error(Nil)
 ```
").
at(Yielder, Index) ->
    _pipe = Yielder,
    _pipe@1 = drop(_pipe, Index),
    first(_pipe@1).

-file("src/gleam/yielder.gleam", 1577).
-spec length_loop(fun(() -> action(any())), integer()) -> integer().
length_loop(Continuation, Length) ->
    case Continuation() of
        stop ->
            Length;

        {continue, _, Next} ->
            length_loop(Next, Length + 1)
    end.

-file("src/gleam/yielder.gleam", 1572).
-spec length(yielder(any())) -> integer().
-doc(~" Counts the number of elements in the given yielder.

 This function has to traverse the entire yielder to count its elements,
 so it runs in linear time.

 ## Examples

 ```gleam
 empty() |> length
 // -> 0
 ```

 ```gleam
 from_list([1, 2, 3, 4]) |> length
 // -> 4
 ```
").
length(Yielder) ->
    _pipe = erlang:element(2, Yielder),
    length_loop(_pipe, 0).

-file("src/gleam/yielder.gleam", 1601).
-spec each(yielder(DIA), fun((DIA) -> any())) -> nil.
-doc(~" Traverse an yielder, calling a function on each element.

 ## Examples

 ```gleam
 empty() |> each(io.println)
 // -> Nil
 ```

 ```gleam
 from_list([\"Tom\", \"Malory\", \"Louis\"]) |> each(io.println)
 // -> Nil
 // Tom
 // Malory
 // Louis
 ```
").
each(Yielder, F) ->
    _pipe = Yielder,
    _pipe@1 = map(_pipe, F),
    run(_pipe@1).

-file("src/gleam/yielder.gleam", 1629).
-spec yield(DID, fun(() -> yielder(DID))) -> yielder(DID).
-doc(~" Add a new element to the start of an yielder.

 This function is for use with `use` expressions, to replicate the behaviour
 of the `yield` keyword found in other languages.

 If you only need to prepend an element and don't require the `use` syntax,
 use `prepend`.

 ## Examples

 ```gleam
 let yielder = {
   use <- yield(1)
   use <- yield(2)
   use <- yield(3)
   empty()
 }

 yielder |> to_list
 // -> [1, 2, 3]
 ```
").
yield(Element, Next) ->
    {yielder, fun() ->
        {continue, Element, fun() ->
            (erlang:element(2, Next()))()
        end}
    end}.

-file("src/gleam/yielder.gleam", 1644).
-spec prepend(yielder(DIG), DIG) -> yielder(DIG).
-doc(~" Add a new element to the start of an yielder.

 ## Examples

 ```gleam
 let yielder = from_list([1, 2, 3]) |> prepend(0)

 yielder.to_list
 // -> [0, 1, 2, 3]
 ```
").
prepend(Yielder, Element) ->
    yield(Element, fun() ->
        Yielder
    end).

