-record(work, {
    id :: binary(),
    title :: binary(),
    kind :: engine:kind(),
    creator :: binary(),
    year :: engine:option(integer()),
    tags :: list(binary())
}).
