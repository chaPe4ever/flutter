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
