## 3.1.0

#### What's new:

* `BuildContextX.isFoldable` is true when the window reports a fold or a hinge display feature, open or closed. It moves here from the gameroom client, which drops its own getter once it takes this version.

## 3.0.0

#### Breaking changes:

* `Debounce` has no `const` constructor any more: each instance owns its timer. Replace `const Debounce(...)` with `Debounce(...)`, and `static const` debouncers with `static final` (or an instance field).
* `createDebouncedCallback` has no shared default debouncer: without `debounce:` each returned callback gets its own 180 ms `Debounce`. Passing `debounce: null` now debounces with that default instead of doing nothing.

#### Fixes:

* Debouncers no longer cancel each other. The timer was a static field, so scheduling any `Debounce` cancelled the pending callback of every other one in the app, such as a search query dropped by a button tap.

#### What's new:

* `Debounce.cancelAll()` cancels every pending debouncer, for test teardown. It replaces `const Debounce().cancel()`, which used to do that through the shared timer.

## 2.0.0

#### Breaking changes:

* `FlavorEnum` drops `dev`; it is now `{ stg, prod }`. `FlavorHelper.init` returns `UnInitialisedFlavorException` for a native flavor of `dev`, like any other unknown flavor. Every `switch` over `FlavorEnum` loses its `dev` arm.

#### Fixes:

* `streamTryCatch(network:)` no longer dies when first listened to offline. It emits `NoNetworkException`, keeps the stream open, and subscribes to the callback once the network comes back; a cancel before then stops the wait. Before, it threw before subscribing and never subscribed again.

#### What's new:

* `Stream<T>.withCoreErrors()` maps every stream error to a `CoreException` (a `CoreException` passes through as is), logs it, and keeps the stream open. Use it for streams that should run offline, such as a Firestore listener that serves the cache and goes live on reconnect.

## 1.0.0

#### What's new:

* First version of it
