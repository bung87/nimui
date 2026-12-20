## Frame-deferred execution queue.

type
  CallLaterImpl* = ref object of RootObj
    callback*: proc() {.closure.}
